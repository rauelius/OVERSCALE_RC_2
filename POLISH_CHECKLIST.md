# Pocket Racing — prioritized polish checklist

Status key: `[ ]` unverified / unfinished assessment, `[x]` only after reproduced and validated. This is a **triage plan, not a confirmed bug list**. For each issue record steps, scene, build/OS, observed versus expected, severity, fix, and verification.

## P0: paid Early Access release gates
- [ ] **Clean launch/export:** verify standalone Windows build launches on a clean environment; no missing resources or fatal parse errors.
- [ ] **Complete event flows:** racing starts/laps/results; stunt timer/score; battle wreck/respawn/end; soccer goal/overtime/end; no unwinnable softlocks.
- [ ] **Core car stability:** predictable ground grip, drift exit, landings, upside-down recovery, edge cases in jumps, loops, walls, ceiling and grind transitions.
- [ ] **Collision safety:** high-speed wall collisions, multiple-vehicle interactions, hazards, arena geometry, stuck/car reset logic.
- [ ] **AI reliability:** racing pathing and ranking, battle weapon usage/pursuit, soccer teammate role coordination, recovery when stuck.
- [ ] **Camera consistency:** chase/air/wall alignment, sudden horizon changes, ball tracking, occlusion, gamepad comfort.
- [ ] **Inputs and split screen:** up to 4 players in modes that claim it; independent controller mappings, joining/leaving, pause, HUD readability and 4-way frame pacing.
- [ ] **Persistence:** records, saved preferences, progression and resilience of save data across restarts/updates.
- [ ] **Performance:** benchmark typical race and busy battle scenes, multi-car AI and split-screen, measure min/median frame time and memory on target hardware.
- [ ] **Release hygiene:** error logs, licensing, credits, version display, accessibility minimums and clear Early Access limitations.

## P1: player experience, by mode
### Racing
- [ ] Tune perceived speed and boost feedback (camera FOV, visual trail, engine/boost sound).
- [ ] Ensure drift charge/release communicates timing; test track direction cues and AI competitiveness.
- [ ] Validate all 25 tracks for barriers, shortcuts, checkpoints, AI pathing, respawn and finish conditions.
- [ ] Test Grand Prix nemesis behavior, standings and trophy outcomes.

### Basher Park
- [ ] Stress-test grind attach/balance/release and transitions into jumps.
- [ ] Check repeatability of trick recognition, combo accumulation and landing/failure resolution.
- [ ] Improve score notifications; validate five-minute sessions, collectibles and park objectives.
- [ ] Give the built park enough replay value before authoring many more parks.

### Battlesville
- [ ] Make shots, incoming damage, shields, abilities, cooldowns and wrecks immediately legible through audio/VFX/HUD.
- [ ] Measure time between enemy encounters; improve AI pursuit/spawn flow if too sparse.
- [ ] Test all weapons and all 12 driver specials for targeting, friendly fire rules, edge cases and balance.
- [ ] Validate team scoring, respawns, arena hazards and split-screen readability.

### Soc-Car
- [ ] Reproduce multi-car/ball contact scenarios; inspect custom ball impulse logic for repeated impulses, jitter, and wall-corner rebounds.
- [ ] Test consistent shot outcomes across normal hits, front/side dodges and aerials.
- [ ] Review AI roles for rapid switching and intercept prediction near walls; only tune if playtests establish problems.
- [ ] Tune ball camera transitions, wall/air vehicle orientation and kickoff reset.
- [ ] Test 1v1/2v2/3v3 and Rookie/Pro/All-Star difficulty, goal counting, overtime and demolitions.

## P2: presentation and future scope
- [ ] Consistent typography, readable status labels and options screens.
- [ ] Layered engine audio, tire/grind sounds, weapon hits, crowd and score celebrations.
- [ ] More scale cues and distinct landmarks in large arenas/tracks.
- [ ] Optional camera shake reduction, audio controls and legibility testing at TV distance.
- [ ] Additional arenas/parks only after P0 is green; no forced 1.0 scope inflation.

## Suggested first Codex task
**Audit only, no modifications:** inspect `scripts/car.gd`, `scripts/soccar/soc_ball.gd`, `scripts/soccar/soc_ai.gd` and relevant `tools/tests/` scripts. Establish a reproducible engine test procedure, identify the three highest-severity *verified* failures, and propose isolated fixes with regression tests. Do not rewrite the controller preemptively.

## Release gates — acceptance questions
- Can a first-time player finish a complete match in each shipped mode without help or a softlock?
- Does every advertised feature work in the exported build, not just the editor?
- Can a 4-player session (where supported) run and finish acceptably on target hardware?
- Are save data and settings persistent and resilient?
- Are all severe reproducible crashes/softlocks addressed before a paid build?
