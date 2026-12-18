# Better house plans, with no AI (₹0 a plan): plan

Status: **step 1 built 2026-12-17 (the planner alone, with tests and review pictures; not wired
into `house-generate`, nothing deployed, uncommitted). Steps 2–4 not started.** See §7. The owner
approved D-1 to D-4 as suggested and sent no sample plans (D-5). Owner: "the results are not good and ... remove this
costing completely just like 3D model". Deploys, migrations and `app_config` edits need the owner's
go-ahead (AGENT_CONTEXT 17b).

## 1. Why today's plans look wrong

Seen on the owner's phone: a 100 × 50 ft G+1 plot got **bedrooms of 30 × 38 ft** and a **living room
57 ft long and 12 ft wide**.

The causes are in the code, not the AI:

| Cause | Where | Effect |
|---|---|---|
| Rooms are given **shares** of the floor, not sizes; the packer stretches them to fill the plot | `house_program.ts` (weights), `house_layout.ts` | Big plots get giant rooms instead of more rooms or open space |
| Rooms are cut as **bands front to back, side by side** | `house_layout.ts` | Long, thin strips (57 × 12) |
| No passage | packer | You walk through one room to reach another |
| No open space or setback | packer | The whole plot is built over; no front yard, no light |
| No Vastu, no attached toilets by rule | rules | Kitchen, pooja and master bedroom anywhere |
| The AI only chooses **which** rooms, and the packer still stretches them | `house_ai.ts` | The AI cannot fix the shape; it only adds cost |

All 142 plans made so far came from the rules: the AI was never used. So removing it costs nothing
in quality.

## 2. The new approach: proven layouts with real room sizes, all by code

This is how good offline plan generators and builders' catalogues work: **a set of tried layouts
(templates) by plot width, filled with real room sizes**, rather than one packer stretching rooms.

1. **Real size limits for every room**, from Indian practice (NBC 2016 minimums and common builder
   sizes):

   | Room | Size, ft | Room | Size, ft |
   |---|---|---|---|
   | Master bedroom | 12×12 – 16×14 | Bedroom | 10×10 – 14×13 |
   | Living / hall | 12×12 – 18×16 | Dining | 9×9 – 14×12 |
   | Kitchen | 8×8 – 12×10 | Toilet | 5×7 – 7×9 |
   | Pooja | 4×4 – 7×6 | Store / utility | 4×6 – 8×8 |
   | Parking | 9×16 per car | Stairs (dog-leg) | 7×12 – 8×14 |
   | Passage | 3.5 – 4 ft wide | Balcony | 4 – 6 ft deep |

   A room never goes above its maximum or below its minimum. No room may be more than about
   1.7 times as long as it is wide; passages and balconies are exempt.
2. **Templates by plot width**, each a known good arrangement made parametric:
   - **15–22 ft wide:** a straight line: parking, living, passage along one side, rooms behind.
   - **23–32 ft wide:** two bays, a passage in the middle, bedrooms off it.
   - **33–45 ft wide:** three bays: living and dining in the middle, bedrooms on both sides.
   - **46 ft and wider:** an L-shape or courtyard, with a garden or sit-out.

   Each template is mirrored left or right, and the stair position varies.
3. **Space left over becomes open space**, not bigger rooms:
   - a front setback (car porch or garden);
   - side or back open area, labelled "open space / garden";
   - on big plots, more bedrooms (up to what was asked) before open space.
4. **A passage** connects the living room to the bedrooms, so every bedroom opens off it.
   - Attached toilets go with the master bedroom, and with other bedrooms when asked.
5. **Vastu (on by default, can be switched off):**
   - the entrance follows the road side ("facing");
   - kitchen in the south-east, master bedroom in the south-west, pooja in the north-east;
   - no toilet in the north-east;
   - the stairs in the south or west.
   
   The template's mirror and rotation are chosen to satisfy these.
6. **"Another design"** gives the next variation (another template, mirror or stair position).
   It is free, no AI, and the same inputs always give the same set.
7. **Checks on every plan:**
   - room sizes are within the limits;
   - the shape rule holds;
   - every room is reachable;
   - doors don't clash;
   - the stairs are the same on every floor;
   - rooms and open space cover the plot exactly.
   
   Tested on a set of about 25 common plots (20×30, 20×40, 25×50, 30×40, 30×50, 30×60, 40×60, 50×80,
   100×50, odd sizes) for every floor count.

## 3. Wishes become choices, not typed text

Free text needs an AI. Typed wishes are replaced by simple choices, in all 8 languages:

