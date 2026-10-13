# Driver cars: sources, licences and handoff notes

Rauel's plan (Oct 13, 2026) is one vehicle per driver. ChatGPT builds each car from its car sheet, `claude/car-sheet-<driver>.md` in the Claude project. The asset session checks each one, prepares it and stores it here. The code session puts it into the game, with Rauel's OK. Nothing in the game loads these yet, and the folder is left out of every export preset until it does. Concept art is in `design/concepts/cars/`.

## How each car is prepared

The source GLB, the .blend and ChatGPT's renders stay in Rauel's package. The GLB here has been through:

1. **`tools/vehicles/prepare_vehicle.py`**, which matches the roster-car layout that `RCRig` and `RCCar._apply_model` expect:
   - it removes a single wrapper root, so the parts sit at the top of the scene
   - it takes the model's own wheels out of `Hub_FL/FR/RL/RR` and sets each hub's scale to that wheel's radius
   - it drops parts the RC rig already builds (`--drop`)

   Meshes, materials, shape keys, extras and animations are otherwise unchanged. Wheel meshes that are no longer used stay in the file's data but aren't in the scene.
2. **The `.import` file**, which sets:
   - `nodes/use_name_suffixes=false` and `nodes/use_node_type_suffixes=false`. With them on, Godot turns `Steering_Wheel` (anything ending in "_Wheel") into a VehicleWheel3D.
   - `import_script/path="res://tools/vehicles/vehicle_post_import.gd"`. Godot gives every clip a track for every animated node, so playing `Door_L_Open` would snap an open hood shut. The script keeps only each clip's own part.

   **Copy these settings to every new car's `.import`.**
3. **A render on the real RC car** with `tools/tests/vehicle_shot.gd`: the RC chassis and tyres, each garage paint, everything opened, all dents at full.

The shared damage shaders in `damage/` come from ChatGPT's Amelia package and are CC0. They're for reference when the Battlesville damage job is done:
- `paint_damage.gdshader` blends the car's `*_Paint_Damage.png` mask into primer and bare metal
- `glass_cracks.gdshader` lays `*_Glass_Cracked.png` over the windows

## Cars

| File | Car | Source | Licence |
|---|---|---|---|
| `amelia.glb`, `amelia_Paint_Damage.png`, `amelia_Glass_Cracked.png` | **Bee Mobile**, Amelia's car (name from Rauel's package, "Amelia_Bee_Mobile"; concept `design/concepts/cars/amelia_bee_mobile.png`) | Made for Rauel by ChatGPT (Oct 13, 2026) from `claude/car-sheet-amelia.md`: an original bee-themed micro pickup, modelled from scratch in Blender. The editable .blend, ChatGPT's own renders and a seated-Amelia fit check are in Rauel's "Amelia_Bee_Mobile_Package.zip". | CC0 1.0 (ChatGPT's original work, released CC0) |

### Bee Mobile (Amelia), notes for the code session

- **Class:** light.
- **Garage paints:** yellow, blue and off-white, as now.
- **Size:** 1.0 long × 0.57 wide × 0.59 tall, front −Z, tyres on y = 0. 23,404 triangles in the scene once the model's wheels and suspension are removed.
- **Prepared with** `--drop "Shock_*,Suspension_Arm_*"`. Those were ChatGPT's own little arms and shocks, hidden behind the RC rig's.
- **Wheels:** the hub scale is 0.119, so RCRig gives it light-class knobby tyres. ChatGPT also modelled toy wheels with cream rims and yellow hubcaps, as in the concept. They're in Rauel's package, not used here. Using them instead of RCRig's tyres would be a rig change and a look decision for Rauel.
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
- **Paint doesn't change yet (CONFIRMED by render):** recolouring changes only the rig's rims. `RCCar.make_paintable` looks for one mesh named `Body`, but this car's Paint is on `Main_Body`, the doors, hood, lid and seat stitches. To fix it, recolour every surface whose material is named `Paint`, on every mesh. This applies to every new car.
- **Bodies don't ride the springs yet:** RCRig moves only top-level MeshInstance3Ds onto its sprung node. The `Door_*`, `Hood`, `Trunk`, `Mirror_*`, `Antenna_*`, `Wings`, `Hitch` and `Steering_Wheel` nodes stay on the unsprung model, so they wouldn't lean or bounce with the body.
- **Chassis plate:** the RC rig's own chassis plate shows a little under the front and rear bumpers in low views. This is the same as the existing roster cars; it isn't from the model.
