# VFX: sources

All cut from **Rauel Crespo's VFX source sheets** (Oct 11, 2026; commit
9ae06ed) by Claude: the smoke and dust puffs, star flash, spark streak, the
4×4 explosion flipbook (repacked to 256 px cells), the boost sheet's flames,
flame puffs and exhaust wisps, and the six 4×4 shockwave-ring flipbooks
(the sheet's painted checker background keyed out, frame numbers masked,
cell edges feathered). Used by `scripts/vfx.gd` and `Weapons.puffs`.

**To confirm with Rauel:** how the sheets were made (ChatGPT image
generation, like the other menu art?), so the AI disclosure and credits
stay accurate. No outside licence applies otherwise.

## kenney/ (Dec 8, 2026; brought into RC 2 on the same day)

Three textures from **Kenney's Particle Pack 1.1** (kenney.nl, CC0; the
Godot copy at github.com/Calinou/kenney-particle-pack), Rauel's pick in
Overscale RC (Q33, game-answers-dec8-effects-40q.md): `smoke_04` (dust,
sand and snow puffs), `circle_05` (water streaks and, later, drops on the
camera), `scorch_01` (mud splats). (Mud clumps are little lumps made in
code.) Cut to 256 px and made white with the shape in the alpha so the game
can tint them. Licence: `kenney/LICENSE.txt` (CC0: credit not required;
credited anyway in the game's credits). Used by `scripts/surface_fx.gd` and
`scripts/weather/lens_drops.gd`. The shaders (`streak`, `mud_layer`,
`splat`, `lens_drop`) and the particle code were written by Claude.
