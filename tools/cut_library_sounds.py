"""Cut Rauel's library sounds (the "Beta Sound Effects" pack) into game files.

    python3 tools/cut_library_sounds.py <folder with "Game Sounds" and "Menu Sounds"> assets/sfx

The source recordings are big (96 kHz, minutes long) and are not in the repo;
this script records exactly which part of which file each game sound uses,
so they can be re-cut later. Each cut is:
  mono, 44.1 kHz, trimmed, faded (one-shots) or crossfaded into a seamless
  loop (_loop files), and set to a loudness that fits the mix (matching the
  sound it replaces, or a set level for new sounds).
Remember to list every file in assets/sfx/SOURCES.md.
"""
import os, sys
import numpy as np
import soundfile as sf
from scipy.signal import resample_poly, butter, sosfilt

SR = 44100
SRC, OUT = sys.argv[1], sys.argv[2]

MUSTANG = "Game Sounds/VEHCar_Various Driving at Slow Speed 15 06_SNDBTS_CRS-MMM.wav"
# name: (source file, start s, end s, loudness, options)
#   loudness: "match" = same RMS as the file it replaces, or an RMS in dBFS
CUTS = {
    # Engine: steady stretches of the Mustang V8 (firing frequency -> RPM:
    # 44 Hz idle = 660 RPM, 77 Hz = 1155 RPM, 112 Hz = 1680 RPM).
    "engine_idle_loop": (MUSTANG, 18.0, 21.0, -18.0, {"hp": 25}),
    "engine_low_loop": (MUSTANG, 13.0, 15.0, -17.0, {"hp": 25}),
    "engine_mid_loop": (MUSTANG, 26.4, 28.2, -16.5, {"hp": 25}),
    # Tires
    "skid_loop": ("Game Sounds/VEHSkid_Honda CB500F Engine Start Tires Skidding Stop 02_SNDBTS_MCH.wav", 5.0, 8.5, "match", {"hp": 700}),
    "dirt_skid_loop": ("Game Sounds/VEHSkid_Tire Skids on Gravel 15 06_SNDBTS_CRS-MMM.wav", 24.5, 27.5, "match", {"hp": 120}),
    # Gear shift: the pedal push from the car foley
    "gear_shift": ("Game Sounds/VEHMech_Car Foey Gas and Brakes Pedals 08 B_SNDBTS_CRS-MMM.wav", 0.12, 0.42, "match", {"fade_out": 0.08}),
    # Menus and race
    "ui_confirm": ("Menu Sounds/Accept Boing Crunch.wav", 0.0, 1.0, "match", {}),
    "deny": ("Menu Sounds/Deny Muted.wav", 0.0, 0.8, -22.0, {}),
    "countdown": ("Menu Sounds/Interface Sci-Fi Ping Down.wav", 0.0, 0.6, "match", {"fade_out": 0.2}),
    "go": ("Menu Sounds/EffectiveTrailer_Booms_Vol2_011.wav", 0.0, 3.0, -16.0, {"fade_out": 1.4}),
    "item_pickup": ("Menu Sounds/Ting Coins.wav", 0.0, 1.1, "match", {}),
    "car_select": ("Game Sounds/VEHDoor_Car Foley Car Door Open and Close Exterior 04 Perspective A_SNDBTS_CRS-MMM.wav", 1.75, 2.6, -22.0, {"fade_out": 0.25}),
    "fireworks": ("Game Sounds/SBfa_Fireworks 001.wav", 2.0, 11.0, -20.0, {"fade_in": 0.05, "fade_out": 2.5}),
}


def load(path):
    x, sr = sf.read(os.path.join(SRC, path), always_2d=True)
    x = x.mean(axis=1)
    if sr != SR:
        from math import gcd
        g = gcd(SR, sr)
        x = resample_poly(x, SR // g, sr // g)
    return x


def active_rms(x):
    """RMS of the part of a sound that's actually sounding (ignores silence)."""
    n = int(0.02 * SR)
    frames = [x[i:i + n] for i in range(0, max(len(x) - n, 1), n)]
    r = np.array([np.sqrt((f ** 2).mean()) for f in frames if len(f)])
    loud = r[r > r.max() * 0.1]
    return float(np.sqrt((loud ** 2).mean())) if len(loud) else 1e-9


def seamless(x, fade=0.3):
    f = int(fade * SR)
    head, body, tail = x[:f], x[f:-f], x[-f:]
    t = np.linspace(0, np.pi / 2, f)
    return np.concatenate([body, tail * np.cos(t) + head * np.sin(t)])   # equal power


for name, (path, a, b, level, opt) in CUTS.items():
    x = load(path)[int(a * SR):int(b * SR)]
    if "hp" in opt:
        x = sosfilt(butter(2, opt["hp"], btype="high", fs=SR, output="sos"), x)
    if name.endswith("_loop"):
        x = seamless(x)
    else:
        fi = int(opt.get("fade_in", 0.003) * SR)
        fo = int(opt.get("fade_out", 0.03) * SR)
        x[:fi] *= np.linspace(0, 1, fi)
        x[-fo:] *= np.linspace(1, 0, fo) ** 2
    out_path = os.path.join(OUT, name + ".wav")
    if level == "match":
        old, _ = sf.read(out_path, always_2d=True)
        target = active_rms(old.mean(axis=1))
    else:
        target = 10 ** (level / 20)
    x *= target / active_rms(x)
    peak = np.abs(x).max()
    if peak > 0.95:
        x *= 0.95 / peak
    sf.write(out_path, x.astype(np.float32), SR, subtype="PCM_16")
    print(f"{name + '.wav':24s} {len(x) / SR:5.2f}s  from {os.path.basename(path)[:60]} {a}-{b}s")
