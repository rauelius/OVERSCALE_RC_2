# Overscale RC 2 — working instructions

Overscale RC 2 is Rauel's sequel to Overscale RC, started Dec 7, 2026 from the first game's code and full history (rauelius/pocket-racing commit `0a0cdc7`) and made its own game on Dec 8 (name, ids, files, online identity and saves; claude/rc2-answers-dec8-identity-40q.md). `CODEX_START_HERE.md`, `PROJECT_OVERVIEW.md`, `POLISH_CHECKLIST.md`, `MARKETING_BRIEF.md` and the other root docs below are the first game's history and have not been rewritten for it.

Read `CODEX_START_HERE.md`, `PROJECT_OVERVIEW.md`, and `POLISH_CHECKLIST.md` before changing gameplay. Consult `MARKETING_BRIEF.md` when changes touch public names, advertised features, or the release roadmap.

## FIRST, EVERY TIME: 40 questions (Rauel, Nov 21: top priority)
- **Before ANY change, however small (even a mild misspelling), ask Rauel 40 pick-one questions about it**, 4 at a time, and wait for his answers. This comes before everything else when working with him. Only Rauel can waive it, and he says so after the questions are asked. Never assume a waiver from an earlier batch ("I'm going with your recommendation" covered that batch only).
- Verify what he means before acting: when a request could mean two things (e.g. "move that info" = the text over a box, not the box), ask; don't pick one.
- Ground every question in facts checked first (read the code, take a still), so the choices are real.

## Project and goals
- Godot 4.7, GDScript, 3D Forward+ project; main scene `res://scenes/menu.tscn`.
- Four gameplay modes: Racing (Grand Prix and Arcade), Basher Park, Battlesville, Soc-Car.
- The objective (Rauel, Dec 7-8): a sequel with its own story, new tracks and gameplay, new blended modes (BattleRacing first) and maybe entirely new modes, with 12 racers and weather and time of day planned. Each of those is a separate job and goes through the 40 questions; none is decided yet. The existing assets (drivers, cars, levels, music, animations, UI) are the base, and the existing tracks are the playground for testing new gameplay.
- The developer owns design choices. Ask before changing game rules, physics feel, save formats, player-facing names, or scope.

