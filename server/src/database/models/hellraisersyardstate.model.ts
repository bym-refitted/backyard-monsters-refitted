import { Entity, Index, PrimaryKey, Property, Unique } from "@mikro-orm/decorators/es";
import type { Opt } from "@mikro-orm/core";

import type { BuildingHealthData } from "../../types/BuildingData.js";
import type { JsonObject } from "../../types/JsonObject.js";

@Entity({ tableName: "hell_raisers_yard_state" })
@Unique({ properties: ["worldid", "run_start", "x", "y"] })
@Index({ properties: ["run_start"] })
export class HellRaisersYardState {
  @PrimaryKey({ autoincrement: true, type: "number" })
  id!: number;

  @Property({ type: "string" })
  worldid!: string;

  @Property({ type: "number" })
  run_start!: number;

  @Property({ type: "number" })
  x!: number;

  @Property({ type: "number" })
  y!: number;

  @Property({ type: "number" })
  damage: Opt<number> = 0;

  @Property({ type: "json", columnType: "jsonb" })
  buildinghealthdata: Opt<BuildingHealthData> = {};

  @Property({ type: "json", columnType: "jsonb", nullable: true })
  monsters?: JsonObject | null;

  @Property({ type: Date, nullable: true })
  destroyed_at?: Date | null;

  @Property({ type: Date })
  created_at: Opt<Date> = new Date();
}
