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
