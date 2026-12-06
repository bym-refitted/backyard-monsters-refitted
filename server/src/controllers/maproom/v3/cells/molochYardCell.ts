import type { Loaded } from "@mikro-orm/core";
import type { WorldMapCell } from "../../../../database/models/worldmapcell.model.js";
import { EnumBaseRelationship } from "../../../../enums/EnumBaseRelationship.js";
import { EnumYardType } from "../../../../enums/EnumYardType.js";
import type { MolochYard } from "../../../../services/events/hellRaisers/hellRaiserYards.js";
import type { CellData } from "../../../../types/CellData.js";

type MolochYardCellFields = "*" | "save.damage" | "save.destroyed";

type Cell = Loaded<WorldMapCell, "save", MolochYardCellFields>;

/**
 * Formats a Hell-Raisers Moloch yard for Map Room 3. It is sent as an Inferno yard, the type the Inferno map loads
 * Moloch's yards with, so the client builds it from the Inferno buildings and fights it as an Inferno yard. It shows
 * the damage every player has done to it.
 *
 * @param {MolochYard} yard - The yard
 * @param {Cell | undefined} cell - The yard's shared cell, with its save, once it has been attacked
 * @returns {CellData} The cell
 */
export const molochYardCell = (yard: MolochYard, cell: Cell | undefined): CellData => ({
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
  dm: cell?.save?.damage ?? 0,
  d: cell?.save?.destroyed ?? 0,
});
