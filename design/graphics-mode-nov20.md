# Graphics Mode, first-launch shader screen, Medium default (Rauel, Nov 20, 2026)

Why: on Meru (5700X3D + RX 7900 GRE) the graphics card froze (TDR, event 141) every 3 to 5 races in DirectX 12. In Vulkan it lasted about 25 races. Vulkan stuttered for the first 3 races while it prepared shaders, then ran perfectly. See `claude/meru-gpu-crash-nov19.md`.

## Rauel's 40 answers
**Graphics Mode (Windows only)**
- Q1: Vulkan is the Windows default, in both EA and Demo.
- Q2: existing players move to Vulkan too.
- Q3: the option is called "Graphics Mode".
- Q4: the choices read "Vulkan (Recommended)" and "DirectX 12 (Experimental)".
- Q5: it sits at the bottom of the Graphics section.
- Q6/Q36: after a change, the note "Restart the game to switch." The new mode starts on the next launch.
- Q7/Q8: hidden on Linux and Android (they only have Vulkan).
- Q9: no extra warning text.
- Q11: if DirectX 12 can't start, use Vulkan and reset the setting to Vulkan.
- Q12: a mode typed on a shortcut (`--rendering-driver`) wins.
- Q13: small text under the option: "Now running: Vulkan".
- Q14: the mode is shown in the `--perf` overlay.
- Q15: one log line at start with the mode and why (setting, shortcut or fallback).
- Q16: no first-launch question about the mode.

**After a graphics freeze**
- Q10/Q37: a one-time tip on the main menu: "Last session your graphics card stopped responding. Try a lower Quality, or switch Graphics Mode in Settings."
- Q38: plus a log line with when, which track and which mode.

**Shader preparing**
- Q17/Q21: a first-launch "Preparing graphics..." screen, plus each track's loading as a safety net.
- Q18: "Preparing graphics..." is shown on track loading only while it's actually preparing.
- Q19: at most about 5 s extra per track load.
- Q20: it still runs on every load (near-instant once shaders are saved).
- Q24: the first-launch screen runs on the first launch and again after a game update, a driver change or a Graphics Mode change.
- Q22: the cast pictures on it are the drivers' victory art for now. Rauel wants Art-Session prompts for new images, to add later.
- Q23: everyone appears, secret characters included.
- Q26: a slow slide and fade, one driver at a time, about 2.5 s each.
- Q27: name and car, e.g. "Amelia — Bee Mobile".
- Q28: a thin progress bar.
- Q30: no skip.
- Q25/Q29/Q34/Q35: music is Rauel's 60–90 s loop "All Roads Back Home". It fades out when the screen is done. It's also added to the Music Lounge, with a chart.

**Quality and scope**
- Q31: Medium is the default Quality on Windows.
- Q33: only for players who never picked a Quality. Players who did keep their choice.
- Q32: Quality and Graphics Mode are independent; Low and Phone-Class use Vulkan too.
- Q39: the small memory growth is a separate job later.
- Q40: Windows EA build only while testing; the other five after Rauel's OK.

## Android freeze fix (Nov 20, evening)
Rauel's Galaxy A16 stopped dead near the end of "Preparing graphics" (music
still playing, bar nearly full): SUSPECTED the cars step, all 22 car models
loaded at once on the main thread and drawn with two shadow lights.
- The cars now go in groups of 4, loaded in the background, each group
  removed before the next; the item looks are their own last step.
- Each step has 20 s, the whole screen 5 min (real time). After 8 s in a
  step: "This device needs a little longer..." under the bar.
- A frame between freeing one world and loading the next.
- Each step's time goes to the log ("prep step n/N (id) x s").
- Android only: a prep that started for this build and never finished
  (froze, or the app closed) is skipped on the next launch (marked done).
  Android builds carry `application/config/build_stamp` (the workflow's run
  number) in the key, so each new APK tries once.
