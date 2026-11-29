import { LockMode, raw, type Loaded } from "@mikro-orm/core";
import type { EntityManager } from "@mikro-orm/postgresql";

import { GIFT_COOLDOWN_SECONDS, MAX_PENDING_GIFTS } from "../../config/GiftConfig.js";
import { Gift } from "../../database/models/gift.model.js";
import { User } from "../../database/models/user.model.js";
import { postgres } from "../../server.js";
import { getFriendIds } from "../friends/friendList.js";

export type GiftEntry = [number, string, number, string];

export interface GiftResult {
  sent: number[];
  skipped: { not_friends: number[]; cooldown: number[]; full: number[] };
}

type GiftRow = Loaded<Gift, never, (typeof GIFT_FIELDS)[number]>;

const GIFT_FIELDS = [
  "id",
  "sender.userid",
  "sender.username",
  "sender.pic_square",
  "recipient.userid",
  "recipient.username",
  "recipient.pic_square",
] as const;

/**
 * Shapes one row the way the client's gift popup expects it.
 *
 * @param {GiftRow} gift - The gift being described.
 * @param {User} player - Whose side of it to show: the other player is named.
 * @returns {GiftEntry} The four element entry.
 */
const toGiftEntry = (gift: GiftRow, player: User): GiftEntry => {
  const isSender = gift.sender.userid === player.userid;
  const other = isSender ? gift.recipient : gift.sender;

  return [gift.id, other.username, other.userid, other.pic_square ?? ""];
};

/**
 * Sends a mystery sack to every friend who can take one.
 *
 * @param {User} user - The sender.
 * @returns {Promise<GiftResult>} Who was sent a sack, and who was skipped and why.
 */
export const sendGiftsToAll = async (user: User): Promise<GiftResult> => {
  const friends = await getFriendIds(user.userid);

  return await giftPlayers(user, [...friends], friends);
};

/**
 * Sends a mystery sack to each of the players picked who can take one. Ids that
 * aren't accepted friends, the sender included, are skipped.
 *
 * @param {User} user - The sender.
 * @param {number[]} userIds - The players picked.
 * @returns {Promise<GiftResult>} Who was sent a sack, and who was skipped and why.
 */
export const sendGiftsTo = async (user: User, userIds: number[]): Promise<GiftResult> => {
  const picked = [...new Set(userIds)];
  const friends = await getFriendIds(user.userid, picked);

  return await giftPlayers(user, picked, friends);
};

/**
 * Gifts each candidate who is a friend, off cooldown, and has room in their
 * unclaimed pile. Anyone who isn't is skipped, not refused, so one full inbox
 * doesn't fail the rest, and sending to nobody is not an error.
 *
 * The sender's user row is locked until the transaction ends, so two sends from
 * the same player can't both pass the cooldown check and gift a friend twice.
 *
 * @param {User} user - The sender.
 * @param {number[]} candidateIds - The players to try, without duplicates.
 * @param {Set<number>} friends - Which of them are accepted friends.
 * @returns {Promise<GiftResult>} Who was sent a sack, and who was skipped and why.
 */
const giftPlayers = async (user: User, candidateIds: number[], friends: Set<number>): Promise<GiftResult> => {
  const result: GiftResult = { sent: [], skipped: { not_friends: [], cooldown: [], full: [] } };
  const friendIds = candidateIds.filter((id) => friends.has(id));

  return await postgres.em.transactional(async (em) => {
    await em.findOneOrFail(User, { userid: user.userid }, { fields: ["userid"], lockMode: LockMode.PESSIMISTIC_WRITE });

    const [cooldowns, fullIds] = await Promise.all([
      getGiftCooldowns(user.userid, friendIds, em),
      getFullInboxes(friendIds, em),
    ]);

    for (const candidateId of candidateIds) {
      if (!friends.has(candidateId)) result.skipped.not_friends.push(candidateId);
      else if (cooldowns.has(candidateId)) result.skipped.cooldown.push(candidateId);
      else if (fullIds.has(candidateId)) result.skipped.full.push(candidateId);
      else result.sent.push(candidateId);
    }

    const sender = em.getReference(User, user.userid);

    for (const friendId of result.sent) {
      const gift = new Gift();
      gift.sender = sender;
      gift.recipient = em.getReference(User, friendId);

      em.persist(gift);
    }

    await em.flush();

    return result;
  });
};

/**
 * Which of the given players already hold the most unclaimed gifts allowed, for
 * skipping them when sending and for marking their card on the friends page.
 *
 * @param {number[]} userIds - The players to check.
 * @param {EntityManager} [em] - The entity manager to read through, when inside a transaction.
 * @returns {Promise<Set<number>>} The ids whose pile is full.
 */
