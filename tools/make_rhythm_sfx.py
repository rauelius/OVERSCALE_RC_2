"""Music Mode sounds (Oct 23, 2026; Rauel: boost shakes the highway "with the
sound of thunder being heard", and "missing a note/hitting the wrong note
should have an error sound").

    python3 tools/make_rhythm_sfx.py assets/sfx

Synthesized here, from scratch:
  rhythm_thunder.wav  a close thunder clap: a sharp crack, then a low roll
                      that rumbles off over about four seconds
  rhythm_miss.wav     a dead, muted string: a short detuned buzz-thunk,
                      low and dull, so it says "wrong" without being shrill
Mono, 44.1 kHz.
"""
import sys
import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt

SR = 44100
OUT = sys.argv[1]
rng = np.random.default_rng(23)


def lp(x, hz, order=4):
    return sosfilt(butter(order, hz, "lowpass", fs=SR, output="sos"), x)


def bp(x, lo, hi, order=4):
    return sosfilt(butter(order, [lo, hi], "bandpass", fs=SR, output="sos"), x)


def peak(x, db):
    return x * (10 ** (db / 20) / (np.abs(x).max() + 1e-12))


def fade(x, a=0.003, b=0.05):
    ia, ib = int(a * SR), int(b * SR)
    x[:ia] *= np.linspace(0, 1, ia)
    x[len(x) - ib:] *= np.linspace(1, 0, ib)
    return x


def thunder():
    n = int(4.2 * SR)
    t = np.arange(n) / SR
    noise = rng.standard_normal(n)
    # The crack: bright noise, very short, with a couple of re-strikes.
    crack = bp(noise, 900, 6000) * np.exp(-t / 0.05)
    for at, k in [(0.07, 0.6), (0.16, 0.35)]:
        crack += bp(rng.standard_normal(n), 700, 5000) * k * np.exp(-np.maximum(t - at, 0) / 0.04) * (t >= at)
    # The roll: deep noise swelling then rumbling away, with slow lumps.
    lumps = lp(rng.standard_normal(n), 3.0)
    lumps = 0.55 + 0.45 * lumps / (np.abs(lumps).max() + 1e-9)
    env = (1 - np.exp(-t / 0.12)) * np.exp(-t / 1.4) * lumps
    roll = lp(noise, 160) * env * 3.0 + lp(rng.standard_normal(n), 420) * env * 0.8
    x = crack * 0.9 + roll
    return fade(peak(x, -1.5), 0.002, 0.6)


def miss():
    n = int(0.32 * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    # Two slightly-out strings, choked: square-ish tones dying fast.
    for f0 in (82.0, 87.5):
        ph = 2 * np.pi * f0 * t * (1 - 0.06 * t)
        x += np.tanh(3.0 * np.sin(ph)) * np.exp(-t / 0.09)
    # The pick and fret buzz on top.
    x += bp(rng.standard_normal(n), 1500, 4500) * np.exp(-t / 0.012) * 0.5
    x = lp(x, 1800)
    return fade(peak(x, -3.0), 0.001, 0.05)


sf.write(f"{OUT}/rhythm_thunder.wav", thunder().astype(np.float32), SR, subtype="PCM_16")
sf.write(f"{OUT}/rhythm_miss.wav", miss().astype(np.float32), SR, subtype="PCM_16")
print("rhythm_thunder.wav, rhythm_miss.wav")
