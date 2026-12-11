import { LockMode } from "@mikro-orm/core";

import { HELL_RAISERS_PRIZES, type HellRaisersPrize } from "../../../config/HellRaisersConfig.js";
import { SPURTZ_REWARDS } from "../../../config/BrukkargConfig.js";
import { Event } from "../../../database/models/event.model.js";
import { Save } from "../../../database/models/save.model.js";
import { User } from "../../../database/models/user.model.js";
import { eventPrizeErr } from "../../../errors/errors.js";
import { postgres } from "../../../server.js";
import type { RewardsData } from "../../../types/RewardData.js";
import type { ScheduledEvent } from "../calendar/eventCalendar.js";
import { getHeldKorathLevel } from "../monsterMadness/korathRewards.js";
import { getHeldRank, withoutSpurtzRewards } from "../replayable/spurtzRewards.js";

type Rewards = RewardsData | null | undefined;

/**
 * Finds a prize in the Hell-Raisers store.
 *
 * @param {string} id - The prize's id, as the client's store knows it
 * @returns {HellRaisersPrize | undefined} The prize
 */
const findPrize = (id: string) => HELL_RAISERS_PRIZES.find((prize) => prize.id === id);

/**
 * Whether a player already holds a prize's reward. A Spurtz Cannon tier counts as held when a higher one is, since
 * each tier replaces the one before; a Korath ability when Korath is at its level or above.
 *
 * @param {Rewards} rewards - The player's rewards
 * @param {HellRaisersPrize} prize - The prize
 * @returns {boolean} Whether it is owned
 */
const isOwned = (rewards: Rewards, prize: HellRaisersPrize) => {
  const spurtzRank = SPURTZ_REWARDS.indexOf(prize.reward);

  if (spurtzRank >= 0) return getHeldRank(rewards) >= spurtzRank;

  if (prize.level) return getHeldKorathLevel(rewards) >= prize.level;

  return Boolean(rewards?.[prize.reward]);
};

/**
 * Whether a prize waits on another the player doesn't own yet (the Spurtz tiers and Korath's abilities, in order).
 *
 * @param {Rewards} rewards - The player's rewards
 * @param {HellRaisersPrize} prize - The prize
 * @returns {boolean} Whether it is locked
 */
const isLocked = (rewards: Rewards, prize: HellRaisersPrize) => {
  const required = prize.requires ? findPrize(prize.requires) : undefined;

  return Boolean(required && !isOwned(rewards, required));
};

/**
 * Gets a player's XP balance in a run: the XP earned (the run's score) less what they've spent in the store.
 *
 * @param {Event | null} progress - The player's row for the run
 * @returns {number} The balance
 */
const getBalance = (progress: Event | null) => progress ? Math.max(0, progress.score - progress.xp_spent) : 0;

/**
 * Gets a player's XP balance in a run of Hell-Raisers.
 *
 * @param {number} userid - The player
 * @param {ScheduledEvent} run - The run
 * @returns {Promise<number>} The balance
 */
export const getXpBalance = async (userid: number, run: ScheduledEvent) => {
  const progress = await postgres.em.findOne(Event, { userid, event: run.event, start_time: run.start });

  return getBalance(progress);
};

/**
 * Lists the Hell-Raisers store's prizes for a player, with their prices and whether each is owned or locked, as the
 * client's store reads them, along with the player's XP balance.
 *
 * @param {User} user - The player, with their save loaded
 * @param {ScheduledEvent} run - The run of Hell-Raisers
 * @returns {Promise<{ xpbalance: number; items: object[] }>} The store
 */
export const getEventStore = async (user: User, run: ScheduledEvent) => {
  const rewards = user.save!.rewards;

  const items = HELL_RAISERS_PRIZES.map((prize) => ({
    id: prize.id,
    xpcost: prize.xpCost,
    owned: isOwned(rewards, prize),
    locked: isLocked(rewards, prize),
  }));

  return { xpbalance: await getXpBalance(user.userid, run), items };
};

/**
 * Gives a player a prize's reward on their main yard. A Spurtz Cannon tier replaces the one they hold, as Brukkarg
 * War's do; a Korath ability raises Korath to its level.
 *
 * @param {RewardsData} rewards - The player's rewards
 * @param {HellRaisersPrize} prize - The prize
 * @returns {RewardsData} Their rewards with the prize's
 */
const withPrize = (rewards: Rewards, prize: HellRaisersPrize): RewardsData => {
  const isSpurtz = SPURTZ_REWARDS.includes(prize.reward);
  const others = isSpurtz ? withoutSpurtzRewards(rewards) : { ...rewards };
  
  const reward = prize.level ? { id: prize.reward, value: prize.level } : { id: prize.reward };

  return { ...others, [prize.reward]: reward };
};

/**
 * Buys a prize in the Hell-Raisers store: checks it isn't owned, its prerequisite is, and the player's XP balance
 * covers it, then grants its reward and spends the XP. The player's row is locked while it does, so two purchases
 * at once can't spend the same XP. The player's main yard is read again inside the same transaction, so both
 * writes land together.
 *
 * @param {User} user - The player, with their save loaded
 * @param {ScheduledEvent} run - The run of Hell-Raisers
 * @param {string} prizeId - The prize
 * @returns {Promise<{ xpbalance: number; reward: { id: string; value?: number } }>} The new balance and the reward granted
 */
export const buyEventPrize = async (user: User, run: ScheduledEvent, prizeId: string) => {
  const prize = findPrize(prizeId);
  
  if (!prize) throw eventPrizeErr();

  return postgres.em.transactional(async (em) => {
    const key = { userid: user.userid, event: run.event, start_time: run.start };
    
    const progress = await em.findOne(Event, key, { lockMode: LockMode.PESSIMISTIC_WRITE });
    const save = await em.findOneOrFail(Save, { basesaveid: user.save!.basesaveid });

    const canBuy = !isOwned(save.rewards, prize) && !isLocked(save.rewards, prize) && getBalance(progress) >= prize.xpCost;
    
    if (!progress || !canBuy) throw eventPrizeErr();

    progress.xp_spent += prize.xpCost;
    save.rewards = withPrize(save.rewards, prize);
    
    em.persist([progress, save]);

    const xpbalance = getBalance(progress);
    const reward = save.rewards[prize.reward];

    return { xpbalance, reward };
  });
};
