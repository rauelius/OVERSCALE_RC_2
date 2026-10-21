> Added to the repo Oct 21, 2026 (Claude). GPT's review of the Oct 20 code, as Rauel received it. Applied from its patch: the split-screen controls fix (`scripts/settings.gd`), the menu footage fade and retry fix (`scripts/ui/menu_footage.gd`), the compile check's exit code, and its two regression tests (`menu_loading_regression.gd` changed to wait frame by frame: its one blocking load hung about 1 run in 3 on Linux). Both bugs were reproduced here before the fix (9 and 2 failing checks) and pass after. The logs and screenshots it mentions are not included. Its "Remaining findings" are still open.

# Overscale RC — quality review and verified fixes

Review of the supplied `pocket-racing-main.zip`, October 20, 2026.

**Verdict:** a substantial playable foundation with working mode regressions, but not yet enough evidence to certify premium release quality. This review found and fixed reproducible controls and menu defects. It does not claim a complete controller playthrough, every-track audit, or release certification.

The original ZIP remains unchanged. The updated working project is `pocket-racing-main/project.godot` beside this report. `OverscaleRC-quality-patch.zip` contains only the changed scripts, new QA utilities, and this report. Its `scripts/` and `tools/` folders merge into the supplied project's root. Back up your working project before merging; compare changes if it has advanced beyond this archive. No car handling, mode rules, save format, artwork, or names were redesigned.

## Confirmed defects fixed

| Severity | Reproduction and root cause | Change | Evidence |
|---|---|---|---|
| High | During an active split-screen session, rebind Boost in Settings. Shared actions change but `p1_`–`p4_` copies keep the old inputs. Reset controls removes those copies completely. | `scripts/settings.gd` now rebuilds player actions after rebind, reset, and loading settings, using the existing `Players.build_actions()` method. | New `settings_split_regression.gd`: 8 failing checks before the fix; all 12 checks pass after it, including three isolated controller devices. |
| Medium | The first menu footage load reveals an empty gray world because the fade target starts at zero. If that load fails, its retry timer never runs because no coverage camera exists yet. | `scripts/ui/menu_footage.gd` holds the initial fade until footage is ready and advances retries independently of the coverage camera. | New `menu_loading_regression.gd`: both checks fail before and pass after. Real Forward+ capture confirms footage appears. Real-time mute check finds 152 sound players, zero loud, with late hazard sound muted. |
| Medium (QA) | `tools/tests/compile_check.gd` prints failures but always exits successfully, allowing automated checks to appear green. | Returns exit code 1 when any requested script fails to load/instantiate. | Deliberately missing probe returns 1; final check of all 258 scripts under `scripts/` returns 0. Default test scope remains unchanged; supply `FILES` to cover all scripts. |

The split-screen fix is deliberately small. Physical controllers, reconnect behavior, and rebinding while holding an input still deserve manual testing. The menu retry test simulates the no-coverage retry state; it is not an exhaustive corrupt-resource campaign.

## Tests actually performed

Engine: installed Godot **4.7.2 stable**, Windows. Rendered captures used **Forward+ / Vulkan, AMD Radeon RX 7900 GRE**, 1600 × 900. Automated tests used isolated APPDATA folders inside this review directory; they did not use the user's normal records/settings. Some existing diagnostics erase saves, so keep that isolation when rerunning them.

| Check | Observed outcome | Log |
|---|---|---|
| Fresh editor asset import | Completed, exit 0, with UV/tangent errors described below | `import2.log` |
| All gameplay scripts | 258 checked, zero failures | `compile-final.log` |
| Project's configured intro/main startup | 600 fixed-rate frames, exit 0, no script errors | `startup.log` |
| Split-screen settings regression | 12 PASS | `settings_split_regression.log` |
| Menu load regression | 2 PASS | `menu_loading_regression.log` |
| Soc-Car regression | 24 PASS: boost accounting, expiry/overtime, pinches, roles, containment | `soccar_regression.log` |
| WheelBall rules | 49 PASS: scoring, carrying, tackles, AI scenarios, celebration, overtime | `wheelball_rules_test.log` |
| Mode polish | 24 PASS: combat cover, soccer contacts, stunt transitions | `mode_polish_test.log` |
| G34 feedback regression | 15 PASS | `feedback_g34_test.log` |
| Basher Oct 14 regression | 22 PASS: rails, wall movement, hovering and resource drain | `basher_oct14_test.log` |
| Battlesville rooftop match | Winner Samantha at 113.9 simulated seconds | `battle_test.log` |
| Backyard Canyon race/replay | Player finished at 57.1 s; replay played and returned to overview; test PASS | `replay_clean_test.log` |
| Four-player race simulation | Four views created, race entered play, 30 simulated seconds without script errors | `split-four.log` |
| Garage back navigation | 2 checked, zero failures | `garage_back_test.log` |
| Settings persistence diagnostic | Boost rebind V survived save/reload; music 40% persisted; reset restored E/Ctrl | `settings_test.log` |
| Menu footage audio | 8 cars, 152 players checked, zero loud; late hazard muted | `menu-mute-realtime.log` |

The seven assertion suites above total **148 passing assertions**. Other listed tests are diagnostics or flow checks; their exit codes alone are not proof of correctness. The first accelerated menu-mute run exhausted its frame limit before threaded loading completed and printed `no footage loaded` despite exit 0. It was rerun with `--max-fps 60`, and actual audio assertions then passed. Do not count that first run as a pass.

