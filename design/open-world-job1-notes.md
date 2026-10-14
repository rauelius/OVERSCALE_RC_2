# Open world, job 1: the rough test map (notes)

Built on the branch `open-world`, Oct 14, 2026; merged into main the same night with Rauel's OK, as a test map in the Early Access build. The brief is `design/open-world-handoff.md`.

## How to try it

- **From the Early Access build** (since Oct 14, with Rauel's OK): Settings → **Open World (gaps ÷10)** or **Open World (full size)**. Not in the Demo.
- **In the editor:** open `scenes/openworld/ct_world.tscn` and press F6. Set the environment variable `OW_SCALE=full` for the full-size map; it defaults to the shortened one.
- **Esc / Start:** back to the menu.

You start on I-91 at Wallingford, heading north. The loading tunnel is just ahead: down a ramp, two turns down, a straight, two turns up, and out onto I-91 again toward Meriden. Driving in loads Meriden in the background. Coming back the other way unloads it.

## IMPORTANT: the data is a stand-in for now

The Census and USGS download sites can't be reached from the cloud workspace. Until Rauel's downloads are in, the map runs on **made-up stand-in data** with the same layout:
- hills
- a coast
- the real town centres
- straight-ish "highways" between them
- a grid of streets in Meriden

The screen says "SYNTHETIC DATA" in the bottom-left corner. To switch to the real data, see `assets/openworld/ct/SOURCES.md` (two commands). Nothing else changes.

## What's there

| Piece | Where | What it does |
|---|---|---|
| Data pipeline | `tools/openworld/build_ct_data.py` | USGS 3DEP heights and Census TIGER/Line roads, towns and water. Writes `assets/openworld/ct/`. |
| Map | `scripts/openworld/ow_map.gd` | Reads the data and turns it into game units at either scale. |
| Ground | `ow_terrain.gd` | Square chunks built round the car on worker threads. Coarser further out (4 levels of detail); collision only near the car. Holes for the tunnel mouths. |
| Roads | `ow_roads.gd` | Each road's line with a smoothed height profile. Flattens the ground under it; builds the surface (asphalt, edge lines, dashed centre). Also flat pads (a town's core, the tunnel mouths). |
| Water | `ow_water.gd` | The Sound as a sheet at sea level; lakes and rivers from the Census outlines. Rough: a river sits at one height. |
| World | `ow_world.gd`, `scenes/openworld/ct_world.tscn` | The player's car, the chase camera and the race HUD, as on a track. Also the world shift, town names, the drive timer, and a fresh respawn point every second. |
| Tunnel | `ow_tunnel.gd` | The loading tunnel (`ResourceLoader.load_threaded_request`). A gate before the climb out stays shut until the town is in. It never had to close in testing. |
| Town | `ow_town.gd`, `tools/openworld/build_town.gd` | Meriden as a scene per scale: real street lines, and placeholder blocks along them, taller toward the middle. |
| Routes | `ow_routes.gd` | The highway network and shortest routes between places. Used for the timed drives; could serve the NPC challenges later. |

## The two scales (Rauel to choose)

- **Full:** true 1/18 distances. The map is about 75,000 × 57,000 units.
  - To keep the car precise, the world shifts back under it every 2,048 units.
  - Meriden is the whole town: about 6,350 placeholder blocks.
- **Gaps ÷10:**
  - The map is ten times smaller across; hills are a fifth as tall, so slopes are only twice as steep.
  - Roads stay full width.
  - Towns can't shrink ten times (their streets would overlap). So each town becomes a **compact core**: 400 m round its centre, kept at true 1/18 size and set where the town is on the small map, on a flat pad. That's my reading of "shorten the gaps between towns". Rauel to confirm.

**Road widths** are about 1.5–2× true 1/18 (highway 9 units, streets 6), so they drive like the Racing tracks. They're one table in `ow_map.gd` (`ROAD_WIDTH`).

## Timed drives (stand-in routes; redo with the real data)

`tools/tests/ow_drive_test.gd` drives the car on autopilot along the shortest highway route, at top speed without boost. "Flat out" is route length ÷ 32.

| Drive | Full: route | Full: flat out | Full: driven | ÷10: flat out | ÷10: driven |
|---|---|---|---|---|---|
| Meriden → Hartford | 11,812 | 6:09 | 6:09 | 0:36 | 0:37 |
| Meriden → Mystic | 46,762 | 24:21 | 25:12 | 2:51 | 3:43 |
| Greenwich → Thompson (NE corner) | 82,805 | 43:07 | 44:08 | 4:44 | 5:37 |

The brief estimated 7, 19 and 40 minutes at full size. On the shortened map, the tunnel's spirals take a bigger share of the shorter drives.

## Tests (headless)

- **`ow_world_test.gd`**: drives the car with `OW_SCALE=full|short`. Checks the ground is built under the start, the car stays on top of the ground, and the world shifts on the full map.
- **`ow_tunnel_test.gd`**: in, load, out the far end, Meriden in the world. Passes at both scales; Meriden loads in about 20 ms short, about 110 ms full.
- **`ow_drive_test.gd`**: the timed drives above.
- **`ow_shots.gd`** (needs a display): pictures of the road, a high view, the tunnel and Meriden.

## Changed outside the open-world folders

- `scripts/settings_menu.gd`: the two Open World buttons (Early Access and dev builds, not the Demo).
- `scripts/ui/credits.gd`: a "Map data" section crediting USGS and the US Census Bureau.
- `export_presets.cfg`: the two full builds include `assets/openworld/ct/*.json` and `*.zst`. They're plain data files, not Godot resources, so builds would otherwise leave them out. The demo preset is unchanged.

## Not checked

- **Driving it with a controller,** and how it feels.
- **Frame rate on a real PC and in split screen.** Only measured headless here.
- **The real data** (see above).

## Known rough edges

- **Tunnel inside the town core:** on the shortened map, the tunnel comes out inside Meriden's core pad. It works: the tunnel's flat ground wins, and street surfaces are cut where the tunnel is.
- **Highway joins:** each Census highway piece is smoothed separately, so there can be small steps where pieces join.
- **No interchanges:** highways and streets meet at flat crossings.
- **Long rivers** sit at one water height.
