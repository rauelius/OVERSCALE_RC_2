# Music Mode stage performers

Atlases cut by `tools/rhythm/cut_performers.py` from ChatGPT-made guitar
animation packs (AI-generated art: the original zips are the generation
record, kept in the Assets3 repo under `animation-packs/<name>/`; see the
Steam AI disclosure notes). One row per move, frames left to right.

- In the game: amelia, tabitha, olivia, samantha, chase, tyrone (Oct 18; Samantha's
  from her redrawn crystal-guitar set, the `-magic` zips: her first guitar
  looked too close to a real commercial one).
- To add a driver: `python3 tools/rhythm/cut_performers.py <id> <pack zips...>`
  (it also regenerates `scripts/rhythm/rhythm_performer_data.gd`).