Screenshots: `menu-after.png`, `wheelball-after.png`, `race-after.png`. The race capture shows its intro, not a driven lap. The replay test drives the lap automatically. No human/controller feel assessment was performed. Headless timings are **not GPU benchmarks**, and the split-screen diagnostic's tiny headless viewports are not evidence of TV readability or 60 fps at full resolution.

## Remaining findings and release gates

1. **CONFIRMED, medium: mesh import errors.** The completed import logged 624 instances of `UVs are required to generate tangents`. Import succeeded and sampled scenes render, but that is not a clean asset pipeline. Identify the emitting GLB surfaces, supply UVs where normal mapping requires them or correct the import/material settings for intentionally untextured meshes, then reimport and compare lighting. Do not blindly regenerate every mesh. Initial missing-font messages occurred before fresh import completed; later runs loaded the font successfully.
2. **TEST NEEDED, release gate: standalone Windows build.** No usable installed export-template set was found in the normal template location. A standalone export and clean-machine launch were not performed. Verify exported dynamic resources, menu footage, intro, save/reload, credits, and a full event in each shipped mode.
3. **TEST NEEDED, release gate: complete content coverage.** One race/replay and one battle match are not an all-track/arena clearance. Automate every track's start/checkpoint/reset/finish path; run every shipped arena, Grand Prix progression, and longer sessions. Check results/retry/menu loops and saves across restarts.
4. **TEST NEEDED, high: controller and couch play.** Test 1–4 physical controllers, hot unplug/reconnect, independent assignments, pause/rebind/reset, full race completion, and four-way HUD at television distance. Check wrong-way recovery, repeated resets, alt-tab, and simultaneous inputs.
5. **TEST NEEDED, high: performance and feel.** On the intended minimum hardware, capture rendered CPU/GPU frame times and hitches for a crowded race, busy battle, and four-player session. A proposed 60 fps target means 16.7 ms per frame, but hardware targets and acceptable worst-frame behavior need definition. Measure input latency, collisions, drift release, jump/landing recovery, camera occlusion and camera transitions with a controller.

No open crash or softlock was verified in the exercised paths. That is a limited positive result, not evidence that none exist elsewhere.

Every engine run also logged `Failed to read the root certificate store`. This did not prevent these local tests; its cause was not established. Online connectivity and TLS behavior remain unverified. No claim of a wholly error-free run is made.

## Presentation assessment from the captures

The toy-scale track concept, distinctive vehicle silhouettes, large titles, and strong orange selection state give the game a recognizable identity. The most useful next polish pass is clarity rather than more modes:

- **SUSPECTED usability gap:** WheelBall's bottom control tutorial is a long, small, controller-only line in the sampled capture. Test first-time keyboard use and couch distance; consider device-aware prompts and short contextual lessons for carry, tackle, and upper-goal shots.
- **SUSPECTED visual inconsistency:** Highly detailed logos and meters sit over much simpler environments. Review lighting, material contrast, and sign density together so gameplay objects remain the focus. The menu footage capture is hazy; evaluate several random tracks before changing a global setting.
- **TEST NEEDED:** Feedback must remain understandable during motion and noise: drift charge thresholds, boost exhaustion, incoming damage, score changes, landings, and recovery. Screenshots cannot establish that.

For the requested quality bar, use a small repeated playtest: a new player can choose a mode, understand its goal, recover from a mistake, finish, and replay without help; an experienced player can predict control and collision outcomes. Record observed failures and fix the most frequent interruption first.

## Architecture map

- `project.godot` input actions → `scripts/players.gd::build_actions()` per-player copies → `scripts/car.gd::_strength()`, `_just_pressed()`, `_physics_process()` shared controller. AI uses `bot_input` through the same car controller.
- Racing: `scripts/ai_driver.gd` → car → `scripts/race_manager.gd` checkpoint/lap/finish logic → RaceHUD, records/ghosts, overview and replay.
- Basher: shared car plus `scripts/stunt/stunt_rig.gd` trick/combo state → `stunt_manager.gd` session scoring → stunt HUD/results.
- Battlesville: `scripts/battle/battle_ai.gd` plus battle rig/specials → `battle_manager.gd` match/wreck logic → battle HUD/results.
- WheelBall: `scripts/soccar/soc_ai.gd` role decisions → SocRig/car movement; SocBall resolves custom car/ball contacts → SocManager scoring/clock/roles → soccer HUD/results.
- Settings/InputMap and Players own bindings; SaveHome migrates the old game-named folder; Records and mode-specific stores handle persistence. SaveHome was inspected but migration failure handling was not exercised.

## Reproduction

Use the installed Godot executable path for your machine. From the project root, set `$env:APPDATA` to a new test folder whose parent contains no normal game saves. Use `Start-Process -Wait -PassThru -WindowStyle Hidden` on Windows to collect the engine exit code reliably.

Typical engine arguments:

```text
--headless --path <project> --fixed-fps 60 --script res://tools/tests/settings_split_regression.gd --log-file <log>
--headless --path <project> --fixed-fps 60 --script res://tools/tests/menu_loading_regression.gd --log-file <log>
--headless --path <project> --max-fps 60 --script res://tools/tests/menu_footage_mute_test.gd --log-file <log>
```

Quote paths with spaces. For the all-script check, populate `FILES` with space-separated `res://scripts/...gd` paths recursively, then run `compile_check.gd`; unset it afterward. For four-player smoke testing set `PLAYERS=4`, `SECONDS=30`, `TRACK=backyard_canyon`, run `split_test.gd`, and clear those variables afterward. Screenshot helper `quality_visual.gd` takes `QA_SCENE` and absolute `QA_OUT` and requires a real renderer, not `--headless`.
