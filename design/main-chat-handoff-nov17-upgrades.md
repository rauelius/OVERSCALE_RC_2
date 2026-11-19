# Nov 17: gameplay upgrades (see design/gameplay-upgrades-nov17.md)

## Phase 1, done (`e75b57e`, mug import `6147756`)
- Drift sparks by stage: `RCCar.drift_stage()` 0 (under 0.5 s) / 1 deep red / 2 yellow (1.2 s) / 3 blue (2 s), `CarEffects.STAGE_COLORS` (over 1 so they glow). Basher Park (stunt rig powerslide) keeps orange/blue-when-full.
- Charged launch: gas pressed while "3" is up (or already held as the countdown starts) and held to GO. `RCCar.launch_charge` (0..1) spins the rear wheels (`_rear_spin`) and lights them (`CarEffects._build_launch`: hot spots, an orange light, sparks); at GO `RCCar.charged_start()`: full meter, 2.2x pad boost time, 85% top speed, side flames 1.6 s. The perfect start (gas within 0.3 s of GO) stays; pressing at "2"/"1" still gets nothing. Bots unchanged (30% get the perfect start).
- Item slot top-left (`RaceHUD.SLOT_SIZE` 112), name and buttons beside it; the lap/time box moves to y 196 when items are on. Roll: `ui_move.wav` tick per icon (pitch climbing), `ui_confirm.wav` when it lands.
- Minimap heads: `MiniMap.head_of(driver)` cuts the first cell of `assets/ui/battle/faces/<id>.webp` (54,6 180x180), rounds it to 48 px, cached; made at setup. Yours: white ring + white pointer; split-screen players: their colour ring; no face: the old dot.
- Race camera setting (`Settings.race_cam`, gameplay/race_cam): "close" (default: distance 4.5, height 1.85, fisheye_base 0.16) / "classic" (5.6, 2.2). The HUD keeps the bend (`fisheye.gdshader` new `tint` uniform: no fringe or blue vignette for the steady bend). Off on Phone-Class (full-screen pass).
- Test `tools/tests/race_feel_test.gd -- charged` / `-- early`. Screenshots checked (software renderer).
- Release 4 (all six, from `e75b57e`; Android from the same): Windows EA `0abd8561...13aaa1d` 2,291,868,356; Windows Demo `5192422d...7bdca8` 947,502,136; Linux EA `80db07c9...7d920` 2,073,055,922; Linux Demo `d967c576...abc5886` 772,705,575; `android-demo-13` `0ba04f9c...e3070` 938,681,024; `android-ea-14` `492d57bc...5be1` 1,385,088,860. Demo smoke test passed (fresh save).
- TEST NEEDED (Rauel, controller): charge feel and timing, spark colours readable, slot/lap layout incl. split screen, heads on the map, the close camera and its bend (and Classic in Settings).


