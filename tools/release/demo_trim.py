#!/usr/bin/env python3
"""Make the free Demo smaller (Rauel, Oct 30, 2026: "1 and 2 sounds fair
for the demo. Can we do that for future demos."). The Early Access build is
not touched. The Windows builds workflow runs this between the Early Access
export and the Demo export, so every future demo gets it.

  python3 -I tools/release/demo_trim.py            # report only
  python3 -I tools/release/demo_trim.py --write    # change the files (CI)

1. Full-game-only content left out of the Demo (its export preset's
   exclude list, in export_presets.cfg; written only with --write):
   - the levels outside Edition's DEMO_TRACKS / DEMO_LEVELS (already listed
     in the preset by hand: their scenes);
   - the songs only those levels use (Music.TRACKS), and their Music Lounge
     footage;
   - the drivers marked "locked" in Roster.ALL (the six new drivers and the
     five story bosses: none can be unlocked in the Demo): their cars,
     dancers, portraits, plates, faces and pixel sprites;
   - Racing's Story Mode's stills past Samantha (the Demo's story stops
     there; Edition.DEMO_UNLOCKS keeps her files);
   - (Nov 9) BattlesVille's and Wheel-Ball's story stills past the Demo's
     levels (their openings, the Demo drivers' intros and Wheel-Ball's first
     matches stay; so do the cars those matches' teams drive);
   - then any file whose every user (a scene, resource, model or data file
     naming it) is already left out. A file named by a script, or by nothing
     at all (the code may build its name), always stays.
2. Smaller 3D textures (written only with --write, to the .import files; the
   workflow re-imports before the Demo export): every picture under
   assets/models wider or taller than 768 px (1024 until Nov 9) is capped at
   768 and stored VRAM-compressed.
3. (Nov 9) The Demo's songs re-encoded at 128 kbps (ffmpeg; written only
   with --write, over the song files: run it on a copy, or put them back
   with git checkout).

--phone (Nov 17, Rauel: Android Early Access, "phone-sized, all content"):
only 2 and 3, for the whole game: every 3D texture capped and every song at
PHONE_MUSIC_KBPS, nothing left out and export_presets.cfg not touched. And
(Nov 17, the 2.04 GB APK wouldn't install: "shrink the textures and lower
the music quality if you must") every JPG picture outside assets/models
(story stills, menu art, credits, concepts: stored lossless, about 2 MB
each) is stored lossy (WebP, PHONE_JPG_QUALITY), the same size on screen.
PNGs stay lossless (pixel art). The Android workflow runs it for the
Android Early Access build.
  python3 -I tools/release/demo_trim.py --phone --write
"""
import json
import os
import re
import struct
import sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
PRESETS = os.path.join(ROOT, "export_presets.cfg")
DEMO_PRESET = "Windows Demo"
## (Nov 14: the Linux Demo; Nov 16: the Android Demo.) These get the same lists, written with --write.
ALSO_PRESETS = ["Linux Demo", "Android Demo"]
SKIP_DIRS = {".godot", ".git", "tools", "library", "design", "build", "demo", ".github", "addons"}
TEXT_EXT = {".tscn", ".tres", ".gdshader", ".json", ".cfg", ".gltf"}
IMAGE_EXT = {".png", ".jpg", ".jpeg", ".webp"}
TEXTURE_LIMIT = 768   # (Nov 9, Rauel: was 1024; the Demo's size)
## (Nov 9, Rauel: "Lower quality music should have ALWAYS been part of the
## demo releases.") The Demo's songs, re-encoded (kbps; the full game's are 192).
MUSIC_KBPS = 128
## (Nov 17) Android Early Access (--phone): its songs, and its JPG pictures' quality.
PHONE_MUSIC_KBPS = 96
## (Dec 1) The launch drivers whose HD models (Nov 28) are PC Early Access
## only; --small and Android use their older models from deffeb8.
OLD_DRIVER_MODELS = ["amelia_bee", "anthony", "casandra", "chase", "noah", "olivia", "samantha", "snakes", "tabitha", "tyrone", "vincenzo", "wilson"]
PHONE_JPG_QUALITY = 0.85


def read(p):
    with open(os.path.join(ROOT, p), encoding="utf-8", errors="replace") as f:
        return f.read()


def gd_list(src, name):
    m = re.search(r"const %s\s*:=\s*(\[[^\]]*\])" % name, src)
    return re.findall(r'"([^"]+)"', m.group(1)) if m else []


