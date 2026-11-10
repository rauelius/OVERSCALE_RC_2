# Driver cars: sources, licences and handoff notes

Rauel's plan (Oct 13, 2026) is one vehicle per driver. ChatGPT builds each car from its car sheet, `claude/car-sheet-<driver>.md` in the Claude project. The asset session checks each one, prepares it and stores it here. The code session puts it into the game, with Rauel's OK. **In the game (Oct 13, for Rauel to test):** each car replaces that driver's "Car" slot in `Garage.CARS`, keeping the same id and paints: `amelia_car` is the Bee Mobile (light), `anthony_car` is the Fix-n-Go and `casandra_car` is the Shot Caller, `chase_car` is the Silver Striker, and `samantha_car` is the Velvet Assassin (all four changed from light to medium, Rauel's call), `noah_car` is the Bungler, `olivia_car` is the Faxduntkare and `snakes_car` is the Sneak Trick (all three changed from light to heavy). `tabitha_car` is the Silent Knight (medium, from Oct 14). `tyrone_car` is the Childish Typhoon (heavy, Rauel's call, Oct 14). `vincenzo_car` is the Top Dollar (light) and `wilson_car` the Olfuddud (medium), Rauel's calls, Oct 14. Every driver now has their new car. The folder is in the builds. Concept art is in `design/concepts/cars/`.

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

   **Tyre size and spacing:** `RCRig` makes each tyre 1.25 times its hub's scale, or the class tyre if that's bigger, so a hub should mark the wheel arch, not the tyre. It sets the wheels out from the body's width **at wheel height** (up to the arch tops), so mirrors and roof parts no longer push them out past the flares (Oct 14, `RCRig.band_half_width`).
4. **When it goes in the garage:** point the driver's `<id>_car` line in `scripts/garage.gd` at it, with its name and class, then redo its menu picture with `xvfb-run godot --path . --script res://tools/car_thumbs.gd -- <id>_car`, and add it to the credits.

**One car per driver (Rauel, Oct 13):** `Roster` lists only each driver's `<id>_car`. The `<id>_truck` entries stay in `Garage.CARS`, unused, so saved indexes still work, and a saved truck now starts on the driver's car. Until a driver's new car arrives, their slot keeps its old RC car model and light class.

The shared damage shaders in `damage/` come from ChatGPT's Amelia package and are CC0. They're for reference when the Battlesville damage job is done:
- `paint_damage.gdshader` blends the car's `*_Paint_Damage.png` mask into primer and bare metal
- `glass_cracks.gdshader` lays `*_Glass_Cracked.png` over the windows

## Cars

| File | Car | Source | Licence |
|---|---|---|---|
| `amelia.glb`, `amelia_Paint_Damage.png`, `amelia_Glass_Cracked.png` | **Bee Mobile**, Amelia's car (name from Rauel's package, "Amelia_Bee_Mobile"; concept `design/concepts/cars/amelia_bee_mobile.png`) | Second version, delivered by Rauel Oct 13, 2026 (replaces the first, which is in the git history): an original bee-themed micro pickup with big fender arches, modelled from scratch in Blender 4.5 from `claude/car-sheet-amelia.md` and the concept. Made with ChatGPT like the other driver cars (assumed from the package; **confirm with Rauel**). No wheels, driver or lettering in the model. The editable .blend, renders and build scripts are in Rauel's "Amelia_Bee_Mobile_Package.zip". | CC0 1.0 (the package README dedicates the model, textures and build code to CC0; the concept art it copies is Rauel's and isn't covered) |
| `anthony.glb`, `anthony_Paint_Damage.png`, `anthony_Glass_Cracked.png` | **Fix-n-Go**, Anthony's muscle workshop van (name from Rauel's package, "Anthony_Fix_n_Go"; concept `design/concepts/cars/anthony_fix_n_go.png`) | Second version, delivered by Rauel Oct 13, 2026 (replaces the first, which is in the git history): modelled from scratch in Blender 4.5 from `claude/car-sheet-anthony.md` and the concept, by the same maker as the new Bee Mobile (ChatGPT, assumed; **confirm with Rauel**). No wheels, driver, badges or lettering. The .blend, renders and build scripts are in Rauel's "Anthony_Fix_n_Go_Package.zip". | CC0 1.0 (the package README dedicates the model, textures and build code to CC0; the concept art it copies is Rauel's and isn't covered) |
| `casandra.glb` | **Shot Caller**, Casandra's celestial open-wheel hypercar (concept `design/concepts/cars/casandra_shot_caller.png`) | Second version, Oct 13, 2026 (replaces ChatGPT's first, which is in the git history). Maker: **Claude (Anthropic), from Rauel Crespo's concept**. Modelled from scratch in Blender 5.2 by Python build scripts, from the concept and `design/car-remake-directions.md`; no third-party assets. No wheels, driver, damage, badges or lettering. The .blend, the concept side-by-side sheet, a README and the build scripts are in "Casandra_ShotCaller_package.zip". | CC0 1.0 (the model and build scripts; the concept art it copies is Rauel's and isn't covered) |
| `chase.glb`, `chase_Grille_Mesh.png` | **Silver Striker**, Chase's rally coupé-crossover (concept `design/concepts/cars/chase_silver_striker.png`) | Second version, Oct 13, 2026 (replaces ChatGPT's first, which is in the git history). Maker: **Claude (Anthropic), from Rauel Crespo's concept**. Modelled from scratch in Blender 5.2 by Python build scripts, from the concept and `design/car-remake-directions.md`; `chase_Grille_Mesh.png` is the grille's hex-mesh tile, made by the same scripts and extracted from the GLB on import. No third-party assets. No wheels, driver, damage, badges or lettering. The .blend, the concept side-by-side sheet, a README and the build scripts are in "Chase_SilverStriker_package.zip". | CC0 1.0 (the model, texture and build scripts; the concept art it copies is Rauel's and isn't covered) |
| `noah.glb`, `noah_Stripe.png`, `noah_Grille_Mesh.png` | **Bungler**, Noah's puffy sports step van (concept `design/concepts/cars/noah_bungler.png`) | Second version, Oct 14, 2026 (replaces ChatGPT's first, which is in the git history). Maker: **Claude (Anthropic), from Rauel Crespo's concept**. Modelled from scratch in Blender 5.2 by Python build scripts; `noah_Stripe.png` (the tricolour side stripe) and `noah_Grille_Mesh.png` (the grille's mesh tile) are made by the same scripts and extracted from the GLB on import. No third-party assets. No wheels, driver, damage, badges or lettering. The roof balloon dog and the wheelie bar are left out at Rauel's request. The .blend, the concept side-by-side sheets, a README and the build scripts are in "Noah_Van_package.zip". | CC0 1.0 (the model, textures and build scripts; the concept art it copies is Rauel's and isn't covered) |
| `olivia.glb`, `olivia_Gunmetal_Roughness.png` | **Faxduntkare**, Olivia's electric cab-over monster truck with a Tesla coil (concept `design/concepts/cars/olivia_faxduntkare.png`) | Second version, Oct 14, 2026 (replaces the first, which is in the git history). Maker: **ChatGPT, from Rauel Crespo's concept** (confirmed by Rauel, Oct 14). Modelled from scratch in Blender; `olivia_Gunmetal_Roughness.png` is the paint's original roughness texture, extracted from the GLB on import. No third-party assets. No wheels, driver, damage, badges or lettering. The .blend, the concept comparison sheet, a README and the build scripts are in "Olivia_Faxduntkare_Package.zip". | CC0 1.0 (the model, texture and build scripts; the concept art it copies is Rauel's and isn't covered) |
| `samantha.glb`, `samantha_Flowers.png` | **Velvet Assassin**, Samantha's lifted rear-engine beach coupé (concept `design/concepts/cars/`) | Second version, Oct 14, 2026 (replaces ChatGPT's first, which is in the git history). Maker: **Claude (Anthropic), from Rauel Crespo's concept**. Modelled from scratch in Blender 5.2 by Python build scripts; `samantha_Flowers.png` (the door hibiscus) is drawn by the same scripts and extracted from the GLB on import. No third-party assets. No wheels, driver, damage, badges or lettering. The .blend, comparison sheets, README and scripts are in "Samantha_VelvetAssassin_package.zip". | CC0 1.0 (the model, texture and build scripts; the concept art is Rauel's and isn't covered) |
| `tabitha.glb`, `tabitha_vinyl_roughness.png`, `tabitha_vinyl_normal.png`, `tabitha_curtain_normal.png` | **Silent Knight**, Tabitha's 1980s turbo-wagon hearse with heart landau bars and a heart casket (name from `claude/car-remake-directions.md`) | First version, Oct 14, 2026 (replaces Rauel's RC car, which is in the git history). Maker: **Claude (Anthropic), from Rauel Crespo's concept** (confirmed by Rauel, Oct 14). Modelled from scratch in Blender 5.2 by Python build scripts; the vinyl and curtain textures are generated by the same scripts (NumPy) and extracted from the GLB on import. No third-party assets. No wheels, driver, damage, badges or lettering. The .blend, comparison sheets, README and scripts are in "Tabitha_Silent_Knight.zip". | CC0 1.0 (the model, textures and build scripts; the concept art is Rauel's and isn't covered) |
| `tyrone.glb`, `tyrone_Purple_Quilt.png` | **Childish Typhoon**, Tyrone's orange-and-purple luxury hyper-SUV with butterfly doors and a primer rear door (name from Rauel's package) | First version, Oct 14, 2026 (replaces Rauel's RC car, which is in the git history). Maker: **ChatGPT, from Rauel Crespo's concept** (confirmed by Rauel, Oct 14), from `claude/car-sheet-tyrone.md`. Modelled from scratch in Blender with the maker's own build scripts; `tyrone_Purple_Quilt.png` is its original seat texture, extracted from the GLB on import. No third-party assets. No wheels, driver, damage, badges or lettering. The .blend, concept comparison sheet, README and scripts are in "Tyrone_Childish_Typhoon_Package.zip". | CC0 1.0 (the model, texture and build scripts; the concept art is Rauel's and isn't covered) |
| `vincenzo.glb`, `vincenzo_grille_normal.png`, `vincenzo_leather_normal.png`, `vincenzo_liner_normal.png` | **Top Dollar**, Vincenzo's scarlet electric roadster with gold trim and a stowed roof panel (name: Rauel, Oct 14) | First version, Oct 14, 2026 (replaces Rauel's RC car, which is in the git history). Maker: **Claude (Anthropic), from Rauel Crespo's concept** (confirmed by Rauel, Oct 14). Modelled from scratch in Blender 5.2 by Python build scripts; the three normal maps are generated by the same scripts (NumPy) and extracted from the GLB on import. No third-party assets. No wheels, driver, damage, badges or lettering. The .blend, comparison sheet, silhouette overlay, README and scripts are in "Vincenzo-funded-chaos.zip". | CC0 1.0 (the model, textures and build scripts; the concept art is Rauel's and isn't covered) |
| `wilson.glb`, `wilson_Wood_Grain.png`, `wilson_Leather_Grain.png`, `wilson_Radiator_Core.png` | **Olfuddud**, Wilson's racing-green brass-era pickup with a sliding steamer trunk (name from Rauel's package) | First version, Oct 14, 2026 (replaces Rauel's RC car, which is in the git history). Maker: **ChatGPT, from Rauel Crespo's concept** (confirmed by Rauel, Oct 14), from `claude/car-sheet-wilson.md`. Modelled from scratch in Blender with the maker's own build scripts; the three textures are its originals, extracted from the GLB on import. No third-party assets. No wheels, driver, damage, badges or lettering. The .blend, concept comparison sheet, README, scripts and a Godot loop helper (not used: the game slides the trunk itself) are in "Wilson_Olfuddud_Package.zip". | CC0 1.0 (the model, textures and build scripts; the concept art is Rauel's and isn't covered) |
| `snakes.glb`, `snakes_Rust.png` | **Sneak Trick**, Snakes' weathered 1970s monster van with a cargo-bay V8 (concept `design/concepts/cars/`) | Second version, Oct 14, 2026 (replaces ChatGPT's first, which is in the git history). Maker: **Claude (Anthropic), from Rauel Crespo's concept**. Modelled from scratch in Blender 5.2 by Python build scripts; the rust texture is procedural. No third-party assets, wheels, driver, badges or lettering. The .blend, comparison sheets, README and scripts are in "Snakes_SneakTrick_package.zip". | CC0 1.0 (the model, texture and build scripts; the concept art is Rauel's and isn't covered) |

