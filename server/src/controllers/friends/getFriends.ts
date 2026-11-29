import { Status } from "../../enums/StatusCodes.js";
import { User } from "../../database/models/user.model.js";
import { getFriendList } from "../../services/friends/friendList.js";
import { getFullInboxes, getGiftCooldowns } from "../../services/gifts/gifts.js";
import type { KoaController } from "../../utils/KoaController.js";

/**
 * Returns the launcher/website friends page: accepted friends, incoming requests and
 * outgoing requests. Each friend carries when they can next be sent a sack, and whether
 * their pile of uncollected sacks is full.
 *
 * @param {Context} ctx - Koa context.
 */
export const getFriends: KoaController = async (ctx) => {
  const user: User = ctx.authUser;

  const friendList = await getFriendList(user);

  const friendIds = friendList.friends.map((friend) => friend.user_id);

  const [cooldowns, fullPiles] = await Promise.all([
    getGiftCooldowns(user.userid, friendIds),
    getFullInboxes(friendIds),
  ]);

  const friends = friendList.friends.map((friend) => ({
    ...friend,
    gift_ready_at: cooldowns.get(friend.user_id) ?? null,
    gift_pile_full: fullPiles.has(friend.user_id),
  }));

  ctx.status = Status.OK;
  ctx.body = { error: 0, ...friendList, friends };
};
