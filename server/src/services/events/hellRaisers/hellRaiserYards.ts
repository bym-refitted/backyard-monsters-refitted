import alea from "alea";
import type z from "zod";

import { attackLootHandler } from "../../../controllers/base/save/handlers/attackLootHandler.js";
import { monsterUpdateHandler } from "../../../controllers/base/save/handlers/monsterUpdateHandler.js";
import { Event, type EventBaseState } from "../../../database/models/event.model.js";
import { Save } from "../../../database/models/save.model.js";
import { User } from "../../../database/models/user.model.js";
import { World } from "../../../database/models/world.model.js";
import { WorldMapCell } from "../../../database/models/worldmapcell.model.js";
import { BaseMode } from "../../../enums/Base.js";
import { MapRoom3, MapRoomVersion } from "../../../enums/MapRoom.js";
import { EnumYardType } from "../../../enums/EnumYardType.js";
import { GameEvent } from "../../../enums/GameEvent.js";
import { HELL_RAISERS_DESIGNS, hellRaisersYards, type HellRaisersDesign } from "../../../game-data/tribes/events/hellRaisers.js";
import { BaseSaveSchema } from "../../../schemas/BaseSaveSchema.js";
import { postgres } from "../../../server.js";
import { generateBaseId } from "../../../utils/generateBaseId.js";
import { loadFailureErr } from "../../../errors/errors.js";
import { damageProtection } from "../../maproom/v2/damageProtection.js";
import { getCurrentDateTime } from "../../../utils/getCurrentDateTime.js";
import { getActiveEvents, type ScheduledEvent } from "../calendar/eventCalendar.js";
import { getBaseDestroyed } from "../replayable/eventBases.js";
import { cellKey, getGeneratedCells } from "../../maproom/v3/generateCells.js";
import { getHexNeighbors } from "../../maproom/v3/getHexNeighborOffsets.js";
import type { Bounds } from "../../maproom/v3/utils/getCellBounds.js";
import { MOLOCH_YARD_GRID_SIZE, MOLOCH_YARD_LEVELS, MOLOCH_YARD_PAIR_CHANCE } from "../../../config/HellRaisersConfig.js";
import { CELL_EDGE } from "../../../config/MapRoom3Config.js";

type BaseSaveData = z.infer<typeof BaseSaveSchema>;

export interface MolochYard {
  baseid: string;
  x: number;
  y: number;
  level: number;
  design: HellRaisersDesign;
  run: ScheduledEvent;
}

const MOLOCH_BASEID_PREFIX = 7;

const PERMANENT_YARD_TYPES = new Set<number>([EnumYardType.STRONGHOLD, EnumYardType.RESOURCE, EnumYardType.FORTIFICATION]);

/**
 * Gets the run of Hell-Raisers that is under way. Moloch yards only stand on the map while it runs,
 * not during its countdown.
 *
 * @param {number} now - The current time
 * @returns {ScheduledEvent | null} The run, or null when Hell-Raisers isn't running
 */
export const getHellRaisersRun = (now = getCurrentDateTime()): ScheduledEvent | null => {
  const run = getActiveEvents(now).find((active) => active.event === GameEvent.HELL_RAISERS);

  if (!run || now < run.start) return null;

  return run;
};

/**
 * Checks whether a base id is one generateBaseId makes for a Moloch yard in this world, whether or not the yard
 * stands in the current run. Player ids, Map Room 2 ids and other worlds' ids never match, though some start with 7.
 *
 * @param {string | null | undefined} worldid - The player's Map Room 3 world
 * @param {string} baseid - The base id
 * @returns {boolean} Whether it is a Moloch yard's
 */
export const isMolochBaseId = (worldid: string | null | undefined, baseid: string) => {
  if (!worldid) return false;

  const x = Number(baseid.slice(-6, -3));
  const y = Number(baseid.slice(-3));

  return baseid === generateBaseId(worldid, x, y, MOLOCH_BASEID_PREFIX);
};

/**
 * Whether Moloch may raise a yard on a cell: on the map, and not a stronghold, resource outpost or defender. A tribe
 * outpost is taken over for the event. Players' cells are left to getCells, which knows them.
 *
 * @param {number} x - The cell's x
 * @param {number} y - The cell's y
 * @returns {boolean} Whether the cell is open to a Moloch yard
 */
