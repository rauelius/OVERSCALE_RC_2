# Overscale RC main chat: handoff (Nov 14, 2026)

For a new Claude chat taking over from the "OVERSCALE-RC MAIN CHAT". The new
chat runs on Rauel's laptop and can reach its local files, which the old one
could not.

## Read first
1. `CLAUDE.md` and `AGENTS.md` in the game repo (`rauelius/pocket-racing`, private; the game is named **Overscale RC**).
2. `design/graphics-drivers.md` (today's work).
3. Project doc `claude/finale-race-assets-needed.md` (the Finale race, finished this week).

## Rauel's standing rules
- **Priority one: don't waste time or resources.** Say the plan and get his OK before starting. Reuse what the game has. If a request is vague, ask.
- Plain short sentences, in game terms. Say how heavy a job is (light, medium, heavy).
- When he asks a question or says stop, just answer. Answer yes/no questions at once.
- Commit and push at the end of every job. Never commit `.godot/`. Keep repos private.
- Label issues CONFIRMED / SUSPECTED / TEST NEEDED and say what to test with his controller.
- He owns every design decision. The game is rated T. Never name other companies' games or brands.
- New voice lines always replace the old ones. Keep the Test Arena in every build.
- Don't push to `rauelius/Assets` or `Assets3` (read only). Never use Assets' `not-cleared/` folder.
- Don't use Google Drive unless he says so. No GitHub builds unless he asks.
- If you see a problem somewhere else, fix it too (but new autoloads or rule changes need his OK first).

## Where things are
- Game repo: `rauelius/pocket-racing`, branch `main` at `1723365` (Nov 14).
- Engine: Godot 4.7.2 stable, Forward+. Export templates 4.7.2 are needed for builds (Windows and `linux_release.x86_64`).
- Laptop: Bazzite (Fedora). His folder for Claude's files: `/var/mnt/usb-SanDisk_Portable_SSD_323333304A35343033333138-0:0/Claude-Projects/`. The Linux Early Access build from Nov 14 is there as `OverscaleRC.x86_64` (he ran it: "that ran great"), with the 8 `OverscaleRC_Linux_EA.part0*` pieces it was joined from (safe to delete).
- Windows PC: builds go to `F:\Cresponia Story Works Games\GITHUB-TEMP`, only when he asks.
- Players' logs on Windows: `%APPDATA%\Godot\app_userdata\Overscale RC\logs`.

## Builds
- `godot --headless --path . --editor --import --quit`, then
  `godot --headless --path . --export-release "<preset>" <file>`.
  Presets: `Windows Early Access`, `Windows Demo`, `Linux Early Access`, `Linux Demo`. Each build is one file of about 2.3 GB.
- Linux builds are always handed out as a `.tar.gz` (Rauel, Nov 14): `tools/release/package_linux.sh ea|demo [folder]`.
- The Demo is made smaller first with `python3 -I tools/release/demo_trim.py --write` and a re-import (it rewrites files: do it on a copy, or `git checkout` after).
- The GitHub workflow (`.github/workflows/demo.yml`) makes the Windows builds only.

## Done on Nov 13 and 14 (all on main)
- Boss music plays only in boss encounters.
- Art fixes: Jozi's extra foot (Wheel-Ball goal pictures), Eliza's extra pupil (Racing Story opening, scene 5).
- Windows builds start on DX12, then Vulkan, then OpenGL if a driver can't start. Linux starts on Vulkan, then OpenGL. Reason: his daughter's PC (Radeon RX 5500 XT 8 GB) crashed at the menu on every launch with "Vulkan device was lost" in the log. He said not to focus on VRAM.
- Linux build presets and the `.tar.gz` packaging script.

## Waiting on Rauel
1. **Crash safety net, yes or no?** Branch `render-guard` (`de79562`): new autoload `scripts/render_guard.gd`. If the game dies in its first minutes, the next launch restarts one driver down (DX12, Vulkan, OpenGL). Under Proton it would restart once per launch to get back to Vulkan (can be dropped). Tested on a Linux build only. Not merged because it adds an autoload.
2. **Windows Early Access on DX12** for his daughter's PC: not delivered yet. TEST NEEDED there: does it get past the menu?
3. **The Linux `.tar.gz`**: he asked where to get it. Options given: make it on the laptop from the file he has, or add the Linux build to the GitHub workflow (needs his say-so).
4. Atlantis in the Finale's ocean: he asked to "change it up a little" (rights worry). Offered: cut its six arms, add a rock plateau and temple ruins (light). No yes yet.
5. Menu background race: offered loading it on one thread plus a still-picture safety net. Not approved.
6. Open choices: add "Hard-Won Friendship" to Music Lounge? Different music for the Finale's opening and losing scenes? Keep boss songs in Music Lounge? (T-Henny's and Vice Dean's songs now play in no level.)
7. Basher Park Story's ending cinematic waits on his images.

## Rauel still has to playtest
- Finale: the three saucers ramming the meteor and the blast's loudness; the crows; "Hard-Won Friendship" under Ernesto's blessing.
- Boss music only in boss fights (fresh save: no boss song in a normal race).
- Eliza in the Racing Story opening, scene 5; Lucius and Jozi's goal picture in Wheel-Ball.
- DX12 on his Windows PC (look and speed); the Windows exe under Proton (it now runs DX12 through Proton).
- Extracting a Linux `.tar.gz` and starting the game with a double-click.

## Things that cost time before
- Use `pkill -x godot`, not `-f`.
- A MultiMesh built headless loses its transforms: use `scripts/scatter_mesh.gd`.
- A headless test that only checks "it happened" is not enough: check that the player can see or hear it. Headless tests are not playtests.
- Models made from STL files need re-centring, and every still model's axes need a look.

## How the old chat put builds on Rauel's PC (do the same)
The chat builds in its cloud workspace and copies the result to the linked
PC. Neo-Eden (his server, always on): folder `G:\Claude-Code`.

1. Export the build in the cloud workspace (see Builds).
2. Split it: `split -b 300M -d -a 2 <file> /mnt/user-data/outputs/<name>/part_` (8 pieces; 300 MB pieces worked).
3. Send each piece with `SendUserFile` to get its `file_uuid`. (`stagedPath` in the next step failed; `fileUuid` works.)
4. `mcp__remote-devices__device_commit_files`, 3 pieces per call, to `G:\Claude-Code\<name>\part_NN`.
5. Join them on the PC with `mcp__remote-devices__device_bash` (find it with ToolSearch; `get_device_info` shows where the folder is mounted): `cat` 3 pieces at a time (`>` first, then `>>`), then `sha256sum` and compare with the cloud file.
6. Delete the pieces. That needs `mcp__remote-devices__device_request_delete_permission` for the folder, once per session.
7. Tell Rauel the file's name and folder in plain words. He should never have to join pieces himself; if the shell tool truly isn't there, give him one `copy /b` line.

## Nov 14 afternoon: builds on Neo-Eden (new main chat)
- Built from `main` at `19c4482`:
  - `G:\Claude-Code\OverscaleRC_Windows_EA\OverscaleRC.exe` (DX12 first), sha256 `9deee5d3...5f848`, 2,282,589,802 bytes.
  - `G:\Claude-Code\OverscaleRC_Linux_EA\OverscaleRC_Linux.tar.gz`, sha256 `0c71aac2...65e67`, 2,063,984,735 bytes. It started and quit cleanly headless.
- **No `device_bash` in this chat** (searched with ToolSearch), and computer use was off on Neo-Eden. So each folder got a `join.bat`: it joins into a `.tmp` file, checks the sha256 with `certutil`, renames, deletes the pieces only on a match, writes `join_result.txt` (OK / MISMATCH / COPY FAILED) and waits with `pause`. Rauel double-clicks it; check `join_result.txt` with `device_list_dir` / `device_stage_files`.
- The first Windows join stopped after 6 of 8 pieces (SUSPECTED: window closed, or antivirus on the half-written .exe). Hence the `.tmp` name and `pause`.
- Cloud workspace notes: a fresh headless import takes about 19 minutes on 2 cores; the export takes about 1 minute after that.
- **Rauel approved the `join.bat` way** ("That join thing works great, let's keep doing that"). Use it for every build put on Neo-Eden: pieces + `join.bat`, he double-clicks it, you read `join_result.txt`. Both Early Access joins came back OK.
- Demos (Nov 14, from `5993ede`, after `demo_trim.py --write` + re-import, then `git checkout -- .`; the Demo smoke test passed):
  - `G:\Claude-Code\OverscaleRC_Windows_Demo\OverscaleRC.exe`, sha256 `31025e49...08cddf`, 946,773,048 bytes, with the `demo/` files beside it (HOW TO PLAY, the compatibility-mode .bat, THIRD-PARTY NOTICES), as the workflow packs it. Those three files were also added to the Windows EA folder.
  - `G:\Claude-Code\OverscaleRC_Linux_Demo\OverscaleRC_Demo_Linux.tar.gz`, sha256 `5a1c363d...cd3370`, 772,136,068 bytes.
- After a Demo build, the cloud workspace's `.godot` cache holds the trimmed textures and songs: re-import before the next Early Access export (it happens on its own, since the files changed back).

## Nov 16: Android Demo (test APK)
- Rauel's test phone: Samsung Galaxy A54 (Mali-G68), Bluetooth controller, no touch controls. Android uses Godot's Mobile renderer on its own (no project change): SSAO (63 scenes) is off there, glow and MSAA stay; per-object light limits may drop some lamps (SUSPECTED).
- `Android Demo` preset (arm64 only, `com.cresponia.overscalerc.demo`, immersive, network permissions for LAN, `custom_features="demo"`). `demo_trim.py` writes its lists too.
- `.github/workflows/android.yml` (Rauel OK'd GitHub for this; started by hand): ETC2/ASTC textures switched on **in that build only**, Demo trim, import, Demo smoke test, signed APK (the runner's Android SDK has apksigner), pre-release `android-demo-<run>`. About 35 minutes.
- **Signing:** Claude sessions can't set Actions secrets (proxy 403), and committing a key was blocked. So without the secrets `ANDROID_KEYSTORE_BASE64` / `ANDROID_KEYSTORE_PASSWORD` (alias `overscalerc`) each run uses a throwaway key: the next APK only installs after uninstalling the last. See `tools/release/android/README.md`.
- First build: run 1, release `android-demo-1`, APK 929,402,350 bytes, sha256 `a935d3aa...0bbf30`, from `d3c2606`. Also on Neo-Eden: `G:\Claude-Code\OverscaleRC_Android_Demo\` (pieces + join.bat + HOW TO INSTALL).
- TEST NEEDED on the A54: installs, starts, controller works in menus and races, frame rate, how the levels look without SSAO.
- **Nov 16, first playtest on the A54:** playable at the lowest settings, 15-20 fps. Racing worst (worse than BattlesVille), BattlesVille level 2 poor; Wheel-Ball, Basher Park and Music Lounge ran well. Races have 6 cars; BattlesVille keeps 5 on the field. Goal: 40 fps.
- **Step 1 (`206181d`, build `android-demo-2`, sha256 `f23d0443...e0f9adf`, also on Neo-Eden):** a "phone" quality level in `scripts/settings.gd` (the default on Android, offered only there): no sun shadows, lamps fade out past 40 m (Light3D distance fade), cameras draw to 400 m, LOD threshold 8, no glow, 0.6 scale with plain upscaling. A corner readout on Android (`scripts/ui/perf_overlay.gd`, or `-- --perf` on PC): fps, game/physics ms, drawing CPU/GPU ms, draw calls. Test: `tools/tests/phone_quality_test.gd`. 400 m checked on Berlin Turnpike: no visible cut-off.
- **Next:** Rauel reads the readout in Racing and BattlesVille level 2. GPU-bound → trim lamps/scenery further; CPU-bound (game/physics) → the cars (his call on anything that changes play).
- `tools/tests/settings_test.gd`'s simulated rebind key (V) doesn't register headless; the same happens without these changes (SUSPECTED: old test problem, not the game).
- **Readout from the A54 on build 2:** Berlin Turnpike (replay) 45 fps, GPU 22.8 ms, draw CPU 8.6 ms, physics 7.1 ms, 1499 draw calls; Backyard Canyon (settings open, render scale 65%) 49 fps, GPU 19.7 ms. Racing went from 15-20 to about 45 fps; the GPU is now the limit. (The readout's first time is the whole frame: relabelled "Frame".)
- **Rauel, Nov 16: BattlesVille's Tour, 4 cars at most on Android only** (`43a1d8c`): `CTTour.PHONE_MAX_ACTIVE = 3` enemies at the start and at once when `CTTour.phone_limits` (on for `mobile`); totals unchanged; the level list shows the phone's numbers. `tour_test.gd` with `PHONE=1 LEVEL=1 TOUGH=1`: all 7 came in, most at once 3, win. Build `android-demo-3`, sha256 `bf2bf0b3...7530d5945`, also on Neo-Eden.
- **A54 readout on build 3:** BattlesVille level 2 (Missile Site) 14-25 fps with physics 19-33 ms per step (physics-bound); Berlin Turnpike replay 33 fps, GPU 30 ms. **Rauel asked for a comfortable 60 fps.** He OK'd: Missile Site physics first, then distant background scenery, and trying a steady 30 on Android.
- **Measured (headless, autopilot, Missile Site):** per physics step in a fight about 4.5 ms on the cloud machine: BattlesVille AI 1.5 ms, car.gd 1.1, other scripts 0.4, the physics engine about 1.4. Mesh collision shapes and trigger zones made **no** difference (CONFIRMED; my first guess was wrong). Hitches of 85-110 ms came from the special/weapon models loading on first use.
- **Done in `f990fd0` (build `android-demo-4`, sha256 `ad80f7f8...14a1c53`, also on Neo-Eden):** `SpecialModels.warm()` loads every special/weapon model in the background when a battle starts (all platforms); on phones the BattlesVille AI thinks every other step (`BattleAI.half_rate`, not at 30 ticks) and tour props throw half the debris; Phone quality's `scenery_range` (small still scenery stops drawing at 25x its size, 40-250 m; cars/pickups/shots never) cut 13-24% of draw calls on Berlin Turnpike and Backyard Canyon; Android Settings "Frame rate": Smooth 60 (capped) / Steady 30 (30 fps + 30 physics steps; `race_replay.gd` now uses the real step rate). A race and Missile Site play through at 30 steps on autopilot.
- **Android menu:** `FlagBackdrop` (`scripts/ui/flag_backdrop.gd`, `shaders/flag_backdrop.gdshader`): a waving orange-and-black checkered flag over a slower checker wall, instead of the race replays (MenuFootage) that loaded slowly. PC keeps the replays (`-- --flag-menu` shows the flag on PC).
- **Still open:** one hitch when a new enemy car first drives in (its car model loads then; SUSPECTED; fix = choose the next enemies' cars early and warm them). Racing is still GPU-bound on the A54.
- **Rauel on build 4:** "It does run better." Hammonasset Beach still a bit framey; asked to cut vegetation there and background cars and plants on Inda-Zone (`zen_leaf`), Jester's Courtyard and other busy levels; the flag menu on PC too ("the PC version does hang with that car intro, and the flag looks better").
- **Done in `4bca4b0` (build `android-demo-5`, sha256 `f12f9851...2213a675`, also on Neo-Eden):** `ScatterMesh.PHONE_KEEP`: on Phone quality, picture-only scatters (trees, pines, bushes, grass, reeds, flowers, daffodil parts, lily pads, stones, rocks, apples, ball-pit balls) keep 35-50%, decided per 4 m patch of world ground so a thing's parts agree. None have collision (checked: no StaticBodies under them; ScatterMesh makes none). Parked cars (`Parked*`, `CarWheels`) have collision, so they only stop drawing past 70 m. Hammonasset 1773k -> 1093k triangles, Jester's 1298k -> 902k; screenshots looked natural. Inda-Zone's plants are inside its merged "Concept/Parts" (hall, cave, retail, lot pieces by material): not thinnable by name; a level-specific pass would be needed. Props' "Parts", windows, rails, crowd and pennants are never thinned.
- **The flag menu is now the main menu on every platform** (`FlagBackdrop.wanted()`; `-- --replay-menu` shows the replays; `MenuFootage` kept, unused). Needs new PC builds to reach Rauel.
- **LAN, phone and PC:** the game only joins the same version and edition (`Net.version()`: "0.1.0" + " Demo"), so the phone Demo can join a PC **Demo**, not Early Access. For a fair test the PC Demos should be built from the same commit as the APK. Online races send every 2 physics steps: use Smooth 60 on the phone for LAN. Android's Wi-Fi may drop broadcast packets (SUSPECTED); joining by IP still works. TEST NEEDED.

## Nov 17: standing rules from Rauel
- **Ask before acting on an assumption.** If a request could mean two things, stop and ask; don't build on a guess. But when he has clearly asked for something (like PC builds), do it: don't ask again.
- **Every release is six builds:** Windows, Linux and Android; Early Access and Demo. All six go to Neo-Eden (`G:\Claude-Code\OverscaleRC_<Platform>_<EA|Demo>\`, pieces + `join.bat`); the Android two also on GitHub releases. The source is always pushed to GitHub.
- **Developer unlock** = the full game with everything unlocked, as if a player had played and unlocked it all. Nothing more, nothing less: no chapter jumping, no tools, the save isn't changed. On the main menu: hold LB + RB, press Back three times (again turns it off). `Edition.dev_unlocked()`; it makes `Edition.is_dev()` true (so every lock that asks it opens), plus the Finale, Cinematics and Music Lounge songs (the music dev tools stay off). Test: `tools/tests/dev_unlock_test.gd -- --no-dev`.
- **Phone-Class:** the "phone" quality level, offered on PC too as "Phone-Class" (low-end computers); the Frame rate choice too (PC: Normal / Steady 30; Android: Smooth 60 / Steady 30).
- **Android is one player per device** (`Players.split_screen` off on mobile): no split screen, LAN for playing together. The PC is unchanged. Test: `tools/tests/phone_one_player_test.gd`.

## Nov 17 release (main `3995ef5`)
- PC, built in the cloud workspace with `scratch`-style script (import, export both EA, `demo_trim.py --write`, import, both Demos, smoke test, `git checkout -- .`):
  - Windows EA `OverscaleRC.exe` 2,282,605,802 bytes, sha256 `7789e709...a874e`
  - Windows Demo `OverscaleRC.exe` 946,789,136, `c737971d...7c2a4` (Demo smoke test passed)
  - Linux EA `OverscaleRC_Linux.tar.gz` 2,063,998,699, `0067fce0...28cf1`
  - Linux Demo `OverscaleRC_Demo_Linux.tar.gz` 772,143,319, `079adc2f...1914`
- Android (GitHub, `android.yml` input `edition`): Demo `android-demo-6` 929,415,053, `3beeec85...a57b`; Early Access `android-ea-7` (`com.cresponia.overscalerc`, installs next to the Demo) **2,041,918,505 bytes: just under Android's and GitHub's 2 GiB**, `cfe14145...3d66`. It's phone-sized (`demo_trim.py --phone`: textures 768 px, music 128 kbps) but still big; if it won't install, next step is a lower texture cap for Android EA.
- The old zips in `G:\Claude-Code\` (Nov 14) are out of date.
- **Nov 17, later:** the 2.04 GB Android EA APK wouldn't install on the A54 (progress bar, then it vanished, no message). Rauel: "shrink the textures and lower the music quality if you must." `demo_trim.py --phone` now also stores every JPG outside `assets/models` lossy (WebP 0.85; they were lossless, ~2 MB each) and the songs at 96 kbps; PNGs stay lossless (pixel art). Build `android-ea-8` (from `308d319`): **1,375,822,889 bytes**, sha256 `1b84d356...ba426a1e` (JPG pictures 764 -> 181 MB, music 332 -> 248 MB). `android.yml` warns past 1.8 GB. Also on Neo-Eden (`join.bat` also clears the old build's leftover pieces). TEST NEEDED: installs on the A54.
- **Story pictures shown whole** (Rauel: heads cut off on the phone's wider screen): StoryPlayer's stills fit the screen (`STRETCH_KEEP_ASPECT_CENTERED`) on every platform (his choice); 16:9 looks the same, wider screens get side bars. Only Android EA was rebuilt (his choice); the other five builds get it next release.
- **Nov 17 release 2 (`9f01b43`):** all six again, with Settings > Performance info (on/off, off to start, every version) and the story pictures whole. PC on Neo-Eden: Windows EA sha256 `b63b7543...533b915e`, Windows Demo `701e9a08...bb63ff3`, Linux EA `31570d81...7edbf46fc`, Linux Demo `2682c3e2...af301afff` (Demo smoke test passed). Android: `android-demo-9`, `android-ea-10` on GitHub.
- **join.bat must run on Neo-Eden itself:** it fails over a network drive (Rauel, Nov 17). He runs them himself. Computer use on Neo-Eden kept reporting "not turned on" even after he switched it on, so Claude couldn't run them.

## Nov 17: Godot-Hang (one freeze per launch, mid-race)
- Rauel: once per launch, somewhere in a race, the game locks briefly, then runs fine until restart. Worse on the 5650U laptop than the 5700X3D. It has been there since the start, on Vulkan too (so not a DX12 thing).
- Headless races here (Backyard Canyon, Hammonasset, Jester's): no long freeze, only 35-65 ms blips. A cause on the processor side is not shown here. Shader preparation is SUSPECTED but doesn't explain why it comes back every launch on Vulkan. TEST NEEDED on his laptop.
- `scripts/ui/hitch_log.gd` (commit `7fcac5b`): while Performance info is on, any frame over 80 ms adds an entry to `hitch_log.txt` beside the .exe (or user://). It records shader preparations, resources, nodes, texture memory, physics steps, race time, and the nodes added in the last 3 frames.
- Test build (Windows EA only, as Rauel asked): `G:\Claude-Code\OverscaleRC_Windows_EA_HitchTest\` (pieces + join.bat + README), sha256 `4509cb63...10950de`, 2,282,612,222 bytes. Next: read his log, fix the real cause, then make all six builds.
- **Rauel's hitch log (main PC, 5700X3D + RX 7900 GRE, DX12):** CONFIRMED cause: the **first Gum Drops of a launch**, 0.33 s (Jeremy Swamp Road, 14.9 s in: `gum_drop` added, shaders.surface +45, texture memory +145 MB). `GumDrop.sugar_material` uses subsurface scattering, the only one in a race: new shaders and screen-sized buffers the first time it's drawn. Every other long frame was a level load or menu change.
- **Fix (`a83a0e5`, Rauel OK'd):** `scripts/race_warmup.gd` (`RaceWarmup.start` from `RaceManager._ready` when `_is_race`): gum drop, shield bubble, balloon, foam dart, top, drone and puffs are drawn for 4 frames, a few pixels big, riding on whatever camera is current (it re-attaches if the camera changes; the intro camera flies fast), then freed. Nothing moves or plays (process disabled, the gum drop is kept out of the `gum_drops` group, lights hidden, no shadows). `SpecialModels.warm(["whirl"])` loads the tornado model in the background. Test: `tools/tests/race_warmup_test.gd`. TEST NEEDED on the laptop: no freeze on the first Gum Drops.
- **AMD crash (Windows):** on Falcon Field (lap 3, 137 s) the game froze 7.8 s, then the log shows `0x887a0005` (DXGI device removed). Rauel: it crashes often on random levels on Windows, always an AMD driver error; never on Linux. His AMD driver is old: he'll update it first; then, if it still crashes, try `--rendering-driver vulkan`. Not fixed in the game (SUSPECTED driver).
- **Demo smoke test needs a fresh save:** leftover saves in the cloud workspace's user folder made it report "Samantha didn't unlock" / "Aspirant Cup open". With the user folder moved aside it passed (run on the finished Windows Demo exe with `--main-pack`).
- **Nov 17 release 3 (`a83a0e5`, race warm-up + hitch log):** all six. Neo-Eden (pieces + join.bat, Rauel joins): Windows EA `32418f63...69c92395` 2,282,615,122 bytes; Windows Demo `1b962b3d...43ebaa` 946,798,488; Linux EA `de285b26...71450` 2,064,008,878; Linux Demo `933f14d5...c930d` 772,155,338; Android Demo `android-demo-11` `b2491b0e...5594e` 929,427,657; Android EA `android-ea-12` `28612a16...1dd9f` 1,375,835,493 (both also on GitHub). The HitchTest folder can be deleted.
