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

## Next: Phase 2 (countdown/lap drone, honeycombs)

## Phase 1 fixes from Rauel's test (`581c70e`)
- Rauel: launch fire went out the sides (should be behind); wanted more flames and sparks while charging and the back of the car shifting left/right; item roll "horrid": any press seemed to pick, no sound, no time to roll; close camera good but a sustained boost should let the car pull away a little.
- Item roll: `RCCar.ITEM_ROLL_TIME` 2.0 s, `item_roll_left`; nothing can be used or dumped while rolling; only the fire button stops it early (doesn't fire); `item_revealed` signal -> `RaceHUD.reveal_item` (the HUD rolls until then; slows toward the end). Bots wait (`AIDriver._think_item`). The tick is an AudioStreamWAV made in code (`RaceHUD._tick()`, 45 ms blip): `ui_move.wav` is only 23 ms.
- Launch: two jets out of the back at the rear wheels (`_side_flames`, now pointing +Z); while charging, flickering small jets, `_rev_sparks` (110 each) and a stronger light; body yaw shimmy (`RCCar._shimmy`, about ±3.7°) on top of the normal yaw.
- Camera: `ChaseCamera.BOOST_PULL` 1.4 m while `is_turbo()` (races, both views), eases in 1.6 m/s, out 1.1 m/s.
- Release 5 (all six from `581c70e`): Windows EA `ec69a3e7...aa5ddf7` 2,283,320,926; Windows Demo `ebb24ec0...a47bec` 947,504,312; Linux EA `ed048dd7...ed242f` 2,064,575,814; Linux Demo `e25b4b51...d9209a` 772,708,372; `android-demo-15` `12719d84...57eab7` 930,132,677; `android-ea-16` `146eecff...dd1f39c` 1,376,540,513. Demo smoke test passed (fresh save).
