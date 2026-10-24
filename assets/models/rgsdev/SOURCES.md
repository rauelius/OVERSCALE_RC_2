# Rgsdev vehicles: source and licence

| Files | Source | Licence |
|---|---|---|
| `bus`, `semi`, `firetruck`, `ambulance`, `police` (`.scn` with turning wheels, `_static.res` as one mesh); `muscle`, `muscle2`, `sports`, `roadster`, `sedan` (`_static.res` only) | "Low Poly Vehicles" by Raphael Gonçalves (Rgsdev), from Rauel's asset archive `rauelius/mega_assets` (`3d/rgsdev-low-poly-vehicles`, its License.txt) | CC0, no credit needed (thanked in the credits) |

Made by `tools/rgsdev/make_rgsdev.gd` from the pack's FBX files (turned to face -Z, materials rebuilt from its named colours). Used for traffic lorries and the Berlin coach (`scripts/traffic_look.gd`), Waterbury's fire engines, the hospital's ambulance (`_rgs_vehicle` in `tools/track_kit.gd`) the Basher career cop cars (`scripts/stunt/career_prop.gd`) the parked cars in the Meriden Square Mall garage (`_parked_model` in `tools/build_basher_mall.gd`), and the drivable-hood cars in Battlesville's Daffodil Festival and Groton Trailer Park (`_sedan_model` in `tools/arena_kit.gd`).

`sedan_paintable.res` (Oct 23): the sedan with its grey body taking each car's colour from a MultiMesh, made by `tools/rgsdev/make_paintable.gd`; the parked cars with roof racks in Basher Park's Orange Oval, East Haven, Mark Twain Manor and Cheshire Circuit lots (`_rgs_car` in `tools/arena_kit.gd`; the other parked models there are `muscle`, `muscle2`, `sports`, `roadster`).
