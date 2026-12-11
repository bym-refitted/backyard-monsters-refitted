import { KorathReward, Reward } from "../enums/Rewards.js";

export const MOLOCH_YARD_GRID_SIZE = 4;

export const MOLOCH_YARD_PAIR_CHANCE = 0.3;

export const MOLOCH_YARD_XP: Record<number, number> = {
  15: 19,
  20: 28,
  25: 42,
  30: 66,
  35: 78,
  40: 138,
  45: 220,
  50: 330,
  55: 395,
};

export const MOLOCH_YARD_LEVELS = Object.keys(MOLOCH_YARD_XP).map(Number);

export interface HellRaisersPrize {
  id: string;
  xpCost: number;
  reward: Reward;
  level?: number;
  requires?: string;
}

export const HELL_RAISERS_PRIZES: HellRaisersPrize[] = [
  { id: "prize_rezghul", xpCost: 20_000, reward: Reward.REZGHUL },
  { id: "prize_spurtz_cannon_1", xpCost: 5_000, reward: Reward.SPURTZ1 },
  { id: "prize_spurtz_cannon_2", xpCost: 5_000, reward: Reward.SPURTZ2, requires: "prize_spurtz_cannon_1" },
  { id: "prize_spurtz_cannon_bd", xpCost: 5_000, reward: Reward.DIAMOND_SPURTZ, requires: "prize_spurtz_cannon_2" },
  { id: "prize_unlock_vorg", xpCost: 2_000, reward: Reward.UNLOCK_VORG },
  { id: "prize_unlock_slimeattikus", xpCost: 2_000, reward: Reward.UNLOCK_SLIMEATTIKUS },
  { id: "prize_korath", xpCost: 12_000, reward: Reward.KORATH, level: KorathReward.BURN },
  { id: "prize_korath_ability_1", xpCost: 8_000, reward: Reward.KORATH, level: KorathReward.BREATH_OF_FIRE, requires: "prize_korath" },
  { id: "prize_korath_ability_2", xpCost: 8_000, reward: Reward.KORATH, level: KorathReward.FISTS_OF_DOOM, requires: "prize_korath_ability_1" },
];