## Overscale RC 2 rules (Rauel, Dec 7-8)
- **Keep it apart from Overscale RC and Lite.** Never push to rauelius/pocket-racing or rauelius/Overscale_RC_lite. Never write into or change Overscale RC's or Lite's builds or G: folders (`OverscaleRC_*`, `OverscaleRC-Lite_*`), their keys in `G:\Claude-Code\android_key`, or their saves. Each has its own chat.
- **Its own identity:** name "Overscale RC 2" (`project.godot` config/name, so its saves and user folder are separate), its own app id, signing key, and online identity (game id `overscale-rc-2`, UDP ports 24690-24692, firewall rule `OverscaleRC2-Online`), so it installs and runs next to the first game. The Android key lives in `G:\Claude-Code\OverscaleRC2_Keys\`; keys and passwords are never in the repo.
- **Overscale RC fixes don't come over by themselves.** The two repos share history up to `0a0cdc7`, so a fix can be brought over (add pocket-racing as a second remote, fetch, cherry-pick or merge) only when Rauel asks.
- **The floor machines (Rauel, Dec 7-8):** a laptop in the class of his main one (Ryzen 5 5650U, integrated graphics) at **60 fps**; phones at **30 fps**, with the Samsung Galaxy S9 as the base and the Galaxy A16 as the target. Standing rule: any job that adds per-frame cost (12 racers, weapons, weather, open world...) says what it costs, measures what the cloud can, lists the 5650U, S9 and A16 as TEST NEEDED if they weren't tested, and stops to ask if it looks too slow. On weak devices the limit is the processor's physics step per car, not polygons.
- **Docs for this game are prefixed "rc2-"** in the project (Overscale RC's are "game-", Lite's "lite-"). Answers go in `claude/rc2-answers-<date>-<job>-40q.md` before building; a short done note `claude/rc2-done-<date>-<job>.md` after each job.

## Priority number one (Rauel, Nov 1)
- **Don't waste time or resources.**
- Tell Rauel everything you plan to do and get his OK before starting.
- Reuse what's already in the game first. Ask Rauel for animations, props or backgrounds; other sessions or Rauel make, find or buy assets. Creating new assets is the absolute last resort (they add size to the game).

## 40 questions before ANY game change (Rauel, Nov 18: an absolute rule)
- Before making ANY change to the game, ask Rauel **40 questions** about the change you are about to make, to verify you fully understand it. Ask them as pick-one options (2-3 choices, he can type his own as the last option), a few at a time — never as one long list. Wait for his answers. Only then start work.
- (Nov 21: the Nov 18 exception for simple on-screen moves is gone; see the top of this file.)
- (Rauel, Nov 29) When he has already said exactly what he wants (e.g. "revert the Lounge highway's shape, keep the transparency"), don't drag out questions about that same shape/function; he waives them. **Bug fixes and the like still need the 40 questions.** Words like "highway" mean the Music Lounge's note highway (guitar-game lanes), nothing else in the game.
- No guessing what a term means (e.g. "titan jump"). Ask instead of running tests to find out.
- (Rauel, Nov 29: replaces the old "Windows EA first, the rest after his OK" line) **ALWAYS build right after finishing a job. Never wait for his OK.** Builds are light work and waiting wastes hours. Every job ends with Windows EA, Linux EA and Android EA, delivered to `G:\Claude-Code\OverscaleRC2_<Platform>_EA\` (pieces + `join.bat` + `join.sh`). Demos only when Rauel asks (dropped Nov 26; back on request Dec 1), each under 970 MB. The asset rule below is about starting work without assets; it never meant holding builds.
- (Rauel, Nov 29) **Every build gets its own folder**, inside its platform folder, named by date and that day's number: `G:\Claude-Code\OverscaleRC2_Windows_EA\11-29-WEA-3\`, `...\OverscaleRC2_Linux_EA\11-29-LEA-3\`, `...\OverscaleRC2_Android_EA\11-29-AEA-3\` (pieces + `join.bat` + `join.sh` inside). List the platform folder first and take the next number for the day. Never drop pieces loose in the platform folder.
- (Rauel, Nov 28) **Signs:** never sweep every level's signs. Ask him level by level whether a level needs its signs adjusted before touching it.
- (Rauel, Nov 20) **Avoid builds on GitHub** (Actions costs him money). Android is built on Neo-Eden (it has Godot 4.7.2, the Android SDK and Java 17) by a session that has a shell there; never on GitHub (RC2 has no workflows). If this session has no Neo-Eden shell, say so in the report and leave Android waiting (claude/rc2-android-build-handoff-dec8.md has what that session needs). Windows and Linux in the cloud workspace.
- (Rauel, Dec 1: a HARD rule) **Every Demo (Windows, Linux, Android) must be under 970 MB**, the joined file. itch.io doesn't take 1 GB or more. Check each demo's size before delivering it; if one is over, shrink the demo (never the Early Access builds) before it goes out. Demos go in `G:\Claude-Code\OverscaleRC2_<Platform>_Demo\<date>-<W|L|A>DEMO-<n>\`.
- (Rauel, Nov 21) **Every build split into pieces gets both `join.bat` (Windows) and `join.sh` (Linux)**, whatever platform the build is for: Rauel joins any build on either OS. Both rebuild the original file and check its SHA-256; neither unpacks it.
- (Rauel, Nov 20) **Never make separate "test" builds or folders.** The EA builds are internal only, so every change goes straight into the normal EA builds (`OverscaleRC2_<Platform>_EA`). Only the demos are public.

## New voice lines (Rauel, Nov 7: an absolute rule)
- A new recording of a line the game already has **always replaces the old one completely**. Don't ask, don't keep both, don't offer the old take. Within one delivery, the newest take wins.

## Have every asset BEFORE starting (Rauel, Nov 27: an absolute rule)
- Before starting ANY job, list every asset it needs (art, voices, lines, music) and check each one is actually in hand: the finished files, not a request, a prompt kit or a "redo coming" note. If anything is missing, stop, tell Rauel exactly what is missing, and wait. Never build or deliver a game with stand-ins or pictures still due a redo.
- Exhausts (Nov 27): if a car's model already has an exhaust, the boost comes out of it, whatever the marks say.

## Deliveries from other chats (Rauel, Nov 21)
- Anything Rauel provides through another chat (art, voices, music) that reaches this chat is **approved**. If it needed a redo, it would already have been redone. Don't call it "redo later" or ask about redoing it.

## The Test Arena (Rauel, Nov 10)
- **Keep the Test Arena in the Demo, Early Access and full release.** Never cut it from a build. Its button is in Settings (from the main menu) for every player, so they can find it on their own.

## Content rating (Rauel, Nov 5)
- The game is rated **T**. Mild censored swearing in the story is fine (e.g. Blobert's "F&^k you, Tomee." stays); don't flag it.

## Non-negotiable engineering practice
1. Inspect relevant scenes, scripts, and existing tests before editing. Do not assume the code is broken because a handoff lists a potential issue.
2. Make the smallest change that fixes a demonstrable problem. Preserve current handling/controls unless a requested task explicitly changes them.
3. For every change: describe the issue, root cause/evidence, touched files, test performed, and remaining risks. If you cannot launch the engine, say so clearly.
4. No silent refactors of `scripts/car.gd`, movement, collision layers, AI behavior, input actions, autoloads, or save semantics. Propose a plan and tests first for substantial refactors.
5. Prefer existing GDScript conventions and existing test harnesses under `tools/tests/` over introducing a separate framework.
6. Validate with Godot available in the environment. Locate the installed executable/version before proposing a command. Headless checks are useful but **not** substitutes for controller-based gameplay testing.
7. Keep game performance in mind, particularly multiple AI cars and split screen. Avoid expensive per-frame scans and allocations where possible; measure before optimizing.
8. Avoid touching generated `.godot/` caches or committing temporary exports, crash logs, or machine-specific files.
9. Don't remove art, sounds, credits, or licensing documentation without approval. Don't introduce assets of unclear origin.
10. Use clear, actionable issue labels: CONFIRMED (reproduced), SUSPECTED (code/footage suggests), or TEST NEEDED. Rank severity separately.

## Key implementation locations
- Car movement: `scripts/car.gd`, `scripts/rc_rig.gd`, `scripts/chase_camera.gd`
- Racing: `scripts/ai_driver.gd`, `scripts/race_manager.gd`, `scripts/grand_prix.gd`, `scripts/race_replay.gd`
- Replays and the after-race overview (Oct 16): `scripts/race_replay.gd` (TV-style cameras), `scripts/race_overview.gd`, both on Rauel's Cinematic Camera Kit in `addons/cinematic_camera/` (MIT, his package; keep the folder name). Tests: `tools/tests/replay_clean_test.gd`, `tools/tests/overview_shots.gd`.
- Character animation: Quaternius UAL (`assets/animations/ual_library.res`) plus Rauel's Articulated Motion Studio (`addons/articulated_motion/`, MIT), baked for the two base rigs by `tools/bake_driver_motions.gd` into `assets/animations/motion_mara.res` / `motion_rowan.res` (library "motion"; drivers face +Z, so the bake turns the studio's actions 180 degrees). The full studio, the Fighting Movelist Kit and the camera kit source are in the Assets4 repo under `animation/`.
- Stunts: `scripts/stunt/stunt_rig.gd`, `scripts/stunt/stunt_manager.gd`, `scripts/stunt/stunt_rail.gd`
- Combat: `scripts/battle/battle_rig.gd`, `scripts/battle/battle_ai.gd`, `scripts/battle/battle_manager.gd`, `scripts/battle/battle_specials.gd`
- Battlesville face portraits (Oct 17): `scripts/battle/battle_face_hud.gd`, atlases in `assets/ui/battle/faces/` built by `tools/battle_faces/build_battle_faces.py` (notes: `design/battlesville-faces.md`).
- Soccer: `scripts/soccar/soc_rig.gd`, `scripts/soccar/soc_ball.gd`, `scripts/soccar/soc_ai.gd`, `scripts/soccar/soc_manager.gd`, `scripts/soccar/soc_camera.gd`
- Players and config: `scripts/players.gd`, `scripts/settings.gd`, `scripts/split_screen.gd`, `scripts/records.gd`
- Online racing (LAN, Oct 16; main menu > Online since Oct 17): `scripts/net/` (autoload `Net`, `NetRace`, the lobby), watching the others after you finish in `scripts/race_spectate.gd` (Oct 18); notes and tests in `design/online-play.md`. Not to be advertised until Rauel says so.
- Existing diagnostics: `tools/tests/` (inspect scripts to establish how each is run)

## Public-facing boundaries
- Do not refer to other companies' games or trademarks in store descriptions, marketing copy, trailers, tags, or press pitches.
- Do not promise online multiplayer, Android, Steam, or additional unbuilt levels.
- Feature and release claims must match verified build functionality; early access needs clear disclosure.
- The game is named **Overscale RC 2** (Rauel, Dec 7-8: its own game, Overscale RC's sequel). Its ids and files are `com.cresponia.overscalerc2` (and `.demo`), `OverscaleRC2.exe`, `OverscaleRC2.x86_64` and `OverscaleRC2.apk`; version numbering starts at 0.0.1. Some real-world names still have clearance questions. Do not make a mass rename without authorization.
- **Do not announce Overscale RC 2 or its features publicly** until Rauel says so and they're built.

## Typical task flow
Read relevant code → reproduce or instrument → outline minimum fix → implement → verify test(s) → summarize changes and any manual playtest needed.
