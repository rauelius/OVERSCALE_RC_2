# Where the sounds come from

Everything in this folder is generated from scratch by the `tools/make_*.py`
scripts (`make_sfx.py`, `make_castle_sfx.py`, `make_coast_sfx.py`,
`make_arcade_sfx.py`, ...) except the files listed here. Add a line for every outside sound: file, where it came from, and
its license or terms.

| File | Source | Notes |
|---|---|---|
| boost_loop.wav | Kenney *Sci-Fi Sounds* (CC0): thrusterFire_000 + thrusterFire_002 (reversed), layered with a synthesized low rumble and electric crackle | Rocket boost (Oct 7, 2026; replaces the ChatGPT loop). `tools/make_boost_sfx.py`. |
| boost_start.wav | Kenney *Sci-Fi Sounds* (CC0): lowFrequency_explosion_000, thrusterFire_000, forceField_001, plus synthesized crackle | Rocket ignition (Oct 7). `tools/make_boost_sfx.py`. The old ChatGPT boost sounds are gone. |
| drone_launch.wav | Kenney *Sci-Fi Sounds* (CC0): laserLarge_002, plus synthesized rotors | Drone Attack. `tools/make_boost_sfx.py`. |
| drone_hit.wav | Kenney *Sci-Fi Sounds* (CC0): lowFrequency_explosion_001, forceField_003, plus synthesized crackle | Drone Attack. `tools/make_boost_sfx.py`. |
| drone_loop.wav, wall_scrape_loop.wav | Synthesized | `tools/make_boost_sfx.py`. |
| civic_*_loop.wav, rx7_*_loop.wav, impala_*_loop.wav | Rauel's friends' cars, recorded on a phone (Oct 7, 2026): Jeff's Civic, Bert's RX-7, Carl's Impala | Rev sweeps; four steady spots each, pitch-flattened and looped by `tools/make_engine_voices.py` (RPMs in `tools/engine_voices.json`). Light roster cars = Civic, medium = RX-7, heavy = Impala; the classics keep the Mustang. The E350, SRT4 and Charger takes were too noisy / too steady to cut a rev range from. |
| engine_idle_loop.wav, engine_low_loop.wav, engine_mid_loop.wav | SoundBits (Saro Sahihi), "Ford Mustang Mercury" library: *Various Driving at Slow Speed 15 06* | Steady stretches at ~660 / 1155 / 1680 RPM, looped. From the Sonniss GDC 2026 bundle (Rauel's "Beta Sound Effects" pick, Oct 4, 2026). |
| skid_loop.wav | SoundBits, Honda CB500F library: *Engine Start Tires Skidding Stop 02* | 5.0–8.5 s, high-passed at 700 Hz to cut engine, looped. |
| dirt_skid_loop.wav | SoundBits, Ford Mustang Mercury library: *Tire Skids on Gravel 15 06* | 24.5–27.5 s, looped. |
| gear_shift.wav | SoundBits, Ford Mustang Mercury library: *Car Foley Gas and Brakes Pedals 08 B* | The first pedal push. |
| car_select.wav | SoundBits, Ford Mustang Mercury library: *Car Door Open and Close Exterior 04* | The door shutting (menu car picker). |
| fireworks.wav | Sonic Bat (Francisco Godinho), *Fireworks Ambience* 2026: *Fireworks 001* | 2–11 s (plays when you finish). |
| ui_confirm.wav, deny.wav, item_pickup.wav | Cinematic Sound Design: *Accept Boing Crunch*, *Deny Muted*, *Ting Coins* | |

| land.wav, bail.wav, wall_hit.wav, car_bump.wav, spin_out.wav | IndieSFX *S017C Car Sounds* (Mark Sheeky): *CarLanding*, *CarCrashMedium1*, *CarImpactBang*, *CarBump1*, *SlideToSqueak* | Bought by Rauel (Oct 7, 2026). |
| countdown.wav, go.wav, checkpoint.wav | IndieSFX *S017C Car Sounds*: *StartingBeepLo*, *StartingBeepHi*, *Checkpoint* | Same pack. |
| lap.wav, finish.wav | Kenney *Music Jingles*: *jingles_HIT03*, *jingles_HIT15* | CC0. |
| finish_win.wav | Synthesized (`tools/make_finish_sfx.py`): a rising brass arpeggio into a held major chord. | Plays when you finish on the podium (or in a time trial); finish.wav plays further back. |
| pad.wav, shield_up.wav | Kenney *Sci-fi Sounds*: *thrusterFire_001* (first 0.7 s), *forceField_000* | CC0. |
| ring.wav, surge_start.wav, zap.wav | Kenney *Digital Audio*: *highUp*, *zapThreeToneUp*, *zap1* | CC0. |
| shield_pop.wav, glass_crack.wav, glass_shatter.wav | Kenney *Impact Sounds*: *impactGlass_light_000*, *impactGlass_medium_000*, *impactGlass_heavy_000* | CC0. |
| ui_move.wav | Kenney *Interface Sounds*: *tick_002* | CC0. |
| voice/male/\*, voice/female/\* | Kenney *Voiceover Pack*: 1, 2, 3, go, you_win, new_highscore | CC0. The race announcer. |

**IndieSFX licence (Standard Licence):** use in games, including commercial ones,
without royalties; not allowed: sharing or selling the sound files on their own,
broadcast TV ads, films shown to a paying audience, training generative AI. Credit
"IndieSFX (Mark Sheeky)" if credited; never claim the sounds as your own.
Cuts from the IndieSFX and Kenney packs are made by `tools/cut_pack_sounds.py`.

Cuts are made by `tools/cut_library_sounds.py` (it lists the exact source file and times).
**Source of the "Beta Sound Effects" files:** the Sonniss **GDC 2026 Game Audio Bundle**
(https://gdc.sonniss.com/), downloaded by Rauel. License (sonniss.com/gdc-bundle-license/):
royalty-free, commercial use allowed, no attribution required, unlimited projects.
Not allowed: AI/ML training, or redistributing the sounds on their own.
Crediting the sound designers anyway is a nice touch for the game's credits.

# Art from outside the project (all CC0, no credit required)

| What | Where | Source |
|---|---|---|
| Garage backdrop (menus) | `assets/ui/garage_hdri.exr` | Poly Haven, *Abandoned Garage* |
| Track skies | `assets/skies/*.exr` | Poly Haven HDRIs (re-saved ZIP EXR); names as on polyhaven.com |
| Surface detail (road, ground) | `assets/textures/` | Poly Haven *Asphalt 02*, *Planks Brown 10*, *Sand 01*, *Snow 01*, *Stone Wall 04* (greyscale detail + normal maps, `tools/make_detail_textures.py`) |
| Round trees, bushes, rocks, grass | `assets/nature/kaykit/` | KayKit Forest Nature Pack 1.0, Kay Lousberg (trunk colour repainted brown) |
| Pines | `assets/nature/kenney/` | Kenney Nature Kit 2.1 (leaves recoloured green in the track builder) |
| Fonts | `assets/fonts/` | Barlow Condensed (SIL Open Font License, see OFL.txt) |
