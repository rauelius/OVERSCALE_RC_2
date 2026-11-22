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
| civic_*_loop.wav, rx7_*_loop.wav, impala_*_loop.wav | Rauel's friends' cars, recorded on a phone (Oct 7, 2026): Jeff's Civic, Bert's RX-7, Carl's Impala | Rev sweeps; four steady spots each, pitch-flattened and looped by `tools/make_engine_voices.py` (RPMs in `tools/engine_voices.json`). Light roster cars = Civic, medium = RX-7, heavy = Impala; the classics keep the Mustang. The E350, SRT4 and Charger takes were too noisy / too steady to cut a rev range from. |
| dodge_*_loop.wav | Rauel's recording of a local Dodge (Nov 10, 2026, DOCTRINE_SOUNDS.wav) | Its first rev blip, pitch-flattened and looped by `tools/make_engine_voices.py` (`ONLY=dodge`). Doctrine's engine, Ernesto's car in the Finale. |
| engine_idle_loop.wav, engine_low_loop.wav, engine_mid_loop.wav | SoundBits (Saro Sahihi), "Ford Mustang Mercury" library: *Various Driving at Slow Speed 15 06* | Steady stretches at ~660 / 1155 / 1680 RPM, looped. From the Sonniss GDC 2026 bundle (Rauel's "Beta Sound Effects" pick, Oct 4, 2026). |
| skid_loop.wav | SoundBits, Honda CB500F library: *Engine Start Tires Skidding Stop 02* | 5.0–8.5 s, high-passed at 700 Hz to cut engine, looped. |
| dirt_skid_loop.wav | SoundBits, Ford Mustang Mercury library: *Tire Skids on Gravel 15 06* | 24.5–27.5 s, looped. |
| gear_shift.wav | SoundBits, Ford Mustang Mercury library: *Car Foley Gas and Brakes Pedals 08 B* | The first pedal push. |
| car_select.wav | SoundBits, Ford Mustang Mercury library: *Car Door Open and Close Exterior 04* | The door shutting (menu car picker). |
| fireworks.wav | Sonic Bat (Francisco Godinho), *Fireworks Ambience* 2026: *Fireworks 001* | 2–11 s (plays when you finish). |
| fireworks_rauel.wav | Rauel Crespo's own sound effect (*Fireworks.wav*, given Oct 23, 2026 through his art-director thread; kept in `rauelius/Assets3: hard-hittin/sounds/raw/`) | Mixed to mono. Played half the time instead of fireworks.wav (your finish, the fireworks shows). |
| baby_crying.wav | Rauel Crespo's own sound effect (*Baby_Crying.wav*, given Oct 23, 2026, same place) | Mixed to mono. Dudleytown: a baby crying in the manor ruins as you pass. |
| ui_confirm.wav, deny.wav | Cinematic Sound Design: *Accept Boing Crunch*, *Deny Muted* | |

| land.wav, bail.wav, wall_hit.wav, car_bump.wav, spin_out.wav | IndieSFX *S017C Car Sounds* (Mark Sheeky): *CarLanding*, *CarCrashMedium1*, *CarImpactBang*, *CarBump1*, *SlideToSqueak* | Bought by Rauel (Oct 7, 2026). |
| countdown.wav, go.wav, checkpoint.wav | IndieSFX *S017C Car Sounds*: *StartingBeepLo*, *StartingBeepHi*, *Checkpoint* | Same pack. |
| lap.wav, finish.wav | Kenney *Music Jingles*: *jingles_HIT03*, *jingles_HIT15* | CC0. |
| finish_win.wav | Synthesized (`tools/make_finish_sfx.py`): a rising brass arpeggio into a held major chord. | Plays when you finish on the podium (or in a time trial); finish.wav plays further back. |
| pad.wav, shield_up.wav | Kenney *Sci-fi Sounds*: *thrusterFire_001* (first 0.7 s), *forceField_000* | CC0. |
| ring.wav, surge_start.wav, zap.wav | Kenney *Digital Audio*: *highUp*, *zapThreeToneUp*, *zap1* | CC0. |
| voice/chr/chr_wb_shadow_thought_win_01..03.ogg | Made from the game's own ring.wav, shield_up.wav and item_pickup.wav (echo, fades, -17 LUFS) | Nov 21: Shadow Thought's wordless Wheel-Ball goal sounds (a rising chime, a warm hum, a bell-like shimmer). |
| glass_shatter.wav | Kenney *Impact Sounds*: *impactGlass_heavy_000* | CC0. |
| ui_move.wav | Kenney *Interface Sounds*: *tick_002* | CC0. |
| voice/male/\*, voice/female/\* | Kenney *Voiceover Pack*: 1, 2, 3, go, you_win, new_highscore | CC0. The race announcer. |
| voice/shen/\*, voice/eliza/\* (Nov 6, 2026) | Rauel's new recordings, made in ElevenLabs (AI voice; Steam AI disclosure): Shen's 89 lines and Eliza's 18 replace the Oct 22 ones; Shen's 10 sounds (`shen_fx_*`) are still the Oct 22 ones. Matched to the script by the story session; raw WAVs in Assets3 `overscale-rc/raw/voice-nov6/` (project doc `claude/orc-voice-files-nov6.md`). Mono OGG 24 kHz, loudness -16.5 LUFS (as the old ones). |
| voice/story/\* (Nov 6, 2026) | Rauel's recordings, made in ElevenLabs (AI voice; Steam AI disclosure): Jozi's (70) and Lucius's (49) lines in the story scenes, named `<scene id>_<NN>` by the story session (NN = the text box in that scene, from 01). Raw WAVs in Assets3 `overscale-rc/raw/voice-nov6/`. Mono OGG 24 kHz, -16.5 LUFS. |
| voice/chr/\* (Nov 6, 2026) | Rauel's recordings, made in ElevenLabs (AI voice; Steam AI disclosure): the driver lines (select, start, overtake, hit, special, win, lose) for Shen, Eliza and Lucius & Jozi, 51 in all, played by `scripts/driver_voice.gd`. Raw WAVs in Assets3 `overscale-rc/raw/voice-nov6/`. Mono OGG 24 kHz, -16.5 LUFS. |
| voice/chr/\*, voice/story/\* (Nov 7, 2026) | Rauel's second batch, made in ElevenLabs (AI voice; Steam AI disclosure): driver lines for Amelia, Anthony, Casandra, Chase, Grey and Mr. E (102), and 234 story-scene lines (Amelia, Anthony, Casandra, Chase, Eliza, Grey, Mr. E, Ernesto, Erica, Jeff, Lord Shen and the Wheel-Ball teams), cut from one take per character by the story session. Raw WAVs in Assets3 `overscale-rc/raw/voice-nov7/` (project doc `claude/orc-voice-files-nov7.md`). Mono OGG 24 kHz, -16.5 LUFS. Eliza's Tour lines (18) and driver lines (17) from this batch replace her Nov 6 takes (Rauel: redone in ElevenLabs, better). |
| voice/chr/\*, voice/story/\* (Nov 7, 2026, batch 3) | Rauel's third batch, made in ElevenLabs (AI voice; Steam AI disclosure), one clip per line, checked by the story session: driver lines for Noah, Olivia, Samantha, Snakes, St. Germain, T-Henny, Tabitha, Tyrone, the Vice Dean, Vincenzo, Wilson and Winona (204), and 354 story lines (those 12, Shen's story lines, Ravel, Tomee, Sean, Zack, Theodore, Shadow Hand, Shadow Voice), plus Mr. Scrumbles' "Woof" (3 boxes). Raw WAVs in Assets3 `overscale-rc/raw/voice-nov7-batch3/`. Mono OGG 24 kHz, -16.5 LUFS. Every driver and story character is now voiced. |
| voice/story/\* (Nov 8, 2026) | Rauel's recordings, made in ElevenLabs (AI voice; Steam AI disclosure), cut per text box by the story session: the 130 lines of Grey's, Mr. E's and Winona's Racing and BattlesVille story scenes (new speakers: Rob-E and a TV reporter; Shen's TV line in `bv_winona_01` is his `bv_open_01_03` take). Winona's replace her Nov 7 story takes (her old scenes are gone). Raw WAVs in Assets3 `overscale-rc/raw/voice-nov8/`. Mono OGG 24 kHz, -16.5 LUFS. |
| finale/heavy_rain, thunder_roll, thunder_sharp, lightning_strike, nuclear_blast, gate_open, trumpets (Nov 11, 2026) | **Rauel's own sounds** ("CrespoTEch - Sounds.zip": Heavy Rain, Thunder strike-then-roll, Thunder Wavy Sharp, Lightning Strike, Nuclear Bomb, Gate, Trumpets) for the Finale race: the storm (finale_weather.gd), and later the pearly gates, the angels' trumpets and the meteor. OGG 44.1 kHz stereo. |
| voice/story/fin_\* (Nov 10, 2026) | Rauel's recordings of Ernesto for the Finale (`ERNESTO_FINALE_VOICELINES.zip`, 18 clips in script order, checked by speech-to-text): `fin_open_*`, `fin_win_*`, `fin_lose_*` (project doc `claude/finale-story-script.md`). Mono OGG 24 kHz, -16.5 LUFS. |
| voice/chr/chr_thenny_\*, voice/story/{r_thenny,r_end_thenny,bv_thenny,bv_end_thenny,bp_opening}_\*, voice/basher/airport_\* (Nov 10, 2026) | **T-Henny's new voice: Rauel's own** (`T-HEENY NEW VOICE LINES.zip`, 65 clips, matched to their lines by speech-to-text; project doc `claude/thenny-new-voice-nov10.md`). Replaces every old T-Henny take (17 driver lines, 21 story boxes). New: his 10 boxes of the Basher Park Story opening and the 17 airport speech bubbles (`voice/basher/`, for when that story is built). Mono OGG 24 kHz, -16.5 LUFS. |
| (Oct 22 row, kept for the record) voice/shen/\*, voice/eliza/\* | Rauel's own voice, modulated (Oct 22, 2026): Shen Viento (89 lines, 10 sounds) and Eliza Viento (18 lines) | Connecticut Tour lines (script: `tools/tests/tour_voice_lines.tsv`). Mono OGG, trimmed and loudness-normalised (about -16 LUFS); the radio and computer filters are added in the game (`scripts/battle/tour/tour_voice.gd`). Eliza's 18 lines re-recorded Oct 26, 2026 (Rauel's *Eliza_Viento_Voice_v2*, same processing). Her sounds (`eliza_fx_*`) aren't in yet: the take read the descriptions aloud. |
| dodgeball_impact.wav, dodgeball_impact_2.wav, dodgeball_impact_3.wav | Rauel's field recording (Oct 15, 2026): *Soc-Car ball hits* (three takes, from 0.756 s, 2.761 s, 4.767 s) | Soc-Car ball; `soc_ball.gd` picks a take per hit. Replaces the synthesized hit (`tools/make_dodgeball_sfx.py` no longer makes the game file). Cut by `tools/make_driving_field_sfx.py`. |
| goal_net.wav | Rauel's field recording (Oct 15): *Ball in the net* 1.47–2.42 s (high-passed 320 Hz, light afftdn) | New: the ball into the net, layered on the goal cheer (`soc_manager.gd`). |
| grind_loop.wav | Rauel's field recording (Oct 15): *Rail grind* 0.8–4.4 s, looped | Replaces the synthesized loop. |
| wall_scrape_loop.wav | Rauel's field recording (Oct 15): *Wall scrape* 0.75–3.2 s, looped | Replaces the synthesized loop (`make_boost_sfx.py`). |
| land_2.wav, land_3.wav, bail_2.wav | Rauel's field recording (Oct 15): *Landing* 1.29–1.72 s, 4.925–5.6 s, 2.83–3.85 s | Toy-car landings / a rough landing; extra takes picked at random next to the IndieSFX land.wav and bail.wav (`car_audio.gd` TAKES). |
| road_loop.wav | Rauel's field recording (Oct 15): *Rolling Asphalt* 8.2–11.3 s, looped (level drift evened out) | Replaces the synthesized loop. |
| grass_roll_loop.wav | Rauel's field recording (Oct 15): *Rolling Over Grass* 1.7–4.85 s, looped | New: rolling on "grass" (and "leaf") surfaces, which used the asphalt loop. |
| sand_roll_loop.wav | Rauel's field recording (Oct 15): *Rolling over sand* 0.12–1.78 s, looped | Replaces the synthesized loop. |
| wood_roll_loop.wav | Rauel's field recording (Oct 15): *Rolling over wood* 2.0–5.0 s, looped | Replaces the synthesized loop. |
| balloon_throw.wav | Rauel's field recording (Oct 15): *Balloon STretching* 18.17–18.62 s (the rubber snap) | Water balloon / gum drop throw. Replaces the synthesized whoosh. |
| shield_pop.wav | Rauel's field recording (Oct 15): *Balloon popping* 8.186–8.47 s | Replaces Kenney *impactGlass_light_000*. |
| splash.wav | Rauel's field recording (Oct 15): *Water balloon* 8.80–9.70 s (pop, then the splash) | Replaces the synthesized splash. Also used for puddles, drop-resets and the whale. |
| gum_stick.wav | Rauel's field recording (Oct 15): *Gum Drop v1* 9.72–10.45 s (high-passed 250 Hz, light afftdn) | New: a car stuck in a Gum Drop (`car.gd` get_gummed; was mud_squelch). |
| item_pickup.wav | Rauel's field recording (Oct 15): *Item Pick up v1*, the third take (3.745–4.85 s) | Item boxes, coins and the Battlesville / Tour pickups. Replaces Cinematic Sound Design *Ting Coins*. |
| glass_crack.wav | Rauel's field recording (Oct 15): *glass sounds* 1.172–1.75 s (a clink) | Replaces Kenney *impactGlass_medium_000*; glass_shatter.wav is unchanged. |
| drone_loop.wav | Rauel's field recording (Oct 15): *Drone Sounds* 31.6–33.95 s, looped | Drone Attack and the rescue drone. Replaces the synthesized loop. |
| rotor_loop.wav | Rauel's field recording (Oct 15): *Drone Sounds* 28.6–31.6 s, a third lower (x0.8), looped | Hartford transport drone. Replaces the synthesized rotor (`make_air_sfx.py`). |
| bv_mg_shot.wav, bv_mg_shot_2.wav, bv_mg_shot_3.wav | Rauel's field recordings (Oct 15, 2026): *At the rage with rifle* (range shots at 4.68 / 6.24 / 7.93 s) + *Machine GUn* (toy blaster rattle, 5.86 / 6.12 / 6.37 s) | Battlesville machine-gun round, one per shot, random take. The real rifle shot is only a thinned transient (high-passed 1.4 kHz, sped up 1.6x, first 110 ms) under the toy rattle. `tools/make_bv_weapon_sfx.py`. |
| bv_missile_launch.wav, bv_rocket_whoosh.wav, bv_overheat.wav | Rauel's field recordings (Oct 15, 2026): *Missle and Rocket Sound* (air-can hiss; 0.57-1.75 s / 4.7-5.6 s / 5.4-6.6 s) | Missile launch (sped up 1.12x), small-rocket whoosh (1.35x, swelled), machine-gun overheat sizzle (band-passed, 0.92x). `tools/make_bv_weapon_sfx.py`. |
| bv_explosion_small.wav, _2, _3 | Rauel's field recordings (Oct 15, 2026): *Ground Explosions tiny* (6.87 s, 8.52 s), *Explosion Charging* (2.22 s, sped up 1.6x) | Blasts under 4 m (rockets, props). `tools/make_bv_weapon_sfx.py`. |
| bv_explosion_medium.wav, _2, _3 | Rauel's field recordings (Oct 15, 2026): *Big explosion* (0.09-0.97 s), *Explosion Tunnel* (7.38 s), *Explosion Linger* (0.33 s), sped up 1.15-1.3x | Blasts 4-7 m (missiles, mines, wrecks). `tools/make_bv_weapon_sfx.py`. |
| bv_explosion_big.wav, _2, _3 | Rauel's field recordings (Oct 15, 2026): *Explosion Linger* (0.33-2.3 s), *Explosion Tunnel* (2.75-4.45 s), *Explosion Charging* (2.22-4.0 s) | Blasts 7 m and up (set pieces, bosses). `tools/make_bv_weapon_sfx.py`. |
| bv_explosion_tail.wav, bv_explosion_tail_2.wav | Rauel's field recordings (Oct 15, 2026): *Rolling Explosion* (0-2.85 s), *Explosion Linger* (1.6-5.4 s) | Rolling rumble under the big ones. `tools/make_bv_weapon_sfx.py`. |
| bv_mine_drop.wav, bv_mine_arm.wav | Rauel's field recordings (Oct 15, 2026): *Mine sounds* (17.77 s clink, 27.59 s click-clack) | Battlesville mine dropped / armed. `tools/make_bv_weapon_sfx.py`. |
| bv_wreck.wav, bv_wreck_2.wav | Rauel's field recordings (Oct 15, 2026): *Wreck* (1.19-2.95 s, 6.43-8.0 s; clipped peaks repaired with ffmpeg adeclip) | A Battlesville car wrecked (over the explosion). `tools/make_bv_weapon_sfx.py`. |
| waves_loop.wav | Rauel's own field recording (Oct 15, 2026): *Beach waves and gulls* | Replaces the synthesized loop. 0.4–27.4 s, high-passed 50 Hz, mono, 1 s equal-power loop crossfade, 26.2 s, matched to the old file (-19.5 LUFS). Faint shorebird calls under the surf are left in. |
| river_loop.wav | Rauel's own field recording (Oct 15, 2026): *River or Stream* | Replaces the synthesized loop. 7.0–28.8 s (the start fades in), high-passed 50 Hz, mono, 1 s loop crossfade, 20.8 s, -19.2 LUFS (as old). |
| swamp_loop.wav | Rauel's own field recording (Oct 15, 2026): *Pond at dusk* | Replaces the synthesized loop. 0.3–24.6 s (frogs and insects), high-passed 80 Hz, mono, loop point lined up with the insect pulses, 1 s crossfade, 23.5 s, -21.2 LUFS (as old). |
| highway_loop.wav | Rauel's own field recording (Oct 15, 2026): *Highway from overpass* | Replaces the synthesized loop. 3.0–34.0 s (no horns), high-passed 35 Hz, mono, 1 s loop crossfade, 30.0 s, -19.3 LUFS (as old). |
| crowd_cheer.wav | Rauel's own recording (Oct 15, 2026): *Cheering* (family and friends) | Replaces the synthesized cheer. 1.6–6.4 s, stereo, high-passed 90 Hz, 40 ms fade in, 1.4 s fade out, 4.8 s, -13.0 LUFS (as old). Whoops and cheers, no words. |
| crowd_cheer_big.wav | Rauel's own recording (Oct 15, 2026): *Group Cheering* (family and friends) | Replaces the synthesized finish roar. 0.0–7.0 s, stereo, high-passed 120 Hz, 12 ms fade in, 2.6 s fade out, -13.5 LUFS (as old). Whoops and cheers, no words. |
| park_loop.wav | Rauel's own field recording (Oct 15, 2026): *Park with Birds* | New: Hubbard Park, Backyard Canyon, the Daffodil Festival (`scripts/place_ambience.gd`). 0.25–30.2 s, high-passed 100 Hz, mono, 1 s loop crossfade in the quiet between bird phrases, 29.0 s, -24 LUFS. |
| trees_loop.wav | Rauel's own field recording (Oct 15, 2026): *Wind in trees* | New: Dudleytown's wind. 22.5–36.8 s + 40.5–52.4 s (two small tonal blips cut), high-passed 120 Hz, mono, 26.2 s, -24 LUFS. |
| woods_night_loop.wav | Rauel's own field recording (Oct 15, 2026): *woods at night* | New: Dudleytown. 22.2–37.4 s + 44.7–50.5 s (katydids; the frog call that repeats every 8 s, two other calls and two clicks are cut out), splices and loop point lined up with the insect pulses, high-passed 120 Hz, mono, 20.9 s, -24 LUFS. |
| garage_loop.wav | Rauel's own field recording (Oct 15, 2026): *Parking garage* | New: the I-84 Waterbury and Elm City Spiral garages. 0.5–21.2 s (the door boom at 22 s and the car at 35 s left out), high-passed 40 Hz, mono, 19.7 s, -24 LUFS. |
| mall_loop.wav | Rauel's own field recording (Oct 15, 2026): *Mall interior murmur* | New: Meriden Square (race) and Meriden Square Mall (Basher Park). 0.4–16.5 s + 17.5–28.6 s (distant crowd murmur; no music found; a child's squeal at 16.6 s and the louder calls after 29 s left out), 90 Hz–5.5 kHz, louder moments evened out, mono, 25.6 s, -24 LUFS. |
| school_loop.wav | Rauel's own field recording (Oct 15, 2026): *Inside the school* | New: the Basher Park high school's gym, locker hall and cafeteria. 0.3–21.6 s, 150 Hz–4.5 kHz, a reversed copy layered 3 dB under it to make a denser crowd (adds no words, masks the nearest voices), louder moments evened out, mono, 20.3 s, -24 LUFS. No music found. |
| field_loop.wav | Rauel's own field recording (Oct 15, 2026): *School Field* | New: the Basher Park high school's field. 0.3–22.4 s (mostly a flock of birds chattering, two thumps), high-passed 120 Hz, peaks limited, mono, 21.1 s, -24 LUFS. |
| skatepark_loop.wav | Rauel's own field recording (Oct 15, 2026): *SKatepark* | New: Meriden Skatepark and Cheshire Circuit (Basher Park). 1.6–14.7 s + 20.5–39.7 s (a voice at the start and the clipped hits at 14.8–15.3 s and 20.2 s left out), high-passed 60 Hz, peaks limited, mono, 31.1 s, -24 LUFS. |
| fountain_loop.wav | Rauel's own field recording (Oct 15, 2026): *Fountain sounds* | New: the Basher Park mall's fountain. 0.3–14.9 s (a splash at 15.2 s left out), high-passed 60 Hz, mono, 0.8 s loop crossfade, 13.8 s, -24 LUFS. |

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
| Pixel font | `assets/fonts/pixel/` | Press Start 2P, the save screen's scrolling title (Nov 22, 2026; SIL Open Font License, see `assets/fonts/pixel/OFL.txt`; from the public Google Fonts repository) |
| Shen's faces in the Connecticut Tour | `assets/ui/tour/shen/*.png` | Rauel's own character art: *Shen Viento Emotion Sheet.png* (Google Drive, Lies of Consent / Character ART - Extended; original in the Assets3 repo), cut into its 8 faces (Oct 16, 2026) |
| sonic_boom.wav, intro_whiz.wav | Original synthesis, no outside samples | Soc-Car supersonic boom and the launch intro's car whiz-by (Oct 11, 2026). `tools/make_sc_sfx.py`. |
| dudleytown_whistle.wav | Original synthesis, no outside samples | Dudleytown hidden-shortcut whistle (Oct 11, 2026). `tools/make_whistle_sfx.py`. |

# 3D models made with Tripo AI (CC BY 4.0: credit required)

Credited in the game credits ("3D models" section).

| What | Where | Source |
|---|---|---|
| 3D models pack 1 (Oct 24, 2026): wheels (light, medium, heavy), shock, chassis (not used yet), transmitter (not used yet), missile (also the rear missile), homing rocket, machine gun (not used), Auto-Turret, Hopper Drone, Hammer Thyme, Black Heart, Ghost Missile, laptop, cargo plane, fuel truck, a spare honey bee (not used: Amelia keeps her bee) | `assets/models/tripo/*.glb`, game-ready copies in `assets/models/tripo/game/` (`tools/tripo/make_tripo.gd`) | Rauel Crespo, made with Tripo (H3.1, image to 3D) from ChatGPT reference pictures. Tripo free plan: CC BY 4.0, credit Tripo AI. Originals: rauelius/Assets3 `overscale-rc/models/pack-1/`. Steam AI disclosure |
| The 12 drivers (Oct 26, 2026): each driver's model, Amelia in her bee costume | `assets/models/tripo_cast/*.glb` (the garage, `scripts/tripo_dancer.gd`) | Rauel Crespo, made with Tripo from the approved turnarounds (Assets3 `3d-models/`), rigged (65-bone Mixamo-named skeleton). Tripo free plan: CC BY 4.0, credit Tripo AI. Steam AI disclosure |
| Rauel's six new drivers (Oct 29, 2026): T-Henny, Shen, Eliza, the Vice Dean, St. Germain, and Lucius and Jozi (two models, one driver) | `assets/models/tripo_cast/{thenny,shen,eliza,vice_dean,saint_germain,lucius,jozi}.glb` (the garage, `scripts/tripo_dancer.gd`) | Rauel Crespo, made with Tripo from their approved model sheets (Assets3 `3d-models/<id>/`; Jozi is `jozi_business.glb`, her business suit), rigged in Tripo (Mixamo bone names). Tripo paid plan; AI-made, Steam AI disclosure |

# Dances (Rauel's own)

| What | Where | Source |
|---|---|---|
| 29 dance loops for the women and 29 for the men, plus 7 more of Amelia's | `assets/animations/dances_female.res`, `dances_male.res` (`tools/dance/extract_dances.gd`) | Rauel Crespo: Game_Helpers_GODOT `amelia-dance-studio` and `chase-dance-studio` (Oct 21, 2026), and Assets3 `animations-3d/` (made in Blender on the Amelia model). Retargeted onto each driver in the game. |
