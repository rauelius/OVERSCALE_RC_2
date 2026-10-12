# Soc-Car update — G00031 baseline

For the latest playtest changes and Racing audit, see
[MODE_FEEDBACK_G00034.md](MODE_FEEDBACK_G00034.md).

For the subsequent G00033 speed, weight, demolition, goal and other-mode
polish, see [MODE_POLISH_G00033.md](MODE_POLISH_G00033.md). The notes below
record the earlier G00032 pass and its parameter/test results.

Implemented October 9–10, 2026. This is a reference-informed pass, not
an exact reproduction of another game's proprietary physics.

## Video comparison and handling pass

Both supplied recordings decoded successfully, including the AV1 Soc-Car
recording on F:. Reviewed sampled frames and movement sequences from the
Rocket League reference and the latest Soc-Car gameplay. The Soc-Car
wall/goal sequences around 00:18–00:24 and 01:00–01:06 showed large camera
banks; the reference wall sequences around 05:26 and 08:26 informed a
steadier aiming frame. High-ball footage also informed vertical tracking.
These observations guide original tuning; video does not reveal exact
physics constants. Audio was not assessed from the recordings.

- **Camera:** level arena horizon during wall driving and rolls, vertical
  ball tracking without the previous 4.5-unit height clamp, rounded-corner
  constraints, collision ray clearance and immediate reset after teleports.
- **Steering:** speed-dependent turn rate, from 3.1 to 1.55 radians/second,
  with smooth angular response. Powerslide uses 3.5 radians/second and low
  grip while held; direction can reverse immediately. Releasing it cannot
  trigger the shared racing controller's minimum-speed drift kick.
- **Aerials:** smoothed pitch/yaw input, momentum preserved while rotating,
  and dodges along the car's actual forward/right axes. Tilted wall/aerial
  dodges retain their vertical component. Kickoffs and respawns clear stale
  dodge and angular state.
- **Ball contact:** shot assistance now uses closing speed into the ball,
  rather than total relative speed. Fast grazing contact produces a smaller
  nudge; a direct approach still produces a strong shot. Rubber ball bounce,
  gravity and damping retain the earlier settings.
- **AI adaptation:** attackers aim at the predicted ball position once
  lined up, brake for nearby turns, and use powerslide at lower speeds.
  Initial 1v1 testing exposed circling with the new steering; after these
  changes two 120-second runs produced 30 and 20 touches, respectively.

The shared controller calls these additional hooks only when its attached
rig implements them. Racing, stunt and battle retain their existing paths.

## Changes and evidence

- **Air boost:** `scripts/car.gd` adds an opt-in `rig_air_boost` flag, enabled
  only by `scripts/soccar/soc_rig.gd`. The shared controller no longer drains
  or redirects Soc-Car airborne boost. The rig owns nose-directed thrust,
  consumption, and the final partial tick. Full boost lasts approximately
  three seconds instead of 1.5. Ground boost and other modes keep defaults.
- **Match endings:** `soc_ball.gd` reports up to eight physics contacts and
  resets its floor state on repositioning. `soc_manager.gd` uses actual floor
  contact instead of ball height at zero time. Both leading-team finishes
  and tied-score overtime pass tests with a rotating airborne ball.
- **Goal-edge containment:** `soc_field.gd` adds four collision/visible side
  faces at runtime, closing the exposed ends of the curved floor beside the
  flat goal approaches. The original generator leaves the under-fillet
  cavity accessible from the goal approach. No generated scene was rebuilt.
- **Multi-car ball contact:** all contacts sample the same starting position
  and velocity. Impulses combine, penetration corrections average, and the
  result is capped immediately. Reversing car-list order preserves a symmetric
  pinch result. Custom car-ball contact remains discrete; grazing contacts
  and crowded corner pinches still need manual stress testing.
- **AI:** an attacker keeps its role until another available teammate is
  more than four units closer. Kickoffs still select the nearest car.
  Approach targets respect the rounded flat floor and retain access to the
  goal corridor. This is a small stability improvement; prediction still
  extrapolates ball velocity rather than simulating future wall bounces.
- **Dodgeball:** the existing Soc-Car-only shader now depicts textured orange
  rubber. `dodgeball_impact.wav` is original synthesis from
  `tools/make_dodgeball_sfx.py`, documented in `assets/sfx/SOURCES.md`.
  Car hits and arena impacts use strength-dependent volume and pitch;
  resting contacts are gated to avoid continuous chatter. Ball gravity,
  bounce and damping have not been arbitrarily retuned.

## Validation