export const getFullInboxes = async (userIds: number[], em: EntityManager = postgres.em): Promise<Set<number>> => {
  if (!userIds.length) return new Set();

  const rows = await em
    .createQueryBuilder(Gift, "g")
    .select(["g.recipient"])
    .where({ recipient: { $in: userIds }, claimed_at: null })
    .groupBy("g.recipient")
    .having({ [raw("count(*)")]: { $gte: MAX_PENDING_GIFTS } })
    .execute<{ recipient: number }[]>("all");

  return new Set(rows.map((row) => row.recipient));
};

/**
 * The gifts waiting for a player, as the base load payload carries them.
 *
 * @param {User} user - The player loading their base.
 * @returns {Promise<GiftEntry[]>} Unclaimed gifts, oldest first.
 */
export const getPendingGifts = async (user: User): Promise<GiftEntry[]> => {
  const where = { recipient: user.userid, claimed_at: null };

  const options = { fields: GIFT_FIELDS, orderBy: { created_at: "ASC" }, limit: MAX_PENDING_GIFTS };

  const gifts = await postgres.em.find(Gift, where, options);

  return gifts.map((gift) => toGiftEntry(gift, user));
};

/**
 * The gifts a player sent that have since been collected and not yet reported,
 * which is what earns them the experience reward.
 *
 * @param {User} user - The sender loading their base.
 * @returns {Promise<GiftEntry[]>} Collected gifts awaiting acknowledgement.
 */
export const getAcceptedGifts = async (user: User): Promise<GiftEntry[]> => {
  const where = { sender: user.userid, claimed_at: { $ne: null }, acknowledged_at: null };
  
  const options = { fields: GIFT_FIELDS, orderBy: { claimed_at: "ASC" }, limit: MAX_PENDING_GIFTS };

  const gifts = await postgres.em.find(Gift, where, options);

  return gifts.map((gift) => toGiftEntry(gift, user));
};

/**
 * Records the gifts a player collected, from the ids their save reports.
 *
 * Scoped to that player's own unclaimed gifts, so a replayed or invented id
 * marks nothing. The update is the only thing that credits a gift, so a repeated
 * save cannot collect the same sack twice.
 *
 * @param {User} user - The player who collected them.
 * @param {number[]} giftIds - The ids their client reported.
 * @returns {Promise<number>} How many were newly marked as collected.
 */
export const claimGifts = async (user: User, giftIds: number[]): Promise<number> => {
  if (!giftIds.length) return 0;

  const where = { id: { $in: giftIds }, recipient: user.userid, claimed_at: null };

  return await postgres.em.nativeUpdate(Gift, where, { claimed_at: new Date() });
};

/**
 * Marks collected gifts as reported back to their sender, so the thank you popup
 * is shown once.
 *
 * @param {User} user - The sender whose client has shown them.
 * @param {number[]} giftIds - The ids their client reported.
 * @returns {Promise<number>} How many were newly acknowledged.
 */
export const acknowledgeGifts = async (user: User, giftIds: number[]): Promise<number> => {
  if (!giftIds.length) return 0;

  const where = {
    id: { $in: giftIds },
    sender: user.userid,
    claimed_at: { $ne: null },
    acknowledged_at: null,
  };

  return await postgres.em.nativeUpdate(Gift, where, { acknowledged_at: new Date() });
};

/**
 * When each friend may be gifted again, for the launcher and website to label
 * their buttons with.
 *
 * @param {number} userId - The sender.
 * @param {number[]} friendIds - The friends being listed.
 * @param {EntityManager} [em] - The entity manager to read through, when inside a transaction.
 * @returns {Promise<Map<number, number>>} Friend id to the epoch seconds their cooldown ends.
 */
export const getGiftCooldowns = async (userId: number, friendIds: number[], em: EntityManager = postgres.em) => {
  if (!friendIds.length) return new Map<number, number>();

  const cooldownStart = new Date(Date.now() - GIFT_COOLDOWN_SECONDS * 1000);

  const where = { sender: userId, recipient: { $in: friendIds }, created_at: { $gt: cooldownStart } };

  const recent = await em.find(Gift, where, { fields: ["recipient", "created_at"] });

  const readyAt = new Map<number, number>();

  for (const gift of recent) {
    const ready = Math.floor(gift.created_at.getTime() / 1000) + GIFT_COOLDOWN_SECONDS;
    const current = readyAt.get(gift.recipient.userid) ?? 0;

    if (ready > current) readyAt.set(gift.recipient.userid, ready);
  }

  return readyAt;
};
