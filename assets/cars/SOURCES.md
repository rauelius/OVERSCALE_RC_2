# Car models: sources

## In play: each driver's Car and Truck (`roster/<driver>_car.glb`, `roster/<driver>_truck.glb`)
Models of **Rauel Crespo's own RC cars**, made to the game's shell spec
(one `Body` mesh, `Hub_FL/FR/RL/RR` markers, a `Paint` material, length 1
along −Z) and delivered Oct 10–11, 2026 (commits 5cd4d9e, a38c97d,
b7c6983, 3f070e7). `roster/snakes_*_paint_wear.png` are their rust textures.
The RC chassis, suspension and wheels are built in code by
`scripts/rc_rig.gd`.

**To confirm with Rauel:** who made the models (his modeler by name, or an
AI tool such as Tripo/Meshy/ChatGPT), for the credits and the AI
disclosure.

## Not in play (bonus, still in the build)
- `roster/` the 24 older roster shells (aes_suvern … venoms_strike): Rauel's
  painted RC shells (Oct 6–7), cleaned by him in Blender. Flagged
  `"bonus": true` in `Garage.CARS`.
- The four classics (`slice_runner`, `coda_highspirit`, `bolla_coveil`,
  `sirius_venom`): converted Oct 3 by `tools/convert_car.py` from Rauel's
  models (the Slice Runner from his Tripo image-to-3D export). The plan
  notes three of them closely resemble real production cars.

Because the export takes all resources, these unused models ship in both
builds. Leaving them out (an `exclude_filter` entry) would trim the build
and drop the look-alike question; ask Rauel first.
