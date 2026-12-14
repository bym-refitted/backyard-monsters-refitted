/**
 * Enum representing in-game rewards.
 * @enum {string}
 */
export enum Reward {
  VORG = "unblockVorg",
  SLIMEATTIKUS = "unblockSlimeattikus",
  REZGHUL = "unlockRezghul",
  UNLOCK_VORG = "unlockVorg",
  UNLOCK_SLIMEATTIKUS = "unlockSlimeattikus",
  KORATH = "KorathReward",
  KRALLEN = "krallenReward",
  KRALLEN_BUFF = "krallenBuffReward",
  SPURTZ1 = "spurtzCannonReward",
  SPURTZ2 = "spurtzCannonReward2",
  DIAMOND_SPURTZ = "spurtzCannonReward3",
  GOLDEN_DAVE = "goldenDAVE",
  DAVE_STATUE = "daveStatue",
  IMPROVED_HCC="improvedHCC",
  EXTRA_TILES = "extraTiles",
  YARD_PLANNER_EXTRA_SLOTS = "yardPlannerExtraSlots",
}

/**
 * Enum representing Korath reward abilities.
 * @enum {number}
 */
export enum KorathReward {
  BURN = 1,
  BREATH_OF_FIRE = 2,
  FISTS_OF_DOOM = 3,
}
