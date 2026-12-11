import type { HellRaisersYardState } from "../../../../database/models/hellraisersyardstate.model.js";
import { EnumBaseRelationship } from "../../../../enums/EnumBaseRelationship.js";
import { EnumYardType } from "../../../../enums/EnumYardType.js";
import type { MolochYard } from "../../../../services/events/hellRaisers/hellRaiserYards.js";
import type { CellData } from "../../../../types/CellData.js";

/**
 * Formats a Hell-Raisers Moloch yard for Map Room 3. It is sent as an Inferno yard, the type the Inferno map loads
 * Moloch's yards with, so the client builds it from the Inferno buildings and fights it as an Inferno yard. It shows
 * the damage every player has done to it.
 *
 * @param {MolochYard} yard - The yard
 * @param {HellRaisersYardState | undefined} state - The yard's shared state, once it has been attacked in this run
 * @returns {CellData} The cell
 */
export const molochYardCell = (yard: MolochYard, state: HellRaisersYardState | undefined): CellData => ({
  uid: 0,
  b: EnumYardType.INFERNO_YARD,
  bid: yard.baseid,
  n: "Moloch",
  tid: 0,
  x: yard.x,
  y: yard.y,
  i: 5 + ((yard.x * 73 + yard.y * 31) % 45),
  l: yard.level,
  rel: EnumBaseRelationship.ENEMY,
  dm: state?.damage ?? 0,
  d: state?.destroyed_at ? 1 : 0,
});
