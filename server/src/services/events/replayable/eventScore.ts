import { EVENTS } from "../../../config/EventCalendarConfig.js";
import { Event } from "../../../database/models/event.model.js";
import { postgres } from "../../../server.js";
import { getCurrentDateTime } from "../../../utils/getCurrentDateTime.js";
import type { ScheduledEvent } from "../calendar/eventCalendar.js";

/**
 * Finds a player's row for a scheduled event, which holds their score (and, in Hell-Raisers, the XP they've spent).
 *
 * @param {number} userid - The player
 * @param {ScheduledEvent} scheduled - The scheduled event
 * @returns {Promise<Event | null>} The row, or null when the player has not scored yet
 */
export const findEventProgress = async (userid: number, scheduled: ScheduledEvent) => {
  const { event, start } = scheduled;

  return postgres.em.findOne(Event, { userid, event, start_time: start });
};

/**
 * Adds points to a player's score in a scheduled event.
 * Points only count while the event is running, and never past the event's maximum score.
 *
 * @param {number} userid - The player
 * @param {ScheduledEvent} scheduled - The scheduled event
 * @param {number} delta - The points gained
 * @returns {Promise<Event | undefined>} The player's row with the new score, or undefined when the points were not accepted
 */
export const addEventScore = async (userid: number, scheduled: ScheduledEvent, delta: number) => {
  const { event, start, end } = scheduled;
  const now = getCurrentDateTime();
  
  const isRunning = start <= now && now < end;
  if (!isRunning) return undefined;

  const where = { userid, event, start_time: start };

  const existing = await postgres.em.findOne(Event, where);

  const currentScore = existing ? existing.score : 0;
  const score = currentScore + delta;
  
  const { maxScore } = EVENTS[event];

  if (maxScore !== undefined && score > maxScore) return undefined;

  const progress = existing ?? postgres.em.create(Event, where);

  progress.score = score;
  await postgres.em.persist(progress).flush();

  return progress;
};
