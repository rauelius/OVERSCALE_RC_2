# Open world, job 1: the rough test map (notes)

Built on the branch `open-world`, Oct 14, 2026; merged into main the same night with Rauel's OK, as a test map in the Early Access build. The brief is `design/open-world-handoff.md`.

## How to try it

- **From the Early Access build:** main menu → **Story Mode** (first in the list, since Oct 14 later that night; Rauel: "the open world section should be available by clicking on the 'story mode' from the main menu"). Not in the Demo. The two Settings buttons are gone.
- **In the editor:** open `scenes/openworld/ct_world.tscn` and press F6. It opens the Story Mode map; set the environment variable `OW_SCALE=full` or `short` for the two first test scales.
- **Esc / Start:** back to the menu.

You start on I-91 at Wallingford, heading north. The loading tunnel is just ahead: down a ramp, two turns down, a straight, two turns up, and out onto I-91 again toward Meriden. Driving in loads Meriden in the background. Coming back the other way unloads it.

## The data is real now

Since Oct 14 the map runs on the real USGS heights and Census roads, towns and water, from Rauel's downloads (`assets/openworld/ct/SOURCES.md`; one water file, the north-east corner's, wasn't in them). The sea is set 4 m down (it came out at exactly 0 m).

## Oct 14, second round (Rauel's list)

| He asked | What changed |
|---|---|
| "Cut the distance between cities by 70%" (from full size) | A third scale, **story**: distances 30% of true 1/18, hills at their true 1/18 height (so about 3.3× steeper). Story Mode uses it. Meriden is a true-size core 1,000 m round its centre (Wallingford is about 2.4 km away on this map). `ow_map.gd` `SCALES`. |
| "Widen the roads by at least 2x" | `ROAD_WIDTH` from 9/7/5/6 to 20/15/10/13 (interstate, state route, ramp, street). |
| "The buildings are incompleted" | They were drawn inside out: each block's transform was mirrored (its z axis the wrong way), so the faces facing you were culled. Fixed in `build_town.gd`. Blocks now have windows a storey apart, shop fronts, a cornice and a flat roof (`shaders/openworld/ow_building.gdshader`), and are kept clear of the highways (one stood across the tunnel's exit). |
| "...and don't take any damage" | Breakable buildings, below. |
| "Topography needs trees and mountains" | Trees, below. The mountains are the real ones (the Hanging Hills, Talcott Mountain, the north-west hills), now real data at 3.3× steepness; slopes past about 45° show as bare rock. For taller still, raise `SCALES.story.v`. |
| Story Mode on the main menu | `scripts/menu.gd`; the Settings buttons removed (`settings_menu.gd`). |

### Breakable buildings

- The engine is Rauel's **Constructive Destruction** (its `fracture_structure.gd` and `fracture_chunk.gd` only; no models or sounds), ported to `scripts/openworld/destruction/`: the same energy sharing, support graph and collapse rules, in game units with coarser toy-town sections (40–180 a building), and its own collision layer for rubble.
- `scripts/openworld/ow_wrecks.gd`: the town's blocks stay plain boxes (cheap). When the car hits one hard (the car's own `wall_hit`), that block is swapped for a breakable building of the same size and colour, which takes the hit. Smaller knocks add up.
- Tuning (`ow_wrecks.gd` `ENERGY_K`): a full-speed hit knocks a section or two out of a wall; the second brings a building down (low or tall). Rubble doesn't stop the car (the car shoves it aside) and sinks away a few seconds after it settles; a fallen building is gone until the town loads again.
- Swapping one in costs about 4–15 ms headless here, once, at the moment of the crash.
- `tools/tests/ow_wreck_test.gd` rams a low and a tall block.

### Trees

