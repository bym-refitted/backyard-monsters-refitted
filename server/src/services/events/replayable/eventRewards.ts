import { Event } from "../../../database/models/event.model.js";
import { Save } from "../../../database/models/save.model.js";
import { GameEvent } from "../../../enums/GameEvent.js";
import { settleKorathReward } from "../monsterMadness/korathRewards.js";
import { settleSpurtzReward } from "./spurtzRewards.js";
import { getXpBalance } from "../hellRaisers/eventStore.js";
import type { ScheduledEvent } from "../calendar/eventCalendar.js";

/**
 * Gets the reward fields to send with a player's score in an event, granting any reward the
 * score has earned first. Brukkarg War's Spurtz Cannon reward goes out as `spurtzreward`,
 * Monster Madness's Korath level as `korathreward`, and Hell-Raisers' XP balance (XP earned less
 * XP spent in its store) as `xpbalance`.
 *
 * @param {Save} save - The player's main yard
 * @param {ScheduledEvent} scheduled - The run the score belongs to
 * @param {number | undefined} score - The player's score, or undefined when it was not accepted
 * @param {Event | null} progress - The player's row for the run, or null when they haven't scored yet
 * @returns {Promise<Record<string, unknown>>} The fields to add to the response
 */
export const getEventRewardFields = async (save: Save, scheduled: ScheduledEvent, score: number | undefined, progress: Event | null) => {
  if (score === undefined) return {};

  switch (scheduled.event) {
    case GameEvent.BRUKKARG_WAR:
      return { spurtzreward: await settleSpurtzReward(save, score) };

    case GameEvent.MONSTER_MADNESS:
      return { korathreward: await settleKorathReward(save, score) };

    case GameEvent.HELL_RAISERS:
      return { xpbalance: getXpBalance(progress) };

    default:
      return {};
  }
};