def gd_dict_block(src, name):
    m = re.search(r"const %s\s*:=\s*\{" % name, src)
    if not m:
        return ""
    depth, i = 0, m.end() - 1
    for j in range(i, len(src)):
        depth += {"{": 1, "}": -1}.get(src[j], 0)
        if depth == 0:
            return src[i:j + 1]
    return ""


def all_files():
    out = []
    for d, dirs, files in os.walk(ROOT):
        rel = os.path.relpath(d, ROOT)
        if rel != "." and rel.split(os.sep)[0] in SKIP_DIRS:
            dirs[:] = []
            continue
        if ".gdignore" in files:
            dirs[:] = []
            continue
        for f in files:
            if f.endswith((".import", ".uid")):
                continue
            out.append(os.path.normpath(os.path.join(rel, f)).replace(os.sep, "/"))
    return out


def preset_section(text, name=DEMO_PRESET):
    """(start, end) of the Demo preset's [preset.N] block."""
    for m in re.finditer(r"^\[preset\.(\d+)\]\s*$", text, re.M):
        nxt = re.search(r"^\[preset\.\d+\]\s*$", text[m.end():], re.M)
        end = m.end() + nxt.start() if nxt else len(text)
        if re.search(r'^name="%s"' % re.escape(name), text[m.end():end], re.M):
            return m.end(), end
    raise SystemExit("no %s preset" % name)


def set_filter(block, key, value):
    m = re.search(r'^%s="([^"]*)"' % key, block, re.M)
    return block[:m.start(1)] + value + block[m.end(1):] if m else block


def glob_to_re(g):
    return re.compile("^" + re.escape(g.strip()).replace(r"\*", ".*") + "$")


def glb_uris(path):
    """Relative image/buffer files a .glb or .gltf names."""
    try:
        if path.endswith(".glb"):
            with open(os.path.join(ROOT, path), "rb") as f:
                head = f.read(20)
                if head[:4] != b"glTF":
                    return []
                ln = struct.unpack("<I", head[12:16])[0]
                doc = json.loads(f.read(ln))
        else:
            doc = json.loads(read(path))
    except Exception:
        return []
    base = os.path.dirname(path)
    out = []
    for k in ("images", "buffers"):
        for e in doc.get(k, []):
            u = e.get("uri", "")
            if u and not u.startswith("data:"):
                out.append(os.path.normpath(os.path.join(base, u)).replace(os.sep, "/"))
    return out