| Choice | Options |
|---|---|
| Bedrooms | 1 – 5 (default from plot size) |
| Toilets | common only / one attached / all attached |
| Pooja room | yes / no |
| Parking | none / 1 car / 2 cars / bike only |
| Balcony (upper floors) | yes / no |
| Study / office | yes / no |
| Shop on ground floor | yes / no |
| Road facing (house direction) | North / East / South / West |
| Vastu | on / off |

The same choices replace the **"change this plan"** sheet: change a choice, get a new plan.

## 4. What is removed (AI gone, ₹0 a plan)

- **Server:** `house_ai.ts` and `house_ai_openrouter.ts` (and their tests); the AI path in
  `house_service.ts`; the rows `openrouter_api_key` and `openrouter_model` (new migration).
- **Rule 30's AI clauses** (`changes_not_applied` and `changes_unavailable`) go too, since every
  plan is made by code.
- **App:** the "wishes" text box and the free-text change request are replaced by the choices above.
- **Privacy policy:** the OpenRouter / AI provider lines are removed, so there is one data processor
  fewer.
- **Rules:** AGENT_CONTEXT rule 29 is rewritten. The packer stays the only thing that draws, and
  it now works from templates.
- **Unchanged:** the daily limit of 3 plans stays, and so do the 2D drawing, 3D model, house pack
  and cost.

## 5. Order of work

1. **New planner on the server, alone, with tests.** Size table, templates, open space, passage,
   Vastu, variations, the 25-plot test set, and pictures of every test plot for the owner to look
   at before anything ships.
2. **The owner reviews the pictures.** Adjust, then switch `house-generate` to the new planner.
   Old plots keep their saved drawing.
3. **App:** the choices form and the change sheet, in 8 languages, with tests. Release.
4. **Removal:** the AI code and rows, and the privacy policy lines. Deploy and migrate, each with
   the owner's go-ahead.

**Estimate:** step 1 about 4–5 days (the templates and their tests are the bulk), step 3 about
2 days.

## 6. Decisions for the owner

- **D-1.** Replace typed wishes with the choices in §3? Suggested: yes.
- **D-2.** Vastu on by default? Suggested: yes, with a switch.
- **D-3.** Leave space unbuilt as open space or garden on big plots, rather than making rooms
  bigger? Suggested: yes.
- **D-4.** Delete the OpenRouter key from `app_config` once the AI is gone? Suggested: yes.
- **D-5.** Any real plans (from builders or users) you like, to copy their arrangement into
  templates? Photos or PDFs help the most.

## 7. As built (step 1)

New server code in `supabase/functions/_shared/`, used by nothing live yet: `house_plan_v2.ts`
(entry, `planV2(inputs, choices)`), `house_v2_sizes.ts` (size table), `house_v2_choices.ts`
(choices, defaults, `validateChoices`), `house_v2_frames.ts` (templates), `house_v2_program.ts`
(what each floor asks for), `house_v2_blocks.ts` (room groups), `house_v2_floor.ts` (one floor),
`house_v2_doors.ts`, `house_v2_vastu.ts`, `house_v2_checks.ts` (the invariants, shared with the
tests), `house_plan_v2_fixtures.ts` (the test plots), `house_plan_v2.test.ts`. The AI code, the
packer, `house_types.ts` and `house_service.ts` are untouched.

### 7.1 Input and output

`planV2(inputs, choices)` takes today's `HouseInputs` (the `notes` text is ignored) and these
choices, each optional:

| Choice | Values | Default |
|---|---|---|
| `bedrooms` | 1–5, in the whole house | from the plot: floor area × 0.75 × storeys ÷ 450, 1–5 |
| `toilets` | `common` / `one_attached` / `all_attached` | `one_attached` from 2 bedrooms, else `common` |
| `pooja`, `study`, `shop` | yes / no | pooja yes, study and shop no |
| `balcony` | yes / no (upper floors) | yes when there are floors above |
| `parking` | `none` / `bike` / `car1` / `car2` | `car1` from 800 sq ft of plot, else none |
| `facing` | `N` / `E` / `S` / `W`: the road side | `E` |
| `vastu` | on / off | on |
| `variant` | 0, 1, 2 … "another design" | 0 |

It returns `{ naksha, notes, choices, variant, variants, template, builtUpSqft, bedrooms }`:
the plan in today's `Naksha` shape (feet, road at y = 0, x along the road), `notes` with a code,
a subject and an English sentence for everything asked for that could not be done, and the
built-up area for the cost.

