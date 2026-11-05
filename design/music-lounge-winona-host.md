# Music Lounge host picture: Winona welcomes you (Nov 5, 2026)

*For the art studio chat.* One picture. It goes on the Music Lounge's own menu (main menu > Music Lounge), in the big frame under the Music Lounge logo, like the Racing, Battlesville, Basher Park and Wheel-Ball host pictures.

## Deliver

- **File:** `music.png`, **1536 x 1024** (landscape, 3:2), opaque (a full scene, not a cut-out).
- **Where:** Assets3 `overscale-rc/game/assets/ui/menu/hosts/music.png`, plus the raw picture in `overscale-rc/raw/` for the AI disclosure, with a `SOURCES.md` row.
- The game picks it up by name: `assets/ui/menu/hosts/music.png`. No code change needed.

## Match the other host pictures

Look at `assets/ui/menu/hosts/wheelball.png` and `racing.png` in the game repo first:
- the same anime-style cel shading, warm rim light and painted detail;
- the host full-length or three-quarter, big in the frame, facing the viewer, inviting you in;
- a lit venue behind them, a little soft so the host stands out.

## The prompt

> Wide landscape illustration, 1536 x 1024, anime-inspired cel-shaded game art with warm rim lighting, in the same style as the reference host pictures. **Winona White**, owner of the Summers Brew café, stands centre-left, full length, facing the viewer with a warm, knowing smile. One arm sweeps out toward the stage behind her in a "come on in" welcome; the other hand holds a steaming coffee mug. She has long, voluminous dark-brown curly hair, warm brown skin, purple crystal earrings and a beaded necklace with a purple pendant. She wears a deep-purple dress with a layered ruffled skirt, a dark-brown apron tied at the waist, a long purple shawl embroidered with gold stars and a crescent moon with beaded fringe, beaded bracelets, and laced purple heeled boots. A faint wisp of violet sparkle curls from the mug, a hint of her magic.
>
> Behind her: the small stage inside Summers Brew, a cosy mom-and-pop café at night. A drum kit, a guitar on a stand, a mic stand and an amp on a low wooden stage under warm spotlights; string lights, a chalkboard menu with no readable words, wooden tables with a few coffee cups, plants, brick and wood walls. Warm amber light with purple accents. Slight depth-of-field blur on the background.
>
> No text, no logos, no letters, no watermark. Family-friendly.

## Attach to the chat

- Winona's approved art: `assets/ui/drivers/winona_victory.png` and `winona_portrait.png` (her look).
- One host picture for the style: `assets/ui/menu/hosts/wheelball.png`.
- If the art session has it, a Summers Brew still from the story (`assets/story/racing/r_end_tabitha_02.jpg`) for the café's look.

## Check before sending

- Winona matches her approved art (hair, purple dress, apron, starry shawl, boots).
- Her face and the mug are well inside the frame: the game shows the whole picture in a 732 x 488 box, no crop.
- No readable writing anywhere (the chalkboard, the amp, the mugs).
