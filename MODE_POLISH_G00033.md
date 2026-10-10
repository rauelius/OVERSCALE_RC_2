# Pocket Racing G00033 — mode polish

October 10, 2026. Changes follow feedback on G00032. Racing is unchanged;
the shared car controller and every script outside the battle/stunt/soccar
folders match their pre-change SHA-256 hashes. G00032 is retained for rollback.

## Soc-Car

CONFIRMED: the rig retained the shared controller's Racing speed and
acceleration defaults. Normal/boost speed are now 24/34 instead of 32/48;
acceleration is 18 instead of 28 and boost acceleration 32 instead of 70.
Reverse speed is 9, grip 9, gravity 32 and mass multiplier 1.5. This is
arcade weight tuning, not a measured mass copied from video. CharacterBody
mass affects relative car shoves; acceleration, grip and gravity supply
the principal heavier feel. Wall support thresholds/gravity were adjusted
to retain boost-assisted wall driving at the slower speeds.

CONFIRMED: the old demolition check used proximity and speed, allowing
cars traveling together to be demolished without a large closing impact.
Demolitions now require the controller's reported car contact, forward
speed at least 97% of boost speed, a frontal alignment dot product above
0.85, and closing speed of at least 26. Spawn protection lasts two seconds.
The three-second demolition respawn remains. This reduces incidental deaths
while retaining deliberate high-speed ramming.

The forward move is jump, release jump, then press jump again while holding
the stick forward within 1.25 seconds. A forward dodge adds 11 units/second,
flattens the hop, completes its flip in 0.5 seconds and caps total speed at
34. Neutral second jump still jumps; land to repeat the forward dodge.
This follows the jump/forward-dodge interpretation of the supplied Rocket
League reference, rather than adding two independently available air flips.
Low-altitude auto-leveling no longer flattens the nose while boosting or rolling.

CONFIRMED: original goal interiors used square box side/back walls.
`SocField.round_goal_interiors()` replaces their active collision and visible
wall meshes at runtime with mirrored rounded tunnels: three-unit back-corner
radii and two-unit floor/roof fillets. The mouth, goal line, scoring rules,
roof, lights and decorative net/frame remain. Goal walls are magnetic.
Four preexisting goal-approach cavity closures remain in place.

Files: `scripts/soccar/soc_rig.gd`, `soc_manager.gd`, `soc_field.gd`.

## BattlesVille

Reviewed weapon flow, AI pursuit/pickups, ramming, health/armor, turbo,
specials and respawns. The original TM2 manual was used as a reference for
its vehicle-combat design; no TM2 gameplay recording was analyzed in this
pass, and no exact weapon values or assets were copied.

CONFIRMED: `battle_shot.gd` tested all cars before checking cover, so a fast
round could hit a car behind a wall within one physics step. It also accepted
the first car in group order rather than the closest candidate. It now
compares obstruction distances and resolves the nearest eligible car or
wall first. The ghost weapon keeps its intentional wall-passing behavior.
The cover test fails with the original projectile script and passes with
this update. Combat balance, roster and controls remain intact.

CONFIRMED: a heavy bot remained on five-unit-high cover during the extended
match, refusing every way down because the safe-drop limit was 3.5. The
AI's floor probe now permits descents up to six units onto a sufficiently
level solid surface; lethal regions, taller drops and absent floor remain
blocked. This affects bot navigation, not player handling or fall-damage rules.
Files: `battle_shot.gd`, `battle_ai.gd`.

Reference: [Twisted Metal 2 original PlayStation manual, hosted scan](https://oldgamesdownload.com/wp-content/uploads/manuals/twisted-metal-2_ps1_manual_en_no4.pdf).

## Basher Park

CONFIRMED: scripted dodges and jet flight could also receive the shared
stick flip, applying two pitch operations. `stunt_rig.gd` now owns pitch
during those actions and retains the ordinary flip/glide/ground-guard path.
Sideways flat-ground landing correction eases over 0.18 seconds instead of
snapping the heading. Player steering, jumping or grinding cancels it.
Vert landings retain immediate alignment down the pipe: testing a blended
vert correction caused unwanted relaunches, so that change was not kept.
Reset clears transitional flight/dodge/landing state.

Reviewed flip/spin scoring, grind transitions, manuals and combo links against
the reference's distinct air, grind and manual actions. Existing controls,
score rules, manuals and rail catches are preserved. No THPS footage was
analyzed; official control/design references informed this limited polish.

References: [Activision controls and tricks](https://support.activision.com/tony-hawks-pro-skater-1-2/articles/controls-and-tricks-in-tony-hawks-pro-skater-1-2),
[developer discussion of revert/manual combo links](https://blog.playstation.com/2020/08/12/tony-hawks-pro-skater-1-2-warehouse-demo-everything-you-need-to-know/).

## Validation and limits

Godot 4.7.2, temporary imported project copy, fixed 60 Hz headless simulation.

- `soccar_regression.gd`: 23 passed. Partial-boost test updated to use the
  current mode parameters instead of the previous gravity/thrust constants.
- `soccar_feel_test.gd`: 12 passed. Tilted-dodge assertion updated for the
  smaller impulse while retaining its direction/component check.
- Existing Soc-Car movement suite: 10 passed, including forward dodge,
  aerial boost, wall climb/jump, gravity drop, goal and roll.
- `mode_polish_test.gd`: 24 passed, including an actual car-contact
  demolition, incidental-contact rejection, spawn protection, speed/dodge
  limits, curved goal surfaces, smooth landing, combat cover and safe-drop
  acceptance/rejection.
- `soccar_goal_exit_test.gd`: bots escaped all four back corners within
  ten simulated seconds using normal movement controls.
- 180-second 1v1/2v2/3v3 matches: 49/52/46 touches, respectively; all ball
  and active-car containment assertions passed.
- Existing 15-scenario stunt diagnostic completed: flips, combo powerslide,
  vert ramp, flight, rail catches, dodge, roll, manual and reset exercised.
  Vert peak retained the previous 18.9-unit height. This diagnostic prints
  results rather than making every scenario an automated assertion.
- BattlesVille AI combat exercised for 300 seconds: weapons, specials,
  pickups, damage, wrecks and movement observed; the bounded run timed out
  with two survivors. This does not certify a completed round or balance.
- A subsequent extended battle completed at 330.1 simulated seconds. It
  exposed the raised-cover trap described above. The targeted
  `battle_cover_escape_test.gd` then verified that the heavy bot drives off
  that cover onto the rooftop without falling out or being wrecked.
  The same test fails with the original AI, leaving the bot at (-28, 5, -27).

TEST NEEDED: controller feel, demolition frequency in normal-speed play,
goal transitions under crowding, trick smoothness and combat readability.
Some existing cooldowns use real time, so accelerated tests cannot measure
real match pacing. Existing certificate and shutdown resource warnings remain.

The full `pocket-racing-G00033.zip` uses explicit folder entries for Godot's
ZIP importer. No generated `.godot` cache or Git metadata is included.
Import into an empty folder, or extract and open `project.godot`.
