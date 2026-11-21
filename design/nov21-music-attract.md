# Nov 21 (afternoon): menu songs, attract mode, voices, poses (Rauel's 40 answers)

- **Voices:** 18 new lines per driver (hit 04-09, overtake 04-09, attack
  01-06), T-Henny's full redo (chr + story; his 17 Basher story clips kept
  in `assets_pending/` (ignored by Godot) for the Basher story), the
  Wheel-Ball story goal cheers (`wb_<name>`; Shadow Thought has none yet).
  WAV -> OGG (Vorbis q3, 24 kHz mono). Attack lines wait 5 s after any line.
- **Basher Park portraits:** the five pose sheets and the square full-body
  frame (`frame_fullbody.png`, `portrait_mask_fullbody_window.png`), 320 px,
  for every Basher portrait (`CharacterReactionHUD.full_body`).
- **Menu songs:** `theme_racing` (The Viento Circuit), `theme_basher`
  (Concrete Combo), `theme_wheelball` (Scoring Jams), `theme_battlesville`
  (Wreckage Run, in place of Snap / Push, which stays in the Lounge),
  `theme_lounge` (Amped Up). The main menu's mode pages and each mode's
  setup screens; driver select / difficulty / the join screen play the mode
  you came from (`Music.mode_song`); the main menu, garage, records,
  settings, credits and the online lobby keep "menu". Crossfades 2 s. A menu
  song left under 2 minutes ago picks up where it was. Loudness-matched;
  in the Lounge with starter charts, opening like the menu song; kept in the
  Demo. Test: `tools/tests/mode_music_test.gd`.
- **Attract mode** (`scripts/ui/attract_mode.gd`, PC only, Demo too): 30 s
  with no input on the main menu -> through black into the replays (racing,
  BattlesVille, WheelBall shuffled, 25 s each; MenuFootage.all_modes) in a
  SubViewport, the logo, "PRESS ANY BUTTON" blinking, "MODE  ·  Place" for
  5 s per clip; the menu song carries on. Any press fades back without
  picking anything and frees the replays. Test:
  `tools/tests/attract_mode_test.gd` (needs a display: xvfb).
