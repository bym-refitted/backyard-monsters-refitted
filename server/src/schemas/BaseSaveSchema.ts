import z from "zod";
import { ChampionListSchema } from "./ChampionSchema.js";
import { GiftIdsSchema } from "./GiftSchemas.js";
import { KrallenClientSchema } from "./KrallenSchema.js";
import { LootReportSchema } from "./LootReportSchema.js";
import type { Resources } from "../services/base/updateResources.js";

/**
 * Schema for validating and transforming base save data.
 * The client sends data stringified, or in unexpected ways, so we need to transform it.
 * Add more properties as needed and handle accordingly.
 *
 * @type {z.ZodObject}
 */
export const BaseSaveSchema = z.object({
  /**
   * The baseid of the save.
   * @type {string}
   */
  baseid: z.string(),

  /**
   * The basesaveid of the save, transformed from a string to a number.
   * @type {number}
   */
  basesaveid: z.string().transform((id) => parseInt(id)),

  /**
   * The purchase data, transformed from a JSON string to an array.
   * This property is optional.
   * @type {[string, number] | undefined}
   */
  purchase: z
    .string()
    .optional()
    .transform((data) =>
      data ? (JSON.parse(data) as [string, number]) : undefined
    ),

  /**
   * The champions belonging to the base being saved. During an attack this is
   * the defender's, reported by the attacking client.
   * @type {ChampionData[] | undefined}
   */
  champion: ChampionListSchema,

  /**
   * The attacking player's own champions, sent alongside `champion`.
   * @type {ChampionData[] | undefined}
   */
  attackerchampion: ChampionListSchema,

  /**
   * The Hunt for Krallen data the client keeps, of which only the popup it has shown is used.
   * @type {KrallenClientData | undefined}
   */
  krallen: KrallenClientSchema,

  /**
   * The building data, transformed from a JSON string to an object.
   * This property is optional.
   * @type {object | undefined}
   */
  buildingdata: z
    .string()
    .optional()
    .transform((data) => (data ? JSON.parse(data) : undefined)),

  /**
   * The building health data, transformed from a JSON string to an object.
   * This property is optional.
   * @type {object | undefined}
   */
  buildinghealthdata: z
    .string()
    .optional()
    .transform((data) => (data ? JSON.parse(data) : undefined)),

  /**
   * The monster update data, transformed from a JSON string to an array of objects.
   * This field is optional, and if present, the data is parsed from a stringified JSON format.
   * The client always sends it initially as an empty array, so it is expected to be an array of objects.
   * @type {any[] | undefined}
   */
  monsterupdate: z
    .string()
    .optional()
    .transform((data) => (data ? JSON.parse(data) : undefined)),

  /**
   * The attack loot data, transformed from a JSON string to an object.
   * This property is optional.
   * @type {object | undefined}
   */
  attackloot: z
    .string()
    .optional()
    .transform((data) => (data ? (JSON.parse(data) as Resources) : undefined)),

  /**
   * The attack's running loot total, before anything the attacker spent.
   * @type {LootReport | undefined}
   */
  lootreport: LootReportSchema,

  /**
   * The resource delta for the base being saved. During an attack this is the
   * defender's, reported by the attacking client.
   * @type {Resources | undefined}
   */
  resources: z
    .string()
    .optional()
    .transform((data) => (data ? (JSON.parse(data) as Resources) : undefined)),

  /**
   * The monsters data, transformed from a JSON string to an object.
   * This property is optional.
   * @type {object | undefined}
   */
  monsters: z
    .string()
    .optional()
    .transform((data) => (data ? JSON.parse(data) : undefined)),

  /**
   * The attack creatures data, transformed from a JSON string to an object.
   * This property is optional.
   * @type {object | undefined}
   */
  attackcreatures: z
    .string()
    .optional()
    .transform((data) => (data ? JSON.parse(data) : undefined)),

  attackersiege: z
    .string()
    .optional()
    .transform((data) => (data ? JSON.parse(data) : undefined)),

  /**
   * The 'over' property, which indicates a state.
   * This property is optional and remains as a string.
   * @type {number | undefined}
   */
  over: z
    .string()
    .optional()
    .transform((data) => data !== undefined ? parseInt(data, 10) : undefined),

  /**
   * The destroyed state, transformed from a string to a number, or undefined.
   * This property is optional.
   * @type {number | undefined}
   */
  destroyed: z
    .string()
    .optional()
    .transform((data) => data !== undefined ? parseInt(data, 10) : undefined),

  /**
   * The percentage of the yard destroyed, transformed from a string to a number, or undefined.
   * This property is optional.
   * @type {number | undefined}
   */
  damage: z
    .string()
    .optional()
    .transform((data) => data !== undefined ? parseInt(data, 10) : undefined),

  /**
   * The attacker's tutorial stage, transformed from a string to a number, or undefined.
   * Sent with every save, including attack saves.
   * @type {number | undefined}
   */
  tutorialstage: z
    .string()
    .optional()
    .transform((data) => data !== undefined ? parseInt(data, 10) : undefined),

  /**
   * The gifts the client collected this session, by id.
   * @type {number[]}
   */
  gifts: GiftIdsSchema,

  /**
   * The accepted gifts the client has shown their sender, by id.
   * @type {number[]}
   */
  sentgifts: GiftIdsSchema,

  /**
   * The attack ID, transformed from a string to a number, or undefined.
   * This property is optional.
   * @type {number | undefined}
   */
  attackid: z.string().optional(),
});