## Phase 1 fixes from Rauel's test (`581c70e`)
- Rauel: launch fire went out the sides (should be behind); wanted more flames and sparks while charging and the back of the car shifting left/right; item roll "horrid": any press seemed to pick, no sound, no time to roll; close camera good but a sustained boost should let the car pull away a little.
- Item roll: `RCCar.ITEM_ROLL_TIME` 2.0 s, `item_roll_left`; nothing can be used or dumped while rolling; only the fire button stops it early (doesn't fire); `item_revealed` signal -> `RaceHUD.reveal_item` (the HUD rolls until then; slows toward the end). Bots wait (`AIDriver._think_item`). The tick is an AudioStreamWAV made in code (`RaceHUD._tick()`, 45 ms blip): `ui_move.wav` is only 23 ms.
- Launch: two jets out of the back at the rear wheels (`_side_flames`, now pointing +Z); while charging, flickering small jets, `_rev_sparks` (110 each) and a stronger light; body yaw shimmy (`RCCar._shimmy`, about ±3.7°) on top of the normal yaw.
- Camera: `ChaseCamera.BOOST_PULL` 1.4 m while `is_turbo()` (races, both views), eases in 1.6 m/s, out 1.1 m/s.
- Release 5 (all six from `581c70e`): Windows EA `ec69a3e7...aa5ddf7` 2,283,320,926; Windows Demo `ebb24ec0...a47bec` 947,504,312; Linux EA `ed048dd7...ed242f` 2,064,575,814; Linux Demo `e25b4b51...d9209a` 772,708,372; `android-demo-15` `12719d84...57eab7` 930,132,677; `android-ea-16` `146eecff...dd1f39c` 1,376,540,513. Demo smoke test passed (fresh save).

## Phase 2, done (`3b43f27`; Rauel OK'd Phase 1: "very excellent")
- `RaceDrone` (`scripts/race_drone.gd`): the rescue drone's model (`rescue_drone.gd` `_build()`, `top_level` turned off, cable/claw hidden) at 0.65 scale with a hanging tablet (3.3x2.2 frame, emissive screen, two Label3Ds, `PRUI.font("display")`). Countdown: `RaceManager._count_drones`, one per human, 3.6 m ahead / 2.9 m up (tablet at about 35% of screen height, 8 m from the camera); `show_number`, then `go()`: green GO and it climbs away at once (a boosted start would catch it). `hud.show_countdown`/`show_go` are no longer called (the announcer stays). Laps: `_complete_lap` calls `RaceDrone.show_laps(car, done, laps)` when not finished: "LAPS DONE n/N" or "FINAL LAP!", 9 m ahead / 4.6 m up (about 28% of screen height, 13 m away), 2.2 s, then leaves. The HUD's "LAP n" text is gone (FINAL LAP stays). Per-player render layer `1 << (10 + player_index)`, removed from other human cameras' cull masks (checked with 2 players).
- Honeycombs (`scripts/honeycomb.gd`): hex plate (two hex prisms, gold and honey), spinning and bobbing; Area3D radius 0.85. `RaceManager._place_combs()` (races, not online): rows of 5 (3.4 m apart) every ~140 m (`COMB_GAP`), lines middle/left/right/diagonal, clear of the start (40 m) and item rows (24 m). Backyard Canyon: 65. Grow back after 10 s. `RCCar.combs` (max 10), `add_combs`, `lose_combs(n, drop)`, `combs_changed`; top speed x(1 + 0.01*combs). `take_hit(seconds, by_item)`: weapon callers pass true (dart, balloon, top, tornado, slam, surge zap, sus) and the drone beam calls `lose_combs(3, true)`; hazards don't. Dropped combs pop out 2-3 m, land on the road (raycast), owner can't grab for 1 s, fade after 12 s. `RescueDrone.rescue` costs 3 (gone). Item "combs" (HONEYCOMBS x5, weight 0.16 in every place; icon `assets/ui/items/combs.png` drawn with PIL); AI uses it at once. Ding sound made in code (`Honeycomb._ding_wav`). HUD: `RaceHUD._combs_box` above the portrait ("x7", "MAX" in gold).
- Test `tools/tests/honeycomb_test.gd`. Race times about 8 s faster on Backyard Canyon with everyone collecting.
- Release 6 (all six from `3b43f27`): Windows EA `ac7b19ea...9c3e370` 2,283,402,616; Windows Demo `bc89a0b5...9126068` 947,586,016; Linux EA `5e145b56...799962` 2,064,655,068; Linux Demo `5d8d270e...91adda` 772,809,681; `android-demo-17` `d7bacacf...d284e7` 930,215,106; `android-ea-18` `7344be89...ced538` 1,376,622,942. Demo smoke test passed (fresh save).
- Choices made without asking (told Rauel): combs item weight 0.16 at every place; hazards don't cost combs (he said "hit by an item"); drone hits do; dropped combs fade after 12 s; about 13 rows a track.


## join.bat fix (Nov 17, late)
- Rauel: the Windows joins left `OverscaleRC.exe.tmp` (the new build, correct size) next to the old `OverscaleRC.exe`; he renamed it himself. Cause: `del` of the old exe failed (in use / locked) and the script didn't check, then `ren` failed and it still wrote OK.
- `/home/claude/scratch/pieces.sh` (the cloud workspace's splitter; not in the repo) now writes a join.bat that renames the old file to `<name>_OLD.<ext>` (Windows can rename a running exe, not delete it), stops with "OLD FILE LOCKED" if that fails, checks the new file exists before saying OK, then tries to delete the _OLD one.

## Phase 3, done (`4f061b5`): air tricks, tap style
- Rauel: like the tap tricks in other kart games, not Basher Park's flips. Each tap of Y (`stunt_lock`, G on keyboard) in the air = one trick of `RCCar.AIR_TRICK_TIME` 0.55 s (tuned so Falcon Field's giant jumps fit about 7 and Dirt Stadium's 2-3; Rauel's target 6-8 and 2-3). Stick: left/right tail whip, forward nose pop, back wheelie pop, centred twirl. Tap buffer 0.18 s before the lip. Holding doesn't repeat. Not in Basher Park / BattlesVille (`air_tricks` set by RaceManager for all racers; online puppets skip).
- Reward: each trick +8 meter (+2 per further trick in the chain), `air_trick_done(name, chain, gain)`; landing after tricks `_trick_landing()`: pad boost `pad_boost_time * (0.45 + 0.12 n)` (max 1.4x), speed to at least 85-100% of max, `air_trick_landed(n)`.
- Only `Body` is posed: `_update_visuals` puts the previous pose back, runs the normal body code (`_update_visuals_inner`), then `_update_air_trick` applies the trick about the car's middle. The car itself never tilts, so landing mid-trick just straightens out (that trick doesn't count). The old stick pitch flips are skipped only while a Y trick plays. `respawn()` clears the chain.
- Look: `CarEffects.trick_flash(chain)` (an omni light plus a radial-gradient billboard glow in cyan/pink/gold/white by chain, a one-shot sparkle burst, `bv_rocket_whoosh.wav` pitched up by chain); `trick_landing_flash(n)` gold. HUD banner text "2x  TAIL WHIP!  +10 BOOST" (no image).
- AI (`AIDriver._think_trick`): 75% of jumps, taps (press/release alternating) whenever a whole trick fits (raycast reach = fall speed x trick time + 1 m, or still rising). Falcon Field: longest bot chain 7; Dirt Stadium 2.
- Test `tools/tests/air_trick_test.gd` (TRACK=falcon_field default). Note: Falcon Field's gold "LandingCircle" on the hangar roof is level art (not an effect).
- Release 7 (all six from `4f061b5`): Windows EA `3fb6b490...5d84293` 2,283,409,700; Windows Demo `ff7e81e6...433388e` 947,593,088; Linux EA `30044011...22fcf` 2,064,663,361; Linux Demo `869c1f5e...cc18b` 772,816,888; `android-demo-19` `58719e69...a424f7` 930,223,298; `android-ea-20` `f7edc292...daf91e0` 1,376,631,134. Demo smoke test passed (fresh save).


