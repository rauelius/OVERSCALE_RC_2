# Grey's drone in Basher Park, farther out (Nov 22, 2026)

Rauel: "In basher-park can you put the Drone w/Grey a bit further back from the player. He is barely in the screen with how close he is to the player."

**CONFIRMED before the fix (stills, Airport):** all three Basher visits had most of the tablet above the top of the screen. The visits:
- the start countdown: 3.6 m ahead, 6.8 m up
- the last 10 s: 9 m ahead, 8.5 m up
- the big-combo watch: 9 m ahead, 4 m right, 9.5 m up

The cause was the much closer Basher camera of Nov 21.

## What changed (`scripts/race_drone.gd`, `basher = true` set by `stunt_manager.gd` and `big_combo_show.gd`)
Rauel's answers to the 40 questions:
- **Placement:** every visit moves farther out in front, to **14 m ahead and 8.5 m up** (Q1, Q2, Q4). The whole drone and tablet are on screen, in the top middle above the park's big messages (Q3, Q15, Q16). His size is unchanged (Q7).
- **Big-combo watch:** stays 4 m off to the right, at the same height as the other visits (the +1 m put his rotors off screen). It can pass behind the S C A L E box: Grey is a background effect (Q5, Q17, Q21).
- **Cheer:** drops 0.5 m (Q6).
- **Direction:** follows the **camera's view**, not the car's nose, so he stays steady while the car spins (Q8).
- **Walls:**
  - A wall between the camera and Grey brings him closer, but never closer than **9 m** (Q10, Q24).
  - As he comes closer, he goes lower so he keeps the same spot on screen. That can put him over a message for that moment (Q25).
  - If he's still blocked at 9 m, he stays there, hidden for a moment (Q26).
- **Ceilings:** under a ceiling he drops below it (Q9, Q22).
- **Movement:** he glides between spots, checking ten times a second (Q23).
- **Unchanged:**
  - Arrival time, leaving, the 3D hum (softer at the distance), and following the car (Q18–Q20, Q30, Q31).
  - The rescue drone (Q29) and racing's drone (Q11).
- **Scope:** every Basher run (Competition, Career, Free Roam / Hang-Out, story), each split-screen player in their own view, and the Demo (Q12, Q13, Q32).

## Test
`tools/tests/grey_drone_basher_test.gd` (run under xvfb at 960x540) checks every visit in all nine parks:
- the drone and tablet are on screen in the top half
- whether anything hides him (allowed only at the 9 m limit)
