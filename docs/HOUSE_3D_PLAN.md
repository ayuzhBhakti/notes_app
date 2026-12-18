# 3D house model: plan

Status: **step 1 (the free 3D model, app only) built 2026-12-17, uncommitted, not released and not run on a phone; see [As built (step 1)](#as-built-step-1). Step 2 (the AI realistic picture) was built, deployed, tried once (1 picture made) and REMOVED on 2026-12-17 at the owner's request ("i dont like the picture ... remove the feature of realistic picture"); see [As built (step 2)](#as-built-step-2). In its place: the [House pack (PDF)](#house-pack-pdf), made on the phone at ₹0, built 2026-12-17, uncommitted. Sections 2 to 7 below are the original plan and still describe step 2 as planned; read them as history.** Owner's request: "implement 3d model design feature with
backend limit how many user can create 3d model in a day ... with minimum ai costing and with best
results". Deploys, migrations and `app_config` edits need the owner's go-ahead (AGENT_CONTEXT 17b).

## 1. The key fact: the geometry is already ours

Every plan `house-generate` makes is a `Naksha` (`_shared/house_types.ts`). It holds:
- the plot (width × length in feet);
- for every floor, each room's type, x, y, width and depth in feet;
- every door: position, direction, and which one is the entrance.

Our own packer (`house_layout.ts`) computes it, and its tests guarantee that rooms cover the plot,
none overlap and every room has a door. That is everything a 3D model needs. So:

- **The 3D model itself costs no AI.** Code turns the plan into walls, floors, doors, windows,
  stairs and a roof, the same way the 2D drawing is made today. It is exact (it matches the plan
  the user saw), instant, works offline and costs ₹0 per view.
- **AI is used only for one optional extra: a photo-realistic picture of the house.** Our own
  3D view is the guide image, so the picture keeps the real shape. One AI call per picture, with
  a daily limit.

Letting an AI invent the 3D model (text-to-3D services) would cost ₹10–40 a model, take 1–3
minutes, and not match the plan's rooms. That is the opposite of what is asked.

## 2. What the user gets

On the plan screen, a third tab beside **Plan** and **Cost**: **3D**.

1. **3D model (free, unlimited)**
   - A "dollhouse" view: the walls are drawn without the roof, so every room is visible.
   - Each room is coloured and named, with doors as openings and windows on outside walls.
   - The user turns it with a finger, pinches to zoom, and switches floors (G, G+1…). The
     outside view adds the roof, a parapet and the gate side facing the road.
   - Drawn on the phone from the plan already downloaded. No server call, no quota.
2. **Realistic picture (AI, limited per day)**
   - Button: "Make realistic picture". It shows "2 left today", the same pattern as the plans.
   - The result is a photo-style front view of this house, kept in History with the plot. Seeing
     it again costs nothing.
   - Can be shared on WhatsApp, like the plan.

Both say "first sketch, check with an engineer/architect" (rule 32 applies to 3D too).

## 3. How it is built

### 3.1 The 3D model: on the phone, no new heavy library

| Option | Verdict |
|---|---|
| **Our own painter (`CustomPainter`), as `naksha_view.dart` does in 2D** | **Chosen.** Walls, slabs, roof and stairs are boxes. Boxes are drawn correctly by sorting faces back to front, with simple light shading per face. No new dependency, small APK, works on old phones, same look as our 2D drawing, fully testable. |
| A WebView with three.js / `<model-viewer>` | No. The WebView was removed on purpose (2026-12-14), and it adds weight and a second rendering world. |
| `flutter_scene` / Impeller 3D | No: experimental, and not on every Android phone. |
| `three_dart` and similar ports | No: unmaintained. |

Pieces:
- `lib/house/house_3d_model.dart`: pure code, plan → list of 3D boxes (walls with door gaps, floor
  slabs, a stair block, parapet and roof). Rules:
  - 10 ft floor height, 9 in walls;
  - windows on the outside walls of bedrooms, living and kitchen;
  - the entrance on the road side.
  
  Unit-tested like the packer: every room has 4 walls, door gaps match the 2D doors, floors stack.
- `lib/house/house_3d_view.dart`: the painter, orbit and zoom gestures, floor switch, dollhouse or
  roof view.
- **Words:** room names come from `house_strings.dart`, in 8 languages.

### 3.2 The realistic picture: one cheap AI call, guided by our own render

**Flow:** the user taps → `house-generate` action `render` (same function, same login check,
`hasAccess`) → checks:
- the feature switch is on;
- the user has picture quota left today;
- the overall daily cap is not reached.

Then:
1. **The server draws the guide image itself** from the stored plan (`house_sessions`): an
   outside 3D view rendered in TypeScript straight to a PNG (as built: a plain scanline fill and
   PNG encoder, no SVG and no WebAssembly; see step 2). The app never uploads an image. If it could, anyone could use our AI key to edit any
   picture they liked.
2. **One image-edit call:** the guide PNG plus a prompt built by code, not by a second AI call.
   The prompt is made from the plan's floors, quality (basic/standard/premium finish), road side,
   and a regional style chosen from the pincode's first digit (e.g. 3 = Rajasthan/Gujarat).
3. The picture is saved in a **private Storage bucket** (`house-renders`) and linked to the plot.
   The app gets a short-lived signed link. Opening it again is free.
4. A failure that is not the user's fault gives the quota back (rule 30, as for plans).

**Model choice: at the lowest cost, with the best result.**

| Model (via) | ≈ cost / picture | Keeps our shape? | Verdict |
|---|---|---|---|
| **Gemini 2.5 Flash Image ("Nano Banana") via OpenRouter** | **≈ $0.039 ≈ ₹3.3** (1024 px) | Good: it edits the image we give it | **Chosen.** Same OpenRouter key and processor as the house plans (rule 29); nothing new in the privacy policy; one call, about 10 s. |
| FLUX.1 Kontext [dev] or schnell (fal.ai, Replicate) | ≈ ₹0.3–2.5 | Medium to good | Cheaper, but a new provider, key, contract and privacy line. Worth testing later if volume grows. |
| SDXL + ControlNet (own GPU) | lowest per picture | Best | Needs our own GPU server. Not worth it at this scale. |
| GPT-Image / Imagen 4 | ₹4–20 | Good | Costlier, no better for this. |

Prices confirmed 2026-12-17 on OpenRouter's model page (Google Vertex): $30 per million image
output tokens and $0.30 per million image input tokens. A 1024 px picture is 1,290 output tokens,
about $0.039 (≈ ₹3.3); the 768 px guide image in costs about $0.0004 more. OpenRouter returns the
exact charge in `usage.cost`, which the function logs.

### 3.3 Limits and cost guard (all backend rows, no release needed)

| Row | Default | Meaning |
|---|---|---|
| `house_3d_enabled` (public) | `false` | Shows the "Make realistic picture" button. The free 3D model is always shown. |
| `house_render_daily_limit` (private) | `2` | Realistic pictures per user per day (India time), separate from the 3 plans. |
| `house_render_global_daily_cap` (private) | `300` | All users together, per day. Caps the AI bill at ≈ ₹1,000/day (300 × ₹3.3). Above it, "Busy, try tomorrow" and nothing is charged. |
| `house_render_model` (private) | `google/gemini-2.5-flash-image` | The OpenRouter model id. |

- **Quota:** a new SQL function `house_take_render_quota` takes one user slot and one global slot
  under one lock, with a matching return function.
- **Storage:** the existing `house_usage` gets a `kind` column (`plan`/`render`). Today's plan
  counting is unchanged.
- **Review account:** same limit (2 a day, shared).
- **Same picture twice:** the cache key is the plot plus the design version. A second tap on the
  same design shows the saved picture and takes no quota.

**Worst-case cost.** 1,000 paying users making 2 pictures a day = 2,000 pictures, but the global
cap stops at 300 a day: ≈ ₹1,000/day at most, tunable from the table. Each user's own maximum is
≈ ₹6.6/day.

## 4. What changes where

| Part | Change |
|---|---|
| App | 3D tab, `house_3d_model.dart` (geometry) and `house_3d_view.dart` (painter, gestures); render button, quota pill and picture viewer; History shows the picture; sharing; new words in 8 ARBs; analytics `House 3D Viewed`, `House Render Requested/Made/Failed` (no PII) |
| Server | `house-generate` action `render`; `_shared/house_render.ts` (SVG guide, prompt from plan, quota and refund rules); `house_ai_openrouter.ts` gains the image call (still the only OpenRouter caller, rule 29) |
| Database | Migration: `house_usage.kind`, `house_take_render_quota`, `house_return_render_quota`, a `render_path` column on `house_sessions`, a private bucket `house-renders` (as built: no client policy at all; the function reads it with the service role and hands out one-hour links), and the rows in §3.3 |
| Admin, docs | AGENT_CONTEXT rules 29–33 extended to 3D; privacy policy line for pictures made from the user's plan; Play listing screenshot |

## 5. Order of work, each step safe to stop after

1. **The free 3D model, app only.** Geometry and tests, then the painter, gestures and the 3D tab.
   Ships in the next release and costs ₹0. No backend change.
2. **The server render path, switched off.** Migration and function, with Deno tests (guide SVG,
   prompt, quota, refund, cache). Deploy only with the owner's go-ahead.
3. **The owner tests:** sets `house_3d_enabled` = `true` for the review account only, checks 10
   pictures for quality and cost, then switches on for everyone.

**Estimate:** step 1 about 3–4 days; step 2 about 2–3 days; translations reviewed with the rest.

## As built (step 1)

2026-12-17. App only: no server, migration, `app_config` row or new package. Built and unit- and widget-tested; the test-mode debug APK builds; not yet seen on a phone.

**Files.** [house_3d_model.dart](../lib/house/house_3d_model.dart) (pure Dart: plan → boxes), [house_3d_view.dart](../lib/house/house_3d_view.dart) (painter, gestures, switches), the **3D** tab in [house_result_screen.dart](../lib/house/house_result_screen.dart). `kDoorWidthFt` (3 ft) moved to [house_models.dart](../lib/house/house_models.dart) so the plan drawing and the model cut the same doors. Tests: [house_3d_model_test.dart](../test/house_3d_model_test.dart) (geometry, on the server fixture, a G+2 30 × 40 plan, small hand-made plans and the test-mode sample plans) and [house_3d_view_test.dart](../test/house_3d_view_test.dart) (the tab, floors, switch, drag, pinch, double tap, sharing, 360 dp and 320 × 568 at text size 2).

**Geometry rules** (feet; x along the road, y away from it, z up):
- 10 ft a storey. Each floor's slab is 0.5 ft, made of one box per room, coloured by room type on top (pastel, one colour per kind; the 2D drawing is ink only, so the palette is new) and concrete grey at its edges. A boxed-in room (an attached toilet) has a thin floor of its own inside its walls.
- Walls are 9 in (0.75 ft), along every room edge. Edges on one line are joined first, so a wall two rooms share is one wall. The plot's own walls lie inside the plot; inner walls are centred on their line. Walls along the road own the corners; walls away from the road stop at them, so no two boxes overlap (the painter needs that, and a test checks it on every plan).
- A balcony's or a parking porch's outside walls are 3 ft (a railing or a front wall with a gate gap); every other wall runs to the slab above.
- Doors: an opening 3 ft wide and 7 ft high where the plan has a door, with the wall closed above it (none above a gap in a 3 ft wall). The entrance is the plan's entrance door; a 4 ft step sits outside it on the road side.
- Windows: on the outside walls of bedroom, master bedroom, living, kitchen, dining and study: one per wall, 4 ft wide from 3 to 7 ft above the floor, centred on the longest stretch of that room's outside wall that is clear of the corners, of boxed-in rooms and (by 6 in) of doors, and only if that stretch is at least 6 ft. The opening is filled with a sky-blue pane the wall's thickness.
- Stairs: in a `stairs` room, 6 solid steps climbing to the next slab, along the room's longer side.
- Roof: a slab over the highest floor and a 3 ft parapet round it, 9 in thick.

**What is drawn.** Inside ("dollhouse"): the floors up to the chosen one, no roof, room names on the highest floor shown (`strings.roomName`, sized with `roomLabelFontSize` to the room as it is seen, on a white tag). Outside: every floor, the roof and the parapet, no names. Both on a ground patch with a road strip in front.

**Projection and painting.** An orbit camera around what is shown, with a slight perspective (a narrow 38° lens from far away). Yaw starts from the road, a little to the left; pitch 0.9 rad, held between 0.2 and 1.45; zoom 0.6–3×. Each box's faces that lie flat against another box are dropped once per view (`exposedFaces`); faces turned away from the camera are skipped each frame. Boxes are ordered back to front by the planes between them (a box can hide another only if the camera is on its side of a plane that separates them), ties to the farther box, and each face is shaded from a fixed light (above, road side, left) so sides and tops read differently. Painted only when a finger moves; no animation ticker.

**Size.** The server fixture (20 × 30, G+1): 119 boxes, 329 faces that can show (221 for its ground floor inside). A G+2 30 × 40 plan laid out like the packer's: 570 (the test holds it to 600). The test-mode sample G+2 30 × 40: 518; G+3: 679. A frame paints about half of them.

**Gestures.** A drag that starts on the model turns it (it takes the touch from the page, which scrolls from everywhere else); two fingers zoom; a double tap resets the camera.

**Analytics.** `House 3D Viewed` (`floors`, `mode`), once per opening of the tab; `House Plan Shared` gains `kind` `model_3d` (the 3D view as a PNG, through the same share path as the plan).

**Words.** Six new keys in all 8 ARBs: `house3dTab` "3D", `house3dInside` "Inside", `house3dOutside` "Outside", `house3dAllFloors` "All", `house3dHint` "Drag to turn · pinch to zoom", `house3dLabel` "3D model of the house" (read out for the drawing). The concept note under the model is the plan's own (`houseConceptNote`, rule 32).

**Not done in step 1.** Doors are openings without leaves; no furniture; nothing from the plot's surroundings beyond a road strip; the model is not drawn in History cards.

## As built (step 2)

**Removed 2026-12-17.** The AI realistic picture was built that day: a server render path, OpenRouter's Images API with `google/gemini-2.5-flash-image`, a limit of 2 a user and 300 for everyone a day, a private bucket, and the "Make realistic picture" card on the 3D tab. Migration `20261217130000_house_render.sql` was pushed, `house-generate` v7 was deployed with the switch `house_3d_enabled` off, and one picture was made in a test. The owner did not like the picture. He asked instead to "export the 3d model and user can see or show to his builder and mystry", then chose the [House pack (PDF)](#house-pack-pdf).

What was removed:
- **App:**
  - `house_render_card.dart`;
  - the `render`/`render_quota` calls in `evos_backend.dart`;
  - `HouseRenderStatus`, `HouseRender`, the `render*` `HouseError`s and `HouseFailure.picturesLeft`;
  - `HouseRenderActions` and its provider;
  - `RemoteConfig.house3dEnabled` and its mirror in `admin/preview/resolve.js`;
  - the analytics `House Render Requested`/`Made`/`Failed`, and the `render` kind of `House Plan Shared`;
  - the twelve `houseRender*` words in all 8 ARBs;
  - their tests.
- **Server:**
  - the `render` and `render_quota` actions of `house-generate`. They now get 400 `invalid_request`, like any unknown action;
  - `openRouterPicture` in `house_ai_openrouter.ts`. The file is back to its plan-only form;
  - `_shared/house_render.ts`, `house_render_scene.ts`, `house_render_view.ts`, `house_render_png.ts` and their tests;
  - the parity fixture `test/fixtures/house_3d_parity.json` and `test/house_3d_parity_test.dart`, which only the server port used;
  - `supabase/tests/house_render.sql`.

  The plan and cost actions are unchanged from v7, including its `hasAccess` and `dailyLimit` refactor.
- **Database:** migration [20261217140000_remove_house_render.sql](../supabase/migrations/20261217140000_remove_house_render.sql), **not pushed**.
  - **It drops:** the three picture quota functions, `house_render_days`, the columns `house_sessions.render_path`/`render_hash`/`render_started_at`, every `house_usage` row of kind `render`, and the rows `house_3d_enabled`, `house_render_daily_limit`, `house_render_global_daily_cap` and `house_render_model`.
  - **It keeps:** `house_usage.kind`, the key `(user_id, day, kind)`, and the plan functions as `20261217130000` left them (they count `kind = 'plan'`). From now on `kind` may only be `plan`.
  - **The bucket `house-renders`** is deleted only when it is empty, because Supabase does not let SQL delete a stored file. Empty it through the Storage API first: `supabase storage rm -r ss:///house-renders --linked --experimental`, or the dashboard. If it still holds files, the migration warns and keeps it; `delete from storage.buckets where id = 'house-renders';` finishes the job afterwards.
  - **Rollback:** a note in the file.
- **Checked** on a scratch database in a local Postgres 17 container, applying `20261214130000`, then `20261217130000`, then the new migration twice:
  - first with a file in the bucket: the bucket was kept, with a warning;
  - then with the bucket empty: it was deleted.

  Results:
  - plan quota with a limit of 2: 1, 2, -1, then 1 after a refund and 2 after taking again;
  - no picture functions, table, columns, rows or `render` usage left;
  - the bucket gone;
  - `house_usage` keyed `(user_id, day, kind)` with `CHECK (kind = 'plan')`.

  The rollback in the file was run too; it restores the picture objects.
- **Website:** the privacy policy's AI-picture paragraph and its two mentions are gone. `website/privacy-policy.html` is as it was on 2026-12-15.

## House pack (PDF)

Built 2026-12-17, uncommitted, not run on a phone. "Share house pack (PDF)" (`house_pack_button`) appears under the plan and under the 3D model. It makes one PDF of the plot on the phone and shares it through the same share path as a plan picture, as `application/pdf` named `GharAI_<pincode>_<w>x<l>.pdf`, so it can go to WhatsApp, Drive or a printer. No server call, no AI, no plan used, ₹0.

**Pages**, A4 portrait, all in the app's language:
1. **Cover:**
   - the Ghar AI logo and name, the "House pack" title and a line on who it is for;
   - the pincode, plot size, floors, build quality, date, and the estimated cost, or "Cost: not worked out yet" when the plot has none;
   - a large 3D view from outside, from the road (`House3dCamera.startFor(outside)`).
2. **Two more sides:** the outside 3D view from the back left (yaw -2.5) and from the right (yaw 1.3), at the outside pitch.
3. **One page per floor:**
   - the floor's 2D plan (`NakshaPainter`), as large as the page allows;
   - under it, the 3D inside ("dollhouse") view of that floor with room names (`House3dPainter`);
   - beside that, the floor's rooms in the plan's order: name, width × depth (`feetLabel`, as the plan writes lengths) and area in sq ft.
4. **The cost**, when the plot has one: total, range, built-up area, rate, floors, and each head with its share, as on the Cost tab.

Every page has a header and a footer:
- **header:** the logo, the name, the pincode and the plot line;
- **footer:** `conceptNote` (rule 32), plus `estimateNote` on the cost page, then "Made with Ghar AI" and "Page n of N".

A pack has 2 + floors pages, one more with a cost.

**How it is built.**
- **Drawing:** [house_pack_pages.dart](../lib/house/house_pack_pages.dart) draws each page on a `Canvas` with Flutter's own painters and `TextPainter`. Flutter's text engine shapes Devanagari, Tamil, Telugu, Kannada and Malayalam; PDF libraries do not.
- **Page size:** 620 × 877 logical pixels, recorded at twice that: 1240 × 1754, about 150 dpi.
- **Fitting:** text that would run into the footer is cut, and the page is marked as overflowed. The room table shrinks its words, from 10.5 down to 7.5, until the floor's rooms fit.
- **Pictures:** [house_pack.dart](../lib/house/house_pack.dart) turns each page into raw RGBA (`Picture.toImage`) and compresses it in another isolate, one page at a time.
- **PDF:** [house_pdf.dart](../lib/house/house_pdf.dart) is our own PDF writer, about 200 lines, so **no new dependency**. Each page is one image XObject on an A4 page: RGB, PNG row filters with `/Predictor 15`, compressed with `dart:io` zlib (`/FlateDecode`). Around them are a page tree, an info dictionary and an xref table.

**Size and time**, for the test-mode sample plans (30 × 40), on a Mac in a debug test run:

| Plan | Pages | Size | Time |
|---|---|---|---|
| G, with its cost | 4 | about 0.65 MB | 0.2–0.7 s |
| G+3, with its cost | 7 | about 1.37 MB (under the 3 MB target) | 0.2–0.7 s |

A phone will be slower. While the pack is made, the button shows a spinner and "Making your house pack…". A failure says "The house pack could not be made. Please try again."

**Analytics.** `House Pack Shared` {`floors`, `pages`, `ms`, `with_cost`}, sent when the PDF is made, just before the share sheet opens, and never awaited.

**Words.** 19 new keys, `housePack*`, in all 8 ARBs and in [TRANSLATIONS_REVIEW.md](TRANSLATIONS_REVIEW.md).

**Tests.**
- [house_pdf_test.dart](../test/house_pdf_test.dart):
  - the file starts with `%PDF-` and ends with `%%EOF`;
  - one page per picture;
  - every xref offset points at its object;
  - every stream has its exact length;
  - the pixels decode back unchanged.
- [house_pack_test.dart](../test/house_pack_test.dart):
  - the page count (2 + floors + cost) for G to G+3 and the server fixture;
  - each floor's room list equals the plan;
  - every page fits in all 8 languages for five plans: G, G+3, G+2 without a cost, a 20 × 60 plot, and the fixture;
  - the real PDF: page count, 1240 × 1754 pictures, under 3 MB, file name;
  - the button in test mode, on the Plan and 3D tabs: the share call gets `application/pdf` and the right name, and the event is sent;
  - a failure's message;
  - no overflow at 360 dp (text size 1 and 2) or at 320 × 568 (text size 2).

## 6. Decisions for the owner

(As planned before step 2 was removed; D-2 to D-4 no longer apply.)

- **D-1.** Is the free interactive 3D model plus an optional AI realistic picture the feature you
  mean, or did you mean something else (for example interior room pictures)?
- **D-2.** The realistic-picture limit per user per day: 2 suggested.
- **D-3.** The overall daily cap: 300 pictures/day suggested (≈ ₹1,000/day maximum).
- **D-4.** The model: Gemini 2.5 Flash Image through OpenRouter (≈ ₹3.3/picture), suggested.
- **D-5.** Build step 1 (free 3D, app only) first and release it before the AI part? Suggested: yes.

## 7. Risks

| Risk | Guard |
|---|---|
| The AI bill grows | Per-user limit, global daily cap, kill switch; the free model needs no AI |
| The AI picture does not match the plan | Our own render is the guide; the prompt forbids changing floors or proportions; "artist's impression" label |
| Abuse of the AI key | The server makes the guide image; the app sends only the plot id; login and subscription are checked as for plans |
| Weak phones render slowly | Boxes only, about 300 faces; drawn once per gesture frame; a test checks the face count |
| Wrong expectations (a picture is not a design) | The engineer/architect note on every 3D view and picture |
| **Moot since step 2 was removed.** ~~Owner's decision~~: the global cap can be drained by cheap trial accounts | Each user has 2 pictures a day, so about 150 accounts on the ₹3 trial (or a few review-number sessions) could use the day's 300 and leave paying users with `render_busy` until midnight; the cost stays capped. Options: count trial users against a smaller cap, allow pictures only after the first monthly debit, or lower `house_render_global_daily_cap`. Not built. |
| **Moot since step 2 was removed** (empty the bucket, see [As built (step 2)](#as-built-step-2)). ~~Owner's decision~~: pictures outlive a deleted account | `house_sessions` rows go with the user (`on delete cascade`), but the files in the bucket `house-renders` (`<user_id>/…`) are not deleted with them. Options: a delete-account step that empties `<user_id>/`, or a periodic clean-up of folders whose user is gone. The privacy policy's account-deletion promise should be checked against this before release. Not built. |
