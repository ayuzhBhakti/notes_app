// The test plots of the v2 planner: common Indian plot sizes, a few odd ones, each with a typical
// request. Used by house_plan_v2.test.ts and by the review pictures (tool/plans_v2_preview/).

import type { PlanChoices } from "./house_v2_choices.ts";

export interface TestPlot {
  widthFt: number;
  lengthFt: number;
  /** The floors above the ground the review pictures show. */
  upperFloors: number;
  choices: PlanChoices;
}

export const TEST_PLOTS: readonly TestPlot[] = [
  { widthFt: 15, lengthFt: 40, upperFloors: 1, choices: {} },
  { widthFt: 18, lengthFt: 45, upperFloors: 1, choices: { facing: "N" } },
  { widthFt: 20, lengthFt: 30, upperFloors: 0, choices: { facing: "W" } },
  { widthFt: 20, lengthFt: 40, upperFloors: 1, choices: { bedrooms: 3 } },
  { widthFt: 20, lengthFt: 50, upperFloors: 1, choices: { parking: "car1", facing: "S" } },
  { widthFt: 22, lengthFt: 60, upperFloors: 2, choices: { bedrooms: 3, toilets: "all_attached" } },
  { widthFt: 25, lengthFt: 40, upperFloors: 1, choices: { facing: "N" } },
  { widthFt: 25, lengthFt: 50, upperFloors: 1, choices: { bedrooms: 3, toilets: "one_attached" } },
  { widthFt: 30, lengthFt: 30, upperFloors: 1, choices: { facing: "W" } },
  { widthFt: 30, lengthFt: 40, upperFloors: 1, choices: {} },
  { widthFt: 30, lengthFt: 50, upperFloors: 1, choices: { shop: true, facing: "S" } },
  { widthFt: 30, lengthFt: 60, upperFloors: 2, choices: { bedrooms: 4, toilets: "all_attached" } },
  { widthFt: 35, lengthFt: 50, upperFloors: 1, choices: { facing: "N" } },
  { widthFt: 40, lengthFt: 40, upperFloors: 0, choices: { bedrooms: 3 } },
  { widthFt: 40, lengthFt: 60, upperFloors: 1, choices: { bedrooms: 4, parking: "car2", facing: "W" } },
  { widthFt: 45, lengthFt: 70, upperFloors: 1, choices: { bedrooms: 5, toilets: "all_attached" } },
  { widthFt: 50, lengthFt: 50, upperFloors: 1, choices: { facing: "S" } },
  { widthFt: 50, lengthFt: 80, upperFloors: 1, choices: { bedrooms: 4, parking: "car2", study: true } },
  { widthFt: 60, lengthFt: 40, upperFloors: 0, choices: { bedrooms: 3, facing: "N" } },
  { widthFt: 100, lengthFt: 50, upperFloors: 1, choices: { bedrooms: 4 } },
  { widthFt: 26, lengthFt: 43, upperFloors: 1, choices: { facing: "W" } },
  { widthFt: 33, lengthFt: 47, upperFloors: 1, choices: { bedrooms: 3 } },
  { widthFt: 17, lengthFt: 55, upperFloors: 1, choices: { facing: "S" } },
  { widthFt: 70, lengthFt: 35, upperFloors: 0, choices: { bedrooms: 3 } },
];

/** The width bands of the templates, for the contact sheets. */
export const WIDTH_BANDS: ReadonlyArray<{ name: string; from: number; to: number }> = [
  { name: "15-22 ft", from: 0, to: 22.5 },
  { name: "23-32 ft", from: 22.5, to: 32.5 },
  { name: "33-45 ft", from: 32.5, to: 45.5 },
  { name: "46 ft and wider", from: 45.5, to: Number.POSITIVE_INFINITY },
];
