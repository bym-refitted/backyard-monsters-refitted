import { Status } from "../../enums/StatusCodes.js";
import { GiftTarget } from "../../enums/Gift.js";
import { User } from "../../database/models/user.model.js";
import { SendGiftSchema } from "../../schemas/GiftSchemas.js";
import { sendGiftsTo, sendGiftsToAll } from "../../services/gifts/gifts.js";
import type { KoaController } from "../../utils/KoaController.js";

/**
 * Sends mystery sacks from the launcher or the website, to every friend or to the
 * ones picked. Each waits on their base until they next load it. Friends who can't
 * take one are listed as skipped, with the reason.
 *
 * @param {Context} ctx - Koa context.
 */
export const sendGift: KoaController = async (ctx) => {
  const user: User = ctx.authUser;
  const { recipients } = SendGiftSchema.parse(ctx.request.body);

  const { sent, skipped } = recipients === GiftTarget.ALL ? await sendGiftsToAll(user) : await sendGiftsTo(user, recipients);

  ctx.status = Status.OK;
  ctx.body = { error: 0, sent, skipped };
};
