// The house-plan feature's shapes, shared by the rules (house_program.ts), the packer
// (house_layout.ts), the cost sheet (house_cost.ts) and the endpoint (house-generate).
//
// Axes, in feet: x runs along the road (0 at the left, widthFt at the right), y runs away from it
// (0 at the road, lengthFt at the back wall). The house fills the plot.

export const QUALITIES = ["basic", "standard", "premium"] as const;
export type Quality = (typeof QUALITIES)[number];

/** What is being built: the whole house, the structure alone, or the finishing alone. */
export const SCOPES = ["full", "structure", "finishing"] as const;
export type Scope = (typeof SCOPES)[number];

export interface HouseInputs {
  pincode: string;
  /** Along the road. */
  widthFt: number;
  /** From the road to the back wall. */
  lengthFt: number;
  /** Floors above the ground floor: 0 for "G", 3 for "G+3". */
  upperFloors: number;
  quality: Quality;
  scope: Scope;
  /** The user's own words about what they want; may be empty. */
  notes: string;
}

export const ROOM_TYPES = [
  "living",
  "dining",
  "kitchen",
  "bedroom",
  "master_bedroom",
  "toilet",
  "pooja",
  "parking",
  "store",
  "utility",
  "balcony",
  "study",
  "lounge",
  "shop",
  "stairs",
  "other",
] as const;
export type RoomType = (typeof ROOM_TYPES)[number];

/** Where a room wants to be: by the road, in the middle, or at the back. */
export const ZONES = ["front", "middle", "back"] as const;
export type Zone = (typeof ZONES)[number];

/** One room asked for. The weight is its share of the floor, relative to the other rooms. */
export interface ProgramRoom {
  type: RoomType;
  /** Shown instead of the type's own name, for a room the types do not cover. */
  name?: string;
  zone: Zone;
  weight: number;
}

export interface FloorProgram {
  /** 0 is the ground floor. */
  level: number;
  rooms: ProgramRoom[];
}

export interface RoomRect {
  type: RoomType;
  name?: string;
  x: number;
  y: number;
  w: number;
  h: number;
  /**
   * A small room boxed into a corner of a bigger one (an attached toilet, a pooja corner): it lies
   * inside that room's rectangle and is drawn over it. Rooms without this cover the plot exactly.
   */
  inset?: true;
}

/** A door, by the middle of its opening. */
export interface Door {
  x: number;
  y: number;
  /** True when the wall it is in runs away from the road (the two rooms are side by side). */
  vertical: boolean;
  /** The way in from the road. */
  entrance: boolean;
}

export interface FloorPlan {
  level: number;
  rooms: RoomRect[];
  doors: Door[];
}

export interface Naksha {
  plot: { widthFt: number; lengthFt: number };
  floors: FloorPlan[];
}
