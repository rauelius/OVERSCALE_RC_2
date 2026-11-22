# Riverside Slide (Nov 22, 2026)

Rauel asked to rename the BattlesVille arena title "Suicide Slide" to **"Riverside Slide"**.

- Only the arena **title** changed. The place is still the **Meshomasic Missile Site**; its name, layout and the slide itself are unchanged.
- Changed in: the arena scene and the Tour copy (`arena_title`, node names `RiversideSlide*`), `battle_select.gd`, `missile_site_tour.gd`, `ct_tour.gd`, both builders, and `assets/surface_fixes.json` (6 entries).
- Proof: no file in the repo contains "suicide"; Missile Site mentions went from 5461 to 5462 (the +1 is the new marketing-brief line); `missile_site_tour_test` passes; both scenes load with the title "Riverside Slide".
- Saves keep working: saves store the arena id (`missile_site`), not the title.
- Marketing: the new title can be shown. Voice: future lines say "Riverside Slide".
