# Falcon Field models

| File | Source | Licence |
|---|---|---|
| `aegis_air_fortress.glb`, `aegis_collision_layout.json` | "Aegis Air Fortress", an original design made for Rauel by ChatGPT (Oct 12, 2026), with no outside geometry according to its README. The editable .blend is in Rauel's "Aegis_AirFortress_Package.zip". | Rauel's own |

`tools/build_falcon_field.gd` places it as the first drone, recolours it to Falcon Field's palette, and builds its collision from the layout file (skipping its roadway box, because the track's own road runs through).
