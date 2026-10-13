# Driver cars: sources, licences and handoff notes

Rauel's plan (Oct 13, 2026) is one vehicle per driver. ChatGPT builds each car from its car sheet, `claude/car-sheet-<driver>.md` in the Claude project. The asset session checks each one, prepares it and stores it here. The code session puts it into the game, with Rauel's OK. **In the game (Oct 13, for Rauel to test):** each car replaces that driver's "Car" slot in `Garage.CARS`, keeping the same id and paints: `amelia_car` is the Bee Mobile (light), `anthony_car` is the Fix-n-Go and `casandra_car` is the Shot Caller, `chase_car` is the Silver Striker, and `samantha_car` is the Velvet Assassin (all four changed from light to medium, Rauel's call), `noah_car` is the Bungler, `olivia_car` is the Faxduntkare and `snakes_car` is the Sneak Trick (all three changed from light to heavy). The folder is in the builds. Concept art is in `design/concepts/cars/`.

## How each car is prepared

The source GLB, the .blend and ChatGPT's renders stay in Rauel's package. The GLB here has been through:

1. **`tools/vehicles/prepare_vehicle.py`**, which matches the roster-car layout that `RCRig` and `RCCar._apply_model` expect:
   - it removes a single wrapper root, so the parts sit at the top of the scene
   - it takes the model's own wheels out of `Hub_FL/FR/RL/RR` and sets each hub's scale to that wheel's radius
   - it drops parts the RC rig already builds (`--drop`)
   - it scales the car to the game's length of 1, rescaling the translation keys of any animated top-level part, such as a sliding door. RCRig works in car lengths, so a car built in metres must be scaled.

   Meshes, materials, shape keys, extras and animations are otherwise unchanged. Wheel meshes that are no longer used stay in the file's data but aren't in the scene.
2. **The `.import` file**, which sets:
   - `nodes/use_name_suffixes=false` and `nodes/use_node_type_suffixes=false`. With them on, Godot turns `Steering_Wheel` (anything ending in "_Wheel") into a VehicleWheel3D.
   - `import_script/path="res://tools/vehicles/vehicle_post_import.gd"`. Godot gives every clip a track for every animated node, so playing `Door_L_Open` would snap an open hood shut. The script keeps only each clip's own part.

   **Copy these settings to every new car's `.import`.**
3. **A render on the real RC car** with `tools/tests/vehicle_shot.gd`: the RC chassis and tyres, each garage paint, everything opened, all dents at full.
4. **When it goes in the garage:** point the driver's `<id>_car` line in `scripts/garage.gd` at it, with its name and class, then redo its menu picture with `xvfb-run godot --path . --script res://tools/car_thumbs.gd -- <id>_car`, and add it to the credits.

**One car per driver (Rauel, Oct 13):** `Roster` lists only each driver's `<id>_car`. The `<id>_truck` entries stay in `Garage.CARS`, unused, so saved indexes still work, and a saved truck now starts on the driver's car. Until a driver's new car arrives, their slot keeps its old RC car model and light class.

The shared damage shaders in `damage/` come from ChatGPT's Amelia package and are CC0. They're for reference when the Battlesville damage job is done:
- `paint_damage.gdshader` blends the car's `*_Paint_Damage.png` mask into primer and bare metal
- `glass_cracks.gdshader` lays `*_Glass_Cracked.png` over the windows

## Cars

