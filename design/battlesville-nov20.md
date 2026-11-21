# BattlesVille update (Rauel, Nov 20, 2026)

- **Boss music:** the tour's boss levels play the arena's own song; the
  boss's song starts when the boss arrives (`TourDirector._boss_arrives`).
  CONFIRMED cause: `BattleManager` asked for the boss song from the start.
- **Bosses 3x** (`TourBoss.SIZE`, was 2x); health unchanged. Both boss
  levels played through headless; the bosses get round their arenas.
- **Voice:** a new "attack" moment (`DriverVoice`, your hit of 6+ damage
  that doesn't wreck); up to 12 lines a moment. Lines requested from the
  story session: `claude/story-request-voice-variety-nov20.md`.
- **Camera:** 5.95 m back, 2.2 m up (was 7 / 2.6). A light fisheye while
  boosting (racing's lens, no colour fringe; one player, not on Phone-Class).
- **HUD, racing style:** health (green), boost, special (gold, above the
  weapons panel) and the target (red) use racing's segmented gauge
  (`BoostHUD.tint`); opponents left in racing's digit art; the radar has a
  thin orange border. Test checks nothing overlaps.
- **Air tricks:** Y in the air (Y on the ground: the special). Each
  finished trick: +1 missile, +1 homing rocket, +12.5 boost, +10 special.
  Bots trick in the air when no enemy is within 25 m. Note: a flat hop
  (A) is 0.5 s in the air and a trick takes 0.55 s, so tricks need a ramp
  or a drop.
- **Rev-up start:** racing's charged start at FIGHT (gas at "3" held), the
  tremble and camera shake 2x racing's (camera 4x); a small burst (40% of
  top speed; perfect 25%); no boost. Bots by skill.
- **Android see-through wall** (Merry Den Mall Roof start): SUSPECTED the
  phone's renderer not drawing a mesh's instance transparency. On phones
  the camera now fades a wall through see-through copies of its own
  materials. TEST NEEDED on the phone.
- Test: `tools/tests/battle_tricks_test.gd`; `tour_test.gd` checks the boss
  music and size.

## Nov 21 follow-ups (Rauel's 40 answers)
- Camera 5.6 m / 2.1 m (split screen too). Rev-up: the camera shakes 8x
  racing's (4 cm) and tilts left-right up to 2 degrees, rocking faster as
  the charge builds (`LaunchFx.cam_k`, `tilt_deg`, `cam_tilt`); the car's
  own rocking unchanged. BattlesVille only.