Godot executable: `C:/Users/Rauel/Desktop/Godot_v4.7.2-stable_win64_console.exe`.
Checks ran on a temporary imported copy of the project, preserving the
workspace's source and avoiding generated import caches in the deliverable.

- Selected modified GDScript resources loaded without parse failures.
- `tools/tests/soccar_regression.gd`: **23 checks passed**, covering boost
  duration/partial ticks, leading/tied expiry, spinning-ball landing,
  car-list-independent pinches, speed cap, role retention/handoff, corner
  targets, goal access, under-fillet cavity closure and boosted driving at all
  four goal approach edges. Side-crossing rays miss all four exposed sides in
  the original G00031 scene and hit collision faces in this update.
- Existing `tools/tests/soccar_test.gd` movement suite: **10 checks passed**.
- `tools/tests/soccar_feel_test.gd`: **12 checks passed**, covering turn
  rate, powerslide reversal/release, aerial rotation and momentum, tilted
  dodge, respawn state, grazing/direct shots and camera behavior.
- Existing match suite, extended to assert active-car containment: **120
  simulated seconds each in 1v1, 2v2, and 3v3**, all checks passed.
- Additional instrumented 3v3 match: 180 simulated seconds, no visible
  car escapes observed.
- Racing `scrape_test.gd` and `turn_jump_test.gd -- drift` completed;
  drift-jump diagnostic values matched the earlier baseline.

Run the new regression from this project directory in PowerShell:

```powershell
& 'C:/Users/Rauel/Desktop/Godot_v4.7.2-stable_win64_console.exe' --headless --path . --fixed-fps 60 --script res://tools/tests/soccar_regression.gd
```

For AI matches, set `PART=match`, `SIZE=1`, `2`, or `3`, and `SECS=120` as
environment variables, then run `res://tools/tests/soccar_test.gd` with the
same engine flags. Some existing collision cooldowns use wall-clock time,
so accelerated simulation is not a substitute for normal-speed playtesting.

## Oct 11–12: dodge and boost rework, supersonic (from Rauel's write-up)

Boost pads are gone (Oct 11 morning): powerslides charge the meter.

**Dodges** (`scripts/soccar/soc_rig.gd`). One system for every direction:
- The stick picks one of 8 directions relative to the car; how far it's
  pushed doesn't matter. With no stick, the second press is a plain double
  jump.
- An instant push of `DODGE_IMPULSE` (8 m/s) that way. It can go past the
  boost cap; drag brings the speed back.
- A fixed full turn over 0.5 s around the car's middle, with air control
  off. Near the floor in the last half of the turn, it finishes early so
  the car lands on its wheels.
- Pulling the stick the opposite way within 0.2 s cancels the turn. The
  speed stays and air control comes back.
- Available for 1.25 s after leaving the ground, by a jump or by driving
  off something. One per airtime, except a flip reset: all four wheels on
  the ball give it back (`soc_ball.gd`).
- The racing wall scrape is off during dodges (it took the floor for a
  wall). The camera holds the pre-dodge heading.

**Boost** pushes along the nose on the ground, in the air and mid-flip. In
the air, only the speed along the nose is capped. On the ground, boosting
no longer drags an over-cap speed back down. The 3 s meter and powerslide
charging are unchanged.

**Supersonic** starts at 99% of 28 m/s while boosting and ends below 95%.
It fires a sonic boom: a shockwave ring, a flash, a ground ring,
`sonic_boom.wav` and a camera kick (+8° field of view, 1.6 m pull-back).
Two light streaks trail while it lasts. The demolition rule is unchanged
(≥ 97% of top speed).

**AI** (`soc_ai.gd`) no longer pitches up mid-dodge.

**Tests:** `soccar_regression`, `soccar_feel_test` (7 new checks),
`soccar_test PART=moves`, `soccar_goal_exit_test`, `feedback_g34_test` and
`mode_polish_test` all pass (0 failed, Oct 12).

**For Rauel to confirm with a controller:** the burst size (8 m/s), turn
time (0.5 s), dodge window (1.25 s), cancel window (0.2 s), and the
supersonic camera kick.

## Remaining checks

Controller response, camera comfort, dodgeball appearance and sound need
rendered hands-on review. No standalone Windows export was produced;
export templates were not found in the standard local installation folder.
Existing shutdown resource-leak warnings and environment certificate/editor
settings errors remain separate from these functional test results.

Import `project.godot`, press F5, and choose Soc-Car to play this version.
The cumulative `SocCar_Feel_Update_G00031.zip` bundle contains changed files only;
extract it into a copy of the original project root to apply the same update.
The earlier `SocCar_Update_G00031.zip` remains available as the previous pass.