def main():
    write = "--write" in sys.argv
    files = all_files()
    fileset = set(files)
    text = open(PRESETS).read()
    s0, s1 = preset_section(text)
    block = text[s0:s1]
    exm = re.search(r'^exclude_filter="([^"]*)"', block, re.M)
    hand = [g for g in exm.group(1).split(",") if g.strip()]
    hand_res = [glob_to_re(g) for g in hand]
    out = {f for f in files if any(r.match(f) for r in hand_res)}

    edition = read("scripts/edition.gd")
    demo_tracks = set(gd_list(edition, "DEMO_TRACKS"))
    levels = gd_dict_block(edition, "DEMO_LEVELS")
    demo_levels = {k: set(re.findall(r'"([^"]+)"', v)) for k, v in re.findall(r'"(\w+)":\s*(\[[^\]]*\])', levels)}

    # Songs: the ones the Demo's own menus and levels use stay.
    music = read("scripts/music.gd")
    tracks = dict(re.findall(r'"(\w+)":\s*"(res://assets/music/[^"]+)"', gd_dict_block(music, "TRACKS")))
    catalog = read("scripts/track_catalog.gd")
    track_music = dict(re.findall(r'"id":\s*"(\w+)".*?"music":\s*"(\w+)"', catalog, re.S))
    keep_keys = {"menu", "race", "bv_menu"} | {track_music[t] for t in demo_tracks if t in track_music}
    # (Nov 20-21, Rauel) The Preparing graphics loop and the modes' menu songs.
    keep_keys |= {"all_roads_back_home", "theme_racing", "theme_basher", "theme_wheelball", "theme_battlesville", "theme_lounge"}
    keep_keys |= {k for k in tracks if k.startswith("cine_")}   # (Nov 21: the story scenes' songs)
    keep_keys |= {"bp_" + i for i in demo_levels.get("basher", ())}
    keep_keys |= {"bv_" + i for i in demo_levels.get("battle", ())}
    keep_keys |= {"sc_" + i for i in demo_levels.get("soccar", ())}
    # (Nov 3) A boss's own song stays when their level is in the Demo
    # (Music.boss_of: the cup bosses at their cup's last track, Battlesville's
    # at their tour level).
    boss_at = {"meriden_square": "samantha", "powder_ridge": "olivia", "foxwood_casino": "casandra",
               "gillette_castle": "wilson", "wadsworth_museum": "snakes"}
    keep_keys |= {"boss_" + b for t, b in boss_at.items() if t in demo_tracks}
    keep_keys |= {"boss_" + b for a, b in {"trailer_park": "eliza", "heitmann": "shen"}.items() if a in demo_levels.get("battle", ())}
    keep_songs = {tracks[k] for k in keep_keys if k in tracks}
    for k, p in tracks.items():
        if p not in keep_songs:
            out.add(p[len("res://"):])
    # Their Music Lounge footage (named by track id, or battle_<arena>).
    for f in files:
        if f.startswith("assets/rhythm/footage/") and f.endswith(".footage"):
            n = os.path.basename(f)[:-len(".footage")]
            if n in track_music and n not in demo_tracks:
                out.add(f)
            if n.startswith("battle_") and n[len("battle_"):] not in demo_levels.get("battle", ()):
                out.add(f)

    # Drivers locked in every build until unlocked (none unlock in the Demo).
    roster = read("scripts/roster.gd")
    locked = [m.group(1) for m in re.finditer(r'\{"id":\s*"(\w+)"[^{}]*?"locked":\s*true', roster, re.S)]
    demo_unlocks = set(gd_list(edition, "DEMO_UNLOCKS"))
    locked = [d for d in locked if d not in demo_unlocks]
    pairs = dict((k, re.findall(r'"(\w+)"', v)) for k, v in re.findall(r'"(\w+)":\s*(\[[^\]]*\])', gd_dict_block(read("scripts/tripo_dancer.gd"), "PAIRS")))
    pats = []
    for d in locked:
        pats += [r"assets/models/vehicles/%s(\.glb|_.*)" % d, r"assets/ui/drivers/%s_.*" % d,
                 r"assets/ui/battle/faces/%s\..*" % d, r"assets/pixel/%s\.png" % d, r"assets/ui/cars/%s_car\.png" % d,
                 # (Nov 1) their hangout-corner picture and goal celebration
                 r"assets/ui/menu/hangout/%s\.png" % d, r"assets/ui/soccar/goal/%s\.png" % d]
        for m in pairs.get(d, [d]):
            pats.append(r"assets/models/tripo_cast/%s\.glb" % m)
    # Racing's Story Mode in the Demo (Oct 31) runs to Samantha: the opening,
    # the Demo drivers' intros and her boss scenes stay; the rest goes.
    story = read("scripts/story/story_racing.gd")
    keep_story = set(gd_list(story, "OPENING")) | {"r_boss_%s_01" % u for u in demo_unlocks} | {"r_boss_%s_02" % u for u in demo_unlocks}
    # (Nov 4) and their won / lost pictures
    keep_story |= {"r_boss_%s_%s" % (u, how) for u in demo_unlocks for how in ("won", "lost")}
    intros = gd_dict_block(story, "INTROS")
    # (Nov 6) and the starters the Demo can earn (Edition.DEMO_EARNED)
    earned = set(re.findall(r'"\w+":\s*"(\w+)"', re.search(r"const DEMO_EARNED := \{[^}]*\}", edition).group(0)))
    for d, v in re.findall(r'"(\w+)":\s*(\[[^\]]*\])', intros):
        if d in gd_list(edition, "DEMO_DRIVERS") or d in earned:
            keep_story |= set(re.findall(r'"([^"]+)"', v))
    # (Nov 9, Rauel's Demo update) BattlesVille's and Wheel-Ball's Story
    # Modes are in the Demo too, up to its levels: BattlesVille's shared
    # opening and the Demo drivers' intros (bv_<id>_01/_02; the tour's
    # levels are voiced, not stills); Wheel-Ball's opening and its first
    # matches' scenes (with their won / lost pictures).
    demo_drivers = set(gd_list(edition, "DEMO_DRIVERS")) | earned | demo_unlocks
    bstory = read("scripts/story/story_battle.gd")
    keep_bv = set(gd_list(bstory, "OPENING"))
    for d in demo_drivers:
        keep_bv |= {"bv_%s_01" % d, "bv_%s_02" % d}
    wstory = read("scripts/story/soc_story.gd")
    n_wb = len(demo_levels.get("soccar", ()))
    matches = re.findall(r'\{"round":.*?"before":\s*(\[[^\]]*\])', wstory, re.S)[:n_wb]
    keep_wb = {"wb_open"}
    for m in matches:
        for sid in re.findall(r'"([^"]+)"', m):
            keep_wb |= {sid, sid + "_won", sid + "_lost"}
    # The cars the Demo's Wheel-Ball story teams drive (garage cars of drivers
    # the Demo otherwise leaves out).
    wb_rows = re.findall(r'\{"round":.*?"orange":\s*\[(.*?)\]\s*,\s*"skill"', wstory, re.S)[:n_wb]
    keep_cars = set()
    for row in wb_rows:
        keep_cars |= set(re.findall(r'"(\w+_car)"', row))
    for f in files:
        base = os.path.splitext(os.path.basename(f))[0]
        if f.startswith("assets/story/racing/") and base not in keep_story:
            out.add(f)
        if f.startswith("assets/story/battlesville/") and base not in keep_bv:
            out.add(f)
        if f.startswith("assets/story/wheelball/") and base not in keep_wb:
            out.add(f)
    # (Nov 9) The Connecticut Tour's scenes for levels outside the Demo
    # (named by ct_tour.gd, so the users rule below keeps them otherwise),
    # and Experiment Mode's open world (the editor's only now).
    tour = read("scripts/battle/tour/ct_tour.gd")
    for lid, tsc in re.findall(r'\{"id":\s*"(\w+)".*?"tour_scene":\s*"res://([^"]+)"', tour, re.S):
        if lid not in demo_levels.get("battle", ()):
            out.add(tsc)
    out |= {f for f in files if f.startswith(("scenes/openworld/", "assets/openworld/"))}
    pr = [re.compile("^" + p + "$") for p in pats]
    keep_car_res = [re.compile(r"^assets/models/vehicles/%s(\.glb|_.*)$" % c[:-len("_car")]) for c in keep_cars]
    out |= {f for f in files if any(r.match(f) for r in pr) and not any(k.match(f) for k in keep_car_res)}

    # Who names whom.
    users = {}
    res_re = re.compile(r'res://([^"\'\s)\]]+)')
    for f in files:
        ext = os.path.splitext(f)[1]
        named = []
        if ext in TEXT_EXT or ext == ".gd":
            named = [m for m in res_re.findall(read(f)) if "%" not in m and "{" not in m]
        if ext in (".glb", ".gltf"):
            named += glb_uris(f)
        for n in named:
            n = os.path.normpath(n).replace(os.sep, "/")
            if n in fileset and n != f:
                users.setdefault(n, set()).add(f)
    changed = True
    while changed:
        changed = False
        for f in files:
            if f in out or f.endswith((".gd", ".gdshader")) or f not in users:
                continue
            if users[f] <= out:
                out.add(f)
                changed = True

    size = sum(os.path.getsize(os.path.join(ROOT, f)) for f in out if os.path.exists(os.path.join(ROOT, f)))
    groups = {}
    for f in out:
        g = "/".join(f.split("/")[:3])
        groups[g] = groups.get(g, 0) + os.path.getsize(os.path.join(ROOT, f))
    print("Demo leaves out %d files, %.0f MB of source files" % (len(out), size / 1e6))
    for g, b in sorted(groups.items(), key=lambda x: -x[1])[:25]:
        print("  %7.1f MB  %s" % (b / 1e6, g))

    phone = "--phone" in sys.argv
    # (Dec 1, Rauel: every Demo under 970 MB, itch.io's 1 GB limit) --small,
    # for the PC Demos: on top of the Demo's own trim, JPG pictures stored
    # lossy, the songs at PHONE_MUSIC_KBPS, and the 12 launch drivers' older
    # models (from deffeb8, as Android has them) instead of the HD ones.
    small = "--small" in sys.argv
    if small and write:
        import subprocess
        for m in OLD_DRIVER_MODELS:
            f = "assets/models/tripo_cast/%s.glb" % m
            data = subprocess.run(["git", "-C", ROOT, "show", "deffeb8:" + f], capture_output=True, check=True).stdout
            open(os.path.join(ROOT, f), "wb").write(data)
        print("--small: the 12 launch drivers' older models (deffeb8)")
    # (Nov 24, Rauel: Android for 3 GB phones) `--limit N` sets the 3D
    # texture cap (android_build.sh passes 512).
    global TEXTURE_LIMIT
    if "--limit" in sys.argv:
        TEXTURE_LIMIT = int(sys.argv[sys.argv.index("--limit") + 1])
    if phone:
        out = set()   # (the whole game: nothing left out)
        print("--phone: the whole game, only smaller textures and music")

    # Smaller 3D textures.
    capped = 0
    try:
        from PIL import Image
        Image.MAX_IMAGE_PIXELS = None
    except ImportError:
        Image = None
    for f in files:
        if not f.startswith("assets/models/") or os.path.splitext(f)[1].lower() not in IMAGE_EXT or f in out:
            continue
        imp = os.path.join(ROOT, f + ".import")
        if not os.path.exists(imp) or Image is None:
            continue
        try:
            w, h = Image.open(os.path.join(ROOT, f)).size
        except Exception:
            continue
        if max(w, h) <= TEXTURE_LIMIT:
            continue
        capped += 1
        if write:
            t = open(imp).read()
            t = re.sub(r"^compress/mode=\d+", "compress/mode=2", t, flags=re.M)
            if re.search(r"^process/size_limit=", t, re.M):
                t = re.sub(r"^process/size_limit=\d+", "process/size_limit=%d" % TEXTURE_LIMIT, t, flags=re.M)
            else:
                t = t.replace("[params]\n", "[params]\n\nprocess/size_limit=%d\n" % TEXTURE_LIMIT, 1)
            open(imp, "w").write(t)
    print("3D textures capped at %d px: %d" % (TEXTURE_LIMIT, capped))

    # (--phone) JPG pictures outside the 3D models: stored lossy.
    if phone or small:
        lossy = 0
        for f in files:
            if f.startswith("assets/models/") or os.path.splitext(f)[1].lower() not in (".jpg", ".jpeg"):
                continue
            imp = os.path.join(ROOT, f + ".import")
            if not os.path.exists(imp):
                continue
            t = open(imp).read()
            if 'importer="texture"' not in t or not re.search(r"^compress/mode=0", t, re.M):
                continue
            lossy += 1
            if write:
                t = re.sub(r"^compress/mode=0", "compress/mode=1", t, flags=re.M)
                t = re.sub(r"^compress/lossy_quality=[0-9.]+", "compress/lossy_quality=%s" % PHONE_JPG_QUALITY, t, flags=re.M)
                open(imp, "w").write(t)
        print("JPG pictures stored lossy (quality %s): %d" % (PHONE_JPG_QUALITY, lossy))
    kbps = PHONE_MUSIC_KBPS if (phone or small) else MUSIC_KBPS

    # 3. The Demo's songs at MUSIC_KBPS (ffmpeg; written only with --write,
    # over the files themselves: the workflow re-imports before the Demo
    # export, and a local run puts them back with git checkout).
    songs = [f for f in files if f.startswith("assets/music/") and f.endswith(".mp3") and f not in out]
    before = sum(os.path.getsize(os.path.join(ROOT, f)) for f in songs)
    if write:
        import shutil, subprocess
        if shutil.which("ffmpeg") is None:
            sys.exit("demo_trim: ffmpeg is needed to make the Demo's music smaller")
        for f in songs:
            src = os.path.join(ROOT, f)
            tmp = src + ".demo.mp3"
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", src, "-map", "0:a", "-c:a", "libmp3lame",
                            "-b:a", "%dk" % kbps, "-map_metadata", "-1", tmp], check=True)
            os.replace(tmp, src)
        after = sum(os.path.getsize(os.path.join(ROOT, f)) for f in songs)
        print("Songs at %d kbps: %d songs, %.0f MB -> %.0f MB" % (kbps, len(songs), before / 1e6, after / 1e6))
    else:
        print("Songs to re-encode at %d kbps: %d (%.0f MB now)" % (kbps, len(songs), before / 1e6))

    if write and not phone:
        new = ", ".join(hand + sorted(o for o in out if not any(r.match(o) for r in hand_res)))
        block = block[:exm.start(1)] + new + block[exm.end(1):]
        # (Experiment Mode's open world isn't in the Demo: off its include list too.)
        inc = re.search(r'^include_filter="([^"]*)"', block, re.M)
        if inc:
            keep = [g.strip() for g in inc.group(1).split(",") if g.strip() and "openworld" not in g]
            block = block[:inc.start(1)] + ", ".join(keep) + block[inc.end(1):]
        text = text[:s0] + block + text[s1:]
        for name in ALSO_PRESETS:
            a0, a1 = preset_section(text, name)
            other = set_filter(text[a0:a1], "exclude_filter", new)
            if inc:
                other = set_filter(other, "include_filter", ", ".join(keep))
            text = text[:a0] + other + text[a1:]
        open(PRESETS, "w").write(text)
        print("export_presets.cfg: the Demo's exclude list written")


main()
