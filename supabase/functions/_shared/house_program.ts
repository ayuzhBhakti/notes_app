// The rooms a plot gets by rule, from its size and number of floors alone.
//
// This is the plan everyone gets when no AI key is set, the fallback when the AI cannot be
// reached, and the starting point the AI is shown. Weights are shares of the floor, not sizes:
// the packer makes the rooms fill the plot, so a bigger plot gets bigger rooms as well as more.
// The stairs are not here: the packer puts them in the same corner on every floor.

import type { FloorProgram, HouseInputs, ProgramRoom, RoomType, Zone } from "./house_types.ts";

/** Floor area, in square feet, from which a plan gets the next thing up. */
const SMALL_HOME_SQFT = 350;
const TWO_BEDROOM_SQFT = 700;
const THREE_BEDROOM_SQFT = 1200;
const SECOND_GROUND_BEDROOM_SQFT = 900;
const UPPER_LOUNGE_SQFT = 700;
const UPPER_THIRD_BEDROOM_SQFT = 900;
const UPPER_STUDY_SQFT = 1300;

function room(type: RoomType, zone: Zone, weight: number): ProgramRoom {
  return { type, zone, weight };
}

/** A house on one floor: everything is on the ground. */
function singleStorey(area: number): ProgramRoom[] {
  if (area < SMALL_HOME_SQFT) {
    return [
      room("living", "front", 140),
      room("kitchen", "middle", 70),
      room("toilet", "middle", 30),
      room("bedroom", "back", 110),
    ];
  }
  if (area < TWO_BEDROOM_SQFT) {
    return [
      room("living", "front", 170),
      room("kitchen", "middle", 85),
      room("toilet", "middle", 32),
      room("pooja", "middle", 16),
      room("master_bedroom", "back", 135),
      room("bedroom", "back", 120),
    ];
  }
  const rooms: ProgramRoom[] = [
    room("parking", "front", 130),
    room("living", "front", 190),
    room("dining", "middle", 110),
    room("kitchen", "middle", 100),
    room("toilet", "middle", 34),
    room("pooja", "middle", 18),
    room("master_bedroom", "back", 160),
    room("bedroom", "back", 140),
    room("toilet", "back", 34),
  ];
  if (area >= THREE_BEDROOM_SQFT) {
    rooms.push(room("store", "middle", 40), room("bedroom", "back", 140));
  }
  return rooms;
}

/** The ground floor of a house with floors above it: the shared rooms, and a bedroom or two. */
function groundOfMany(area: number): ProgramRoom[] {
  if (area < SMALL_HOME_SQFT) {
    return [
      room("living", "front", 150),
      room("kitchen", "back", 80),
      room("toilet", "back", 30),
    ];
  }
  const rooms: ProgramRoom[] = [
    room("parking", "front", 120),
    room("living", "front", 190),
    room("dining", "middle", 110),
    room("kitchen", "middle", 100),
    room("toilet", "middle", 34),
    room("pooja", "middle", 18),
    room("bedroom", "back", 150),
  ];
  if (area >= SECOND_GROUND_BEDROOM_SQFT) rooms.push(room("bedroom", "back", 140));
  return rooms;
}

/** A floor above the ground: bedrooms, and a balcony over the road. */
function upperFloor(area: number): ProgramRoom[] {
  if (area < SMALL_HOME_SQFT) {
    return [
      room("balcony", "front", 40),
      room("bedroom", "middle", 120),
      room("toilet", "middle", 30),
      room("bedroom", "back", 110),
    ];
  }
  const rooms: ProgramRoom[] = [room("balcony", "front", 60)];
  if (area >= UPPER_LOUNGE_SQFT) rooms.push(room("lounge", "front", 120));
  rooms.push(
    room("master_bedroom", "middle", 170),
    room("toilet", "middle", 34),
    room("bedroom", "back", 150),
    room("toilet", "back", 34),
  );
  if (area >= UPPER_THIRD_BEDROOM_SQFT) rooms.push(room("bedroom", "back", 140));
  if (area >= UPPER_STUDY_SQFT) rooms.push(room("study", "middle", 90));
  return rooms;
}

export function defaultProgram(inputs: HouseInputs): FloorProgram[] {
  const area = inputs.widthFt * inputs.lengthFt;
  if (inputs.upperFloors === 0) return [{ level: 0, rooms: singleStorey(area) }];
  const floors: FloorProgram[] = [{ level: 0, rooms: groundOfMany(area) }];
  for (let level = 1; level <= inputs.upperFloors; level++) {
    floors.push({ level, rooms: upperFloor(area) });
  }
  return floors;
}
