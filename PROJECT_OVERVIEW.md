# Pocket Racing — Project overview (Codex handoff)

**Snapshot:** User-supplied archive `pocket-racing-G00020.zip` examined October 9, 2026. This document describes that snapshot plus the developer's supplied marketing brief. It is not a claim that every planned feature has passed runtime QA.

## Core concept
A colorful arcade racer featuring approximately 1/18-scale RC cars racing and playing through oversized Connecticut-inspired locations. The project uses a shared vehicle foundation across four distinct modes. Signature interactions include drifting to charge boost, jumping/double jumping, flips, wall/ceiling driving, and rail grinding with a balance mechanic. The tone is playful and family-friendly; combat uses toy-like weapons and the term “wrecked.”

## Modes
1. **Racing** — Grand Prix (5 cups × 5 tracks, 10-car fields, trophies, nemesis rival); Arcade quick races and time trials (25 tracks), ghosts/records/replays. Local split-screen exists in specified racing modes and requires release QA.
2. **Basher Park** — RC stunt/skatepark gameplay: flips, rolls, grinds, powerslides, combo scores, timed runs, collectibles, and objectives. Brief says 1 of 9 planned parks built.
3. **Battlesville** — arena vehicle combat with weapons, pickups, driver specials, hazards, lives, free-for-all or teams and AI enemies. Brief says 1 of 8 planned arenas built; local split screen specified for 2–4 players.
4. **Soc-Car** — car soccer versus AI (1v1/2v2/3v3), boost pads, dodges, aerials, wall driving, demolitions, overtime, and practice. Brief says 1 of 12 planned arenas built. Local split-screen soccer and goal replays are **planned, not current**.

## Content and identity (developer brief, not independently QA-verified)
- 12 drivers, 28 selectable cars, paint choices; different driver tuning.
- 25 racing tracks inspired by Connecticut settings, including yards, parks, malls, hills, factories and landmarks.
- 26 original soundtrack tracks; controller recommended, keyboard supported.
- Windows x64 is immediate target; Linux export preset exists but launch inclusion is undecided. Android exploratory. No promised online multiplayer.

## Confirmed file landmarks from the uploaded project ZIP
- `project.godot` says Godot 4.7, Forward+, 1600 × 900, main scene `res://scenes/menu.tscn`, autoloads `Music`, `Settings`, and `Players`.
- Core: `scripts/car.gd`, `scripts/rc_rig.gd`, `scripts/chase_camera.gd`, `scripts/car_audio.gd`, `scripts/car_effects.gd`.
- Racing: `scripts/ai_driver.gd`, `scripts/race_manager.gd`, `scripts/grand_prix.gd`, `scripts/race_replay.gd`, `scripts/track_catalog.gd`.
- Battle: `scripts/battle/battle_ai.gd`, `battle_rig.gd`, `battle_manager.gd`, `battle_specials.gd`, `battle_hud.gd`.
- Stunt: `scripts/stunt/stunt_rig.gd`, `stunt_manager.gd`, `stunt_rail.gd`, `stunt_hud.gd`.
- Soccer: `scripts/soccar/soc_ai.gd`, `soc_rig.gd`, `soc_ball.gd`, `soc_manager.gd`, `soc_camera.gd`.
- Supporting systems: `scripts/settings.gd`, `scripts/players.gd`, `scripts/split_screen.gd`, `scripts/records.gd`, `scripts/ui/`.
- Existing test utilities include `tools/tests/compile_check.gd`, `race_test.gd`, `stunt_test.gd`, `battle_test.gd`, `soccar_test.gd`, `split_test.gd`, `systems_test.gd`, and many narrower diagnostics.

## Design philosophy to preserve
- Enjoyable responsive arcade handling takes priority over strict simulated RC dynamics.
- Visual suspension and wheel movement should contribute physicality without making the controller unpredictable.
- Each mode can specialize the vehicle feel while retaining recognizable movement and inputs.
- The intended audience includes single players, couch competitors, RC enthusiasts, indie racing fans and Connecticut locals.
- Prioritize fun and consistency over feature count.

## Evidence limits
Four gameplay videos were previously reviewed by the assistant (Racing, Basher Park, Battlesville, Soc-Car). Observations supported improvements to feedback, camera, readability, and QA; **no successful interactive Godot run has been demonstrated in this handoff**. Treat the previously raised physics/AI concerns as hypotheses to reproduce, not defects already proven.
