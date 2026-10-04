"""Synthesize Gillette Castle's mechanism and tunnel sounds: the hammer
ratchet and swing, the fire arms' roar and burst, water dripping in the
railway tunnel, and the river. Generated from scratch like make_sfx.py.
Run: python3 tools/make_castle_sfx.py assets/sfx
"""
import sys, os, wave
import numpy as np
from scipy import signal

SR = 44100
rng = np.random.default_rng(31)
OUT = sys.argv[1] if len(sys.argv) > 1 else "."


def lp(x, f, order=2):
    return signal.sosfilt(signal.butter(order, f, btype="low", fs=SR, output="sos"), x)


def hp(x, f, order=2):
    return signal.sosfilt(signal.butter(order, f, btype="high", fs=SR, output="sos"), x)


def bp(x, lo, hi, order=2):
    return signal.sosfilt(signal.butter(order, [lo, hi], btype="band", fs=SR, output="sos"), x)


def resonator(x, f, q):
    b, a = signal.iirpeak(f, q, fs=SR)
    return signal.lfilter(b, a, x)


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
    ir = lp(ir, 3500)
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


def clank(length=0.18, f=320):
    n = int(length * SR)
    t = np.arange(n) / SR
    hit = rng.standard_normal(n) * np.exp(-t * 60)
    ring = sum(np.sin(2 * np.pi * f * k * t) * np.exp(-t * (18 + 6 * k)) / k for k in (1, 2.76, 5.4))
    return hp(hit, 300) * 0.6 + ring * 0.5


def hammer_wind():
    """The ratchet catching at the top of the swing: a run of heavy clicks
    and a chain rattle."""
    sec = 0.8
    out = np.zeros(int(sec * SR))
    for k in range(6):
        c = clank(0.12, 260 + k * 8)
        a = int((0.04 + k * 0.1) * SR)
        out[a:a + len(c)] += c * (0.6 + 0.08 * k)
    chain = bp(rng.standard_normal(len(out)), 2000, 7000) * (rng.random(len(out)) > 0.995) * 3.0
    out += lp(chain, 7000) * 0.4
    return norm(reverb(out, 1.4, 0.35), 0.8)


def hammer_swing():
    """The drop: a heavy whoosh through the bottom of the arc."""
    sec = 1.1
    n = int(sec * SR)
    t = np.arange(n) / SR
    e = np.exp(-((t - 0.45) / 0.18) ** 2)
    whoosh = bp(rng.standard_normal(n), 120, 1400) * e
    low = np.sin(2 * np.pi * 55 * t) * e * 0.5
    return norm(reverb(whoosh + low, 1.6, 0.3), 0.85)


def fire_loop():
    """Gas flame roar with crackle."""
    sec = 6.0
    n = int(sec * SR)
    t = np.arange(n) / SR
    roar = lp(rng.standard_normal(n), 600) * (0.8 + 0.2 * np.sin(2 * np.pi * 0.7 * t))
    hiss = bp(rng.standard_normal(n), 1500, 6000) * 0.25
    crackle = (rng.random(n) > 0.9993).astype(float)
    crackle = bp(crackle * rng.standard_normal(n) * 8.0, 1500, 9000)
    return norm(make_loop(roar + hiss + crackle * 0.5, 0.5), 0.7)


def fire_burst():
    sec = 0.9
    n = int(sec * SR)
    t = np.arange(n) / SR
    e = np.exp(-t * 4) * np.clip(t / 0.02, 0, 1)
    x = lp(rng.standard_normal(n), 1800) * e + bp(rng.standard_normal(n), 2000, 8000) * e * 0.3
    return norm(x, 0.85)


def drips_loop():
    """Water dripping in a long stone tunnel, with a faint trickle."""
    sec = 14.0
    n = int(sec * SR)
    out = lp(bp(rng.standard_normal(n), 300, 3000), 2500) * 0.02
    t = 0.3
    while t < sec - 0.5:
        f = rng.uniform(900, 2200)
        m = int(0.09 * SR)
        tt = np.arange(m) / SR
        glide = f * (1 + 0.6 * np.exp(-tt * 50))
        drop = np.sin(2 * np.pi * np.cumsum(glide) / SR) * np.exp(-tt * 45)
        a = int(t * SR)
        out[a:a + m] += drop * rng.uniform(0.3, 1.0)
        t += rng.uniform(0.25, 1.4)
    return norm(make_loop(reverb(out, 2.5, 0.55), 1.0), 0.6)


def river_loop():
    """A broad river: soft, steady water with small lapping."""
    sec = 18.0
    n = int(sec * SR)
    t = np.arange(n) / SR
    base = lp(rng.standard_normal(n), 700) * 0.6
    lap = bp(rng.standard_normal(n), 400, 2400) * (0.5 + 0.5 * np.sin(2 * np.pi * t / 2.3) ** 2) * 0.35
    return norm(make_loop(base + lap, 1.0), 0.55)


save("hammer_wind.wav", hammer_wind())
save("hammer_swing.wav", hammer_swing())
save("fire_loop.wav", fire_loop())
save("fire_burst.wav", fire_burst())
save("drips_loop.wav", drips_loop())
save("river_loop.wav", river_loop())
