"""Turn Rauel's own sounds (tools/sfx_sources/) into game sounds.

Each entry: source file -> game file, a pitch change (so the sound sits right
in the game's pitch range), and how loud it should be (RMS) so the levels in
scripts/car_audio.gd still work. Loops are cut where the waveform lines up
with its start and crossfaded, so they repeat without a click.
Run: python3 tools/make_recorded_sfx.py   (needs numpy and scipy)
These game files are listed in RECORDED in make_sfx.py so the synthesizer
never overwrites them.
"""
import os
import wave
import numpy as np
from scipy.signal import resample_poly

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "sfx_sources")
OUT = os.path.join(HERE, "..", "assets", "sfx")
SR = 48000

SOUNDS = [
    # (source, game file, pitch, target RMS)
    # Motor whine: the game raises the pitch with speed (about 1.3x at full
    # throttle and top speed), so store it lower to sound as recorded there.
    ("Car_Going.wav", "engine_loop.wav", 1 / 1.3, 0.2),
    # Boost whine: played as is.
    ("Car_Boost.wav", "boost_loop.wav", 1.0, 0.09),
]


def load(path):
    with wave.open(path) as w:
        x = np.frombuffer(w.readframes(w.getnframes()), np.int16).astype(float) / 32768
        if w.getnchannels() > 1:
            x = x.reshape(-1, w.getnchannels()).mean(1)
        if w.getframerate() != SR:
            x = resample_poly(x, SR, w.getframerate())
    return x


def repitch(x, factor):
    if abs(factor - 1.0) < 1e-6:
        return x
    # Lower pitch = play slower = more samples.
    up, down = int(round(1000 / factor)), 1000
    return resample_poly(x, up, down)


def make_loop(x, fade=0.03):
    n = int(fade * SR)
    probe = x[:2048]
    best, best_l = -2.0, len(x) - n
    for l in range(len(x) - int(0.3 * SR), len(x) - n - 2048):
        seg = x[l:l + 2048]
        c = np.dot(probe, seg) / (np.linalg.norm(probe) * np.linalg.norm(seg) + 1e-9)
        if c > best:
            best, best_l = c, l
    loop = x[:best_l].copy()
    # Right after the cut the sound continues like its own start, so blend the
    # start in from that continuation: the end flows straight into the start.
    t = np.linspace(0, np.pi / 2, n)
    loop[:n] = x[best_l:best_l + n] * np.cos(t) + x[:n] * np.sin(t)
    return loop, best


def save(name, x):
    data = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


for src, dst, pitch, rms in SOUNDS:
    x = load(os.path.join(SRC, src))
    x = repitch(x - x.mean(), pitch)
    x, match = make_loop(x)
    x = x * (rms / np.sqrt((x ** 2).mean()))
    save(dst, x)
    print("%-14s -> %-16s %.2fs  loop match %.3f  peak %.2f" % (src, dst, len(x) / SR, match, np.abs(x).max()))
