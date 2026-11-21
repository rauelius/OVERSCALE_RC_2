# Nov 21 fixes (Rauel's test notes)

- **Basher Park portraits (CONFIRMED, fixed):** `character_reaction_hud.gd` re-placed the picture every frame with the wide frame's window, so in the square full-body frame it sat off to one side with a gap. It now keeps the window worked out in `_ready`. The pose fills the window, centered.
- **New voices too quiet (CONFIRMED, fixed):** all 533 clips from the Nov 21 voice delivery (every character, the Wheel-Ball goal cheers, the story clips and T-Henny's Basher clips) measured -20 to -47 LUFS against about -16 for the old ones. They are now about -16 LUFS (T-Henny's about -15.7, from about -28), peaks limited. Tool: gain to target plus a limiter, then Vorbis again.
- **Shadow Thought:** his three goal sounds are wordless, made from the game's own sounds: a rising chime (ring.wav), a warm hum (shield_up.wav), a bell-like shimmer (item_pickup.wav).
- **Wheel-Ball kickoff:** the rev-up has BattlesVille's shake and tilt, a little softer (1.8 / 7.0 / 1.7 against 2.0 / 8.0 / 2.0). The Wheel-Ball camera now rolls with the tilt.
- **Story music:** a story's scenes play that mode's menu song (Racing, BattlesVille, Wheel-Ball; Winona's scene the Lounge's). Cinematics go by the first scene. Ernesto's songs stay.
- **Fireworks after leaving Wheel-Ball (CONFIRMED, fixed):** each goal played the whole 26.8 s fireworks recording on the Music autoload, which outlives the match, one more copy per goal. Now one player on the match HUD, faded out with the goal picture.
- Tests: wheelball_tricks_test (shake, fireworks), mode_music_test (story songs); driver_voice_test and soccar_teammate_voice_test brought up to date with the attack lines and the opponents' goal cheers.
