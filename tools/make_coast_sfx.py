"""Synthesize the shoreline ambience for Hammonasset Beach: rolling surf and
distant gulls. Generated from scratch (no samples), like make_sfx.py.
Run: python3 tools/make_coast_sfx.py assets/sfx
"""
import sys, os, wave
import numpy as np
from scipy import signal

SR = 44100
rng = np.random.default_rng(7)
OUT = sys.argv[1] if len(sys.argv) > 1 else "."


def t_axis(sec):
    return np.arange(int(sec * SR)) / SR


def lp(x, f, order=2):
    return signal.sosfilt(signal.butter(order, f, btype="low", fs=SR, output="sos"), x)


def hp(x, f, order=2):
    return signal.sosfilt(signal.butter(order, f, btype="high", fs=SR, output="sos"), x)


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


def waves_loop():
    """Small Long Island Sound waves: a swell builds, breaks with a hiss,
    then washes back over the sand. About one every 6.5 seconds."""
    sec = 27.0
    n = int(sec * SR)
    t = t_axis(sec)
    out = np.zeros(n)
    # A low, constant sea bed rumble.
    brown = np.cumsum(rng.standard_normal(n)) / 400
    out += lp(hp(brown, 25), 250) * 0.35
    starts = np.arange(0.4, sec, 6.6) + rng.uniform(-0.6, 0.6, int(np.ceil(sec / 6.6)))
    for s in starts:
        length = rng.uniform(4.5, 5.8)
        m = int(length * SR)
        a = int(max(s, 0) * SR)
        if a + m > n:
            m = n - a
        if m <= 0:
            continue
        tt = np.linspace(0, length, m)
        # Build up (1.4 s), break (sharp), long wash back.
        e = np.where(tt < 1.4, (tt / 1.4) ** 2.5, np.exp(-(tt - 1.4) * 0.85))
        crash = hp(rng.standard_normal(m), 400) * e
        crash = lp(crash, 5200)
        body = lp(rng.standard_normal(m), 900) * e * 1.6
        # The wash: fizzing foam receding, brighter and thinner.
        fizz_env = np.clip((tt - 1.6) / 0.6, 0, 1) * np.exp(-(tt - 1.6).clip(0) * 0.7)
        fizz = bp(rng.standard_normal(m), 2500, 9000) * fizz_env
        fizz *= 0.6 + 0.4 * (rng.random(m) > 0.5)
        out[a:a + m] += crash * 0.5 + body * 0.45 + lp(fizz, 8000) * 0.22
    return norm(make_loop(out, 1.5), 0.7)


def gull_call(pitch):
    """One herring gull 'kyow': a fast upward glide that falls away, nasal."""
    length = rng.uniform(0.28, 0.42)
    tt = np.linspace(0, length, int(length * SR))
    f = pitch * (1.0 + 0.55 * np.sin(np.pi * np.clip(tt / length, 0, 1) * 0.9))
    phase = 2 * np.pi * np.cumsum(f) / SR
    tone = np.sin(phase) + 0.6 * np.sin(2 * phase) + 0.45 * np.sin(3 * phase) + 0.25 * np.sin(5 * phase)
    tone += 0.15 * rng.standard_normal(len(tt))
    e = np.sin(np.pi * np.clip(tt / length, 0, 1)) ** 0.6
    return bp(tone * e, 700, 5000)


def gulls_loop():
    sec = 31.0
    n = int(sec * SR)
    out = np.zeros(n)
    t = 1.0
    while t < sec - 3.0:
        # A short burst of 2-5 calls from one bird, sometimes two birds.
        pitch = rng.uniform(780, 1050)
        dist = rng.uniform(0.25, 1.0)
        for k in range(int(rng.integers(2, 6))):
            c = gull_call(pitch * rng.uniform(0.96, 1.04))
            a = int(t * SR)
            out[a:a + len(c)] += c * dist
            t += len(c) / SR + rng.uniform(0.05, 0.16)
        t += rng.uniform(2.5, 7.0)
    # Distance: soften the top end a little.
    out = lp(out, 4200)
    return norm(make_loop(out, 0.8), 0.5)


save("waves_loop.wav", waves_loop())
save("gulls_loop.wav", gulls_loop())
