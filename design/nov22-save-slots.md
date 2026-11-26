# Save slots (Nov 22, 2026)

Rauel's request (Nov 22 update doc): save slots for a family or group, in the spirit of his reference picture.
- 9 saves, shown as orbs.
- Copy and Delete.
- Two eggs with floating cubes.
- The game's title scrolling in an 80s style across a baby-blue bar.
- The Cresponia Story Works logo.
- A save-info box.
- A 9-letter name typed on our own keyboard.
- The last-played save loads automatically.
- A saves button in the main menu's upper right.

The screen is our own design, not a copy of the reference.

## His answers to the 40 questions
| # | Decision |
|---|---|
| Q1 | A save holds **all progress**: stories, unlocks, records, garage car and paint, Music Lounge stars, Cinematics seen. **Settings stay per computer**: audio, controls, graphics, cameras and the rhythm timing offset. |
| Q2 | Best times and ghosts are **per save**. |
| Q3 | Progress already on the computer becomes **Save 1**, and the player is asked to name it the first time. |
| Q4 | The Demo and Early Access **share** the saves, as they share the folder today. |
| Q5 | With no save loaded, the save screen comes **after the graphics-preparing screen**. |
| Q6 | The main menu button shows the loaded save's name. |
| Q7 | "Last played" means the last save **loaded**. |
| Q8 | The button reads **SAVES · NAME**. |
| Q9, Q10 | The controller reaches it by moving **right** from the menu list. Mouse: click only, no key. |
| Q11 | B or Escape on the save screen goes back to the main menu. With no save loaded, it does nothing. |
| Q12 | Loading a save goes to the main menu with a short "Loaded NAME" flash. |
| Q13 | Built **in 3D in the game**: eggs, cubes, orbs, the title bar and the info box. |
| Q14 | The eggs are **decoration**. |
| Q15 | A used orb glows and shows its number. An empty orb is dim glass. The loaded save's orb has a ring. |
| Q16 | **Dark-blue pixel letters** on the baby-blue bar, in a free OFL pixel font. |
| Q17, Q21 | The info box shows the **name, one total %**, and the play time small underneath. |
| Q18 | An empty orb's info reads "EMPTY SLOT — A: New save". |
| Q19 | Play time counts while the game is open with that save loaded and the window has focus. |
| Q20 | A on a used orb opens LOAD / COPY / DELETE / RENAME / CANCEL beside it. |
| Q22 | The total % gives an **equal share** to Racing, BattlesVille, Basher Park, Wheel-Ball, the Music Lounge and the Finale. |
| Q23, Q24 | Copy goes to **empty slots only** and keeps the same name. |
| Q25 | Delete asks once ("Delete NAME? This can't be undone.", YES/NO), with **NO** selected. |
| Q26 | The loaded save can be deleted. A save must then be loaded or made before leaving the screen. |
| Q27, Q28 | Names use **A-Z, 0-9 and space**, on an **alphabetical grid** keyboard (letters, numbers, SPACE, DEL, OK). |
| Q29 | A blank name becomes PLAYER and the slot number. |
| Q30 | Split screen and Hang-Out progress goes to the **loaded save** only. |
| Q31 | LAN uses the save's name. |
| Q32, Q33, Q38 | ~~**Android is on the back burner.**~~ **Nov 26 (Rauel): Android has the save slots too**, the same as PC (the SAVES button, the save screen, the startup screen; a phone's old progress becomes Save 1 and asks for its name). First in Android EA version 45. |
| Q34, Q37 | Music: Rauel's `SAVE_ATTEMPT_22.wav` (0:51), **looping**. The first 3:37 MP3 is dropped. |
| Q35 | The song is not in the Music Lounge. |
| Q36 | The menu's own move and select sounds. |
| Q39 | No art request. Everything, the background included, is built in the game. |
| Q40 | Order: the save data first, then the screen, then **one build** (Windows and Linux EA). |

## How it works
- **Where the progress lives:**
  - The loaded save's progress files stay where they are today (`user://`), so the game's code reads and writes them unchanged.
  - Each save also has a folder, `user://saves/slot_N/`, which holds its copy and `meta.json` (name, play time, total %, last loaded).
  - `user://saves/index.cfg` records which slot is loaded.
- **Switching saves:**
  1. The loaded save's files are copied to its folder.
  2. They're cleared from `user://`.
  3. The new save's files are copied in.
  4. The game's in-memory progress (story runs, unlocks, Cinematics seen, Basher Career, the Tour) is reset, so it reloads.
- **Files shared by two kinds of data:**
  - `settings.cfg`: only its `garage` section (the car, paint and driver) belongs to the save.
  - `rhythm.cfg`: everything except `timing` belongs to the save.
- **Per-save files:**
  - `records.cfg`, `unlocks.cfg`, `grand_prix.cfg`, `difficulty.cfg`, `finale.cfg`, `cinematics.cfg`
  - `story_racing.json`, `story_battle.json`, `story_wheelball.json`
  - `ct_tour.json`, `battlesville.json`, `wheelball.json`
  - `basher_park.json`, `basher_park_counts.json`, `basher_career.json`
  - the `rhythm_recordings/` folder
- **Per-computer files:**
  - `settings.cfg` (apart from `garage`)
  - `graphics_*.cfg`, the developer files, `logs/`, `rhythm_charts/`
  - the `timing` section of `rhythm.cfg`
- **Crash safety:** `user://` always holds the loaded save's latest progress. A save's folder is only refreshed when you switch, copy or quit, so a crash loses nothing.