const isMolochCell = (x: number, y: number) => {
  const isOnMap = x >= CELL_EDGE && x < MapRoom3.WIDTH - CELL_EDGE && y >= CELL_EDGE && y < MapRoom3.HEIGHT - CELL_EDGE;
  const generated = getGeneratedCells().get(cellKey(x, y));

  return isOnMap && !(generated?.type !== undefined && PERMANENT_YARD_TYPES.has(generated.type));
};

/**
 * Works out the Moloch yards in one square of the map's grid for a run, as strongholds are spaced: a seeded spot
 * per MOLOCH_YARD_GRID_SIZE square, and sometimes a second beside it (MOLOCH_YARD_PAIR_CHANCE). Yards only use the
 * square's top-left cells, leaving its last row and column empty, so yards in different squares are never next to
 * each other: they stand alone or in pairs, as in the original, without checking their neighbours. Seeded by world,
 * run and square, so every player in a world sees the same yards.
 *
 * @param {string} worldid - The Map Room 3 world
 * @param {ScheduledEvent} run - The Hell-Raisers run
 * @param {number} gridX - The square's column
 * @param {number} gridY - The square's row
 * @returns {MolochYard[]} The square's yards: none, one or two
 */
const getMolochYardsInSquare = (worldid: string, run: ScheduledEvent, gridX: number, gridY: number): MolochYard[] => {
  const random = alea(`${worldid}|${run.start}|${gridX}|${gridY}`);

  const left = gridX * MOLOCH_YARD_GRID_SIZE;
  const top = gridY * MOLOCH_YARD_GRID_SIZE;
  const span = MOLOCH_YARD_GRID_SIZE - 1;

  const isInSquare = (x: number, y: number) => x >= left && x < left + span && y >= top && y < top + span;

  const toYard = (x: number, y: number): MolochYard => ({
    baseid: generateBaseId(worldid, x, y, MOLOCH_BASEID_PREFIX),
    x,
    y,
    level: MOLOCH_YARD_LEVELS[Math.floor(random() * MOLOCH_YARD_LEVELS.length)]!,
    design: HELL_RAISERS_DESIGNS[Math.floor(random() * HELL_RAISERS_DESIGNS.length)]!,
    run,
  });

  const x = left + Math.floor(random() * span);
  const y = top + Math.floor(random() * span);

  if (!isMolochCell(x, y)) return [];

  const yards = [toYard(x, y)];

  if (random() < MOLOCH_YARD_PAIR_CHANCE) {
    const pairSpots = getHexNeighbors(x, y).filter(([nx, ny]) => isInSquare(nx, ny) && isMolochCell(nx, ny));
    const pairSpot = pairSpots[Math.floor(random() * pairSpots.length)];
    
    if (pairSpot) yards.push(toYard(pairSpot[0], pairSpot[1]));
  }

  return yards;
};

/**
 * Works out whether Moloch has raised a yard on a cell in this run (see getMolochYardsInSquare).
 *
 * @param {string} worldid - The Map Room 3 world
 * @param {number} x - The cell's x
 * @param {number} y - The cell's y
 * @param {ScheduledEvent} run - The Hell-Raisers run
 * @returns {MolochYard | null} The yard, or null when the cell has none
 */
export const getMolochYard = (worldid: string, x: number, y: number, run: ScheduledEvent): MolochYard | null => {
  const gridX = Math.floor(x / MOLOCH_YARD_GRID_SIZE);
  const gridY = Math.floor(y / MOLOCH_YARD_GRID_SIZE);

  return getMolochYardsInSquare(worldid, run, gridX, gridY).find((yard) => yard.x === x && yard.y === y) ?? null;
};

/**
 * Gets the Moloch yards in an area of the map, one seeded draw per grid square rather than per cell.
 *
 * @param {string} worldid - The Map Room 3 world
 * @param {ScheduledEvent} run - The Hell-Raisers run
 * @param {Bounds} area - The area's bounds
 * @returns {Map<number, MolochYard>} The yards, by cell key
 */
