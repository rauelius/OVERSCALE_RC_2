# Putting a driver car into Pocket Racing

For any Claude session that installs a new driver car itself. Written Oct 13, 2026 by the session that installed the Bee Mobile (v2) and the Fix-n-Go (v2). Repo `rauelius/pocket-racing`, branch `main`, Godot 4.7.2. Read `AGENTS.md` in the repo first.

## Before you start

- **Another session also commits to main.** Run `git pull --rebase origin main` before you begin, and `git fetch origin main && git rebase origin/main` again just before you push. The files we both touch are `scripts/garage.gd`, `assets/models/vehicles/SOURCES.md`, `assets/ui/cars/` and `scripts/ui/credits.gd`. Change only the lines for your car.
- **Godot:** a fresh session has no Godot. Download the Linux build of 4.7.2 (`Godot_v4.7.2-stable_linux.x86_64.zip` from the godotengine/godot-builds GitHub releases) and unzip it to `~/bin/godot`. Renders need `xvfb-run` and are slow on the software renderer (a few minutes per set), so run them in the background.
- **Ask Rauel before you change** a car's class (light, medium or heavy), its garage paints or its name. Those are design calls. Otherwise keep what's already in the driver's slot in `scripts/garage.gd`.

## What a car package needs

The last two cars came in this layout. It's all you need:

- A GLB in metres, Y up, front −Z, origin at ground centre.
- `Hub_FL`, `Hub_FR`, `Hub_RL`, `Hub_RR` empties at the wheel centres. Each hub's uniform scale is the wheel-arch radius. The game's RC rig builds the tyres, arms and shocks from these. **No wheels in the model:** every car uses the rig's tyres (Rauel's rule).
- A material named exactly `Paint` on every part the garage paint should recolour. Other colours (stripes, trim, chrome) on other materials.
- Opening parts (doors, hood, trunk...) as **direct children of the root**, each with its own clip named `<Part>_Open` that animates only that part. Extras like `hinge_axis` and `open_angle_deg` are welcome.
- No driver in the car (Rauel: drivers stand beside it in the garage).
- **No damage (Rauel, Oct 13):** the game won't show car damage, so dent shape keys, breakable-part nodes and the `Paint_Damage.png` / `Glass_Cracked.png` textures aren't needed. Packages that still include them are fine; just don't copy the textures.

## Steps

Below, `<driver>` is the driver's id, lower case: `tabitha`, `tyrone`, `vincenzo`, `wilson`, and so on. The garage slot is `<driver>_car`.

1. **Prepare the GLB:**
   ```
   python3 -I tools/vehicles/prepare_vehicle.py PACKAGE/<Name>.glb assets/models/vehicles/<driver>.glb
   ```
   It removes the wrapper root, scales the car to length 1 (the game's unit) including any sliding-part animation keys, keeps the hub scales, and renames a `Body` node to `Main_Body` (the game reads `Body` as an old one-piece shell: only that mesh would take the paint and the old chassis plate would show). Add `--drop "Pattern_*"` to remove parts the RC rig already builds (the model's own shocks or suspension arms). Check the printed size: about 1.0 long, front at −Z.
2. **(No damage textures to copy: car damage is dropped.)**
3. **The import file.** A replaced car keeps its existing `.import`; don't touch it. For a **new** file, copy `assets/models/vehicles/anthony.glb.import` to `<driver>.glb.import`, **delete its `uid=` line**, and replace `anthony.glb` with `<driver>.glb` in it. Godot gives it a fresh uid and paths on import and keeps the two settings that matter:
   - `nodes/use_name_suffixes=false` and `nodes/use_node_type_suffixes=false`. Without them, `Steering_Wheel` becomes a VehicleWheel3D.
   - `import_script/path="res://tools/vehicles/vehicle_post_import.gd"`. Without it, playing `Door_L_Open` snaps every other part shut.

   Then run `~/bin/godot --headless --path . --import`.
