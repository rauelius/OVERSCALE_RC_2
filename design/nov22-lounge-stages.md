# Music Lounge stages (Nov 22, 2026)

Rauel asked for new places for the Music Lounge band to play, besides Summers Brew:
- **I-91 Convoy.** Each driver plays on top of their own vehicle going down I-91, on platforms bolted to the roofs.
- **Hubbard Park.** The band shell in Meriden, as close to the real one as possible. It's the James J. Barry Bandshell, built in 1956 of rustic brick and stone.
- **Orangeside Community College.** A band shell like his second photo, with a slide show of Vice Dean's and T-Henny's Basher Park poses.
- **Above the Earth.** A stage high above the Earth, using the Finale's Earth. This replaces the black-hole mountaintop.
- **Under the Sea.** A reverse aquarium, the fish on the outside, using the Finale's sea life.

## His answers to the 40 questions
| # | Decision |
|---|---|
| Q1 | Six stages: Summers Brew plus the five new ones. |
| Q2, Q4 | A **stage-select step before each song** (and each Music Battle). It remembers the last pick. |
| Q3, Q34 | All stages open from the start, in the Demo too. |
| Q5–Q8 | **Hubbard Park:** a summer evening, sun going down. The sign is blank grey. Lawn, path and big trees, with **Castle Craig** on the hill behind. People on blankets and lawn chairs. |
| Q9–Q12 | **Orangeside Community College:** stone wings, a white arch, a blue shell and rows of tan seats. The plaques are stone reliefs of **Vice Dean** (one) and **T-Henny** (the other). The **pose slide show is projected inside the blue shell, behind the band**, a new pose **every 4 bars**, taking turns. Students fill the seats. |
| Q13–Q20, Q33, Q37 | **I-91 Convoy:** full-size versions of each player's **signature car**. **Staggered**: guitar and singer in front, bass and drums behind. Black stage decks with railings and lights on the roofs. **Through Hartford**: the skyline, the gold-domed capitol, the Connecticut River. **Sunset, light traffic.** People in passing cars honk and wave; people on overpasses cheer. Helicopter and chase-car shots plus close shots. Lucius & Jozi share one deck: Lucius plays, Jozi dances. |
| Q21–Q23 | **Above the Earth:** a floating round stage with glowing edges. Black space and stars, with the Finale's Earth big below, slowly turning. No crowd; meteors and satellites drift by. |
| Q24–Q27 | **Under the Sea:** a dry **glass dome** on the sea floor. All of the Finale's sea life outside it (whales, turtles, squid, mantas, fish schools, kelp, coral). Fish crowd closer as you play well. Blue-green water and light rays outside, warm stage lights inside. |
| Q28, Q29 | The cafe's show effects (beams, haze, sparks) on every stage, fitted to it. **No video wall** on the new stages; the college slide show is the only screen. |
| Q30–Q32 | Stage select: a row of **cards with a picture of each stage**, rendered from the game, named Summers Brew, Hubbard Park, I-91 Convoy, Orangeside Community College, Above the Earth, Under the Sea. The last pick is remembered **per save**. |
| Q35, Q36 | Order: the stage picker first, then one stage at a time with a still each, then **one Windows + Linux EA build**. |
| Q38 | **Reuse first**: Castle Craig, Hartford, the Finale's Earth and sea life, the cafe crowd. Stone and shells are built in code. |
| Q39 | Desktop is fine: **prettier first**. |

## How it's built
- **RhythmStage3D** keeps the band where it always is: the floor at `FLOOR_Y`, the slots around z −3.3 to −5, the crowd side at +z. So the show's camera shots, beams and backlights still fit.
- **A stage** is a script in `scripts/rhythm/venues/` that builds its place around that band and animates it each frame. It tells the show what to use:
  - crowd spots (or none)
  - the video wall (cafe only)
  - edge strips and beam positions
  - the haze
  - the ambient sound
- **Summers Brew** is the cafe as it was.
- **The pick:** `RhythmSession.stage_id`, saved in `rhythm.cfg` (section `stage`, per save).

## What was built (Nov 22)
| Stage | Script | Notes |
|---|---|---|
| Summers Brew | `venues/summers_brew.gd` | The cafe as before (the room and its lamps moved to `_build_cafe` / `_build_cafe_lamps`). |
| Hubbard Park | `venues/hubbard_park.gd` | Two fieldstone towers (left taller), stone back wall with two brown doors, sloped canopy, blank grey sign, flag bunting, low concrete stage with steps. Sunset, lawn and path, big trees, Castle Craig on the hill. Families on blankets and lawn chairs, fireflies. New shader `shaders/fieldstone.gdshader`. |
| I-91 Convoy | `venues/i91_convoy.gd` | Each player's signature car (Garage model, RCRig "real" class, 2.65 long), a black deck with railings, edge lights and a light mast on its roof. Very tall cars (the Bee Mobile) are scaled so their roof is at most 1.2. Parade: guitar x −2.1 / mic x 4.2 in front, bass x −4.2 / drums x 2.1 behind. Road lines, lamp posts, a blank green gantry, two overpasses with cheering people, southbound traffic, cars in the outside lane catching up and honking (a horn made in code), Hartford's lit skyline with the pyramid-top tower and the gold-domed capitol, the river and a stone bridge. Helicopter (sweep, high) and chase-car (track, pull_out) shots via `RhythmVenue.shot()`. |
| Orangeside Community College | `venues/orangeside_cc.gd` | White frame and tall white arch, blue shell with downlights, stone back wall and two doors, stone wings with carved plaques (Vice Dean left, T-Henny right: `shaders/stone_relief.gdshader` from their portraits), rows of tan seats, students in 62% of them, campus buildings. Slide show on the shell (`shaders/slide_projection.gdshader`): every 4 bars a new pose, Vice Dean and T-Henny in turn, poses 1–5, a half-second crossfade. |
| Above the Earth | `venues/above_earth.gd` | Round floating deck (radius 5) with glowing rings that pulse on the beat, beam posts round the back, a glowing core underneath. Star sky shader, the Finale's Earth map 380 below, turning. Meteors and satellites drift across. No crowd sounds. |
| Under the Sea | `venues/under_sea.gd` | Glass dome (radius 9.2) with brass ribs on the sand, warm lamps inside. Whales, turtles, a giant squid, manta rays, eels, dolphins (`finale_creature.gd`), five fish schools (`swimmers.gd`) that close in on the glass with the show's mood, kelp, coral, rocks, light shafts, bubbles. Underwater sound. |

- **Picker:** `scenes/rhythm/rhythm_stage_select.tscn`. `rhythm_dev._leave()` sends songs and Music Battles there first (`RhythmSession.after_stage`). A playlist picks once, at its start. The song list behind stays the cafe.
- **Cards:** `assets/ui/rhythm/stages/<id>.jpg`, rendered by `tools/rhythm/render_stage_cards.gd` from each stage's `card_cam`.
- **Test:** `tools/tests/lounge_stages_test.gd` builds all six with a band and runs them (LOUNGE STAGES PASS).
