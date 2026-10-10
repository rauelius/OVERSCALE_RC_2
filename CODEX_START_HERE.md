# Start here — Pocket Racing Codex onboarding

You are joining an actively developed Godot 4.7 RC arcade game. **Do not begin by rewriting it.** Treat the developer's existing four gameplay modes and car handling as valuable working behavior.

## Read in order
1. `AGENTS.md` — mandatory working constraints.
2. `PROJECT_OVERVIEW.md` — mode architecture, key scripts and confirmed project configuration.
3. `POLISH_CHECKLIST.md` — prioritized hypotheses, verification plan and release gates.
4. `MARKETING_BRIEF.md` — public claims, schedule, legal/brand constraints.
5. Project's existing `README.md`, `project.godot`, relevant scripts/scenes, and `tools/tests/`.

## First session: baseline without edits
1. Confirm the Godot executable and version; inspect git state if this is a repository. Preserve uncommitted work.
2. Open the project in Godot/editor or run a headless import/parse check using commands appropriate to installed Godot. Collect errors, warnings and missing resources. If Godot is unavailable, clearly report that and perform static inspection only.
3. Determine how existing `tools/tests/` scripts are invoked. Run safe checks when possible; do not blindly execute project builder scripts that may rewrite scenes or assets.
4. Produce a concise architecture map: input → car controller → mode-specific rig → manager → HUD/results/save. Cite file paths and functions.
5. Report the top five **verified** release blockers, or state if none have been verified. Keep suspected issues separate.
6. Recommend one minimal, reversible change and a concrete test plan; ask approval before altering core physics.

## Copy/paste opening request for Codex
> Read `AGENTS.md` and all four handoff documents. Inspect the Godot project without modifying files. Confirm how the vehicle physics and each mode's AI work, determine which tests can safely run, and create a prioritized release-readiness audit distinguishing confirmed defects from potential risks. Begin with physics consistency and Soc-Car ball-contact/AI behavior, but do not presume those systems are broken. Show exact script paths, reproduction steps and proposed isolated fixes before changing gameplay.

## How to install this package
Place all five Markdown files at the Godot project root (the same folder as `project.godot` and `README.md`). They are documentation only; no scene, resource or game asset is replaced.

## Context disclaimer
The package was created from the developer's October 9 project archive, conversation and marketing brief. Plans can evolve; use the latest source tree as authoritative for implementation and ask the developer before turning optional plans into commitments.
