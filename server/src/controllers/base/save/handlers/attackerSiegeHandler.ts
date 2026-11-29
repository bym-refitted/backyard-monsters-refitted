import { Save } from "../../../../database/models/save.model.js";
import type { JsonObject } from "../../../../types/JsonObject.js";

/**
 * Stores the attacker's siege weapons as the client reports them after an attack, so a
 * weapon used in the attack is spent. The client reloads its weapons from the main save when
 * the player returns home, so any attack path that skips this hands the weapon back.
 *
 * A save without the field (or with null) leaves the weapons alone rather than clearing them.
 *
 * @param {JsonObject | null | undefined} attackerSiege - The weapons the attacker has left
 * @param {Save} userSave - The attacker's main save
 */
export const attackerSiegeHandler = (attackerSiege: JsonObject | null | undefined, userSave: Save) => {
  if (!attackerSiege) return;

  userSave.siege = attackerSiege;
};
