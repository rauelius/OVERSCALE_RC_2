# Battlesville face portraits (Oct 17)

Rauel's request: Battlesville portraits that show the drivers' faces and
their reactions, "smoother and more animated" than Racing's stills.

## In the game

- Bottom left of each player's screen (one player, and each split-screen
  view), in Racing's orange portrait frame; lives and health sit right of it.
- Six reactions, each 4 frames (start, peak, follow-through, hold) played
  with a short blend, plus the frame's shake, flash, pop and glow:
  idle (a blink and a glance), got hit, hit an enemy, picked up an item,
  won the match (held), lost a life (held until back in).
- Priority when two land together: won > lost a life > got hit > hit an
  enemy > item. Gun hits (under 8 damage) only restart a reaction every
  1.6 s (got hit) / 2.5 s (hit an enemy); they always shake.
- Results screen: the winner's face on its victory pose, bottom left.
- Drivers without a face atlas (the Tour's hidden drivers) show no portrait.

## Files

- `scripts/battle/battle_face_hud.gd`: the portrait (extends
  CharacterReactionHUD); `shaders/battle_face.gdshader`.
- `scripts/battle/battle_hud.gd`: adds it, wires got hit / lost a life /
  item (BattleRig.picked_up, new) and `face_*` calls;
  `scripts/battle/battle_manager.gd`: hit an enemy, won / lost, back in, the
  results face; `scripts/battle/battle_pickup.gd` emits `picked_up`.
- `assets/ui/battle/faces/<driver>.webp`: 4 x 6 atlases (288 x 200 cells),
  built by `tools/battle_faces/build_battle_faces.py` from the generated
  sheets in Assets4 `ui/battlesville-faces/` (per-driver head size and
  colour in its TUNE table).
- Prompts: the "Battlesville Portrait Sheets: Gemini and GPT Prompts" doc
  (solid magenta background, 4 x 3 grid, no outline).
- Test: `tools/tests/battle_face_shots.gd` (PLAYERS=2..4 for split screen;
  with a renderer it saves shots to OUT).
