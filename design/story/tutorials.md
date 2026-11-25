# Amelia & Jozi tutorials (Nov 25, 2026)

The script is the project doc `claude/story-tutorials-script-nov25.md` (Wheel-Ball Steps 8-10, catching the ball, were added Nov 25). Voices: `claude/voice-delivered-nov25-tutorials.md` and `claude/voice-delivered-nov25-tutorial-catch.md`. Request: `claude/story-request-tutorials-nov25.md` and `claude/story-request-tutorial-catch-lines-nov25.md`.

- **Lines as voiced:** `design/story/tutorial_lines.tsv` (file, speaker, mood, line), from the recording scripts' `lines.tsv`.
- **Steps:** `tools/story/tutorials_to_json.py` (the on-screen text with every `[key]` filled from the input map) builds `assets/story/tutorials.json`.
- **Voices:** `assets/sfx/voice/tut/tut_<mode>_<NN>.ogg` and `tut_wheelball_catch_<NN>.ogg`.
- **Code:** `scripts/tutorial/`:
  - `Tutorial`: the flow, the save
  - `TutorialRunner`: the box, the lines, the steps
  - `TutorialMode` and one per mode: what each step sets up and when it's done
- **Test:** `tools/tests/tutorial_test.gd`. Stills: `tools/tests/tutorial_still.gd`.

## Rauel's answers (Nov 25)
**Where and how it runs**
- TUTORIAL is last in each mode's menu, with ✓ once done. The first visit to each mode's menu offers it once.
- Driver select comes first. One player.
- The car is held during the intro. The level's music plays quieter under the voices, and the player's driver is quiet.
- Lines move on when the voice ends.
- A step's reminder plays 12 s after its lines end, then every 25 s.
- SKIP TUTORIAL is in the pause menu and gives no ✓. Replays are allowed.
- The checkmark is saved per save slot (`tutorials.cfg`).

**Racing** (Backyard Canyon, no opponents, the lap count hidden)
- Rings mark the targets; they follow the track ahead of you.
- **Done when:**
  - Drive: through the gate.
  - Drift: a 1 s drift.
  - Boost: boost held 1 s.
  - Pad: over any boost pad.
  - Honeycombs: 4 picked up.
  - Hover: 0.5 s.
  - Trick: one air trick.
  - Slam: one slam.
  - Espresso: all 3 shots used.
  - Dart: hits the dummy (another dart if it misses).
- **Final step:** a fresh 1-lap race against 3 slow dummies. Not first: the reminder, then the lap again.

**BattlesVille** (Merry Den Mall Rooftop)
- Just you, with health locked full.
- Dummies sit still and never shoot. The match never ends by itself.
- The pipe for the hop step is a grey bar drawn in code. The props named in the lines (vents, pretzel stand, planter) are whatever is ahead.
- A missed weapon shot tops up one missile.

**Basher Park** (the Airport, no clock)
- **Done when:**
  - Flip: a banked flip or spin.
  - Grind: 1 s on a rail.
  - Transfer: a TRANSFER.
  - Manual: 1.5 s.
  - Wall: a WALL RIDE then a WALL JUMP.
  - Hover: 0.5 s.
  - Fly: 1 s of boost-flying.
  - Slam: SLAM BOUNCE or SLAM DRIFT.
  - Roll: BARREL ROLL.
  - Special: any driver special.
  - Combo: a banked combo of 3 or more tricks.
- Rings mark the baggage-cart rail and the container rails.
- After 20 s on the special step, the driver's own special inputs show.

**Wheel-Ball** (Trinity Stadium, Practice with the boost meter on)
- **Done when:**
  - Touch: you bump the ball.
  - Ball cam: switched on (it starts off for that step).
  - Boost: you boost into the ball.
  - Jump hit: you touch it in the air (the game pops it up).
  - Dodge: a dodge flip into the ball.
  - Powerslide: 1 s.
  - Trick: one air trick.
  - Fill: the orange meter full.
  - Catch: the ball on your nose.
  - Release: you let go with the powerslide.
  - Goal: a goal.
  - Goalie: a goal past a dummy goalie that slides slowly across its goal.
