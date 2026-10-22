# City kit (Oct 22, 2026)

| Files | Source | Licence / notes |
|---|---|---|
| `Building_Small_1`, `Building_Medium_2_001`, `Building_Large_2` (.gltf, .bin) and their `T_*.png` textures | Quaternius, *Downtown City Megakit* (Rauel's itch.io download; `rauelius/mega_assets` 3d/quaternius-downtown-city-megakit, "glTF (Godot)" export) | CC0 (`LICENSE_Quaternius.txt`). Textures halved to 1024 px. Credited anyway in the game's credits. |
| `*.res` | Made from the glTFs by `tools/city_kit/make_city_kit.gd` | The kit keeps weathering masks in vertex colour, which Godot would paint on as red smears: switched off in these copies. |

Used by `tools/build_i84_waterbury.gd` (the downtown streets): the model up close, a plain box of the same size from 170 m, and an inset box casting the shadow.
