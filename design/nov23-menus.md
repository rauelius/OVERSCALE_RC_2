# Nov 23: menus, save screen, Lounge music (Rauel's notes, 40 questions)

One job, 40 questions (Q1). Answers, short:
- **Crash (Q2-Q3):** logs CONFIRMED "Vulkan device was lost" mid-song at Orangeside (22:17) and on 67 Berlin Turnpike (08:19): the Nov 19 GPU freeze (claude/meru-gpu-crash-nov19.md), not a script error. Next: TEST NEEDED, Graphics Medium long run. SUSPECTED, separate: "Lambda capture ... was freed" errors in the logs (not the crash); source not found yet.
- **Difficulty (Q4):** the picker covers everything at 97% dark. CONFIRMED cause: it set anchors only, so it stayed 0 x 0 and its dark layer never drew.
- **Track art (Q5-Q12):** all 25, sign over a painted scene, name lettered, one 1920x1080 painting per track (background) with the card cut from it, 1536x1024 asked for, GP background 70%, used everywhere. Code: `TrackCatalog.background()`, `tools/ui/make_track_cards.py`. Request: project `claude/orc-art-request-nov23-menus.md`.
- **Lounge (Q13-Q16):** each player picked on the band select says their racing "select" line; the song list plays only previews (theme fades away, back on band select), silence between.
- **Lounge art (Q17-Q18):** 6 painted stage pictures + band-select and stage-picker backgrounds, same style (same request doc).
- **Textures (Q19-Q21):** Assets3 has only 2D pixel tiles; skipped for now.
- **Save screen (Q22-Q36):** head picked after naming (and "Change head" later), all 22 pixel characters, old saves show their last driver; poses on every cube face, changing every 3 s; orbs on a 3/4 tabletop (35 degrees), selected one rises and grows 20%; heads on every used orb; title kept, still scrolling, ~80% of the capsule; painted panel with two magenta windows (cut out) from the art session; stars streaming toward you, slow.
- **Bios and car blurbs (Q37-Q38):** story session, all 21 bios + 9 car blurbs: project `claude/story-request-bios-cars-nov23.md`.
- **Order and builds (Q39-Q40):** fixes, requests, save screen, then art when it arrives; a Windows + Linux EA build now, another when the art and bios are in.
