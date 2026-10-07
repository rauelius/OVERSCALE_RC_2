# Asset library (not in the game yet)

Art Rauel collected for later use. Everything here is **CC0** (public domain:
free for any use, no credit needed). The folder has a `.gdignore`, so Godot
doesn't import it and it isn't packed into builds. To use something, copy it
into `assets/` first.

| Folder | What | Source | Licence |
|---|---|---|---|
| `polyhaven/` | 51 models and surface materials (props, furniture, pipes, fences, lamps, plants, rocks, walls, floors, roof tiles, a pier, a fort, a fire escape, a factory facade), converted from `.blend` to `.glb` with textures at 1K (WebP) | polyhaven.com | CC0 |
| `hdri/` | 6 indoor HDRIs at 1K (abandoned garage, factory canteen, hall, waterworks; mirrored hall; peppermint powerplant) | polyhaven.com | CC0 |
| `quaternius_stylized_nature/` | Stylized Nature MegaKit, free edition: 68 trees, bushes, grass, flowers, rocks, paths (glTF, textures at 1K) | quaternius.com | CC0 (see `License_Standard.txt`) |
| `kaykit_forest_nature/` | KayKit Forest Nature Pack 1.0: bushes, grass, trees, rocks (glTF) | Kay Lousberg, kaylousberg.com | CC0 (see `License.txt`) |
| `kenney_nature_kit/` | Kenney Nature Kit 2.1: 329 low-poly nature and camp pieces (glTF) | kenney.nl | CC0 (see `License.txt`) |

Notes
- The Poly Haven conversion is `tools/library/convert_polyhaven.py` (needs
  the `bpy` module: `pip install bpy`). It drops geometry-node scatter demos
  and decimates very dense scans to about 200k triangles.
- Credits aren't required, but if any of these end up in the game, add them
  to `assets/sfx/SOURCES.md`'s art section and the README.

## Outdoor skies (Oct 6, from Rauel; Poly Haven, CC0)
2K, re-saved as ZIP-compressed half-float EXR so Godot imports them.
In use: `assets/skies/rural_asphalt_road.exr` (Gillette Castle). The rest are
here for later tracks; copy one to `assets/skies/<name>.exr` (no `_2k`) and
set `LOOK = {"sky": "<name>"}` in the track builder. Sun positions are in
`SKIES` in `tools/track_kit.gd`.

| Sky | Sun | Suits |
|---|---|---|
| rural_asphalt_road | high, warm, puffy clouds | sunny daytime tracks (Gillette Castle) |
| table_mountain_2_puresky | low over the sea | harbour / coast (Captain Kidd, Mystic) |
| umhlanga_sunrise | sunrise over a beach | Hammonasset Beach |
| bambanani_sunset | dramatic sunset clouds | Cheshire Cliffs, Berlin Turnpike |
| victoria_sunset | almost night | Dudleytown |
| rural_evening_road | dusk, clear | Jeremy Swamp Road |
| construction_yard | town, sunny | I-84 Waterbury, Elm City |
| factory_yard | town, overcast-bright | Powder Ridge, Wadsworth |
| small_hangar_02 | indoor hangar | Falcon Field (lighting/reflections) |
| brown_photostudio_02 | indoor studio | garage / menu backdrop |
