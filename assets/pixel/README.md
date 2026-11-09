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

## The newer cast (Oct 29 and Nov 9)
T-Henny, Eliza, Shen, Lucius & Jozi, Saint Germain, the Vice Dean (Oct 29:
the 12 core moves; Nov 9: the instruments and dances too, 62 moves), and
Winona, Grey and Mr. E (Nov 9, 62 moves), made by ChatGPT in the art
studio chat. Their frames are in Assets3 `overscale-rc/game/pixel/<id>/`
(the raw sheets, the generation record: `overscale-rc/raw/new-cast/<id>/pixel/`).
`tools/pixel/new_cast_pixel.py <Assets3 overscale-rc/game/pixel>` packs them.

`rob_e.png` is Rob-E's own small set (idle, talk, roll, hop, victory, dance,
defeat). He isn't a driver: PixelActor draws him beside Mr. E wherever Mr. E
shows (Rauel, Nov 9: "almost like Jozi and Lucius"), with a move to match.