export const getMolochYardsInArea = (worldid: string, run: ScheduledEvent, area: Bounds) => {
  const yards: MolochYard[] = [];

  const firstX = Math.floor(area.minX / MOLOCH_YARD_GRID_SIZE);
  const lastX = Math.floor(area.maxX / MOLOCH_YARD_GRID_SIZE);
  const firstY = Math.floor(area.minY / MOLOCH_YARD_GRID_SIZE);
  const lastY = Math.floor(area.maxY / MOLOCH_YARD_GRID_SIZE);

  for (let gridY = firstY; gridY <= lastY; gridY++) {
    for (let gridX = firstX; gridX <= lastX; gridX++) {
      const squareYards = getMolochYardsInSquare(worldid, run, gridX, gridY);
      
      yards.push(...squareYards);
    }
  }

  return new Map(yards.map((yard) => [cellKey(yard.x, yard.y), yard]));
};

/**
 * Finds the Moloch yard a base id belongs to in the player's world, while Hell-Raisers runs.
 *
 * @param {string} worldid - The player's Map Room 3 world
 * @param {string} baseid - The base id
 * @returns {MolochYard | null} The yard, or null when there is no such yard now
 */
const findMolochYard = (worldid: string | null | undefined, baseid: string): MolochYard | null => {
  const run = getHellRaisersRun();

  if (!run || !worldid || !isMolochBaseId(worldid, baseid)) return null;

  const x = Number(baseid.slice(-6, -3));
  const y = Number(baseid.slice(-3));

  const yard = getMolochYard(worldid, x, y, run);

  if (!yard || yard.baseid !== baseid) return null;

  return yard;
};

/**
 * Gets a Moloch yard's shared row on the map, as Map Room 3 tribe outposts have: its cell, with the Save that holds
 * the damage every player sees. It only exists once the yard has been attacked.
 *
 * @param {string} baseid - The yard's base id
 * @returns {Promise<WorldMapCell | null>} The cell, with its save, or null
 */
const findMolochYardRow = (baseid: string) =>
  postgres.em.findOne(WorldMapCell, { baseid, map_version: MapRoomVersion.V3 }, { populate: ["save"] });

/**
 * Gets the layout a Moloch yard is built from, by its level and design.
 *
 * @param {MolochYard} yard - The yard
 * @returns {SaveData} The layout
 */
const getMolochLayout = (yard: MolochYard) => {
  const layout = hellRaisersYards[`${yard.level}${yard.design}`];

  if (!layout) throw new Error(`No Moloch yard layout for level ${yard.level} design ${yard.design}`);

  return layout;
};

/**
 * Builds the Save sent to the client for a Moloch yard, with its shared state. It never carries a basesaveid,
 * so the client's attack saves reach saveMolochYardAttack rather than the Inferno save route's player-yard logic.
 *
 * @param {MolochYard} yard - The yard
 * @param {Save | null | undefined} state - The yard's shared save, when it has been attacked
 * @returns {Save} The Save
 */
const toYardSave = (yard: MolochYard, state: Save | null | undefined): Save => {
  const layout = getMolochLayout(yard);

  return Object.assign(new Save(), {
    ...layout,
    baseid: yard.baseid,
    buildinghealthdata: state?.buildinghealthdata ?? {},
    monsters: state?.monsters ?? layout.monsters ?? {},
    damage: state?.damage ?? 0,
    destroyed: state?.destroyed ?? 0,
  });
};

/**
 * Generates the Save for a Moloch yard the player scouts, attacks or polls, with the damage every player has done
 * to it. Attacking one ends the player's damage protection, as attacking any other yard does.
 *
 * @param {User} user - The player, with their save loaded
 * @param {string} baseid - The yard's base id
 * @param {{ attack?: boolean }} options - Whether the player is starting an attack on it
 * @returns {Promise<Save>} The yard's Save
 */
export const loadMolochYard = async (user: User, baseid: string, { attack = false } = {}): Promise<Save> => {
  const userSave = user.save!;
  const yard = findMolochYard(userSave.worldid, baseid);

  if (!yard) throw loadFailureErr();

  if (attack) {
    await damageProtection(userSave, BaseMode.ATTACK);
    await postgres.em.flush();
  }

  const row = await findMolochYardRow(yard.baseid);

  return Object.assign(toYardSave(yard, row?.save), { attackid: Math.floor(Math.random() * 99999) + 1 });
};

