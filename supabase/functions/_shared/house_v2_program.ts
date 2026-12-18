// What each floor of a v2 plan asks for (house_plan_v2.ts): the blocks of rooms, in what order
// front to back, how important each is, and which side Vastu wants it on.
//
// Bedrooms: one on the ground floor when there are floors above, the rest shared out upstairs,
// lower floors first; the master bedroom on the first floor that has bedrooms upstairs. Toilets:
// the ground floor always has a common toilet off the passage (in the service column, or behind
// the kitchen, the dining room or a bedroom, or beside the stairs); a floor with a bedroom
// without its own toilet gets one too.

import {
  balconyBlock,
  bedroomBlock,
  diningBlock,
  kitchenBlock,
  parkingBlock,
  poojaBlock,
  shopBlock,
  stairsBlock,
  storeBlock,
  studyBlock,
  toiletBlock,
} from "./house_v2_blocks.ts";
import type { ResolvedChoices } from "./house_v2_choices.ts";
import type { Front, Want } from "./house_v2_floor.ts";
import type { Frame } from "./house_v2_frames.ts";
import { cornerSides } from "./house_v2_vastu.ts";

/** One way to build a plot: a frame, its front, the living room's depth, where the stairs go. */
export interface Candidate {
  frame: Frame;
  front: Front;
  /** The living room's depth (the lounge's upstairs), half-feet. */
  livingDepth: number;
  /** G: the column the stairs go in and whether first or last in it; null without floors above. */
  stairs: { column: number; last: boolean } | null;
  /** G front blocks: column index for each. */
  parking: Array<{ column: number; cars: 0 | 1 | 2 }>;
  shopColumn: number | null;
  /** Upstairs, a bedroom across the front instead of a lounge (narrow plots). */
  spanBedroom: boolean;
  key: string;
}


// ---------------------------------------------------------------- what each floor asks for

/** How many bedrooms go on each floor: one on the ground (when there are floors above), the rest
 * shared out upstairs, the lower floors first. */
function bedroomsByFloor(total: number, floors: number, groundExtra: number): number[] {
  if (floors === 1) return [total];
  const counts = new Array<number>(floors).fill(0);
  counts[0] = Math.min(total, 1 + groundExtra);
  let left = total - counts[0];
  let level = 1;
  while (left > 0) {
    counts[level]++;
    left--;
    level = level === floors - 1 ? 1 : level + 1;
  }
  return counts;
}

interface Program {
  levels: Array<{ bedrooms: number; master: boolean }>;
}

export function program(choices: ResolvedChoices, floors: number, groundExtra: number): Program {
  const counts = bedroomsByFloor(choices.bedrooms, floors, groundExtra);
  const masterLevel = floors > 1 && counts[1] > 0 ? 1 : 0;
  return { levels: counts.map((bedrooms, level) => ({ bedrooms, master: level === masterLevel && bedrooms > 0 })) };
}

function side(choices: ResolvedChoices, corner: "SE" | "SW" | "NE"): { right: boolean | null; back: boolean | null } {
  if (!choices.vastu) return { right: null, back: null };
  return cornerSides(choices.facing, corner);
}

/** Front-to-back order in a column, from a Vastu "back" wish or a default. */
function rankFor(back: boolean | null, fallback: number, front = 0.5, rear = 3.5): number {
  if (back === null) return fallback;
  return back ? rear : front;
}

/** Where the ground floor's common toilet goes when there is no service column. */
export type WetHost = "kitchen" | "dining" | "bedroom" | "stairs";
export const WET_HOSTS: readonly WetHost[] = ["kitchen", "dining", "bedroom", "stairs"];