**New room kinds** (no other change to the shape; no boxed-in "inset" rooms in v2):
`passage` (3.5–4 ft corridor), `porch` (sit-out in front of the living room, or the walkway
beside the parking), `dress` (walk-in wardrobe beside an attached toilet), `open_space` (ground
left open: setbacks, yards, side strips), `garden` (open ground at least 8 ft each way),
`terrace` (open roof upstairs over rooms below; open ground upstairs is `open_space`). They are
not in `house_types.ts`'s `ROOM_TYPES` (that list feeds the AI's schema, which this step must not
touch); step 2 widens `RoomRect.type`.

### 7.2 The size table (feet; short side, long side)

| Room | Short | Long | Room | Short | Long |
|---|---|---|---|---|---|
| Living | 12–16 | 12–18 | Lounge (upstairs) | 10–16 | 10–18 |
| Master bedroom | 12–14 | 12–16 | Bedroom | 10–13 | 10–14 |
| Dining | 9–12 | 9–14 | Kitchen | 8–10 | 8–12 |
| Study | 8–12 | 9–12 | Toilet | 5–7 | 7–9 |
| Pooja | 4–6 | 4–7 | Store, utility | 4–8 | 6–8 |
| Dress | 4–7 | 5–9 | Shop | 8–16 | 10–24 |
| Stairs (dog-leg) | 7–8 | 12–14 | Passage | 3.5–4 wide | any |
| Balcony | 4–6 deep | any | Porch | 3.5–10 deep | any |
| Parking, 1 car | 9–16 wide | 15–20 deep | 2 cars | 17–24 × 15–20, or tandem 9–14 × 30–36 | |

Living, lounge, dining, kitchen, bedrooms and study are never more than **1.7 times as long as
wide**. A room is never drawn outside its range: the planner aims for a preferred size (e.g.
bedroom 11 × 12, living 13 × 15) and leaves what is over as open space. A master bedroom that
does not fit a narrow bay becomes a bedroom.

### 7.3 The templates (`house_v2_frames.ts`)

Each plot width is split into columns that run from the road to the back. The living room (the
lounge upstairs) spans the first bay and the passage at the front; the passage starts behind it.

| Width | Template | Columns |
|---|---|---|
| 13.5–18 ft (15–22 band) | F1 | bay (10–14) \| passage |
| 18.5–22 ft | F2 (F1 as fallback) | bay \| passage \| service (5–8: stairs, toilet, pooja, store) |
| 23–32 ft | F3 (F2 as fallback) | bay \| passage \| bay: two bays, the passage between |
| 33–36 ft | F3 + side strip | |
| 37–47 ft (33–45 band) | F5 (F3 as fallback) | bay \| passage \| hall (10–11: dining, kitchen) \| passage \| bay: bedrooms both sides, living across the middle |
| 46 ft and wider | F5 or F3 + a garden column | |
| under 13.5 ft | fallback | one room, kitchen, open space; rooms open into each other, noted |

Every template is tried plain and **mirrored**, with each **stair position** (in any column wide
enough, first or last in it), each **front** (nothing, a 5 ft porch with a balcony over it, or
parking/shop with a walkway beside it), **three living-room depths**, and on narrow plots an
upper floor whose front room is a bedroom instead of a lounge. A column is filled with **blocks**
(`house_v2_blocks.ts`): a bedroom with an attached toilet and dress behind it, a kitchen with a
utility beside it, the floor's common toilet behind the kitchen, dining room or a bedroom, or
beside the stairs, a pooja room with a store, the stairs with stores. Every split of a block is
tried on the half-foot grid; depths are chosen so every room keeps the table, as near its
preferred size as possible. The ground floor is laid out first; each upper floor uses the same
columns, the same stairs block (stores and toilet included), never builds past the floor below,
and turns what it leaves into terrace.

**Leftover space**: whatever a column does not need is left at its back as open space (a back
yard, garden when 8 ft each way); a plot wider than its template gets a side strip; a porch or
parking may stand in front. More bedrooms are placed (up to the request) before anything is left
open. **Built-up area** = every room, passage, stairs, balcony, porch and parking on all floors;
not open space, garden or terrace (`builtUpSqft`).

**Ranking and variants.** Every candidate is built and checked; failures are thrown away. The rest
are ranked: a missing bedroom (1000), a room asked for and missing (400 each, also parking short
of the cars asked for), dining missing (150), each Vastu placement missed (120), a fallback
template (60), and then how far rooms are from their preferred sizes. Variant 0 is the best,
variant n the n-th next distinct plan, round and round; the same inputs always give the same list.

### 7.4 Guaranteed versus noted

