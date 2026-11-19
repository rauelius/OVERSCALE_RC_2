# Nov 19: multiplayer with the updates, and the Entry Phone setting

Rauel's 40 answers (Nov 18-19, late night). Work in progress until marked done.

## Multiplayer
- Check both online (LAN) racing and split screen.
- Online races get **all the new items**, **the new odds table** (ItemOdds) and **two item slots**.
- **Honeycombs online:** the same rows on every computer; a comb one player takes is gone for everyone; dropped combs land for everyone. The comb meter (+25) the same.
- **Bots online:** the host picks the difficulty in the lobby. **No rival online.**
- Other players' **air tricks** show online.
- **Hammer of Tyrone:** the road wave on every screen, hits whoever it reaches. **Spotlight Shy:** every other racer shrinks on every computer. **Bees Knees:** others see the bee, and it hits them. **Oh Rob-E:** steals from anyone (the item leaves their slot). **Black-Coffee:** the splat on the hit player's screen.
- The **countdown drone with Grey** for everyone online.
- Test: two copies on one machine here, then Rauel on two PCs.
- Split screen: check each view (HUD art, Grey's lap drone, both slots, no overlaps). The P tag stays where it is.
- Online Battlesville and WheelBall: leave alone.

## Entry Phone (a new lowest graphics setting, below Phone-Class)
- Offered in Settings on Android and PC.
- **Default on Android for phones under 4 GB RAM**; other phones keep Phone-Class.
- 3D at 50% (Phone-Class 60%). Starts at a steady 30 fps (players can change it). Draws out to 250 m (Phone-Class 400 m).
- Scattered plants, grass, trees and rocks: about 20% kept (Phone-Class 40-50%). Small scenery stops at 15x its size (Phone-Class 25x).
- Inda-Zone: most decorative plants go (a few by the road stay). Jesters Courtyard: arcade cabinets cars can't touch go. Wolf Forest: slot machines cars can't touch go. Parked cars: all gone.
- Lamps glow but light nothing. Particles halved. Crowd cards and background people gone.
- Every mode. The HUD stays as is. 6 cars as now.
- Also look for the heaviest decoration in other levels and cut what cars can't touch; list what was cut.
- Textures/stills at half size: **skipped** (it would need a separate Android build; Rauel: skip).
- Builds for testing: Windows EA + Android Demo.

## Done (Nov 19, early morning)
- **Entry Phone** (1e4fd79): `Settings.QUALITY.entry`, `Settings.phoneish()`, `EntryTrim` (scripts/entry_trim.gd), ScatterMesh 20% / no parked cars / no crowds. Android default when the phone reports under 3.5 GB (phones sold with under 4 GB). Jesters: Rauel chose (Nov 19) that every cabinet keeps its main body and drops its extras, since all 117 line the track. Also cut on Entry Phone: plants away from the road in other levels' baked dressing (Wolf Forest 293 pieces), background people (Elm City Spiral 212 meshes, Backyard Canyon's fans). Every collision stays. Test `tools/tests/entry_phone_test.gd`.
- **Online** (d783433): everything above. `PROTOCOL` 2 (older builds can't join newer). Tests: `tools/tests/net_race_test.sh` default, `FORCE_ITEM=robe,bee,spot,hammer,coffee,cold`, `FORCE_ITEM=dart3,top3,espresso3,gold,wrench,bomb,gum1,spring`, `JOINERS=2`: PASS.
  - SUSPECTED: a Springy on another computer's car shows no coil (its jump comes through the race messages).
  - TEST NEEDED (two PCs): tricks' flips on the others' cars, the bee riding along, Rob-E stealing from a person, the shared combs, the lobby's AI DIFFICULTY.
- **Split screen + HUD** (ffa0a78): `tools/tests/hud_overlap_test.gd` (PLAYERS=1..4, DRIVER=) checks no HUD piece covers another. It found the combs counter on the boost meter for drivers without a portrait: moved above the meter.
- Test note: `air_trick_test`'s small-hop steering check failed once and passed on three reruns (SUSPECTED flaky).
- Builds: Windows EA from ffa0a78 delivered. The first Android Demo dispatch was refused by GitHub (billing); Rauel fixed it.
- **Release 11 (Nov 19 morning; Rauel approved the Windows EA, then all six):** Windows EA from ffa0a78 `9688f347...41c5d` 2,300,475,704; from 94930a5: Linux EA `049f54a4...29e6b8` 2,081,492,729; Windows Demo `ed38fc86...705e2` 964,704,672; Linux Demo `f5526e10...244b` 789,682,705; `android-demo-42` `f50f13e0...70f099` 947,356,289; `android-ea-43` `c8c13006...930951` 1,391,883,861. Demo smoke test passed. All on Neo-Eden.
