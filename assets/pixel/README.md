# The cast's small pixel sprites (Oct 20, 2026)

Each driver's pixel set (112 x 112 frames, feet at y 99, 64 colours), drawn
by ChatGPT (and Gemini for some of Snakes' moves) over Claude's grey pose
guides: AI-generated art (see the Steam AI disclosure notes). The original
sets are the generation record, kept in the Assets3 repo under
`animation-packs/<name>/` (`<name>-pose-guide-set.zip`; Amelia's is
`amelia-universal-pixel-set.zip`).

`tools/pixel/cut_pixel_sets.py <animation-packs folder>` packs the moves the
game uses (the four instruments, dancing, victory and defeat, idle, walk,
run, jump, talk) into `<driver>.png` and writes `scripts/ui/pixel_data.gd`.
`PixelActor` (scripts/ui/pixel_actor.gd) plays them, crisp, at a whole-number
scale.

Used on: Garage > Drivers, the race and Grand Prix results (victory and
defeat). Coming: driver select's corner, the Music Lounge stage.
