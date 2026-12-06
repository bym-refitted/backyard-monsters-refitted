import type { SaveData } from "../../../types/EntityData.js";
import { baseDefaults } from "./eventBaseDefaults.js";

export type HellRaisersDesign = (typeof HELL_RAISERS_DESIGNS)[number];

export const HELL_RAISERS_DESIGNS = ["A", "B", "C"] as const;

/**
 * The fields every Moloch yard shares. Its resources are Inferno map tribe 211's, until the event's own are known.
 */
const yardDefaults = {
  ...baseDefaults,
  wmid: 0,
  name: "Moloch",
  monsters: {},
  resources: {
    r1: 7_600,
    r2: 7_600,
    r3: 7_600,
    r4: 7_600,
    r1max: 10_000,
    r2max: 10_000,
    r3max: 10_000,
    r4max: 10_000,
  },
};

/**
 * The Hell-Raisers Moloch yards, keyed by level and design ("15A" to "55C"): 27 layouts, as in the original.
 *
 * Every one is, for now, only an Under Hall in the middle of the yard, until the original designs are
 * recreated. The Under Hall's 160 x 160 footprint is centred on the yard. Their base ids are given per
 * map cell when they are raised (see services/events/hellRaisers), so none is set here.
 */
export const hellRaisersYards: Record<`${number}${HellRaisersDesign}`, SaveData> = {
  "15A": {
    ...yardDefaults,
    level: 15,
    buildingdata: {
      "0": { X: -80, Y: -80, t: 14, l: 6, id: 0 },
    },
  },
  "15B": {
    ...yardDefaults,
    level: 15,
    buildingdata: {
      "0": { X: -80, Y: -80, t: 14, l: 6, id: 0 },
    },
  },
  "15C": {
    ...yardDefaults,
    level: 15,
    buildingdata: {
      "0": { X: -80, Y: -80, t: 14, l: 6, id: 0 },
    },
  },
  "20A": {
    ...yardDefaults,
    level: 20,
    buildingdata: {
      "0": { X: -80, Y: -80, t: 14, l: 6, id: 0 },
    },
  },
  "20B": {
    ...yardDefaults,
    level: 20,
    buildingdata: {
      "0": { X: -80, Y: -80, t: 14, l: 6, id: 0 },
    },
  },
  "20C": {
    ...yardDefaults,
    level: 20,
    buildingdata: {
      "0": { X: -80, Y: -80, t: 14, l: 6, id: 0 },
    },
  },
  "25A": {
    ...yardDefaults,
    level: 25,
    buildingdata: {
      "0": { X: -80, Y: -80, t: 14, l: 6, id: 0 },
    },
  },
  "25B": {
    ...yardDefaults,
    level: 25,
    buildingdata: {
      "0": { X: -80, Y: -80, t: 14, l: 6, id: 0 },
    },
  },
  "25C": {
    ...yardDefaults,
    level: 25,
    buildingdata: {
      "0": { X: -80, Y: -80, t: 14, l: 6, id: 0 },
    },
  },
  "30A": {
    ...yardDefaults,
    level: 30,
    buildingdata: {
      "0": { X: -80, Y: -80, t: 14, l: 6, id: 0 },
    },
  },
  "30B": {
    ...yardDefaults,
    level: 30,
    buildingdata: {
      "0": { X: -80, Y: -80, t: 14, l: 6, id: 0 },
    },
  },
  "30C": {
    ...yardDefaults,
    level: 30,
    buildingdata: {
      "0": { X: -80, Y: -80, t: 14, l: 6, id: 0 },
    },
  },
  "35A": {
    ...yardDefaults,
    level: 35,
    buildingdata: {
      "0": { X: -80, Y: -80, t: 14, l: 6, id: 0 },
    },
  },
  "35B": {
    ...yardDefaults,
    level: 35,
    buildingdata: {
      "0": { X: -80, Y: -80, t: 14, l: 6, id: 0 },
    },
  },
  "35C": {
    ...yardDefaults,
    level: 35,
    buildingdata: {
      "0": { X: -80, Y: -80, t: 14, l: 6, id: 0 },
    },
  },
  "40A": {
    ...yardDefaults,
    level: 40,
    buildingdata: {
      "0": { X: -80, Y: -80, t: 14, l: 6, id: 0 },
    },
  },
  "40B": {
    ...yardDefaults,
    level: 40,
    buildingdata: {
      "0": { X: -80, Y: -80, t: 14, l: 6, id: 0 },
    },
  },
  "40C": {
    ...yardDefaults,
    level: 40,
    buildingdata: {
      "0": { X: -80, Y: -80, t: 14, l: 6, id: 0 },
    },
  },
  "45A": {
    ...yardDefaults,
    level: 45,
    buildingdata: {
      "0": { X: -80, Y: -80, t: 14, l: 6, id: 0 },
    },
  },
  "45B": {
    ...yardDefaults,
    level: 45,
    buildingdata: {
      "0": { X: -80, Y: -80, t: 14, l: 6, id: 0 },
    },
  },
  "45C": {
    ...yardDefaults,
    level: 45,
    buildingdata: {
      "0": { X: -80, Y: -80, t: 14, l: 6, id: 0 },
    },
  },
  "50A": {
    ...yardDefaults,
    level: 50,
    buildingdata: {
      "0": { X: -80, Y: -80, t: 14, l: 6, id: 0 },
    },
  },
  "50B": {
    ...yardDefaults,
    level: 50,
    buildingdata: {
      "0": { X: -80, Y: -80, t: 14, l: 6, id: 0 },
    },
  },
  "50C": {
    ...yardDefaults,
    level: 50,
    buildingdata: {
      "0": { X: -80, Y: -80, t: 14, l: 6, id: 0 },
    },
  },
  "55A": {
    ...yardDefaults,
    level: 55,
    buildingdata: {
      "0": { X: -80, Y: -80, t: 14, l: 6, id: 0 },
    },
  },
  "55B": {
    ...yardDefaults,
    level: 55,
    buildingdata: {
      "0": { X: -80, Y: -80, t: 14, l: 6, id: 0 },
    },
  },
  "55C": {
    ...yardDefaults,
    level: 55,
    buildingdata: {
      "0": { X: -80, Y: -80, t: 14, l: 6, id: 0 },
    },
  },
};
