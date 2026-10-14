# Car models: sources

## Still in play until their new driver cars arrive (`roster/`)
`vincenzo_car.glb`, `wilson_car.glb`: models of **Rauel Crespo's own RC cars**, made to the game's shell spec (one `Body` mesh, `Hub_FL/FR/RL/RR` markers, a `Paint` material, length 1 along −Z) and delivered Oct 10–11, 2026 (commits b7c6983, 3f070e7). The RC chassis, suspension and wheels are built in code by `scripts/rc_rig.gd`. Each is replaced by its driver's new car from `assets/models/vehicles/` (see SOURCES.md there) when it arrives; remove it from here then. (Tabitha's and Tyrone's went on Oct 14, replaced by the Silent Knight and the Childish Typhoon; they're in the git history.)

**To confirm with Rauel:** who made these models (his modeler by name, or an AI tool), for the credits and the AI disclosure.

## Removed (Oct 13, 2026, Rauel: one car per driver)
The 24 old roster shells, the four classics (Slice Runner, Coda Highspirit, Bolla Coveil, Sirius Venom), every driver's truck, the old cars of the eight drivers whose new car is in, and their garage card pictures. Rauel has them as `Pocket_Racing_Old_Cars.zip`; they're also in the git history before the commit "Remove the old cars". The scenes' placeholder car model (`scenes/car.tscn` and the track scenes, always replaced by the player's car when a race loads) is now the Bee Mobile.