### Bee Mobile (Amelia), notes for the code session

Second version (Oct 13, 2026). Rauel: the drivers don't go in the cars, so the seats are only for looks.

- **Class:** light. **Garage paints:** yellow, blue and off-white, as before (the slot is unchanged).
- **Size:** built in metres (3.69 m long), scaled by 0.2708 to 1.0 long × 0.56 wide × 0.69 to the antenna tips. Front −Z; the body sits 0.45 forward and 0.55 back of the origin. 39,164 triangles; no wheels or suspension in the model.
- **Prepared with** `tools/vehicles/prepare_vehicle.py` and no `--drop`. The model's `Body` node is renamed `Main_Body` by the tool (new step): the game reads a node called `Body` as one of the old one-piece shells, which would repaint only that mesh and show the old chassis plate.
- **Wheels:** the hubs mark the fender arches (radius 0.51 m, so scale 0.138 after scaling), so RCRig fills the big arches with tyres larger than the light-class default, about Faxduntkare size. Same RC tyres as every car.
- **Pivots** (direct children; clips 0.6 s; `hinge_axis` extras): `Door_L`, `Door_R`, `Hood`, `Trunk`.
- **Breakable nodes:** `Bumper_F`, `Bumper_R`, `Mirror_±1`, `Antenna_±1`, `Wing_L`, `Wing_R`, `Stinger`, the headlights.
- **Dents:** `Main_Body` has `Dent_Front/Rear/Left/Right/Top`; `Door_L_Panel`, `Door_R_Panel`, `Hood_Panel` and `Trunk_Panel` each have `Dent`.
- **Materials:** Paint, Stripe (the black abdomen bands), Accent, Amber, Chrome, Glass, Interior, Lights, Red, Trim, Wing_Glass.
- **Checked** in the RC rig through the garage with `tools/tests/vehicle_shot.gd`.