| File | Car | Source | Licence |
|---|---|---|---|
| `amelia.glb`, `amelia_Paint_Damage.png`, `amelia_Glass_Cracked.png` | **Bee Mobile**, Amelia's car (name from Rauel's package, "Amelia_Bee_Mobile"; concept `design/concepts/cars/amelia_bee_mobile.png`) | Made for Rauel by ChatGPT (Oct 13, 2026) from `claude/car-sheet-amelia.md`: an original bee-themed micro pickup, modelled from scratch in Blender. The editable .blend, ChatGPT's own renders and a seated-Amelia fit check are in Rauel's "Amelia_Bee_Mobile_Package.zip". | CC0 1.0 (ChatGPT's original work, released CC0) |
| `anthony.glb`, `anthony_Paint_Damage.png`, `anthony_Glass_Cracked.png` | **Fix-n-Go**, Anthony's muscle workshop van (name from Rauel's package, "anthony-fix-n-go") | Made for Rauel by ChatGPT (Oct 13, 2026) from `claude/car-sheet-anthony.md`, modelled from scratch in Blender. The .blend and renders are in Rauel's "anthony-fix-n-go.zip". | CC0 1.0 |
| `casandra.glb`, `casandra_Paint_Damage.png`, `casandra_Glass_Cracked.png` | **Shot Caller**, Casandra's celestial open-wheel coupé (name from Rauel's package, "Casandra_Shot_Caller") | Made for Rauel by ChatGPT (Oct 13, 2026) from `claude/car-sheet-casandra.md`, modelled from scratch in Blender. The .blend and renders are in Rauel's "Casandra_Shot_Caller_Package.zip". | CC0 1.0 |
| `chase.glb`, `chase_Paint_Damage.png`, `chase_Glass_Cracked.png` | **Silver Striker**, Chase's rally coupé-crossover (name from Rauel's package, "Chase_Silver_Striker") | Made for Rauel by ChatGPT (Oct 13, 2026) from `claude/car-sheet-chase.md`, modelled from scratch in Blender. The .blend and renders are in Rauel's "Chase_Silver_Striker_Package.zip". | CC0 1.0 |
| `noah.glb`, `noah_Paint_Damage.png`, `noah_Glass_Cracked.png` | **Bungler**, Noah's puffy monster step van (name from Rauel's package, "Noah_Bungler") | Made for Rauel by ChatGPT (Oct 13, 2026) from `claude/car-sheet-noah.md`, modelled from scratch in Blender. The .blend and renders are in Rauel's "Noah_Bungler_Package.zip". | CC0 1.0 |
| `olivia.glb`, `olivia_Paint_Damage.png`, `olivia_Glass_Cracked.png` | **Faxduntkare**, Olivia's electric cab-over monster truck with a Tesla coil (name from Rauel's package, "Olivia_Faxduntkare") | Made for Rauel by ChatGPT (Oct 13, 2026) from `claude/car-sheet-olivia.md`, modelled from scratch in Blender. The .blend and renders are in Rauel's "Olivia_Faxduntkare_Package.zip". | CC0 1.0 |
| `samantha.glb`, `samantha_Paint_Damage.png`, `samantha_Glass_Cracked.png` | **Velvet Assassin**, Samantha's lifted rear-engine beach coupé (name from Rauel's package, "Samantha_Velvet_Assassin") | Made for Rauel by ChatGPT (Oct 13, 2026) from `claude/car-sheet-samantha.md`, modelled from scratch in Blender. The .blend and renders are in Rauel's "Samantha_Velvet_Assassin_Package.zip". | CC0 1.0 |
| `snakes.glb`, `snakes_Paint_Damage.png`, `snakes_Glass_Cracked.png` | **Sneak Trick**, Snakes' weathered 1970s monster van with a cargo-bay V8 (name from Rauel's package, "Snakes_Sneak_Trick") | Made for Rauel by ChatGPT (Oct 13, 2026) from `claude/car-sheet-snakes.md`, modelled from scratch in Blender. The .blend and renders are in Rauel's "Snakes_Sneak_Trick_Package.zip". | CC0 1.0 |

### Bee Mobile (Amelia), notes for the code session

- **Class:** light.
- **Garage paints:** yellow, blue and off-white, as now.
- **Size:** 1.0 long × 0.57 wide × 0.59 tall, front −Z, tyres on y = 0. 23,404 triangles in the scene once the model's wheels and suspension are removed.
- **Prepared with** `--drop "Shock_*,Suspension_Arm_*"`. Those were ChatGPT's own little arms and shocks, hidden behind the RC rig's.
- **Wheels:** the hub scale is 0.119, so RCRig gives it light-class knobby tyres. **Rauel (Oct 13): the tyres are the same for every car, the RC rig's, so model wheels are never used.** ChatGPT's cream-rim toy wheels stay only in Rauel's package.
- **Parts and nodes:**
  - Pivots, all direct children of the root, each with its `<Part>_Open` clip (0.6 s) and `extras` holding `hinge_axis` and `open_angle_deg`: `Door_L`, `Door_R` (Y, 65°), `Hood` (X, 70°), `Trunk` (the striped bed lid, X, 80°).
  - Breakable nodes: `Bumper_F`, `Bumper_R`, `Mirror_L/R`, `Antenna_L/R`, `Wings`, `Hitch`.
  - Lights: `Headlight_L/R`, with `*_Housing` and `*_Chrome_Rim` behind them.
  - Seats and steering: `Seat_Driver` and `Seat_Passenger` (hip points, facing −Z), `Steering_Wheel` with `Hand_L/R_Target`.
