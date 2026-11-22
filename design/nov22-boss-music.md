# Nov 22: Tour bosses at 3x, cutscene music level (Rauel's 80 answers)

## Tour / story bosses (CONFIRMED: drawn at normal size)
Cause: placing the boss (and any put-back) runs RCCar.respawn(), whose squish(0.0) sets the Body's scale to 1.0. The rig still says 3x (hit size, mass), but the car is drawn normal.
- Eliza and Shen, as Connecticut Tour bosses (the same levels make BattlesVille's story mode): drawn 3x the entire fight, at once on arrival, after a put-back, after a wreck, through Shen's phases. A boss-only fix (TourBoss re-applies its size): Noah's GIANT special is left exactly as it is. Played by a player or anywhere else: normal size.
- Name tag and health bar just above the 3x roof. Effects scale with the car (as now). Shots from the 3x car's front, normal size.
- Top speed 10% under a normal car (was 5% over); turning and acceleration unchanged. Engine about 30% lower in pitch (engine only). Health, armor, physics, intros, the boss bar: unchanged. Camera unchanged.
- Radar: the boss's dot twice the size (bosses only).
- Arenas: check the arrival spot fits 3x in both boss levels; spots too low for 3x: the AI takes another way round (arena unchanged). Stuck 4 s (barely moving while driving): put back at a safe spot, no damage, still 3x.
- Test at every step; a still of Eliza in her arena before building.

## Cutscene music
- Like the grunge days: cutscene songs at the game's full music level (Music.CINE_DB 0, was -10) and an 8 dB dip under a voice (unchanged), held 0.4 s after a line before rising. Text-only lines and title cards: full level. Dip speed, 2 s crossfades, resuming within 2 minutes, looping: as now. Every story (Racing, BattlesVille, Wheel-Ball, Winona, Finale opening, Cinematics, Grand Prix intros; Basher Park's later). The Finale's blessing song unchanged. Tour transmissions unchanged. No new slider; the Music slider still scales it. Demo the same.
- After a scene: a 2 s crossfade into the next music (race / match, menu, credits), the gameplay song fully in by GO.
- Test: every story's opening, levels (full between lines, 8 dB under a voice, 0.4 s hold) and the fade into the race.
- Then: measure the gameplay music against the game's sounds (Rauel: music should be dominant during gameplay) and come back with facts and questions.
- One build with both fixes after the Eliza still: Windows and Linux EA.
- Rauel, Nov 22: gameplay music is fine as it is; don't touch it.