### Fix-n-Go (Anthony), notes for the code session

Second version (Oct 13, 2026); no driver goes in it.

- **Class:** medium. **Garage paints:** burnt orange, navy and off-white, as before (the slot is unchanged).
- **Size:** built in metres (4.31 m long), scaled by 0.2322 to 1.0 long × 0.52 wide × 0.53 tall. Front −Z; the van sits 0.53 forward and 0.47 back of the origin. 38,834 triangles; no wheels or suspension in the model.
- **Prepared with** `tools/vehicles/prepare_vehicle.py`, no `--drop`; its `Body` node became `Main_Body` (see the Bee Mobile). The sliding door's translation keys were rescaled with the van.
- **Wheels:** the hubs mark the arches (0.57 m, scale 0.132 after scaling), so RCRig gives it big tyres, about Faxduntkare size.
- **Pivots** (direct children; clips 0.6 s; extras give `hinge_axis` and `open_angle_deg`, or `slide_axis` and `slide_distance`): `Door_L`, `Door_R` (Y, ∓65°), `Hood` (X, 66°; the supercharger stays on the engine), `Rear_Door_L`, `Rear_Door_R` (Y, ∓135°), `Sliding_Door_L` (slides back along Z).
- **Breakable parts:** `Supercharger`, the bumpers, mirrors, fenders, lights, side pipes and roof-rack pieces, and `Roof_Spare`.
- **Dents:** `Main_Body` has `Dent_Front/Rear/Left/Right/Top`; each of the six opening panels has `Dent`.
- **Materials:** Paint (the orange upper body only), Navy, Pinstripe, Chrome, Steel, Trim, Glass, Lights, Amber, Red, Interior, Spare_Rubber, Straps, Pegboard, Workbench, Toolbox_Red, Vice_Blue.
- **Checked** in the RC rig through the garage with `tools/tests/vehicle_shot.gd`.

