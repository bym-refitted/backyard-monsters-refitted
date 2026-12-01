import { Status } from "../../enums/StatusCodes.js";
import { getUpcomingEvents } from "../../services/events/calendar/eventCalendar.js";
import { getRoundEnd } from "../../services/events/krallen/krallenRound.js";
import { getCurrentDateTime } from "../../utils/getCurrentDateTime.js";
import type { KoaController } from "../../utils/KoaController.js";

/**
 * Sends the event schedule for the launcher: every event that has not ended yet, when the
 * Hunt for Krallen round ends, and the server's clock, so countdowns line up with the game.
 *
 * @param {Context} ctx - The Koa context
 * @returns {Promise<void>}
 */
export const eventSchedule: KoaController = async (ctx) => {
  const now = getCurrentDateTime();

  ctx.status = Status.OK;
  ctx.body = {
    now,
    events: getUpcomingEvents(now),
    krallenRoundEnd: getRoundEnd(now),
  };
};
