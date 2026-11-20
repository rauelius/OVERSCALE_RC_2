# Wheel-Ball: tricks, the orange meter and the kickoff launch (Nov 20, 2026)

Rauel's 40 answers. Everywhere Wheel-Ball runs: Exhibition, Story, Practice,
split-screen and online. The demo gets it too once EA is OK'd.

## Buttons (Q1-4)
- Ball cam: **Select** on the controller, **R** on the keyboard (was Y / G).
- Y / G is now the trick button in the air.
- Respawn on Select is **removed** from Wheel-Ball.
- Practice's "restart kickoff" (was Select) moves to the **pause menu** only.
- HUD label shows the button for the device in use: "(SELECT)" on a
  controller, "(R)" on keyboard.

## Tricks (Q5-8, Q21-25)
- Racing's full set (barrel roll, front flip, backflip, corkscrew, doubles
  in a chain), picked by the stick. Any time in the air.
- The flight path is unchanged; tricks only fill the orange meter.
- An A dodge cancels a trick (no penalty) and the dodge happens.
- Touching the ball, another car or a wall cancels it (no penalty).
- Same glow, flash, sparks and sounds as Racing. **No text popups.**
- The A dodge/flip doesn't count for the meter (it keeps its boost gain).
- No tricks while tackled or carrying the ball.
- Tricks give no boost.

## The orange meter (Q9-18)
- A finished trick adds 20%; each later one in the same jump +5% more
  (20, 25, 30...). At any boost level.
- Landing: the jump's tricks are banked and stay until used, tackled, a
  goal or the next kickoff.
- A sloppy landing (landing mid-trick) loses that jump's tricks; the banked
  part stays.
- Drifting on top keeps today's rule (full boost + circling). When you stop
  drifting, the meter drains fast **all the way to 0**, trick part included
  (Rauel confirmed: drifting after tricks is a gamble, fill it or lose it).
- Full from tricks: same as today (5 s charged, pulls the ball in).
- One colour on the HUD ring.

## Bots (Q26-28, Q34)
- Bots trick only when far from the ball; better bots trick more.
- Their tricks fill their meter by the same rules.
- Kickoff charge by skill: hard bots usually, easy bots rarely.

## Online (Q29)
- Tricks and the meter are synced.

## Kickoff launch (Q30-36)
- Same as Racing: gas held from "3" = charged launch; pressed just before GO
  = smaller perfect start. Too early: no launch, no penalty.
- Boost stays at 33; the launch is a speed burst only, smaller than Racing's.
- Every kickoff. Racing's launch effects and sounds.

## Text and builds (Q38-40)
- Update the in-game controls text and a manuals note.
- Test builds: all three EA.

## Built (Nov 20)
- `soc_rig.gd`: Select/R ball cam, no respawn (`car.reset_respawns`),
  tricks on (`trick_by_rig`, no boost), `TRICK_FILL` 0.20 / `TRICK_CHAIN`
  0.05, `trick_pending` banked on landing, `_trick_hold` (no drain until a
  powerslide adds on top), `meter()` for the HUD, glow and online.
- `car.gd`: `cancel_air_trick()`, `trick_hit_cancels` (a bump or a wall
  touch cancels; only the floor mid-trick is sloppy), launches take
  boost/speed/pad numbers.
- `soc_manager.gd`: the kickoff launch (`LAUNCH_CHARGED` 0.5, `LAUNCH_PERFECT`
  0.3 of top speed, boost kept), bots by skill (about 12% easy, 87% hard
  charge), the ball touch cancels a trick, Practice's "Restart the kickoff"
  in the pause menu, the new hint lines.
- `soc_ai.gd`: hops and tricks only 22 m+ from the ball (not on a tackle
  chase), skill x 0.35 a second; doesn't fill past 75% when 35 m+ away.
- `soc_camera.gd`: the launch's shake and kick. `soc_hud.gd`: "(SELECT)" /
  "(R)". `net_soc.gd`: the trick pose, glow, meter, flashes and launches.
- Test: `tools/tests/wheelball_tricks_test.gd` (31 checks). Kickoff to the
  ball: 1.48 s charged against 1.92 s without (TEST NEEDED: Rauel's feel).