- **Dents:**
  - `Main_Body` has `Dent_Front/Rear/Left/Right/Top`.
  - `Door_L_Panel`, `Door_R_Panel`, `Hood_Shell`, `Bee_Striped_Trunk_Lid`, `Bumper_F` and `Bumper_R` each have `Dent`.
- **Materials:** Paint, Stripe, Trim, Chrome, Interior, Wood, Glass, Engine, Lights, Tail_Lights and Wing. The honeycomb stitches on the seats also use **Paint**, so they follow the body colour.
- **Checked in the game rig (CONFIRMED by render, `tools/tests/vehicle_shot.gd`):** it sits correctly on the RC chassis with light tyres, and the opening clips and dents work.
- **Game support (Oct 13, CONFIRMED by render; drive it with a controller to check the feel):**
  - `RCCar.make_paintable` now recolours every surface named Paint when a model has no `Body` mesh. The roster shells are unchanged.
  - `RCRig` now carries the pivots (doors, hood, trunk, mirrors, antennae, wings, hitch, steering wheel) on its springs, along with the meshes, and points the car's AnimationPlayer at the sprung node so the `*_Open` clips still play.
  - `RCRig` hides its chassis plate (and the bumpers and towers in that mesh) on cars without a `Body` mesh. Rauel chose to hide only the plate and keep the arms, shocks and springs. Looks only: collision is the car's own shape.

### Fix-n-Go (Anthony), notes for the code session

