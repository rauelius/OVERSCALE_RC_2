# UI art: sources

Rauel Crespo's art unless noted. Per the approved AI disclosure
(`claude/steam-ai-disclosure.md`), the logos, driver portraits, track
thumbnails and menu art were made with ChatGPT image generation, directed by
Rauel. **To confirm with Rauel:** the same for the reaction sheets, status
banners, boost gauge and the mode HUD/item art (marked "to confirm" below).

| Folder / file | What | Source |
|---|---|---|
| `tracks/` | 25 track thumbnails | Rauel (ChatGPT image generation) |
| `logos/<track>.png` | 25 track logos (incl. Wolf Forest and Inda-Zone, Oct 12) | Rauel (ChatGPT image generation) |
| `logos/cresponia_story_works.png` | Rauel's studio logo (intro) | Rauel |
| `logos/powered_by_godot.png` | Godot logo | © 2017 Andrea Calabró, CC BY 4.0 (`GODOT_LOGO_LICENSE.txt`); credited in game and in THIRD-PARTY NOTICES.txt |
| `menu/` | main-menu mode art (Oct 11) | Rauel (ChatGPT image generation) |
| `drivers/` | portraits, selected portraits, plates, victory art (Oct 6) | Rauel (ChatGPT image generation) |
| `reactions/` | reaction-HUD sheets, frame (Oct 7) | Rauel (to confirm) |
| `status/` | 26 in-race status banners cut from two sheets (Oct 8) | Rauel (to confirm) |
| `boost/` | boost gauge frame / fill / glow, cut from one sheet (Oct 7) | Rauel (to confirm) |
| `items/` dart, balloon, shield, magnet, surge, item_box, dump, slot_frame, sus | racing item icons (Oct 5) | Rauel (ChatGPT art, per commit 5a46944) |
| `items/` gum, top, drone | racing item icons (Oct 11, replaced the stand-ins) | Rauel (to confirm) |
| `items/` slam, tornado | racing item icons | Drawn for the game when the items went in (Oct 8); no outside source |
| `battle/`, `basher/`, `soccar/` | mode logos, thumbnails, HUD and pickup art (Oct 11–12) | Rauel (to confirm) |
| `cars/` | garage card pictures | Rendered from the game's car models by `tools/car_thumbs.gd`; ours |
| `garage_hdri.exr` | garage backdrop | Poly Haven (CC0) |
| `battle/tour/ct_map.jpg` | the Connecticut Tour's painted map of Connecticut (Nov 9) | Rauel (ChatGPT image generation) |

## Art pack 1 (Oct 24, 2026)

Made by Rauel with ChatGPT, Qwen-Image and Gemini from the art studio chat's
prompts, cut by Claude; the raw pictures (the AI generation record) are in
`rauelius/Assets3: overscale-rc/raw/pack-1/` (logged in its `SOURCES.md`).
Placed by the game chat, Oct 24: new logos are saved under the old track,
arena and park ids (the game finds logos by id), so they replace the old art.

| File | What | Source |
|---|---|---|
| `logos/mystic_aquarium.png` (Mythic Bay Aquarium), `wadsworth_museum.png` (GumsWorth Museum), `mw_hospital.png` (Merry Wall Hospital), `intl_silver.png` (Continental Silver), `meriden_square.png` (The Merry Den Mall), `powder_ridge.png` (Flurry Ridge), `clintons_crossing.png` (Seagull Crossing) | Renamed track logos | Rauel (ChatGPT / Qwen-Image), art pack 1 |
| `basher/logos/twain.png` (Sam L. Clemens Estate), `basher/logos/mall.png` (The Merry Den Mall) | Basher Park logos | same |
| `battle/logos/rooftop.png` (Merry Den Mall Rooftop), `powder_ridge.png` (Flurry Ridge), `heitmann.png` (Lord Hightmein Museum) | Battlesville logos | same |
| `soccar/logos/mystic_aquarium.png` (Mythic Bay Aquarium), `trinity_stadium.png` (VIM Stadium) | WheelBall logos | same |
| `battle/specials/<special>.png` | The 12 specials' icons | same |
| `soccar/match/`, `soccar/ai/` | WheelBall match and AI chips | same |
| `items/slam.png` | Seismic Slam | same |
| `menu/experiment_mode.png`, `menu/story_mode.png` | Mode logos (Story Mode kept for later) | same |
| `reactions/talking.jpg`, `smug.jpg`, `worried.jpg`, `angry.jpg`, `laughing.jpg` | Reaction sheets | same |
| `crowd/crowd_4x4.png`, `decals/car_decals.png`, `decals/graffiti.png`, `tour/state_map.jpg`, `tour/pins/` | Crowd cards, decals, the Tour map and its pins (stored for features to come) | same (the map: Qwen-Image) |
| `../vfx/explosion_toy_4x4.png`, `../vfx/particles_4x4.png` | The toy explosion (now the game's explosion) and a particle sheet | same |
| `../icon/overscale_rc_icon_*.png`, `.ico` | The game icon ("RC") | same |

## Amelia's bee costume (Oct 26, 2026)

Her portraits, victory picture, race reactions (her cell in `reactions/*.jpg`) and Battlesville faces, redrawn in her ABeeWin bee costume (Rauel, Oct 26). Made with ChatGPT by the art studio chat; raw pictures in Assets3 `overscale-rc/raw/amelia-bee/`, game files from `overscale-rc/game/` (handoff: project doc `claude/orc-amelia-bee-delivered.md`). Her old pictures are kept in `drivers/plain/`, `battle/faces/plain/` and `reactions/plain/amelia/`.

## Menu art (Nov 23, 2026)

Made with ChatGPT by the art studio chat (Rauel's real track logos laid over the painted ones); raws in Assets3 `overscale-rc/raw/menus-nov23/` with their `SOURCES.md` rows, prompts and contact sheets in `overscale-rc/prompts/menus-nov23/` (handoff: project doc `claude/orc-art-delivered-nov23-menus.md`).

| Files | What | Made with |
|---|---|---|
| `tracks/big/<id>.jpg` (25) | Track paintings, full-screen backgrounds (as delivered) | ChatGPT + Rauel's logos |
| `tracks/<id>.jpg` (25) | Track card pictures, 640x360, cut from the paintings by `tools/ui/make_track_cards.py` (they replace the old screenshots) | same |
| `rhythm/stages/art/<id>.jpg` (6) | Music Lounge stage pictures (they replace the renders from the game) | ChatGPT |
| `rhythm/bg_band_select.jpg`, `rhythm/bg_stage_select.jpg` | Music Lounge band select and stage picker backgrounds | same |
| `save/panel.png` | The save screen's panel; its #FF00FF windows made see-through for the game | same |
