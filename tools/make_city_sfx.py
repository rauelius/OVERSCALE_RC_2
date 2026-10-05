"""Synthesize I-84 Waterbury's sounds: a fire alarm, a siren, sprinkler
spray and the highway's traffic roar. Generated from scratch like
make_sfx.py.
Run: python3 tools/make_city_sfx.py assets/sfx
"""
import sys, os, wave
import numpy as np
from scipy import signal

SR = 44100
rng = np.random.default_rng(84)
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


# Fire alarm: a harsh square-ish horn in a three-pulse pattern.
t = np.arange(int(4.0 * SR)) / SR
gate = np.zeros_like(t)
for k in range(3):
    gate += ((t % 2.0) > k * 0.5) & ((t % 2.0) < k * 0.5 + 0.35)
horn = np.sign(np.sin(2 * np.pi * 520 * t)) * 0.5 + np.sin(2 * np.pi * 1040 * t) * 0.3
save("alarm_loop.wav", norm(lp(horn * gate, 3000), 0.6))

# A siren in the distance: a slow wail, band-limited, with a little echo.
t = np.arange(int(6.0 * SR)) / SR
f = 700 + 450 * np.sin(2 * np.pi * t / 3.0)
ph = 2 * np.pi * np.cumsum(f) / SR
s = np.sin(ph) + 0.3 * np.sin(2 * ph)
s = bp(s, 400, 2500)
d = int(0.18 * SR)
s[d:] += s[:-d] * 0.35
save("siren_loop.wav", norm(make_loop(s, 0.5), 0.5))

# Sprinklers: hissing spray and patter.
n = int(4.0 * SR)
hiss = bp(rng.standard_normal(n), 2000, 9000)
patter = (rng.random(n) < 0.004) * rng.standard_normal(n) * 3.0
save("spray_loop.wav", norm(make_loop(hiss * 0.6 + lp(patter, 5000), 0.3), 0.5))

# Highway roar: broadband rumble with passing swells.
n = int(6.0 * SR)
t = np.arange(n) / SR
roar = lp(rng.standard_normal(n), 700, 3) * (0.7 + 0.3 * np.sin(2 * np.pi * t / 2.0) ** 2)
tyre = bp(rng.standard_normal(n), 900, 2600) * 0.15
save("highway_loop.wav", norm(make_loop(roar + tyre, 0.5), 0.7))

# Slot machines: a room full of them - bright pentatonic chimes, little
# win jingles, coins dropping into trays.
n = int(8.0 * SR)
t = np.arange(n) / SR
mix = np.zeros(n)
scale = [523, 587, 659, 784, 880, 1047, 1175, 1319]
for _ in range(160):
    at = rng.uniform(0, 7.6)
    f = scale[rng.integers(0, len(scale))]
    i = int(at * SR)
    m = int(0.35 * SR)
    tt = t[:m]
    tone = (np.sin(2 * np.pi * f * tt) + 0.4 * np.sin(2 * np.pi * 2 * f * tt)) * np.exp(-tt / 0.12)
    mix[i:i + m] += tone[: n - i] * rng.uniform(0.1, 0.35)
for at in np.arange(0.4, 8.0, 1.7):
    i = int(at * SR)
    for k in range(10):
        j = i + int(k * 0.045 * SR)
        m = int(0.05 * SR)
        if j + m < n:
            mix[j:j + m] += bp(rng.standard_normal(m), 3000, 9000) * np.exp(-np.arange(m) / SR / 0.01) * 0.3
save("slots_loop.wav", norm(make_loop(mix, 0.4), 0.6))
