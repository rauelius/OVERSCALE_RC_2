"""Synthesize Jeremy Swamp Road's sounds: the swamp at full volume
(insects, frogs, a far bird), old timber creaking under load, and the
abandoned mill's machinery turning over. Generated from scratch.
Run: python3 tools/make_swamp_sfx.py assets/sfx
"""
import sys, os, wave
import numpy as np
from scipy import signal

SR = 44100
rng = np.random.default_rng(1913)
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


def save(name, x):
    x = np.clip(x, -1, 1)
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())
    print(f"{name:22s} {len(x) / SR:5.2f}s")


# The swamp: cicada buzz, crickets, frogs croaking, a heron now and then.
dur = 10.0
n = int(dur * SR)
t = np.arange(n) / SR
cicada = bp(rng.standard_normal(n), 4200, 6500) * (0.6 + 0.4 * np.sin(2 * np.pi * 0.15 * t)) * (0.5 + 0.5 * (np.sin(2 * np.pi * 38 * t) > 0))
cricket = np.sin(2 * np.pi * 4800 * t) * ((t * 3.1) % 1.0 < 0.25) * ((t * 60) % 1.0 < 0.5) * 0.25
frogs = np.zeros(n)
for _ in range(26):
    at = rng.uniform(0, dur - 0.6)
    f0 = rng.uniform(90, 220)
    i = int(at * SR)
    m = int(0.35 * SR)
    tt = t[:m]
    croak = np.sign(np.sin(2 * np.pi * f0 * tt)) * np.exp(-tt / 0.12) * (1 + np.sin(2 * np.pi * 28 * tt)) * 0.5
    frogs[i:i + m] += lp(croak, 900) * rng.uniform(0.4, 1.0)
heron = np.zeros(n)
i = int(6.2 * SR)
m = int(0.6 * SR)
tt = t[:m]
heron[i:i + m] = bp(np.sign(np.sin(2 * np.pi * (520 - 200 * tt) * tt)), 400, 2000) * np.exp(-tt / 0.25) * 0.4
save("swamp_loop.wav", norm(make_loop(cicada * 0.35 + cricket + frogs + heron, 0.6), 0.7))

# Timber creak: slow stick-slip groans.
dur = 5.0
n = int(dur * SR)
t = np.arange(n) / SR
creak = np.zeros(n)
for at in (0.3, 1.9, 3.4):
    i = int(at * SR)
    m = int(0.9 * SR)
    tt = t[:m]
    f = 70 + 40 * np.sin(2 * np.pi * 0.8 * tt)
    pulses = (np.sin(2 * np.pi * np.cumsum(f) / SR) > 0.95).astype(float)
    creak[i:i + m] += bp(pulses * np.hanning(m), 300, 2500) * 1.5
save("creak_loop.wav", norm(make_loop(creak, 0.3), 0.6))

# The mill: a slow wooden gear clunk, a shaft squeal, water at the wheel.
dur = 6.0
n = int(dur * SR)
t = np.arange(n) / SR
clunk = np.zeros(n)
for at in np.arange(0.2, dur, 0.75):
    i = int(at * SR)
    m = min(int(0.2 * SR), n - i)
    tt = t[:m]
    clunk[i:i + m] += lp(rng.standard_normal(m), 600) * np.exp(-tt / 0.04)
squeal = np.sin(2 * np.pi * (1500 + 80 * np.sin(2 * np.pi * 0.5 * t)) * t) * (0.5 + 0.5 * np.sin(2 * np.pi * 0.17 * t)) * 0.05
water = bp(rng.standard_normal(n), 300, 1500) * 0.25
save("mill_loop.wav", norm(make_loop(clunk + squeal + water, 0.4), 0.6))