- **Class:** medium (Rauel's decision; the `anthony_car` slot was changed from light to medium on Oct 13). Garage paints: burnt orange, navy and off-white.
- **Size:** built in metres (4.38 m long), scaled by 0.2284 to 1.0 long × 0.49 wide × 0.44 tall (0.52 with the roof rack and spare). Front −Z. 34,352 triangles; no wheels or suspension in the model.
- **Pivots** (direct children; clips 0.6 s, the side door 0.8 s; extras give `hinge_axis` and `open_angle_deg`, or `slide_axis` and `slide_distance`):
  - `Door_L` and `Door_R` (Y, ∓72°)
  - `Side_Door` (slides along Z; its translation keys were rescaled with the car)
  - `Hood` (X, 72°; the supercharger stays on the engine)
  - `Trunk_L` and `Trunk_R` (Y, ∓100°)
- **Breakable nodes:** `Bumper_F`, `Bumper_R`, `Mirror_L/R` (children of the doors, so they open with them), `Blower_Scoop`, `Roof_Rack`, `Side_Pipe_L/R`.
- **Materials:** Paint (orange upper body), Accent (navy lower), Pinstripe, Steel, Chrome, Trim, Glass, Lights, Rear_Lights, Interior, Bench, Workshop, Toolbox, Engine.
- **Checked** in the RC rig with `tools/tests/vehicle_shot.gd` (CONFIRMED by render): paint recolours, the navy and pinstripe stay, every part opens, and the dents work.
- **Legal look:** no all-black paint, no black/grey two-tone with a stripe, no roof spoiler, and no four-lamp nose; it reads as its own design.

### Shot Caller (Casandra), notes for the code session

- **Class:** medium (Rauel confirmed Oct 13; the `casandra_car` slot was changed from light to medium). Garage paints: wine, near-black and plum.
- **Size:** built in metres (4.70 m long), scaled by 0.2128 to 1.0 long × 0.45 wide (with mirrors) × 0.34 to the roof, 0.44 to the top of the crystal ball. Front −Z. 24,622 triangles; no wheels or suspension in the model.
- **Pivots:** `Door_L` and `Door_R` (rear-hinged, Y, ±75°), `Hood` (X, 60°), `Trunk` (the engine cover, X, −70°).
- **Breakable nodes:** `Front_Wing`, `Rear_Wing`, `Bumper_R`, `Orb_Scoop`, `Fin`, `Mirror_L/R` (children of the doors).
- **Materials:** Paint, Accent, Gold, Pinstripe, Trim, Glass, Orb, Orb_Glow, Lights, Interior, Dash, Wood, Engine.
- **Checked** in the RC rig (CONFIRMED by render): paint recolours, the gold and black stay, every part opens, and the dents work. The game's tyres sit outside the sidepods, as the open-wheel design intends.
- **Legal look:** no hexagons, no Y-shaped lights, no scissor doors, no liveries.

### Silver Striker (Chase), notes for the code session

- **Class:** medium (in the game since Oct 13).
- **Garage paints:** dark blue (default changed from royal blue to `Color(0.040, 0.110, 0.330)` on Oct 13, matching Rauel's "dark blue with silver linings"), near-black and off-white.
- **Size:** built in metres (4.62 m long), scaled to 1.0 long × 0.48 wide (with mirrors) × 0.35 to the roof, 0.40 to the top of the goalpost. Front −Z. 27,362 triangles; no wheels or suspension in the model.
- **Pivots** (clips 0.6 s): `Door_L`, `Door_R`, `Door_RL`, `Door_RR` (Y, ±75°), `Hood` (X, 65°; the `Scoop` rides on it), `Trunk` (the hatch, X, −70°).
- **Breakable nodes:** `Bumper_F`, `Bumper_R`, `Mirror_L/R` (children of the front doors), `Scoop`, `Light_Pod`, `Rear_Wing` (the goalpost), `Mudflap_L/R`.
- **Materials:** Paint, Silver, Accent, Trim, Glass, Lights, Interior, Blue_Stitch, Football, Engine.
- **Checked** in the RC rig through the garage (CONFIRMED by render): paint recolours and the silver stays; all four doors, the hood and the hatch open; the dents work; it leans in turns.
- **Legal look:** no star-cluster badge, gold wheels, yellow graphics or shield grille; the headlights are its own shape.

### Bungler (Noah), notes for the code session

- **Class:** heavy (Rauel's decision; the `noah_car` slot changed from light to heavy on Oct 13).
- **Garage paints:** bright blue, near-black and off-white, as before.
- **Size:** built in metres (4.91 m long, including the wheelie bar), scaled by 0.2038 to 1.0 long × 0.45 wide × 0.48 to the box roof, 0.61 to the top of the mascot. Front −Z. 35,086 triangles; no wheels or suspension in the model. The hubs are sized for big arches (0.525 m), so RCRig gives it slightly larger tyres than its heavy-class default.
- **Pivots:** `Door_L` and `Door_R` slide back along Z; their translation keys were rescaled with the car. `Hood` (X, 65°), `Trunk_L/R` (rear doors, Y, ∓105°), `Jump_Seat_Hinge` (folding passenger seat, no clip).
- **Breakable nodes:** `Bumper_F`, `Bumper_R`, `Mirror_L/R`, `Ducktail`, `Wheelie_Bar`, `Mascot` (the roof balloon dog).
- **Materials:** Paint, Accent (the white roof), Stripe, Trim, Chrome, Glass, Lights, Balloon, Interior, Cargo, Cargo_Red, Cargo_Blue, Engine.
- **Checked** in the RC rig through the garage (CONFIRMED by render): paint recolours and the roof and stripes stay; the sliding doors, hood and rear doors open; the dents work; it leans in turns.
- **Legal look:** no double-bubble roof, no dot-cluster lights, no yellow body, no lettering.

### Faxduntkare (Olivia), notes for the code session

- **Class:** heavy (Rauel's decision; the `olivia_car` slot changed from light to heavy on Oct 13).
- **Garage paints:** dark metallic silver (default changed from sky blue to `Color(0.560, 0.580, 0.610)` on Oct 13, Rauel's "dark silver" spec; a darker value read as black on this metallic paint), near-black and off-white.
- **Size:** built in metres (4.82 m long), scaled by 0.2074 to 1.0 long × 0.50 wide × 0.62 to the roof, 0.75 to the top of the coil and 0.80 to the tips of the frozen arcs. Front −Z. 30,676 triangles; no wheels or suspension in the model.
- **Monster tyres:** the hubs have scale 0.64 (0.133 car lengths), so RCRig's 1.25 factor gives tyres of about 0.166 car-length radius, bigger than any other car. RCRig keeps the heavy-class tyre width, so they're narrow for a monster truck. CONFIRMED by render. A per-car width setting would be the fix, if Rauel wants it.
- **Pivots** (clips 0.6 s): `Door_L`, `Door_R` (Y, ∓72°), `Hood` (the front service panel, X, −85°), `Trunk` (the tailgate, X, 95°).
- **Breakable nodes:** `Bumper_F`, `Bumper_R`, `Cap_Bank_L/R`, `Stack_L/R`, `Light_Bar`, `Coil` (with `Coil_Top`, whose extras mark it as the arc origin), and mirrors. **Glow** seam strips such as `Door_L_Body_Seam` stay on the body.
- **Materials:** Paint, Glow (one emissive blue for every seam, streak and arc, so it can be pulsed), Accent, Chrome, Copper, Ceramic, Trim, Glass, Lights, Dash, Interior, Engine.
- **Checked** in the RC rig through the garage (CONFIRMED by render): paint recolours and the glow and black frame stay; the doors, service panel and tailgate open; the dents work; it leans in turns.
- **Menu picture:** `tools/car_thumbs.gd` now shrinks tall vehicles to fit (`0.5 / height`), so the coil stays in frame.

### Velvet Assassin (Samantha), notes for the code session

- **Class:** medium (the `samantha_car` slot changed from light to medium on Oct 13).
- **Garage paints:** vivid purple, near-black and off-white, as before.
- **Size:** built in metres (4.08 m long, including the tube bumpers), scaled by 0.2449 to 1.0 long × 0.51 wide (with mirrors) × 0.36 to the roof, 0.48 to the top of the beach gear. Front −Z. 31,094 triangles; no wheels or suspension in the model. The `Tyre` material is only the spare.
- **Pivots** (clips 0.6 s): `Door_L`, `Door_R` (Y, ∓73°), `Hood` (the front lid with the spare, X, 63°), `Trunk` (the engine cover, X, −70°).
- **Breakable nodes:** `Bumper_F`, `Bumper_R`, `Roof_Rack` (with the board, ball and light bar), `Light_Pod`, `Cage`, plus mirrors and the spare.
- **Materials:** Paint, Accent, Decal (the door flowers), Trim, Glass, Lights, Interior, Purple_Seat, Gear, Engine, Tyre.
- **Checked** in the RC rig through the garage (CONFIRMED by render): paint recolours and the black tubes and flowers stay; the doors, front lid and engine cover open; the dents work; it leans in turns.
- **Legal look:** no frog-eye lamps on the fenders, no single fastback curve, no whale tail, no split rear window, no livery.

### Sneak Trick (Snakes), notes for the code session

- **Class:** heavy (Rauel's decision; the `snakes_car` slot changed from light to heavy on Oct 13).
- **Garage paints:** weathered grey, near-black and off-white, as before. The **Rust** and **Mud** decals are separate materials, so they stay when the paint changes.
- **Size:** built in metres (4.69 m long), scaled by 0.2135 to 1.0 long × 0.49 wide (with mirrors) × 0.64 to the roof, 0.75 to the top of the intake stacks. Front −Z. 39,732 triangles; no wheels or suspension in the model.
- **Monster tyres:** the hubs have scale 0.62, like Olivia's truck, so RCRig gives it monster-size tyres at the heavy-class width.
- **Pivots** (clips 0.6 s): `Door_L`, `Door_R` (Y, ∓76°), `Hood` (X, 62°), `Trunk_L`, `Trunk_R` (the loose rear doors, Y, ∓160°).
- **Swinging rear doors** (not wired up yet; needs Rauel's OK):
  - Extras: `free_swing` true, `swing_min_deg` 0, `swing_max_deg` 160.
  - Clip: `Trunk_Swing` loops both doors. The import keeps its Trunk_L and Trunk_R tracks.
  - Two options: the simple one plays that loop while moving. The better one is a small spring on each door in RCRig, driven by acceleration and bumps.
- **Breakable nodes:** `Bumper_F`, `Bumper_R`, `Stacks`, `Side_Pipe_L/R`, `Spoiler`, the mirrors and the snake ornament.
- **Materials:** Paint, Rust, Mud, Trim, Chrome, Glass, Lights, Interior, Dash, Engine.
- **Checked** in the RC rig through the garage (CONFIRMED by render): paint recolours and the rust and mud stay; the doors, hood and both rear doors open; the dents work; it leans in turns.
- **Legal look:** no mystery-van or flower-power paint, no flames or skulls, no maker's grille or badge.