## Phase 3 redo (Nov 18, `1e08c7a`): full acrobatics
- Rauel on release 7: the tricks were "lack luster", "mild mid air turns", and he saw no effects. He wanted full air acrobatics per tap (my misread: "like the other kart game" meant the tap controls, not small moves).
- Now every tap is a whole stunt (still 0.55 s, still visual body only): `roll_l`/`roll_r` barrel roll, `front` front flip, `back` backflip, `cork` corkscrew (yaw + roll together); from the third in a row `_trick_turns` = 2 ("DOUBLE ..."). A 0.45 m pop up and a slight squash mid-move.
- Effects (`CarEffects`): while tricking the whole car gets `sus_glow.gdshader` as `material_overlay` (own ShaderMaterial, chain colour, strength 0.7-2.0; Track-Sus's own overlay wins), `_trick_stream` sparkles (140, big); per trick `_ring()` (radial ring billboard, no depth test, grows to 4.5 m in 0.45 s), a 70-spark burst, 5x light flash decaying over about 0.55 s, a whoosh; landing a gold ring of 6.5 m or more. Checked in software-render frames on Dirt Stadium: clearly visible (the glow was toned down from 3.2 to 2.0 max so the car keeps its shape).
- Release 8 (all six from `1e08c7a`): Windows EA `af176bbb...cd47534` 2,283,412,486; Windows Demo `214b93b7...fc3a1498` 947,595,872; Linux EA `606921c3...8e524e` 2,064,666,361; Linux Demo `2e55a67f...1735a` 772,818,974; `android-demo-21` `1a7a0e0e...0bfb9394` 930,227,394; `android-ea-22` `48ee3701...b150c36d` 1,376,631,134. Demo smoke test passed.
- **Neo-Eden Windows folders: the old Nov 14 `OverscaleRC.exe` in both `OverscaleRC_Windows_EA` and `_Demo` can't be renamed or deleted** (join_result "OLD FILE LOCKED", release 7). The verified new build sits beside it as `OverscaleRC.exe.tmp`. SUSPECTED: open on another PC over the network, or a permissions issue. `pieces.sh` now saves the new build as `OverscaleRC_new.exe` in that case (from release 9 on).

## Next: Phase 4 (difficulty: EZPZ / Tuff-E / Freakin Hard), after Rauel tests the tricks

## Nov 18 update
- **New absolute rules (AGENTS.md):** 40 questions (pick-one options, a few
  at a time) before ANY game change; while testing, build only Windows EA,
  the other five after Rauel's OK.
- **Phase 3 done:** the first broad course lock was reverted (20ae23a).
  Kept: the twinkle per trick and the crowd cheer on landing. **Titan
  jumps = Launcher pads only** (Falcon Field x3, Hubbard Park x2, Powder
  Ridge barrel, Zen Leaf), races only, bots too: the path is fixed to the
  landing, the stick only turns (~20 deg) and banks the body, boost plays
  the flight faster to the same spot. MW Hospital's ramp has `titan =
  false` (11/16 feel). All other jumps: 11/16 air control plus tricks.
  Release 580dbd7 (+ b8b3add docs): all six built; Rauel: "perfect".
- **Phase 4 (difficulties) built: 7259572,** Windows EA only, TEST NEEDED.
  Details in gameplay-upgrades-nov17.md.
- Next: Phase 5 (weapons, art prompts first) after Rauel OKs Phase 4.
- Nov 18 (later): Rauel OK'd Phase 4 ("excellent"); he chose to skip its
  other five builds (next full six after Phase 5 is OK'd).
- **Phase 5 batch 1 built: e9acc47,** Windows EA only, TEST NEEDED: Triple
  Foam Dart, Triple Top of Doom, Espresso Shot, Espresso Shot x3 (details
  in gameplay-upgrades-nov17.md). Stand-in icons until the art session's.
- Rauel: batch 1 items "feel fine" but too rare. Now every item is equal
  (`Weapons.EQUAL_ODDS`), new Phase 5 items twice as likely (953838c, 17db3c0).
- **Phase 5 batch 2 built: 17db3c0,** Windows EA only, TEST NEEDED: Cold
  Shot, Black-Coffee, Da Bomb, Wrenching It (details in
  gameplay-upgrades-nov17.md). Left for later batches: Spotlight Shy,
  Springy, Seismic Slam change, Hammer of Tyrone, Bees Knees, Oh Rob-E.
- **Phase 5 batch 3 built: 6f20fe0,** Windows EA only, TEST NEEDED: Hammer of
  Tyrone, Bees Knees (bee now 2x a car and lifted so it doesn't sink into the
  road, Rauel), Oh Rob-E, the slam knocking away drones/Rob-E. Left:
  Spotlight Shy, Springy.
- Rauel on batch 3: Rob-E and the slam "very well"; the hammer needed the
  road itself to roll (not dust) and the bee a gold trail and glow. Reworked
  (see gameplay-upgrades-nov17.md), Windows EA only, TEST NEEDED.
- Rauel OK'd the hammer road roll and the glowing bee ("great").
- **Phase 5 last batch built:** Spotlight Shy and Springy, Windows EA only,
  TEST NEEDED. Phase 5 weapons are all in; Rauel wants more changes before
  the six builds. Tests fixed on the way: air_trick_test (titan launcher
  flag, hop check), weapons_batch3_test (drone timing).
- **QOL/HUD + two item slots + new odds built** (Rauel's list, Nov 18
  evening; see gameplay-upgrades-nov17.md), Windows EA only, TEST NEEDED.
  Equal odds are off: `Weapons.EQUAL_ODDS = false`, ItemOdds in use.
- Rauel tested the QOL/HUD build and asked for all six (Nov 18, late).
  Release 9 (all six from `e9e2ed6`): Windows EA `6a63b4b6...` 2,283,976,554;
  Windows Demo `45eb6846...0853a25` 948,205,464; Linux EA `3c595f0b...379e7f`
  2,065,216,410; Linux Demo `7a9489df...4b5907` 773,396,479;
  `android-demo-35` `8771e9c6...409ceb5` 930,843,039; `android-ea-36`
  `40200856...488b9d1` 1,377,209,715. Demo smoke test passed (fresh save).
  All delivered to Neo-Eden `G:\Claude-Code\OverscaleRC_*` as pieces + join.bat.
- Next: online support for the new items and two slots; swap the stand-in
  item icons for the art session's. Any game change: the 40 questions first.
- **Nov 18 late: art in + combs meter (cedacc1), lap moved (0a0647b).**
  After Rauel's 40 answers: a road or dropped comb adds 25 meter
  (`RCCar.add_comb_meter`; not the x5 item or Rob-E; bots too; no burst,
  not hyper). The art from `claude/orc-art-delivered-nov18.md`: 16 item
  icons; HUD place art (`hud/place_*.png`, no "/ 6", pop on change),
  lap art (LAP + digits, SPRINT), FINAL LAP! and finish place art in the
  middle; difficulty cards 480x360 with the pictures; Grey on the drone
  tablet (1.5x, ~1 m higher, start drone 5 m in front of the line;
  Rauel's original PNGs, unshaded, no flash; GO glows the frame green).
  Rauel then moved the lap to the top-right corner (it covered the boost
  meter). Test `tools/tests/nov18_art_test.gd`.
  Release 10 (all six with the lap top-right; Rauel asked for all):
  Windows EA from 0a0647b `f454c09e...c5c70f` 2,300,463,930; from 61690d5:
  Linux EA `f9ce17a8...3154dae` 2,081,483,128; Windows Demo
  `acf095ef...728e1` 964,692,880; Linux Demo `db406e85...590b95`
  789,670,652; `android-ea-39` `6544af50...eec058` 1,391,871,418;
  `android-demo-40` `c0a4fb29...809c27` 947,347,942. Demo smoke test passed.
- Lesson (Rauel, Nov 18): the lap art sat on the boost meter and my own
  screenshot showed it. Check every HUD change against the other HUD
  pieces (overlaps) before building.
- AGENTS.md: a simple on-screen move doesn't need the 40 questions.
