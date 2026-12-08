# Code-made effects (not used by the game yet)

Five shaders and one shared include, written from scratch by Claude in the
research chat on Dec 8, 2026, for Rauel's games. No outside code or art was
copied. Count them with the game's other AI-assisted code for the credits and
the AI disclosure.

Source note: `claude/code-effects-kit-dec8.md` in the project docs.

| File | Mesh | Does |
|---|---|---|
| `fx_ground_ring.gdshader` | flat PlaneMesh on the ground | shockwave ring seen from above |
| `fx_shock_wall.gdshader` | CylinderMesh, caps off | ring-shaped wall that bursts outward |
| `fx_boost_flame.gdshader` | CylinderMesh as a cone | boost flame, `power` 0..1 sets the length |
| `fx_swirl.gdshader` | PlaneMesh or QuadMesh | spin-outs, portals, charge-ups |
| `fx_spark.gdshader` | thin BoxMesh in a particle system | grind and scrape sparks |

Status: copied in unused. Nothing painted was replaced. Whether any of these
replace the painted rings or flames is Rauel's call after he sees a
side-by-side picture. Speed on real hardware and the look at racing speed are
TEST NEEDED.

Keep `glow` at 1.0 on Compatibility and phones (brighter colours clip there).
`teeth`, `tongues` and `arms` must be whole numbers, or a seam shows.