### Shot Caller (Casandra), notes for the code session

Second version (Oct 13, 2026), made by Claude; no driver goes in it.

- **Class:** medium. **Garage paints:** wine, near-black and plum, as before (the slot is unchanged).
- **Size:** built in metres (4.19 m long, front wing tip to rear wing), scaled by 0.2386 to 1.0 long × 0.40 wide (with mirrors; 0.37 across the body) × 0.28 to the roof, 0.38 to the rear wing tip. Front −Z, centred on its footprint. 28,384 triangles.
- **Prepared with** `tools/vehicles/prepare_vehicle.py --drop "Suspension"`: the model's static gold wishbones were dropped because RCRig builds the arms and shocks. Its `Body` node became `Main_Body`.
- **Wheels:** none in the model. The hubs follow the concept's staggered tyres: arch radius 0.29 m front and 0.345 m rear (scale 0.069 and 0.082 after scaling). The hubs sit just outside the sidepods, so RCRig's tyres stand clear of the body, as the open-wheel concept shows.
- **Pivots** (direct children; clips 0.6 s; extras give `hinge_axis` and `open_angle_deg`): `Door_L`, `Door_R` (rear-hinged, Y, ±70°), `Hood` (hinged at the windscreen, X, 62°), `Trunk` (the engine cover, hinged behind the roof, −X, 52°). Behind them: velvet door cards and black jambs, a black frunk tub, and an engine bay with gold intake trumpets.
- **Other parts** (separate nodes, no damage behaviour): `Wing_F`, `Spoiler`, `Orb`, `Orb_Cradle`, `Mirror_L/R`, `Headlight_L/R`, `TailLight`, `Diffuser`, `Cabin`. No shape keys and no damage textures.
- **Materials:** Paint (the wine body colour only), Trim, Underbody, Intake, Gold, Stripe (the gold pinstripes, stars and crescents, which are geometry), Chrome, Glass, Lights, TailLight, Crystal, Velvet, Interior. No textures.
- **Checked** in the RC rig through the garage with `tools/tests/vehicle_shot.gd` (CONFIRMED by render): all three paints recolour the body while the gold, black and lights stay; the doors, hood and engine cover each open; the car sits on the chassis and leans in the turn. Its turntable reach is below the Fix-n-Go's and the Silver Striker's. Not yet driven with a controller.

### Silver Striker (Chase), notes for the code session

Second version (Oct 13, 2026), made by Claude; no driver goes in it.

