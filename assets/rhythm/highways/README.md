# Music Mode highway pictures

Put a picture here and Music Mode uses it as the note highway instead of the
plain dark neck, tiled along the road as it scrolls:

- `default.png` for every song;
- `<song id>.png` for one song (the ids are the keys in `scripts/music.gd`,
  e.g. `race.png` for Good Disasters, `stadium.png` for Off-Script Hoedown).
  A song's own picture wins over `default.png`.

Make it **portrait**: the width is the highway's width (all five lanes), and
the picture repeats along its length, so its top and bottom edges must meet
cleanly. 512 x 1024 or 1024 x 2048 works well. Keep it dark and calm in the
middle so the notes stand out. The lane dividers are drawn on top.

Only use art you made or that is CC0, CC BY or CC BY-SA (credit it).
