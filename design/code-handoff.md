# Notes for the code session, Oct 13, 2026

These are jobs and decisions collected in the asset session (drivers, weapons, car sheets) for the session that changes game code. Each item says what Rauel decided and what was checked. The usual rule applies: ask Rauel before changing game rules, physics feel, save formats or names, and test before pushing.

---

## 1. Soc-Car: every car is its team's colour (Rauel, Oct 13)

**Rauel:** "In Soc-Car, the cars should be the color of the side they are on."

**What the code does now (read in `scripts/soccar/soc_manager.gd`, `_make_car`, lines 159–161; CONFIRMED by reading, not yet by playing):**
- Bots get team paint: blue shades for team 0, orange shades for team 1.
- The human on the **orange** team gets orange.
- The human on the **blue** team **keeps their own garage paint** (`Garage.paint`, or the car's default). That can be any colour, so a blue-team player can show up orange, red or green.
  - The comment says "your own shade if it's blue-ish", but the code doesn't check that.

**The fix:** paint every car its team colour, the human on blue included. In practice that means dropping the `not is_human or` condition, and perhaps giving the human the first, strongest shade of their team.

**Check it in play:**
- 1v1, 2v2 and 3v3
- the human on each side
- Practice mode
- that the garage paint choice still applies in the other modes

**Later, with the new driver cars:** the team colour only changes each car's **Paint** material. Several new cars have large parts in fixed colours, and those may blur which side a car is on:
- Tabitha's black roof and rear quarters
- Tyrone's purple scoops and roof
- Vincenzo's gold
- Snakes' rust
- Olivia's **blue seam glow**, which would be confusing on the orange team

One option for Soc-Car only: also tint the Accent and Glow materials toward the team colour. Ask Rauel when the cars are in.

---

## 2. New driver cars (one vehicle per driver)

**Rauel's plan:** one vehicle per driver instead of a car and a truck. ChatGPT builds each from a car sheet in the Claude project (`claude/car-sheet-<driver>.md`). The asset session checks each one and stores it. The code session puts it into the game.

**Where the asset session stores them:**
- The models go in `assets/models/vehicles/<driver>.glb`, already scaled to the game's car length of 1, front −Z, preview wheels removed.
- Textures sit next to each model.
- Concept art goes in `design/concepts/cars/<driver>.png`.
- Credits and per-car notes go in `assets/models/vehicles/SOURCES.md`.
- The folder is left out of the builds until the cars are in use, like the driver models.

**Classes (Rauel, Oct 13):**
- light: Amelia, Vincenzo
- medium: Anthony, Casandra, Chase, Samantha, Tabitha, Wilson
- heavy: Noah, Olivia, Snakes, Tyrone

Anthony, Olivia and Tabitha were decided outright. The other nine are the suggestions Rauel didn't change. Confirm with him before final.

**Still open:** whether Chase's default paint becomes a darker blue, and Olivia's dark silver.

**What every model has** (the asset session checks this):
- `Hub_FL/FR/RL/RR`, with the old wheel-radius scale, for `RCRig`
- a `Paint` material
- `Seat_Driver`, `Seat_Passenger`, `Steering_Wheel` and `Hand_L/R_Target` nodes
- opening parts under pivot nodes that are **direct children of the root** (`Door_*`, `Hood*`, `Trunk*`), each with `<part>_Open` animations and `hinge_axis` / `open_angle_deg` metadata
- dent shape keys (`Dent_Front/Rear/Left/Right/Top`, plus a `Dent` key on each panel)
- breakable parts as separate nodes
- `Headlight_L/R` nodes
- `Paint_Damage.png` and `Glass_Cracked.png` (no longer needed: car damage is dropped)

**No drivers in the cars in this game, for now (Rauel, Oct 13).** The cabins, seat markers (`Seat_Driver`, `Seat_Passenger`, `Hand_L/R_Target`) and the test fit are there to keep the option open, for this game later or a future one. **Don't build driver seating, and don't load driver models into cars.** One thing to do instead: the cabins will be **empty** behind clear glass. Toy RC bodies usually have dark or smoked windows, so in the game, darken each car's `Glass` material (one material per car) and leave `Steering_Wheel` still. Ask Rauel how dark he wants it. The models themselves keep clear glass, so a future game can show a driver.

**Stored so far:** Amelia's **Bee Mobile**, Anthony's **Fix-n-Go** and Casandra's **Shot Caller** (`assets/models/vehicles/`, Oct 13). **All three are already in the game** in their drivers' "Car" slots (Fix-n-Go and Shot Caller changed from light to medium, Rauel's call). The asset session did this at Rauel's request on Oct 13. Each car keeps its slot's id and paints, so saves are unaffected. `make_paintable` recolours every Paint surface, `RCRig` carries the door/hood/trunk and other pivots on its springs and hides its chassis plate on these cars, and the credits name all three. See SOURCES.md. The other 9 cars follow the same pattern. Read `assets/models/vehicles/SOURCES.md` first: it explains how each car is prepared and has per-car notes. Two findings from the first car apply to **every** new car:
- **Paint (FIXED Oct 13).** `RCCar.make_paintable` used to recolour only a mesh named `Body`; it now also handles cars whose `Paint` material is on many meshes.
- **Import settings.** Each car's `.import` needs suffixes off (or `Steering_Wheel` becomes a VehicleWheel3D) and `tools/vehicles/vehicle_post_import.gd` as its import script (or every clip resets the other parts). Amelia's file is the template.

Also update **credits and the AI disclosure** when the cars go in. `scripts/ui/credits.gd` says every car and truck is from Rauel's own RC cars. The new models are ChatGPT's (CC0), directed by Rauel, so they belong under "Made with AI tools", and `claude/steam-ai-disclosure.md` should list them too.

**Tyres (Rauel, Oct 13): the same tyres on every car, RCRig's.** The model wheels are removed when each car is prepared and are never used.

**Code work these need (each needs Rauel's OK):**
1. **Garage and Roster (DONE Oct 13):** each driver has one vehicle, their `<id>_car` slot (Roster lists only that). The trucks stay in `CARS`, unused, and a saved truck starts on the driver's car. Each new car goes into its driver's slot with its decided class (see SOURCES.md step 4). Don't reorder `CARS`.
2. **RCRig (DONE Oct 13):** `_build` now moves every top-level Node3D except the Hub markers onto the sprung node, and re-points the car's AnimationPlayer there. It also hides the chassis plate on cars without a `Body` mesh; Rauel chose to keep the arms, shocks and springs.
3. **Big tyres:** Olivia's and Snakes' monster tyres come from a larger Hub scale (about 0.14 of the car length). Check how `RCRig` builds them, as the width is still the class width. A per-car width setting may be needed.
4. **Moving parts:**
   - Snakes' rear doors swing freely (`free_swing`, `swing_min/max_deg`, plus a `Trunk_Swing` loop).
   - Wilson's crate (`Cargo`) slides within limits (`slide_x/z_min/max`, `max_tilt_deg`, plus a `Cargo_Slide` loop).

   The simple version plays the loops. The better version is a small spring driven by the car's acceleration and bumps, alongside the existing roll/pitch springs. Keep it cheap for split screen: only near the cameras, as `_near_camera` already does.
5. **Battlesville damage: DROPPED (Rauel, Oct 13).** The game won't show car damage. Dent keys, breakable nodes and damage textures already in some car models are unused and harmless. New and remade cars won't have them.
6. **Olivia's coil:** the `Coil_Top` node is there for electric arcs, for example when her *Systems Down* special fires.

---

## 3. Coming later: a rhythm mode on its own branch

Rauel plans a separate session for a new **rhythm mode** (working title), starting **after the new driver cars are in**. The plan is in the Claude project, `claude/rhythm-mode-plan.md`. In short: play along to the game's songs with a chosen 3D driver on a stage. Songs unlock by beating the parts of the game they come from, and the mode is a hidden surprise in the full version.

What this means for the racing session:
- **Separate branch.** The rhythm work lives on the branch `rhythm-mode`, in its own folders (`scenes/rhythm/`, `scripts/rhythm/`, `assets/rhythm/`, `tools/rhythm/`). Nothing reaches `main` until Rauel says it's ready.
- **Things it reads, so please keep them stable.** If you rename or restructure any of these, note it here so the rhythm session can follow:
  - the song list (`Music.TRACKS` keys and file paths)
  - the tracks' `music_track` values
  - `GrandPrix.CUPS` and the `best/<cup id>` keys in `user://grand_prix.cfg`
  - `Roster` driver ids
  - the driver models in `assets/models/characters/`
- **Files that will change at merge time,** in one reviewed step with Rauel's OK:
  - `scripts/menu.gd`: the mode's entry, hidden until unlocked
  - `project.godot`: new input actions for the note lanes
  - save data: a reveal-shown flag, and Soc-Car unlock progress
  - possibly `scripts/edition.gd` and `export_presets.cfg`

  Expect a small merge there. Nothing else in the racing code should be touched.
- **One shared job that helps both:** converting the music from MP3 to Ogg, if it happens, helps the rhythm mode's timing. Keep the same `Music.TRACKS` keys when doing it.

---

## 4. Driver models (for reference)

All twelve drivers plus Mara and Rowan are in `assets/models/characters/`, with `SOURCES.md`. All pass `tools/tests/character_anim_check.gd`. Nothing in the game uses them yet.

Notes for if they ever go into cars (not planned for this game for now):
- **Anthony's wrench grip:** it's built into his own Idle and Walk clips only. The 43 shared clips open his hand. The fix is the CC0 `wrench_grip_controller.gd` from his package, or a BoneAttachment3D with `anthony_wrench.glb`.
- **Stiff clothing:** Olivia's lab coat panels stick out stiffly when she sits, because there's no cloth physics.
- **Facing:** the models face +Z; turn them 180° to sit in a car facing −Z.
