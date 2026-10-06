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