- `scripts/openworld/ow_trees.gd`: forest patches from a smooth noise "forest map" (more on high ground, less by the shore), scattered on the near ground (within about 1,200 units; half as many from 600) by the chunk builder's worker threads. Clear of roads, the town core and tunnel pads, the sea, lakes and bare rock. More pines up high.
- The ground under the forests is a darker green at every distance, so the woods read from far off too.
- Trunks are solid near the car.
- Meshes: two low-poly broadleaf trees made in code and two Kenney pines (CC0) (`assets/openworld/trees/SOURCES.md`).
- About 8,000 trees on the ground round the car (headless count).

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

## Timed drives

`tools/tests/ow_drive_test.gd` drives the car on autopilot along the shortest highway route, at top speed without boost. "Flat out" is route length ÷ 32.

**Story Mode map, real data (Oct 14):**

| Drive | Route (units) | Flat out | Driven (autopilot) |
|---|---|---|---|
| Meriden → Hartford | 4,169 | 2:10 | 3:22 |
| Meriden → Mystic | 11,788 | 6:08 | 8:16 |
| Greenwich → Thompson (NE corner) | 26,108 | 13:35 | 20:13 |

The autopilot slows for every bend, so a player should land between the two columns.

On the stand-in data (before Oct 14) the full-size drives were 6:09, 25:12 and 44:08, and the ÷10 ones 0:37, 3:43 and 5:37.

**Routes on the real data:** the Census highways meet and cross part way along each other, not only at their ends, so routes now use a second graph with a junction wherever two roads come within 6 units (`ow_routes.gd`, built the first time a route is asked for). The tunnel still follows roads end to end.

**Junctions on the real data** (found by the drives, Oct 14): each road piece's heights are smoothed on their own, so where pieces met or crossed they could be a unit or more apart, and the road surfaces (which were solid) overlapped. A car on the lower one got wedged under the edge of the higher. Two fixes:
- roads now meet at one height at every junction and crossing (`OWRoads.level_junctions`), and highways come to a pad's height across it (Meriden's core);
- the road surfaces are drawn but no longer solid: the car drives on the ground, which is flattened to the roads, a single surface.

The levelling adds about 3 seconds to the Story Mode map's load here (about 4.8 s in all on this slow cloud machine).

## Tests (headless)

- **`ow_world_test.gd`**: drives the car with `OW_SCALE=story|full|short`. Checks the ground is built under the start, the car stays on top of the ground, there are trees, and the world shifts.
- **`ow_wreck_test.gd`**: breakable buildings (no map needed).
- **`ow_tunnel_test.gd`**: in, load, out the far end, Meriden in the world. Passes at all three scales; Meriden loads in about 100–200 ms (story), 400–500 ms (full) on this machine.
- **`ow_drive_test.gd`**: the timed drives above.
- **`ow_shots.gd`** (needs a display): pictures of the road, a high view, the tunnel, Meriden from above, a street in Meriden and the hills.

## Changed outside the open-world folders

- `scripts/menu.gd`: Story Mode first on the main menu (Early Access only). `scripts/settings_menu.gd`: the Open World buttons removed again.
- `scripts/ui/credits.gd`: a "Map data" section crediting USGS and the US Census Bureau.
- `export_presets.cfg`: the two full builds include `assets/openworld/ct/*.json` and `*.zst`. They're plain data files, not Godot resources, so builds would otherwise leave them out. The demo preset is unchanged.

## Not checked

- **Driving it with a controller,** and how it feels.
- **Frame rate on a real PC and in split screen.** Only measured headless here.
- **Breaking buildings with a controller:** whether two full-speed hits is the right toughness.

## Known rough edges

- **Tunnel inside the town core:** on the story and shortened maps, the tunnel comes out inside Meriden's core pad. It works: the tunnel's flat ground wins (since Oct 14 over the town's streets too), its ramps are level for their first few units (the ground's cut in whole grid squares, and one had made a low ceiling at the exit), and street surfaces are cut where the tunnel is.
- **Two sizes of highway in the core:** on the story map Meriden's core is at true size but the highways crossing it are at the map's 30%, so the core has both its own true-size I-91/I-691 streets and the map's.
- **No interchanges:** highways and streets meet at flat crossings.
- **Long rivers** sit at one water height.