**Guaranteed** (checked on every candidate by `planProblems`; a plan failing any is never shown):
rooms, passages and open space cover the plot exactly with no overlap, walls on half-foot lines;
every room within the size table and the shape rule; every room that needs one has a door, every
door on a wall the two rooms share (or the road edge for the way in), no two doors overlapping;
every room reached from the front door (upstairs: the stairs) without passing through a bedroom,
toilet or kitchen (an attached toilet, dress, utility or store opens off its own room; a balcony
may open off a bedroom); bedrooms open off the passage, living room or lounge only; the stairs are
identical on every floor; the front door opens into the living room from the road, porch or
parking. Only the under-13.5 ft fallback is exempt (rooms open into each other, `no_passage`
note) and its upper floors are open (`upper_floor_unplanned`).

**Noted** (`notes`, never silently dropped): fewer bedrooms than asked (`bedrooms_short`); pooja,
study, shop, balcony or dining that did not fit (`room_dropped`); parking for fewer cars than
asked (`parking_reduced`); each Vastu placement not met when Vastu is on (`vastu_not_met`:
kitchen south-east, master bedroom south-west, pooja north-east, no toilet in the north-east
ninth, stairs anywhere but the north-east quarter). Optional rooms go first: store, dining, pooja,
study, then parking, before any bedroom.

### 7.5 Tests and pictures

- `house_plan_v2.test.ts`: 41 tests. Every one of the 24 test plots × floors 0–3 × Vastu on/off ×
  variants 0–2 (576 plans), the default request on every plot and floor count, four typical
  requests (3–4 bedrooms, all attached, a shop, two cars, a study) on every plot, 144 odd sizes × 3 floor counts
  from 10 × 10 to 200 × 200, plus the size table, choices, compass, determinism, variants, stairs,
  the 100 × 50 G+1 (no bedroom over 16 × 14, no living room over 18 ft or 1.7 : 1), shops at the
  front, built-up area. `deno test --allow-net --allow-env --allow-read supabase/functions/_shared/`:
  328 pass (287 before). `deno check` clean on every function; `flutter test` unchanged (478).
- Review pictures: `deno run --allow-read --allow-write --allow-run --allow-env
  tool/plans_v2_preview/make.ts [outDir]` (headless Chrome turns the SVGs into PNGs). Written on
  2026-12-17 to the session scratchpad `plans_v2/`: one picture per test plot (every floor),
  `sheet_15_22_ft.png`, `sheet_23_32_ft.png`, `sheet_33_45_ft.png`, `sheet_46_ft_and_wider.png`,
  `overview.png`, and `before_after.png` (today's planner beside v2 for 20 × 40, 30 × 40,
  30 × 60, 40 × 60 and 100 × 50).

**Weak points seen in the pictures:** very wide plots (100 × 50, 50 × 80) get a compact 3-bay
house beside a large garden, since bedrooms stop at 5 and no template is wider than about 47 ft;
20 × 30 G+1 fits no bedroom with a toilet upstairs within the NBC sizes (noted); small kitchens
sometimes sit at the back of a column, away from the dining room; upper floors with fewer bedrooms
than the ground floor show large terraces; Vastu is met on most but not all plots (each miss
noted).

### 7.6 How step 2 will switch (not done)

- `house_service.makeNaksha` calls `planV2(inputs, choices)` instead of `chooseProgram` +
  `layoutHouse`, stores `naksha` (and the choices instead of `program`), `naksha_source: "rules"`;
  `validateChoices` checks the request's `choices`; the "change" action becomes a new
  `planV2` with changed choices or the next `variant`, and takes a plan from the allowance like
  today. `RoomRect.type` is widened to the v2 kinds.
- The cost: `costOf` gets the plan's `builtUpSqft` instead of width × length × storeys (a cost
  asked before any plan keeps today's figure, or plans first).
- The AI path (`house_ai.ts`, `house_ai_openrouter.ts`, the `openrouter_*` rows) is removed in
  step 4, not before.

**App changes step 3 needs for the new kinds** (checked in `lib/house/`): the 2D drawing already
draws an unknown kind by its server word ("open space", "dress"…), but needs names in the 8
languages and should not label open ground like a room. The 3D model (`house_3d_model.dart`) puts
full-height walls round every room and a roof over the whole plot, and treats unknown kinds as
grey rooms: `open_space`, `garden` and `terrace` must get no walls and no roof (floor only or
ground), `porch` the low wall of `kOpenRooms`, and the roof only over built rooms. The house pack
lists every room with its area: open space should be left out of that list. The test-mode sample
(`house_sample.dart`) has no v2 kinds.