- **Class:** medium. **Garage paints:** dark blue, near-black and off-white, as before (the slot is unchanged).
- **Size:** built in metres (4.66 m long, rally lamps to exhausts), scaled by 0.2147 to 1.0 long × 0.49 wide (with mirrors; 0.47 across the arch flares) × 0.44 to the roof, 0.47 to the goalpost top. Front −Z, centred on its footprint. 30,488 triangles (Oct 13 rework: lower sides with tumblehome, a shoulder line and rear haunch, a lower fastback tail, thick riveted Accent flares joined to the sill cladding, bigger headlights with a brow, the goalpost blade, solid silver linings).
- **Prepared with** `tools/vehicles/prepare_vehicle.py`, no `--drop`; its `Body` node became `Main_Body`.
- **Wheels:** none in the model. The hubs mark the arches (radius 0.47 m, scale 0.101 after scaling), so RCRig fills them with tyres a little larger than the medium default.
- **Pivots** (direct children; clips 0.6 s; extras give `hinge_axis` and `open_angle_deg`): `Door_L`, `Door_R`, `Door_RL`, `Door_RR` (front-hinged, Y, ±65°), `Hood` (hinged at the windscreen, X, 60°; the scoop and its silver strakes ride on it), `Trunk` (the hatch, hinged at the roof, −X, 80°; the goalpost wing rides on it). Behind them: dark door cards and black jambs, an engine bay with a turbo block and a silver intercooler, and a cargo tub with two cases.
- **Other parts** (separate nodes, no damage behaviour): `Headlight_L/R`, `TailLight`, `Cabin`. Everything else fixed is part of `Main_Body`. No shape keys and no damage textures.
- **Silver** (stays silver in every garage paint): the shoulder pinstripe from headlight to tail light, the window surrounds, the sill and rocker strips, the mirror caps, the scoop strakes, the lower front panel framing the rally lamps, the front skid plate, the rear diffuser and the goalpost uprights.
- **Materials:** Paint (the dark blue body only), Accent (black cladding and flares), Trim, Silver, Chrome, Grille (hex mesh, `chase_Grille_Mesh.png`), Glass (dark tint), Lights, DRL, Lamp, TailLight, Mudflap, Intake, Underbody, Engine, Interior, Seat, Stitch.
- **Checked** in the RC rig through the garage with `tools/tests/vehicle_shot.gd` (CONFIRMED by render, also from the concept's own camera angles): all three paints recolour the body while the silver, black, red flaps and red tail lights stay; all four doors, the bonnet and the hatch each open; the car sits on the chassis and leans in the turn. Not yet driven with a controller.
- **Legal look:** no star-cluster badge, gold wheels, yellow graphics or shield grille; the headlights are its own shape.

### Bungler (Noah), notes for the code session

Second version (Oct 14, 2026), made by Claude; no driver goes in it.

- **Class:** heavy (Rauel's decision; the `noah_car` slot changed from light to heavy on Oct 13). **Garage paints:** bright blue, near-black and off-white, as before (the slot is unchanged).
- **Size:** built in metres (4.41 m long, bumper to bumper), scaled by 0.2267 to 1.0 long × 0.54 wide (with mirrors) × 0.45 to the roof cap. Front −Z, centred on its footprint. 23,692 triangles.
- **Prepared with** `tools/vehicles/prepare_vehicle.py`, no `--drop`; its `Body` node became `Main_Body`, and the sliding doors' translation keys were rescaled with the car. Then the four hub scales were set to 0.0997 (see Wheels).
- **Wheels:** none in the model. The package's hubs marked the concept's tyre radius (0.55 m), but RCRig makes tyres 1.25 times the hub scale, which gave tyres about 25% bigger than the concept's and a lifted look. So the hub scale was set to 0.44 m (0.0997 after scaling; Oct 14, Rauel's OK), and RCRig gives it the heavy-class tyre, 0.126 car lengths (0.55 m at full size), as in the concept.
- **Pivots** (direct children; clips 0.6 s): `Door_L`, `Door_R` (step out 6 cm, then slide back; extras `slide_axis`, `slide_distance`, `step_out_axis`, `step_out_distance`), `Hood` (hinged at the windscreen, X, 60°), `Trunk_L`, `Trunk_R` (twin rear doors, hinged at the outer edges, Y, 100°). Behind them: door and hood jambs, an engine bay, and a cargo bay with shelves, toolboxes and a box of balloons.
- **Other parts** (separate nodes, no damage behaviour): `Headlight_L/R`, `TailLight`, `Cabin` (seats, dash, steering wheel and the small balloon dog on the dash). Everything else fixed is part of `Main_Body`. No shape keys and no damage textures.
- **Materials:** Paint (the blue body only), Accent (white roof cap), Stripe (`noah_Stripe.png`), Trim, Chrome, Glass, Lights, Lens, TailLight, Amber, Grille (`noah_Grille_Mesh.png`), Balloon, Interior, Seat, Cargo, Engine, Intake, Underbody.
- **Checked** in the RC rig through the garage with `tools/tests/vehicle_shot.gd` (CONFIRMED by render): all three paints recolour the body while the white roof, the stripe, the dark cladding and the lights stay; the sliding doors, hood and rear doors open; it sits on the chassis and leans in the turn. Not yet driven with a controller.
- **Legal look:** no badge, no lettering; the grille and headlights are its own shapes.

### Faxduntkare (Olivia), notes for the code session

Second version (Oct 14, 2026); no driver goes in it.

- **Class:** heavy (Rauel's decision; the `olivia_car` slot changed from light to heavy on Oct 13).
- **Garage paints:** dark metallic silver (`Color(0.560, 0.580, 0.610)`, Rauel's "dark silver" spec; a darker value read as black on this metallic paint), near-black and off-white, as before.
- **Size:** built in metres (3.68 m long), scaled by 0.2718 to 1.0 long × 0.59 wide × 0.67 to the top of the stacks and the frozen arcs. Front −Z. 38,500 triangles.
- **Prepared with** `tools/vehicles/prepare_vehicle.py`, no `--drop`; it folded the wrapper root `Olivia_Faxduntkare` into its children.
- **Monster tyres:** the hubs have scale 0.64 (0.174 car lengths), so RCRig's 1.25 factor gives tyres of about 0.22 car-length radius, the biggest in the game, at the heavy-class width. CONFIRMED by render. A per-car width setting would be the fix, if Rauel wants wider ones.
- **Its own frame and springs:** the black frame and the glowing blue coil springs are modelled in and merged into `Static_Body_Assembly`, so they can't be dropped; RCRig adds its arms and red shocks as well. In the renders they sit together without clashing.
- **Pivots** (direct children; clips 0.6 s; extras `hinge_axis` and `open_angle_deg`): `Door_L`, `Door_R` (Y, ∓68°), `Hood` (the front service panel, X, −104°, with capacitor fittings behind it), `Tailgate` (X, 96°). The old `Trunk` and `Coil_Top` nodes are gone; no game code used them.
- **Other parts:** everything fixed is in `Static_Body_Assembly`, plus `Static_Glass`. No shape keys, breakable nodes or damage textures.
- **Materials:** Paint (the gunmetal body, cab, doors, bed, tailgate and fender lips; roughness `olivia_Gunmetal_Roughness.png`), Electric_Blue (fixed blue emission for the seams and streaks), Arc_Core (the brighter frozen lightning), Copper, Chrome, Trim, Interior, Insulator, Glass, Lights, Red, Seats, Display.
- **Checked** in the RC rig through the garage with `tools/tests/vehicle_shot.gd` (CONFIRMED by render): all three paints recolour the body while the blue glow, copper coil and black frame stay; the doors, service panel and tailgate open; it sits on the chassis and leans in the turn. Not yet driven with a controller.
- **Menu picture:** `tools/car_thumbs.gd` shrinks tall vehicles to fit, so the coil and stacks stay in frame.

### Velvet Assassin (Samantha), notes for the code session

Second version (Oct 14, 2026), by Claude.

- **Class:** medium. **Garage paints:** vivid purple, near-black and off-white, as before (the slot is unchanged).
- **Size:** built in metres (4.29 m long, including the tube bumpers), scaled by 0.2330 to 1.0 long × 0.56 wide (with mirrors) × 0.42 to the top of the ball. Front −Z. 39,718 triangles; no wheels or suspension in the model. The `Tyre` material is only the spare on the front lid.
- **Prepared with** `tools/vehicles/prepare_vehicle.py`, no `--drop` (`Body` renamed `Main_Body`).
- **Wheels:** hubs at the arches (0.373 m, scale 0.087 after scaling): the medium-class tyre.
- **Pivots** (clips 0.6 s): `Door_L`, `Door_R`, `Hood` (the front lid with the spare), `Trunk` (the engine cover).
- **Materials:** Paint (the purple body and mirror caps only), Accent, Purple (fixed: cage, straps, shocks, seat bolsters), Steel, Chrome, Gold, Engine, Trim, Glass, Lights, TailLight, Decal, Tyre, Gear, Gear_Pink, Gear_Blue, Gear_Yellow, Interior, Intake, Underbody.
- **Checked:** in the RC rig through the garage (CONFIRMED by render, Oct 14): the paint recolours the body and mirror caps while the black tubes, purple cage and flowers stay; the doors, front lid (with the spare) and engine cover open; it leans in turns.

### Silent Knight (Tabitha), notes for the code session

First version (Oct 14, 2026), by Claude. It replaces Tabitha's old RC car (`assets/cars/roster/tabitha_car.glb`, removed).

- **Class:** medium (Rauel's call on the car sheet; the slot was light). **Garage paints:** gunmetal grey, near-black and off-white, as before.
- **Size:** built in metres (4.84 m long), scaled by 0.2022 to 1.0 long × 0.36 wide × 0.29 tall. Front −Z. 34,537 triangles; no wheels or suspension in the model.
- **Prepared with** `tools/vehicles/prepare_vehicle.py`, no `--drop` (`Body` renamed `Main_Body`). **Hubs renamed:** the package put "left" at +X; the game's left is −X (the Bee Mobile and the rest), so `Hub_FL`↔`Hub_FR` and `Hub_RL`↔`Hub_RR` were swapped, which keeps the rims facing out. The door pivots keep the package's names; nothing in the game reads which side they're on.
- **Wheels:** hubs at the arches (0.38 m, scale 0.077 after scaling): the medium-class tyre.
- **Pivots** (clips 0.6 s): `Door_L`, `Door_R`, `Hood`, `Trunk` (the side-hinged rear door, with the casket on its roller deck behind it).
- **Materials:** Paint (the gunmetal body only), Vinyl (black rear roof and quarters), Chrome, Trim, Glass, Lights, Amber, TailRed, Accent (the door hearts), Curtain, Casket, Interior, Intercooler, Engine, Underbody.
- **Checked:** in the RC rig through the garage (CONFIRMED by render, Oct 14): the paint recolours the body while the vinyl roof and quarters, hearts and chrome stay; the doors and hood open; the rims face out after the hub swap; it leans in turns. The medium-class tyre is bigger than its arches (which would give 0.096 of a car length), so it stands taller than the package's low hearse stance (the class decides the tyre).

### Sneak Trick (Snakes), notes for the code session

Second version (Oct 14, 2026), made by Claude; no driver goes in it.

- **Class:** heavy. **Garage paints:** weathered grey, near-black and off-white, as before (the slot is unchanged).
- **Weathering:** the rust and swamp mud are permanent, on their own **Rust** material: an alpha-clipped shell 8 mm over the paint (`snakes_Rust.png`, extracted from the GLB on import). They stay on every garage paint. No dent shape keys, breakable nodes or damage textures: the weathered look is its normal look.
- **Size:** built in metres (4.76 m long; 2.44 m wide, 2.92 m across the mirrors; 3.15 m to the stack tops), scaled by 0.2101 to length 1. Front −Z. 37,648 triangles.
- **Prepared with** `tools/vehicles/prepare_vehicle.py`, no `--drop`. Its `Body` became `Main_Body`. **The rear doors were exported part-way open** (a frame of their swing loop); the tool now puts every opening part at the first key of its `_Open` clip, i.e. closed (new step, Oct 14). That also fixed the scale: the open doors had made it measure 5.4 m long.
- **Wheels:** the hubs have scale 0.62 (arch radius in metres), so RCRig gives it monster-size tyres, as on the first version.
- **Pivots** (direct children; clips 0.6 s): `Door_L`, `Door_R` (front-hinged, 76°; the mirrors ride on them), `Hood` (62°), `Trunk_L`, `Trunk_R` (the loose rear doors, 160°).
- **Swinging rear doors** (wired up Oct 14, Rauel's request): RCRig treats every pivot marked `free_swing` as a loose door, swung by the car's acceleration, bumps and the air, between `swing_min_deg` 0 and `swing_max_deg` 160, back to shut when stopped (`tools/tests/swing_doors_test.gd`). The `Trunk_Swing` clip isn't used.
- **Other parts:** `Bumper_F`, `Bumper_R`, `Headlight_L/R` (two snake-eye lamps each), `TailLight`, `Side_Pipe_L/R` (the coiled headers), `Stacks`, `Spoiler`, `Ornament` (the cobra), `Cabin`.
- **Materials:** Paint (the grey body only), Rust, Trim, Chrome, Glass, Lights, Pupil, Grille, TailLight, Amber, Porthole, Ornament, Olive, Interior, Engine, Intake, Underbody.
- **Checked** in the RC rig through the garage (`tools/tests/vehicle_shot.gd`): all three paints with the weathering on top, every part opens, rear doors shut at rest and swinging open on the move, leaning in a turn. A full race as Snakes in it: all six finish.

### Childish Typhoon (Tyrone), notes for the code session

First version (Oct 14, 2026), by ChatGPT. It replaces Tyrone's old RC car (`assets/cars/roster/tyrone_car.glb`, removed).

- **Class:** heavy (Rauel's call, Oct 14; the slot was light). **Garage paints:** bright orange, near-black and off-white, as before. The purple parts (roof, scoops, spoiler, lip, diffuser, spare cover) are a fixed `Accent`, and the grey primer rear door stays grey.
- **Size:** built in metres (5.55 m long), scaled by 0.1801 to 1.0 long × 0.50 wide × 0.34 tall. Front −Z. 38,570 triangles; no wheels or suspension in the model.
- **Prepared with** `tools/vehicles/prepare_vehicle.py`, no `--drop` (it folded the wrapper root `Tyrone_Childish_Typhoon`).
- **Wheels:** hubs at the arches (0.56 m, scale 0.101 after scaling), left at −X like the other cars.
- **Pivots** (clips 0.6 s): `Door_L`, `Door_R` (butterfly doors), `Rear_Door_L`, `Rear_Door_R`, `Hood`, `Trunk` (the side-hinged back door with the spare cover).
- **Materials:** Paint, Interior, Accent, Trim, Chrome, Lights, Tail_Lights, Purple_LED, Purple_Quilt, Glass, Primer.
- **Checked:** in the RC rig through the garage (CONFIRMED by render, Oct 14): the paint recolours the orange body while the purple parts, chrome and the primer door stay; the hood, butterfly doors, rear doors and back door open; it leans in turns; heavy-class tyres. It reaches no further from the turntable centre than the Sneak Trick.

### Top Dollar (Vincenzo), notes for the code session

First version (Oct 14, 2026), by Claude. It replaces Vincenzo's old RC car (`assets/cars/roster/vincenzo_car.glb`, removed).

- **Class:** light (Rauel's call, Oct 14; unchanged). **Garage paints:** scarlet, near-black and off-white, as before. The gold stripe and edges, black facets and cream leather stay.
- **Size:** built in metres (4.52 m long), scaled by 0.2215 to 1.0 long × 0.54 wide (with mirrors) × 0.28 tall. Front −Z. 36,434 triangles; no wheels or suspension in the model.
- **Prepared with** `tools/vehicles/prepare_vehicle.py`, no `--drop` (`Body` renamed `Main_Body`).
- **Wheels:** hubs at the arches (0.40 m, scale 0.089 after scaling): the light-class tyre, left at −X.
- **Pivots** (clips 0.6 s): `Door_L`, `Door_R`, `Hood`, `Trunk`. `Roof_Panel` rests stowed in the rear tub (it shows when the trunk opens); its extras give a fitted pose over the cockpit, which the game doesn't use. The car is right-hand drive, as in the concept.
- **Materials:** Paint, Stripe, Accent, Trim, Grille, Glass, Lights, TailLights, Leather, Interior, Liner, Underbody.
- **Checked:** in the RC rig through the garage (CONFIRMED by render, Oct 14): the paint recolours the scarlet body while the gold, black and cream stay; the doors, front lid and rear deck (with the stowed roof panel) open; it leans in turns.

### Olfuddud (Wilson), notes for the code session

First version (Oct 14, 2026), by ChatGPT. It replaces Wilson's old RC car (`assets/cars/roster/wilson_car.glb`, removed).

- **Class:** medium (Rauel's call, Oct 14; the slot was light). **Garage paints:** racing green, near-black and off-white, as before. The black fenders, brass, wood and gold pinstripe stay.
- **Size:** built in metres (4.56 m long), scaled by 0.2193 to 1.0 long × 0.51 wide × 0.44 tall. Front −Z. 38,998 triangles; no wheels or suspension in the model.
- **Prepared with** `tools/vehicles/prepare_vehicle.py`, no `--drop` (it folded the wrapper root `Wilson_Olfuddud`). The tool now also scales distances in a part's extras (`slide_*`) to car lengths.
- **Wheels:** hubs at the arches (0.57 m, scale 0.125 after scaling): tall brass-era wheels, bigger than the medium-class tyre, left at −X.
- **Pivots** (clips 0.6 s): `Door_L`, `Door_R`, `Hood`, `Tailgate` (drops down, with its chains).
- **Sliding steamer trunk:** `Cargo` with `slide_x_min/max`, `slide_z_min/max` and `max_tilt_deg` in its extras. RCRig slides it about the bed with the car's acceleration (loose cargo, Oct 14, like Snakes' swinging doors): it holds still under gentle driving, slides back on a hard start, sideways in turns and forward under braking, thumps off its limits and rocks a little. Looks only. The package's looping `Cargo_Slide` clip and `CargoLoopImport.gd` aren't used. `tools/tests/cargo_slide_test.gd` checks it.
- **Materials:** Paint, Trim, Brass, Pinstripe, Chrome, Wood, Leather, Glass, Lights, Tail_Lights, Radiator_Core, Interior, Clock_Face.
- **Checked:** in the RC rig through the garage (CONFIRMED by render, Oct 14): the paint recolours the green body while the fenders, brass and wood stay; the doors and bonnet open; it leans in turns, and the trunk slides across the bed in the turn.

## Rauel's new drivers' cars (Oct 29, 2026)

Six cars Rauel made with Tripo AI (paid plan; AI-made, Steam AI disclosure) and sent on Oct 27 (`New_Cars_and_Characters.zip`; originals in Assets3 `overscale-rc/refs/new-cast-oct27/<id>/`). Made game-ready by `tools/cars/tripo_car.py`: the mesh and Tripo's textures unchanged (about 37,000 triangles, 2048 px base colour, metal/rough and normal maps), turned to face -Z, levelled (Tripo tipped them nose-down 1 to 4 degrees), Hub markers found in the arches, and the paint marked in the base colour's alpha (`paint_bake` in the Body's extras is the paint's own colour, so the default paint looks exactly like Tripo's).

| File | Car | Driver | Class (Rauel) | Paint found |
|---|---|---|---|---|
| `thenny.glb` | Six-Seven Xpress | T-Henny | heavy | #23a4e5 sky blue (the rainbow-cat livery stays) |
| `eliza.glb` | Mr. Lumpy | Eliza Viento | heavy_plus (Heavy+) | #53541b olive (the cup, orange stripes and smokestacks stay) |
| `shen.glb` | Blood Hornet | Shen Viento | medium_light | #d50517 red (the black stays) |
| `lucius_jozi.glb` | Silx Strider | Lucius & Jozi Viento | medium_heavy | #a59cac silver |
| `saint_germain.glb` | The Establishment | St. Germain | perfect (wheels and sound as medium; "best at everything" will come from his driver stats) | #7c7587 steel |
| `vice_dean.glb` | Sliver & Road | Vice Dean James Starmer | medium | #a8d801 lime |

Rauel (Oct 27): the brand look-alikes (the livery, the coffee cup, three real-car shapes) stay for now and get fixed before any release.

## Winona White's car, the Brew Bruiser (Nov 3, 2026)

Made by Rauel with Tripo AI (AI-made, Steam AI disclosure); original in Assets3 `overscale-rc/refs/new-cast-nov3/winona/brew_bruiser.glb`. Made game-ready by `tools/cars/tripo_car.py ... paint=0.25,0.6,0.58 hubs=-0.33,0.29,0.06` (`winona.glb`, class medium, paint #407a75 teal). Its skirt hides the wheel arches, so the hubs were placed by hand (the new `hubs=` option) instead of found. Note: the "Summers Brew" sign reads backwards on the right side (Tripo's texture is shared by both sides).

## Mr. E's Rob-E RC and Grey Elwin's StiltPlays (Nov 5, 2026)

Made by Rauel with Tripo AI (AI-made, Steam AI disclosure); originals in Assets3 `overscale-rc/refs/new-cast-nov5/mr_e/rob_e_rc.glb` and `grey/stiltplays.glb`. Made game-ready by `tools/cars/tripo_car.py`:
- `mr_e.glb`: `paint=0.82,0.79,0.72 hubs=-0.29,0.24,0.13` (class heavy, paint bake #f7f8f8).
- `grey.glb`: `paint=0.85,0.06,0.05 hubs=-0.30,0.25,0.10` (class light, paint bake #d7060b).
The hubs were placed by hand from side views (only one arch was found on Rob-E; the pickup's moulded wheels confused the finder), and with hubs by hand the car is no longer tilted by a pitch measured between wrong arches.

## Doctrine (Nov 10, 2026)
Ernesto Viento's car in the Finale (a real, full-size car: `Finale.SCALE` times an RC car). Made by Rauel with Tripo AI (AI-made, Steam AI disclosure); original in Assets3 `overscale-rc/refs/new-cast-nov9/ernesto/doctrine.glb`. Made game-ready by `tools/cars/tripo_car.py`:
- `doctrine.glb`: `paint=0.75,0.76,0.78 lw=0.9` (class "real": road tires in the arches, scripts/rc_rig.gd).
