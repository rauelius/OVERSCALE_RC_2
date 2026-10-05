"""Synthesize Mystic Aquarium's sounds: sea lions barking, the hush of
being under water (bubbles, filtration), a whale's call, the drawbridge
bell. Generated from scratch.
Run: python3 tools/make_sea_sfx.py assets/sfx
"""
import sys, os, wave
import numpy as np
from scipy import signal

SR = 44100
rng = np.random.default_rng(1638)
OUT = sys.argv[1] if len(sys.argv) > 1 else "."


def lp(x, f, order=2):
    return signal.sosfilt(signal.butter(order, f, btype="low", fs=SR, output="sos"), x)


def bp(x, lo, hi, order=2):
    return signal.sosfilt(signal.butter(order, [lo, hi], btype="band", fs=SR, output="sos"), x)


def make_loop(x, fade):
    f = int(fade * SR)
    head, body, tail = x[:f], x[f:-f], x[-f:]
    ramp = np.linspace(0, 1, f)
    return np.concatenate([body, tail * (1 - ramp) + head * ramp])


def norm(x, peak):
    m = np.max(np.abs(x))
    return x / m * peak if m > 0 else x


def reverb(x, sec, wet):
    n = int(sec * SR)
    ir = rng.standard_normal(n) * np.exp(-np.linspace(0, 6, n))
    ir = lp(ir, 3000)
    w = signal.fftconvolve(x, ir)[: len(x)]
    return x * (1 - wet) + norm(w, np.max(np.abs(x))) * wet


def save(name, x):
    x = np.clip(x, -1, 1)
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())
    print(f"{name:22s} {len(x) / SR:5.2f}s")


# Sea lions: hoarse barks in little runs, a crowd murmur under them.
dur = 8.0
n = int(dur * SR)
t = np.arange(n) / SR
mix = lp(rng.standard_normal(n), 600) * 0.08
for start in (0.3, 1.1, 2.6, 4.0, 4.6, 6.2):
    for k in range(rng.integers(2, 5)):
        at = start + k * 0.28
        i = int(at * SR)
        m = int(0.2 * SR)
        if i + m >= n:
            break
        tt = t[:m]
        f0 = rng.uniform(260, 420)
        bark = np.sign(np.sin(2 * np.pi * f0 * tt * (1 - 0.3 * tt / 0.2))) * np.exp(-tt / 0.06)
        bark = bp(bark + rng.standard_normal(m) * 0.6 * np.exp(-tt / 0.05), 300, 2500)
        mix[i:i + m] += bark * rng.uniform(0.5, 1.0)
save("sealion_loop.wav", norm(make_loop(reverb(mix, 0.5, 0.25), 0.4), 0.7))

# Under water: a deep wash, slow bubbles rising, the pumps humming.
dur = 8.0
n = int(dur * SR)
t = np.arange(n) / SR
wash = lp(rng.standard_normal(n), 250, 3) * (0.7 + 0.3 * np.sin(2 * np.pi * 0.12 * t))
bub = np.zeros(n)
for _ in range(60):
    i = rng.integers(0, n - 4000)
    m = 3000
    tt = t[:m]
    f = rng.uniform(300, 900) * (1 + tt * 3)
    bub[i:i + m] += np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-tt / 0.02) * 0.3
hum = np.sin(2 * np.pi * 60 * t) * 0.15 + np.sin(2 * np.pi * 120 * t) * 0.05
save("underwater_loop.wav", norm(make_loop(wash + bub + hum, 0.5), 0.6))

# The whale: a long low moan bending up then down.
dur = 3.0
n = int(dur * SR)
t = np.arange(n) / SR
f = 90 + 70 * np.sin(np.pi * t / dur) ** 2
moan = np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.4 * np.sin(4 * np.pi * np.cumsum(f) / SR)
moan *= np.sin(np.pi * t / dur) ** 1.5
save("whale_call.wav", norm(reverb(lp(moan, 1200), 1.5, 0.5), 0.8))

# The drawbridge bell: a few clangs.
dur = 2.5
n = int(dur * SR)
t = np.arange(n) / SR
bell = np.zeros(n)
for at in (0.0, 0.6, 1.2):
    i = int(at * SR)
    m = n - i
    tt = t[:m]
    tone = sum(np.sin(2 * np.pi * f * tt) * a for f, a in [(820, 1.0), (1640 * 1.19, 0.5), (2460 * 1.3, 0.3)])
    bell[i:] += tone * np.exp(-tt / 0.5)
save("bridge_bell.wav", norm(bell, 0.7))
