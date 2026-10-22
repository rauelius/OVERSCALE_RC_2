# Traffic car models: sources and licences

| Files | Source | Licence | Credit line |
|---|---|---|---|
| `boxtruck.glb`, `coupe.glb`, `hatchback.glb`, `limo.glb`, `muscle.glb`, `police.glb`, `rally.glb`, `sedan.glb`, `suv.glb`, `van.glb`, `wagon.glb` | "Car pack for your traffic" by Nolen_, thingiverse.com/thing:4848083 (one STL of 11 low-poly cars). Split into the 11 cars, made Y-up and front −Z at length 1, given named materials (`Paint`, `Glass`, `Grille`, `Headlights`, `Plate`, `TailLights`, `Trim`; the police car also `Accent`) and `Hub_FL/FR/RL/RR` wheel markers, for Rauel by ChatGPT (Oct 12, 2026; the files and their preview renders are in Rauel's "Models for Pocket Racers/Finished"). | Creative Commons Attribution (CC BY). The download's LICENSE.txt says "licensed under Creative Commons - Attribution" without a version. | Car pack for your traffic by Nolen_ (CC BY) |

Not from here: the yellow school bus is our own, built from boxes in `scripts/traffic_look.gd`; the lorries and the coach are Rgsdev's (`assets/models/rgsdev/`).

Used by `scripts/traffic_look.gd`: moving traffic on I-84 Waterbury and 67 Berlin Turnpike (`scripts/traffic.gd`), Berlin's parked cars and the I-84 garage's parked cars (`_parked_cars` in `tools/track_kit.gd`). Each car is repainted per vehicle (the `Paint` material) and gets simple tyres at its hubs.

**Not used, and why** (Oct 13): the bus files on Rauel's Desktop. "Rolling Bus (stl)" is a flat 3D-print kit (an open box shell and window panels), not an assembled model. "School Bus (stl)" holds `EnregistrementAuto_bus_reseau_mistral` (a French "Mistral network" city bus) and "School Bus 2 (stl)" a 2.2-million-triangle school bus; neither folder has a licence file or a source page, so they stay out until their sources are known.
