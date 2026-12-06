import { User } from "../../../database/models/user.model.js";
import { Status } from "../../../enums/StatusCodes.js";
import { CellSchema } from "../../../schemas/CellSchema.js";
import { postgres } from "../../../server.js";
import { getFriendIds } from "../../../services/friends/friendList.js";
import { MapRoom3, MapRoomVersion } from "../../../enums/MapRoom.js";
import { WorldMapCell } from "../../../database/models/worldmapcell.model.js";
import { getGeneratedCells, cellKey } from "../../../services/maproom/v3/generateCells.js";
import type { MapCell } from "../../../services/maproom/v3/createCellData.js";
import { EnumYardType } from "../../../enums/EnumYardType.js";
import { createCellData } from "../../../services/maproom/v3/createCellData.js";
import { getDefenderCoords, isDefensiveStructure } from "../../../services/maproom/v3/getDefenderCoords.js";
import { logger } from "../../../utils/logger.js";
import { loadFailureErr, mapRoomDisabledErr } from "../../../errors/errors.js";
import type { KoaController } from "../../../utils/KoaController.js";
import type { CellData } from "../../../types/CellData.js";
import { getCellBounds, type Coord } from "../../../services/maproom/v3/utils/getCellBounds.js";
import { getDefenderLevels } from "../../../services/maproom/v3/getDefenderLevels.js";
import { TRIBE_REGEN_TIME } from "../../../config/MapRoom3Config.js";
import { getLastSeen } from "../../../services/maproom/getLastSeen.js";
import { getTruces } from "../../../services/maproom/getTruces.js";
import { getAllianceRoster } from "../../../services/alliance/allianceData.js";
import { findRelationships } from "../../../services/alliance/relationships.js";
import { BaseType } from "../../../enums/Base.js";
import { devConfig } from "../../../config/GameConfig.js";
import { getHellRaisersRun, getMolochYardsInArea, isMolochBaseId } from "../../../services/events/hellRaisers/hellRaiserYards.js";
import { molochYardCell } from "./cells/molochYardCell.js";

/**
 * User fields fetched alongside each WorldMapCell in the DB query for cell owners.
 * Restricted to only what the cell handlers need.
 */
const CELL_OWNER_FIELDS = [
  "userid",
  "username",
  "pic_square",
  "alliance_id",
  "save.points",
  "save.basevalue",
] as const;

/**
 * Save fields fetched alongside each WorldMapCell in the DB query.
 * Restricted to only what the cell handlers need to.
 */
const CELL_SAVE_FIELDS = [
  "*",
  "save.basesaveid",
  "save.damage",
  "save.destroyed",
  "save.level",
  "save.protected",
  "save.points",
  "save.basevalue",
  "save.attackid",
  "save.attacks",
] as const;

/**
 * Fields loaded off the requesting player's own save.
 */
const OWN_SAVE_FIELDS = ["save.basesaveid", "save.worldid"] as const;

const MAX_CELLS_PER_REQUEST = 4250;

