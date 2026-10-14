# Open-world map data: sources

The Story Mode test map's Connecticut (branch `open-world`, job 1, Oct 14, 2026). Made by `tools/openworld/build_ct_data.py` from public-domain US government data. Credited in the game credits ("Map data").

**Status:** real data since Oct 14, 2026 (`meta.json` says `"synthetic": false`), built from the files Rauel downloaded (his All_of_it.zip). One file wasn't in it: `tl_2024_09150_areawater` (the Northeastern planning region's lakes and rivers), so that corner has no lakes yet. To rebuild (after new downloads):

```
python3 -I tools/openworld/build_ct_data.py FOLDER_WITH_THE_DOWNLOADS
godot --headless --path . -s res://tools/openworld/build_town.gd
```

The second step rebuilds Meriden's scenes (`scenes/openworld/meriden_story.scn`, `meriden_full.scn` and `meriden_short.scn`) from the new streets. `--synthetic` makes the old made-up stand-in instead (hills, a coast, real town centres, straight-ish "highways"), for working without the downloads.

## Sources (all public domain)

| What | Source | Licence |
|---|---|---|
| Ground heights | **USGS 3D Elevation Program (3DEP)**, 1 arc-second DEM tiles `USGS_1_n42w074`, `n42w073`, `n42w072`, `n41w074` (prd-tnm.s3.amazonaws.com/StagedProducts/Elevation/1/TIFF/current/) | Public domain (US government work). Credit: U.S. Geological Survey. |
| Highways and state routes | **US Census Bureau TIGER/Line Shapefiles 2024**, `tl_2024_09_prisecroads` | Public domain (US government work). Credit: U.S. Census Bureau. |
| Towns | TIGER/Line 2024 `tl_2024_09_cousub` (county subdivisions: Connecticut's towns) | As above |
| Meriden's streets | TIGER/Line 2024 `tl_2024_09170_roads` (South Central Connecticut Planning Region, all roads) | As above |
| Lakes, rivers, the Sound | TIGER/Line 2024 `tl_2024_09110_areawater` to `tl_2024_09190_areawater` (the nine planning regions) | As above |

OpenStreetMap was **not** used: it's ODbL, which isn't on Rauel's licence list.

## The files

- `meta.json`: the height grid's layout (origin, 45 m spacing, size), the projection, the sources, and the `synthetic` flag.
- `heights.zst`: the height grid as int16 quarter-metres, row by row from the north edge, zstd-compressed. Godot reads it with `PackedByteArray.decompress`.
- `roads.json`, `towns.json`, `water.json`, `meriden.json`: lines and outlines in metres from the middle of the state. Projection UTM 18N; x east, z south.

The game reads them with `scripts/openworld/ow_map.gd`. They're not Godot resources, so the two full build presets list them in `include_filter` (`export_presets.cfg`).