/**
 * Gets a Moloch yard's shared row, creating its cell and save on the first attack, as tribe outposts are.
 *
 * @param {MolochYard} yard - The yard
 * @param {string} worldid - The yard's world
 * @returns {Promise<WorldMapCell>} The cell, with its save
 */
const getOrCreateMolochYardRow = async (yard: MolochYard, worldid: string) => {
  const existing = await findMolochYardRow(yard.baseid);

  if (existing?.save) return existing;

  const world = await postgres.em.findOne(World, { uuid: worldid });
  
  if (!world) throw new Error(`No world found: ${worldid}`);

  const save = postgres.em.create(Save, {
    ...getMolochLayout(yard),
    baseid: yard.baseid,
    worldid,
    buildinghealthdata: {},
  }, { partial: true });

  const cell = existing ?? new WorldMapCell(world, yard.x, yard.y, 0);
  cell.uid = 0;
  cell.base_type = EnumYardType.INFERNO_YARD;
  cell.map_version = MapRoomVersion.V3;
  cell.baseid = yard.baseid;
  save.cell = cell;

  postgres.em.persist([cell, save]);

  return cell;
};

/**
 * Handles a save posted during an attack on a Moloch yard. The client sends these to the Inferno save route, as it
 * does for event bases. Stores the attacker's monsters (`monsterupdate`, with each one's health, so hurt monsters need
 * healing and dead ones stay lost), champion and loot on their main save, and the yard's damage on its shared save,
 * as tribe outposts do. When its Under Hall falls the yard is destroyed: it vanishes from the map for everyone until
 * it respawns (see getCells), and the destroy is recorded in the attacker's row for the run.
 *
 * Unlike saveEventBaseAttack, it leaves the attacker's siege weapons alone: the client hides them against Moloch
 * yards (UI_TOP, HellRaisers.isInMolochYard), so none can be spent here.
 *
 * @param {User} user - The attacking player, with their save loaded
 * @param {BaseSaveData} saveData - The parsed save
 * @returns {Promise<Save>} The yard's Save with its new state
 */
export const saveMolochYardAttack = async (user: User, saveData: BaseSaveData): Promise<Save> => {
  const userSave = user.save!;
  const yard = findMolochYard(userSave.worldid, saveData.baseid);

  if (!yard || !userSave.worldid) throw new Error(`No Moloch yard for baseid: ${saveData.baseid}`);

  if (saveData.monsterupdate) await monsterUpdateHandler(saveData.monsterupdate, userSave);
  if (saveData.attackcreatures) userSave.monsters = saveData.attackcreatures;
  if (saveData.attackerchampion) userSave.champion = saveData.attackerchampion;
  if (saveData.attackloot) attackLootHandler(saveData.attackloot, userSave);

  postgres.em.persist(userSave);

  const row = await getOrCreateMolochYardRow(yard, userSave.worldid);
  const yardSave = row.save!;

  if (!row.destroyed_at) {
    if (saveData.buildinghealthdata) yardSave.buildinghealthdata = saveData.buildinghealthdata;
    if (saveData.monsters) yardSave.monsters = saveData.monsters;
    if (saveData.damage !== undefined) yardSave.damage = saveData.damage;

    const isDestroyed = getBaseDestroyed(getMolochLayout(yard).buildingdata, yardSave.buildinghealthdata ?? {}) === 1;

    if (isDestroyed) {
      yardSave.destroyed = 1;
      row.destroyed_at = new Date();
      await recordDestroy(user.userid, yard);
    }
  }

  await postgres.em.flush();

  return toYardSave(yard, yardSave);
};

/**
 * Records in the player's row for the run that they destroyed a Moloch yard, which the XP will be awarded from.
 *
 * @param {number} userid - The player
 * @param {MolochYard} yard - The yard
 */
const recordDestroy = async (userid: number, yard: MolochYard) => {
  const key = { userid, event: GameEvent.HELL_RAISERS, start_time: yard.run.start };
  const progress = await postgres.em.findOne(Event, key) ?? postgres.em.create(Event, key);

  const state: EventBaseState = { healthData: {}, destroyed: 1, firstAttackedAt: getCurrentDateTime() };

  progress.bases = { ...progress.bases, [yard.baseid]: state };
  postgres.em.persist(progress);
};
