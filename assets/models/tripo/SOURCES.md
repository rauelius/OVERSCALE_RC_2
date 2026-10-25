# Tripo models (3D models pack 1, Oct 24, 2026)

Made by Rauel Crespo with Tripo (H3.1, image to 3D) from ChatGPT reference
pictures. Tripo's free plan makes them **CC BY 4.0**: the game credits say
"Some 3D models made with Tripo AI". AI-made: include them in the Steam AI
disclosure. Originals (and the check renders): rauelius/Assets3,
`overscale-rc/models/pack-1/`; handoff: project doc
`claude/overscale-rc-3d-models-1.md`.

`game/<name>.scn` are the game-ready copies made by `tools/tripo/make_tripo.gd`
(turned to face -Z, longest side 1; wheels radius 1 round the X axis).

| Model | Used for |
|---|---|
| wheel_light, wheel_medium, wheel_heavy | Every car's wheels, by weight class (`scripts/rc_rig.gd`) |
| shock | The four shocks (`scripts/rc_rig.gd`) |
| missile | Battlesville missile and rear missile |
| homing_rocket | Battlesville homing missile |
| machine_gun | Not used (a roof gun was added on Oct 24 without being asked for, and removed the same day) |
| auto_turret, grasshopper_drone, giant_hammer, black_heart, ghost_missile | Vincenzo's, Samantha's, Tyrone's, Tabitha's and Wilson's specials |
| laptop | Basher Park laptops (`scripts/stunt/ba_pickup_look.gd`) |
| cargo_plane, fuel_truck | Basher Park airport (`tools/build_basher_airport.gd`) |
| chassis, transmitter | Not used yet |
| honey_bee_spare | Not used (Amelia keeps her current bee) |