4. **Point the garage slot at it.** In `scripts/garage.gd`, change the `model` of the `<driver>_car` line to `res://assets/models/vehicles/<driver>.glb`, and `name` to the car's name. Keep `id`, `paint`, `paints` and `class` unless Rauel says otherwise. Don't add or remove lines: `Roster` (scripts/roster.gd) already lists each driver's `<driver>_car`, and saves store the car by id.
5. **Remove the old car** if this replaces one of the four RC cars still in `assets/cars/roster/` (Tabitha, Tyrone, Vincenzo, Wilson): `git rm assets/cars/roster/<driver>_car.glb assets/cars/roster/<driver>_car.glb.import`. Update `assets/cars/SOURCES.md` (it lists those four) and the "Cars" line in `scripts/ui/credits.gd` (it names them as Rauel's RC cars).
6. **Render it on the RC rig:**
   ```
   GARAGE_ID=<driver>_car DRIVE=1 OUT=/tmp/shots/<driver> \
   xvfb-run -a -s "-screen 0 1600x900x24" ~/bin/godot --path . \
     --rendering-driver vulkan --resolution 900x700 --script res://tools/tests/vehicle_shot.gd
   ```
   It saves front, side, rear, the other two garage paints, everything open, and mid-turn. It also saves a "dents at full" shot; ignore it, since cars no longer carry dents. Look at every picture:
   - **Paint:** the whole body changes with the paint.
   - **Opening parts:** each one opens on its own.
   - **Fit:** the car sits on the chassis and leans with it in the turn.

   A sliding part won't show if it's on the far side: play its clip in a short headless script and check that the node moved.
7. **Menu picture:**
   ```
   xvfb-run -a -s "-screen 0 1600x900x24" ~/bin/godot --path . --script res://tools/car_thumbs.gd -- <driver>_car
   ```
   It writes `assets/ui/cars/<driver>_car.png`.
8. **Garage check.** Drivers stand 0.95 from the turntable centre and never walk closer than 0.9 (`scripts/ui/garage_driver.gd`, `SPOTS` and `MIN_R`). Today every car reaches at most 0.74 from the centre as it turns. If the new car is much bigger, measure how far its meshes reach from the centre (in `GarageBackdrop`, after `show_car`). If it's over about 0.78, tell Rauel before moving the spots. A screenshot of the garage with the driver beside the car is worth sending him.
9. **Write it down** in `assets/models/vehicles/SOURCES.md`:
   - **Cars table:** a row for the files, with the car's name, maker and licence.
   - **Notes section:** class, size and scale, wheels, pivots and clips, materials, and what you checked.

   Follow the Bee Mobile and Fix-n-Go entries.
10. **Credits and AI disclosure.** Both ChatGPT and Claude build the new cars (Rauel, Oct 13), so credit each car to **whichever tool actually made it**, or both if one built it and the other fixed it:
    - Record the maker in that car's `SOURCES.md` row.
    - `scripts/ui/credits.gd` names who made each driver car in two places: the "Cars" section, and a line near the end listing the "Driver car models". Keep both accurate. The simplest form is one line, "Driver car models: ChatGPT and Claude (Anthropic), from Rauel Crespo's concepts", plus the car names.
    - Steam's AI disclosure (`claude/steam-ai-disclosure.md` in the Claude project) already says the cars were made with ChatGPT and Claude.
11. **Test, then commit and push.**
    - Run `~/bin/godot --headless --path . --quit` and make sure nothing fails to parse or load.
    - One commit per car, message like "New <Car Name> for <Driver>", ending with your session's attribution lines.
    - Rebase on main just before you push (see the top).
    - Tell Rauel what you checked, what you couldn't (driving it with a controller), and anything you changed beyond the car.

## Things that went wrong before, so you don't repeat them

- `pkill -f`/`pgrep -f` with a pattern that's also in your own command kills your own shell. Find PIDs with `ps -eo pid,args | awk ...` instead.
- Two rendering Godot runs at once on the software renderer both crawl. Run them one after the other.
- Test scripts run with `-s` can't name classes that need autoloads (Music, Garage...) when the script is parsed. `load()` them at runtime instead.
- Don't commit anything in `.godot/`, renders, or temporary test scripts.
