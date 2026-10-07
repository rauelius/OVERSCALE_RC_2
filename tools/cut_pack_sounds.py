"""Cut Rauel's bought / CC0 sound packs into game files (Oct 7, 2026).

    python3 tools/cut_pack_sounds.py <IndieSFX folder> <Kenney folder> assets/sfx

  IndieSFX folder: the unzipped "S017C-CarSounds" pack (IndieSFX, Standard
    Licence: games OK; don't share the sound files on their own; no AI training).
  Kenney folder: a folder holding the unzipped Kenney packs, one folder each
    (kenney_impact-sounds/, kenney_voiceover-pack/, ...). CC0.

Same rules as cut_library_sounds.py: mono, 44.1 kHz, trimmed and faded, and
as loud as the sound it replaces ("match") or a set level for new sounds.
To try a different sound, change its line here and run it again.
Every file is listed in assets/sfx/SOURCES.md.
"""
import os, sys
import numpy as np
import soundfile as sf
from scipy.signal import resample_poly

SR = 44100
CAR, KEN, OUT = sys.argv[1], sys.argv[2], sys.argv[3]

def car(name): return os.path.join(CAR, "Mono", name + ".wav")
def ken(pack, name, sub="Audio"): return os.path.join(KEN, "kenney_" + pack, sub, name + ".ogg")

# name: (source, start s, end s or None, loudness, options)
CUTS = {
    # The car
    "land": (car("CarLanding"), 0.0, 0.7, "match", {"fade_out": 0.2}),
    "bail": (car("CarCrashMedium1"), 0.0, None, "match", {"fade_out": 0.3}),
    "wall_hit": (car("CarImpactBang"), 0.0, 0.9, -20.0, {"fade_out": 0.25}),
    "car_bump": (car("CarBump1"), 0.0, 0.5, -22.0, {"fade_out": 0.15}),
    "spin_out": (car("SlideToSqueak"), 0.0, None, "match", {}),
    # Race
    "countdown": (car("StartingBeepLo"), 0.0, None, "match", {}),
    "go": (car("StartingBeepHi"), 0.0, None, -15.0, {"fade_out": 0.15}),
    "checkpoint": (car("Checkpoint"), 0.0, None, "match", {}),
    "lap": (ken("music-jingles", "jingles_HIT03", "Audio/Hit jingles"), 0.0, None, "match", {}),
    "finish": (ken("music-jingles", "jingles_HIT15", "Audio/Hit jingles"), 0.0, None, "match", {}),
    # Boosts and items
    "pad": (ken("sci-fi-sounds", "thrusterFire_001"), 0.0, 0.7, "match", {"fade_out": 0.35}),
    "ring": (ken("digital-audio", "highUp"), 0.0, None, "match", {}),
    "shield_up": (ken("sci-fi-sounds", "forceField_000"), 0.0, None, "match", {"fade_out": 0.2}),
    "shield_pop": (ken("impact-sounds", "impactGlass_light_000"), 0.0, None, "match", {}),
    "surge_start": (ken("digital-audio", "zapThreeToneUp"), 0.0, None, "match", {"fade_out": 0.2}),
    "zap": (ken("digital-audio", "zap1"), 0.0, None, "match", {}),
    # Track hazards
    "glass_crack": (ken("impact-sounds", "impactGlass_medium_000"), 0.0, None, "match", {}),
    "glass_shatter": (ken("impact-sounds", "impactGlass_heavy_000"), 0.0, None, "match", {}),
    # Menus
    "ui_move": (ken("interface-sounds", "tick_002"), 0.0, None, "match", {}),
}
# The announcer, both voices.
for voice in ["Male", "Female"]:
    for line in ["1", "2", "3", "go", "you_win", "new_highscore"]:
        CUTS["voice/%s/%s" % (voice.lower(), line)] = (os.path.join(KEN, "kenney_voiceover-pack", voice, line + ".ogg"), 0.0, None, -15.0, {})


def load(path):
    x, sr = sf.read(path, always_2d=True)
    x = x.mean(axis=1)
    if sr != SR:
        from math import gcd
        g = gcd(SR, sr)
        x = resample_poly(x, SR // g, sr // g)
    return x


def active_rms(x):
    n = int(0.02 * SR)
    frames = [x[i:i + n] for i in range(0, max(len(x) - n, 1), n)]
    r = np.array([np.sqrt((f ** 2).mean()) for f in frames if len(f)])
    loud = r[r > r.max() * 0.1]
    return float(np.sqrt((loud ** 2).mean())) if len(loud) else 1e-9


def trim_silence(x, floor_db=-50.0):
    a = np.abs(x)
    keep = np.nonzero(a > 10 ** (floor_db / 20))[0]
    if len(keep) == 0:
        return x
    return x[max(keep[0] - int(0.002 * SR), 0):keep[-1] + int(0.01 * SR)]


for name, (path, a, b, level, opt) in CUTS.items():
    x = load(path)
    x = x[int(a * SR):(int(b * SR) if b else len(x))]
    x = trim_silence(x)
    fi = int(opt.get("fade_in", 0.002) * SR)
    fo = min(int(opt.get("fade_out", 0.02) * SR), len(x) // 2)
    x[:fi] *= np.linspace(0, 1, fi)
    x[-fo:] *= np.linspace(1, 0, fo) ** 2
    out_path = os.path.join(OUT, name + ".wav")
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    if level == "match":
        old, _ = sf.read(out_path, always_2d=True)
        target = active_rms(old.mean(axis=1))
    else:
        target = 10 ** (level / 20)
    x = x * (target / active_rms(x))
    peak = np.abs(x).max()
    if peak > 0.95:
        x *= 0.95 / peak
    sf.write(out_path, x.astype(np.float32), SR, subtype="PCM_16")
    print(f"{name + '.wav':28s} {len(x) / SR:5.2f}s  from {os.path.basename(path)}")