export function wantsFor(
  level: number,
  bedrooms: number,
  master: boolean,
  choices: ResolvedChoices,
  frame: Frame,
  candidate: Candidate,
  floors: number,
  wetHost: WetHost,
  stairsToilet: boolean,
): Want[] {
  const wants: Want[] = [];
  const hasService = frame.columns.some((column) => column.role === "service");
  const attachedFor = (index: number) =>
    choices.toilets === "all_attached" || (choices.toilets === "one_attached" && master && index === 0);
  const anyUnattached = Array.from({ length: bedrooms }, (_, i) => !attachedFor(i)).some(Boolean);

  if (level === 0) {
    const se = side(choices, "SE");
    // The ground floor always has a toilet off the passage: in the service column, or behind the
    // kitchen, the dining room or a bedroom.
    const toiletWithKitchen = !hasService && wetHost === "kitchen";
    wants.push({
      block: kitchenBlock(toiletWithKitchen),
      rank: rankFor(se.back, 2, -0.9, 4.5),
      prio: 0,
      required: true,
      right: se.right,
      roles: ["hall", "bay", "service"],
    });
    if (hasService) {
      wants.push({ block: toiletBlock(), rank: 2.5, prio: 1, required: true, right: null, roles: ["service", "hall", "bay"] });
    }
    for (const { column, cars } of candidate.parking) {
      wants.push({ block: parkingBlock(cars), rank: -1, prio: 2, required: false, right: null, roles: ["bay"], column });
    }
    if (candidate.shopColumn !== null) {
      wants.push({ block: shopBlock(), rank: -1, prio: 2, required: false, right: null, roles: ["bay"], column: candidate.shopColumn });
    }
    if (candidate.stairs) {
      wants.push({
        block: stairsBlock(wetHost === "stairs" && !hasService),
        rank: candidate.stairs.last ? 9 : -0.5,
        prio: 0,
        required: true,
        right: null,
        roles: ["bay", "service", "hall"],
        column: candidate.stairs.column,
      });
    }
    const diningWet = !hasService && wetHost === "dining";
    wants.push({
      block: diningBlock(diningWet, choices.pooja),
      rank: 0,
      prio: diningWet ? 1 : 3 + bedrooms,
      required: diningWet,
      right: null,
      roles: ["hall", "bay"],
    });
    if (choices.pooja) {
      const ne = side(choices, "NE");
      wants.push({ block: poojaBlock(), rank: rankFor(ne.back, 0.2, -0.8, 5), prio: 4 + bedrooms, required: false, right: ne.right, roles: ["service", "hall", "bay"] });
    }
    if (choices.study && floors === 1) {
      wants.push({ block: studyBlock(), rank: 1, prio: 5 + bedrooms, required: false, right: null, roles: ["bay", "hall"] });
    }
    if (hasService && choices.bedrooms >= 3) {
      wants.push({ block: storeBlock(), rank: 4, prio: 20, required: false, right: null, roles: ["service"] });
    }
  } else {
    const commonNeeded = anyUnattached && !stairsToilet;
    if (commonNeeded && hasService) {
      wants.push({ block: toiletBlock(), rank: 2.5, prio: 1, required: false, right: null, roles: ["service"] });
    }
    if (choices.balcony) {
      const roadColumns = new Set<number>([
        ...candidate.parking.map((p) => p.column),
        ...(candidate.shopColumn === null ? [] : [candidate.shopColumn]),
      ]);
      frame.columns.forEach((column, index) => {
        if (column.role !== "bay") return;
        const spanBay = index >= frame.spanFrom && index <= frame.spanTo;
        if (spanBay && candidate.front.kind !== "columns") return;
        if (!spanBay && !roadColumns.has(index) && candidate.front.kind !== "none") return;
        wants.push({ block: balconyBlock(), rank: -1, prio: 6 + bedrooms, required: false, right: null, roles: ["bay"], column: index });
      });
    }
    if (choices.study && level === 1) {
      wants.push({ block: studyBlock(), rank: 1, prio: 5 + bedrooms, required: false, right: null, roles: ["bay", "hall"] });
    }
    if (!commonNeeded && bedrooms === 0 && hasService) {
      wants.push({ block: toiletBlock(), rank: 2.5, prio: 30, required: false, right: null, roles: ["service"] });
    }
  }

  // Bedrooms; the floor's common toilet goes behind the first one without its own, unless the
  // service column has it.
  const sw = side(choices, "SW");
  let commonPlaced = hasService || stairsToilet || (level === 0 && wetHost !== "bedroom");
  for (let i = 0; i < bedrooms; i++) {
    const isMaster = master && i === 0;
    const attached = attachedFor(i);
    // Upstairs the common toilet goes with the first bedroom without its own; on the ground floor
    // (when it is the toilet's host) with the first bedroom.
    const withCommon = !commonPlaced && (!attached || level === 0);
    if (withCommon) commonPlaced = true;
    wants.push({
      block: bedroomBlock(isMaster ? "master_bedroom" : "bedroom", attached, withCommon),
      rank: isMaster ? rankFor(sw.back, 3, 0.4, 4) : 3,
      prio: 1 + i,
      required: withCommon && level === 0,
      right: isMaster ? sw.right : null,
      roles: ["bay", "hall"],
    });
  }
  return wants;
}

