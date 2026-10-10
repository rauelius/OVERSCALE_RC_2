# G00034 — playtest feedback

Implemented October 10, 2026, on the G00033 project. Original source ZIPs
remain unchanged. These are original mode-specific tunings informed by the
supplied video review; they do not reproduce proprietary physics exactly.

## Soc-Car

CONFIRMED: the previous forward dodge delivered its entire speed impulse
in the air. A near-ground, upright forward second jump now completes a
0.32-second flip, drops promptly and adds a 5-unit speed kick on a flat
landing. Its smaller takeoff kick is 6 units. Both remain capped by the
soccer speed limit. Holding forward during the move no longer starts
another pitch rotation before touchdown. High aerial and sideways dodges
retain their existing behavior; wall landings do not receive this bonus.

CONFIRMED: sustained boost previously had no additional stage. Holding
boost with the steering centered for 1.2 seconds now raises the cap from
34 to 36 over 0.4 seconds. Release, substantial steering, empty boost or a
reset clears that stage. Normal driving remains capped at 24. Demolition
still uses the original 34-based speed threshold, so the new cap does not
quietly change its contact requirements.

Files: `scripts/soccar/soc_rig.gd`, `scripts/soccar/soc_manager.gd`.
Reference: [official supersonic/maximum-speed distinction](https://www.rocketleague.com/news/patch-notes-v1-78).
The reference's values are not Pocket Racing's units or tuning targets.

## Battlesville

CONFIRMED: all wounded bots previously sought health below 40 HP from up
to 110 units away. With two or fewer living opponents, they now only hunt
health below 18 HP and within 35 units. Healing starts an 18-second break
from health hunting at that stage, or eight seconds earlier in a match.
Their guns, pickups, health amounts and player healing remain unchanged.
Team members are excluded from the remaining-opponent count.

Files: `scripts/battle/battle_ai.gd`, `scripts/battle/battle_rig.gd`.

## Basher Park

CONFIRMED: steep-ramp departure preserved sideways velocity, while lip
launching added an inward drift and shifted position without sweeping for
obstacles. Those launches now travel vertically, preserving their upward
launch strength and existing trick controls. The position adjustment is
collision-tested. An upward shape sweep also limits movement beneath a
ceiling, including when the car points vertically. No ceiling collision
has been disabled, and the rig does not grant passage through roofs.

File: `scripts/stunt/stunt_rig.gd`.

## Racing audit — no implementation changes

The shared `scripts/car.gd` and every script outside the three mode folders
are byte-identical to the pre-G34 backup. No racing scenes, save formats,
input actions or project configuration were edited. Tests used a temporary
copy named `Pocket Racing G34 Audit` to separate their save profile.

- CONFIRMED, medium priority: Backyard Canyon's six racers completed three
  laps. Tyrone fell once and Casandra twice around (-147..-152, -9,
  -376..-382), then recovered. Investigate the nearby route/grind exit and
  boundary before changing recovery behavior; the falls' cause is not yet
  isolated from combat or driving.
- CONFIRMED in automation, medium priority: Gillette Castle's Olivia
  repeatedly recovered near (120, 7, 288), three times in this run. Four
  bots finished three laps; Olivia had two when the 260-second test ended.
  Inspect this terrain/road transition with a controller.
- SUSPECTED: the simple test autopilot stopped advancing at Gillette
  Castle checkpoint 12 despite moving. It has simpler steering than the
  actual opponents, so this is not proof that human lap counting is broken.
  Reproduce the route and checkpoint crossing manually before any fix.
- TEST NEEDED: checkpoint shortcut rejection near elevated roads and grind
  paths. The fallback intentionally accepts some crossings within 30
  vertical units and grants additional lateral allowance around grinds.
  Verify legitimate shortcuts and unintended skips on their specific tracks.

Only these two tracks were exercised; this is not a certification of all
tracks, split screen, replay or Grand Prix.

## Validation

Godot 4.7.2 headless, fixed 60 physics ticks:

- New `tools/tests/feedback_g34_test.gd`: 16 checks passed. The actual
  second-jump sequence landed after 31 frames (about 0.52 seconds) and
  gained exactly 5 units at touchdown. Sustained boost reached the extra
  stage. Critical-health decisions, cooldowns, range and teammates passed.
  Thin-ceiling and repeated upward-thrust tests stayed beneath the roof.
- Existing Soc-Car regression: 23 checks; feel: 12; mode polish: 24;
  four goal-corner exits; battle cover escape: one; soccer movement: ten.
  All passed. The movement test now checks the smaller takeoff kick, while
  the new test independently verifies the landing kick. The high aerial
  dodge check now verifies that it does not force a ground landing.
- 180-second 3v3 soccer: 55 ball touches, score 2–0; all three AI activity
  and containment checks passed.
- Existing 15-scenario Basher diagnostic completed. Vert peak remained
  18.9 units; lip and edge catches, flight, dodge, wall jump, roll and
  manual were exercised. This diagnostic prints observations rather than
  asserting every scenario; its baggage-rail case reported no catch.
- Battlesville rooftop completed with a winner at 93.8 simulated seconds.
  One match is not a balance benchmark. Existing real-time cooldowns also
  make accelerated matches unsuitable for measuring normal match pacing.

Controller playtesting remains necessary for the feel of the new forward
landing, extended boost and ramp tricks. Certificate-store and shutdown
resource warnings also remain from the earlier diagnostics.

The full `pocket-racing-G00034.zip` includes explicit directory entries for
Godot's ZIP importer and excludes generated caches and Git metadata.
Import into a new empty folder, or extract and open `project.godot`.