export const getMapRoomCells: KoaController = async (ctx) => {
  try {
    if (!devConfig.maproom) throw mapRoomDisabledErr();
    
    const { cellids } = CellSchema.parse(ctx.request.body);

    if (cellids && cellids.length > MAX_CELLS_PER_REQUEST) {
      ctx.status = Status.BAD_REQUEST;
      ctx.body = { error: `Maximum ${MAX_CELLS_PER_REQUEST} cells per request` };
      return;
    }

    const user: User = ctx.authUser;

    await postgres.em.populate(user, ["save"], { fields: OWN_SAVE_FIELDS });

    const save = user.save;

    if (!save) {
      ctx.status = Status.OK;
      ctx.body = { celldata: [] };
      return;
    }

    const worldid = save.worldid;

    if (!worldid || !cellids?.length) {
      ctx.status = Status.OK;
      ctx.body = { celldata: [] };
      return;
    }

    // Note: the client uses 1-based cell IDs (MapRoom3.as: CalculateCellId: y * width + x + 1)
    // so that cellId 0 can serve as a "no cell" sentinel for uninitialized AS3 ints.
    // Subtract 1 here to convert back to 0-based grid coordinates.
    const requestedCoords: Coord[] = cellids.map((id) => {
      const zeroBasedId = id - 1;
      return {
        x: zeroBasedId % MapRoom3.WIDTH,
        y: Math.floor(zeroBasedId / MapRoom3.WIDTH),
      };
    });

    const generateCells = getGeneratedCells();

    // =========================================================================
    // PHASE 1: Collect coordinates for requested cells + generated defenders
    // =========================================================================
    const coords = new Map<string, Coord>();

    for (const { x, y } of requestedCoords) {
      const key = `${x},${y}`;
      coords.set(key, { x, y });

      const genCell = generateCells.get(cellKey(x, y));

      // If this is a defender, find and add its parent structure + all siblings
      if (genCell?.type === EnumYardType.FORTIFICATION) {
        for (const [px, py] of getDefenderCoords(x, y)) {
          const parentCell = generateCells.get(cellKey(px, py));
          if (isDefensiveStructure(parentCell?.type)) {
            // Add parent
            coords.set(`${px},${py}`, { x: px, y: py });
            // Add all defenders around the parent (siblings)
            for (const [dx, dy] of getDefenderCoords(px, py)) {
              const dKey = `${dx},${dy}`;
              if (!coords.has(dKey)) {
                coords.set(dKey, { x: dx, y: dy });
              }
            }
            break;
          }
        }
      }

      // Add defender positions for cells that have them (strongholds, resources)
      for (const [relX, relY] of getDefenderCoords(x, y, genCell?.type)) {
        const relKey = `${relX},${relY}`;
        if (!coords.has(relKey)) {
          coords.set(relKey, { x: relX, y: relY });
        }
      }
    }

    // =========================================================================
    // PHASE 2: Single DB query using bounding box
    // =========================================================================
    const coordsList = [...coords.values()];

    const bounds = getCellBounds(coordsList);
    const { minX, maxX, minY, maxY } = bounds;

    const dbCells = await postgres.em.find(
      WorldMapCell,
      {
        world: worldid,
        map_version: MapRoomVersion.V3,
        x: { $gte: minX - 1, $lte: maxX + 1 },
        y: { $gte: minY - 1, $lte: maxY + 1 },
      },
      { populate: ["save"], fields: CELL_SAVE_FIELDS },
    );

    const dbCellsByCoord = new Map<string, (typeof dbCells)[number]>();
    const molochRows = new Map<string, (typeof dbCells)[number]>();

    const respawnCutoff = new Date(Date.now() - TRIBE_REGEN_TIME);

    let hasExpiredCells = false;

    // Lazy-delete destroyed outposts and Moloch yards past their respawn time,
    // so Phase 5 repopulates those positions from generated data. 
    for (const cell of dbCells) {
      if (cell.destroyed_at && cell.destroyed_at <= respawnCutoff) {
        if (cell.save) postgres.em.remove(cell.save);

        postgres.em.remove(cell);
        hasExpiredCells = true;
        continue;
      }

      if (isMolochBaseId(worldid, cell.baseid)) {
        molochRows.set(cell.baseid, cell);
        continue;
      }

      const key = `${cell.x},${cell.y}`;
      if (!dbCellsByCoord.has(key) || cell.uid > 0) dbCellsByCoord.set(key, cell);
    }

    if (hasExpiredCells) await postgres.em.flush();

    // =========================================================================
    // PHASE 3: Process player-owned structures - add defender coords + levels
    // =========================================================================
    const defenderPositions = new Set<string>();
    const playerDefenderLevels = new Map<string, number>();

    for (const dbCell of dbCells) {
      // Handle any player-owned defensive structure (PLAYER, STRONGHOLD, RESOURCE)
      if (dbCell.uid && isDefensiveStructure(dbCell.base_type)) {
        const defenderCoords = getDefenderCoords(dbCell.x, dbCell.y);
        const defenderLevels = getDefenderLevels(dbCell.base_type);

        for (let i = 0; i < defenderCoords.length; i++) {
          const [relX, relY] = defenderCoords[i];
          const relKey = `${relX},${relY}`;
          defenderPositions.add(relKey);

          if (defenderLevels) playerDefenderLevels.set(relKey, defenderLevels[i]);
        }
      }
    }

    // =========================================================================
    // PHASE 4: Batch load all cell owners in a single query
    // =========================================================================
    const ownerIds = [...new Set(dbCells.map((cell) => cell.uid).filter(Boolean))];

    const [ownersList, lastSeenMap, truces, friends] = await Promise.all([
      postgres.em.find(User, { userid: { $in: ownerIds } }, {
        populate: ["save"],
        fields: CELL_OWNER_FIELDS,
      }),
      getLastSeen(ownerIds, BaseType.MAIN),
      getTruces(user.userid, ownerIds),
      getFriendIds(user.userid, ownerIds),
    ]);

    const cellOwners = new Map(ownersList.map((u) => [u.userid, u]));

    ctx.state.lastSeen = lastSeenMap;
    ctx.state.truces = truces;
    ctx.state.friends = friends;

    const allianceIds = new Set<number>();

    if (user.alliance_id) allianceIds.add(user.alliance_id);
    
    for (const owner of cellOwners.values()) {
      if (owner.alliance_id) allianceIds.add(owner.alliance_id);
    }

    const alliancedata = await getAllianceRoster([...allianceIds]);

    ctx.state.relationships = await findRelationships(user.alliance_id, [...allianceIds]);

    // =========================================================================
    // PHASE 5: Build cell data for all coordinates
    // =========================================================================
    const cellsToReturn = new Map<string, CellData>();
    const hellRaisersRun = getHellRaisersRun();
    const molochYards = hellRaisersRun ? getMolochYardsInArea(worldid, hellRaisersRun, bounds) : null;

    for (const [key, { x, y }] of coords) {
      if (cellsToReturn.has(key)) continue;

      let cell: MapCell;
      
      const dbCell = dbCellsByCoord.get(key);
      const genCell = generateCells.get(cellKey(x, y));

      const isBorder = x < 0 || x >= MapRoom3.WIDTH || y < 0 || y >= MapRoom3.HEIGHT;

      if (!isBorder && defenderPositions.has(key) && !dbCell?.uid) {
        // Tribe outpost at a fortification position - defender wins
        cell = new WorldMapCell(undefined, x, y, 0);
        cell.base_type = EnumYardType.FORTIFICATION;
      } else if (dbCell) {
        if (dbCell.destroyed_at) {
          cell = new WorldMapCell(undefined, dbCell.x, dbCell.y, dbCell.terrainHeight);
        } else {
          cell = dbCell;
        }
      } else {
        if (isBorder) {
          cell = new WorldMapCell(undefined, x, y, 100);
          cell.base_type = EnumYardType.BORDER;
        } else if (defenderPositions.has(key)) {
          cell = new WorldMapCell(undefined, x, y, 0);
          cell.base_type = EnumYardType.FORTIFICATION;
        } else if (genCell) {
          cell = new WorldMapCell(undefined, genCell.x, genCell.y, genCell.altitude);
          cell.base_type = genCell.type || 0;
        } else {
          cell = new WorldMapCell(undefined, x, y, 0);
        }
      }

      const isMolochCell = !cell.uid && (!cell.base_type || cell.base_type === EnumYardType.EMPTY || cell.base_type === EnumYardType.OUTPOST);

      const molochYard = isMolochCell ? molochYards?.get(cellKey(x, y)) : undefined;
      const molochRow = molochYard ? molochRows.get(molochYard.baseid) : undefined;

      // A destroyed Moloch yard vanishes until it respawns, as a destroyed tribe outpost does
      if (molochRow?.destroyed_at) {
        cell = new WorldMapCell(undefined, x, y, molochRow.terrainHeight);
      } else if (molochYard) {
        cellsToReturn.set(key, molochYardCell(molochYard, molochRow));
        continue;
      }

      const cellData = await createCellData(cell, worldid, ctx, cellOwners);

      // Override defender levels: player-owned take priority, then generated
      if (playerDefenderLevels.has(key)) {
        cellData.l = playerDefenderLevels.get(key);
      } else if (genCell?.level && !cell.uid) {
        cellData.l = genCell.level;
      }

      cellsToReturn.set(key, cellData);
    }

    ctx.status = Status.OK;
    ctx.body = { celldata: [...cellsToReturn.values()], alliancedata };
  } catch (error) {
    logger.error(`Error in getMapRoomCells: ${error}`);
    throw loadFailureErr();
  }
};
