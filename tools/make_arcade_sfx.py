"""Synthesize Jester's Courtyard's sounds: the giant pinball machine
(pop bumper, flipper solenoid and its warning click, a rolling steel
ball), the arcade (attract-mode bleeps, fluorescent buzz), the ball pit's
plastic rustle and the animatronic stage's tinny little song.
Generated from scratch like make_sfx.py.
Run: python3 tools/make_arcade_sfx.py assets/sfx
"""
import sys, os, wave
import numpy as np
from scipy import signal

SR = 44100
rng = np.random.default_rng(84)
OUT = sys.argv[1] if len(sys.argv) > 1 else "."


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


def t_(sec):
    return np.arange(int(sec * SR)) / SR


def env(n, a, d):
    t = np.arange(n) / SR
    return np.minimum(t / max(a, 1e-4), 1.0) * np.exp(-t / d)


def reverb(x, sec, wet):
    n = int(sec * SR)
    ir = rng.standard_normal(n) * np.exp(-np.linspace(0, 6, n))
    ir = lp(ir, 4000)
    w = signal.fftconvolve(x, ir)[: len(x)]
    return x * (1 - wet) + norm(w, np.max(np.abs(x))) * wet


def save(name, x):
    x = np.clip(x, -1, 1)
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())
    print(f"{name:24s} {len(x) / SR:5.2f}s")


def square(f, t, duty=0.5):
    return np.where((t * f) % 1.0 < duty, 1.0, -1.0)


# Pop bumper: a solenoid thwack plus a bright two-tone ding.
t = t_(0.7)
n = len(t)
thwack = lp(rng.standard_normal(n), 1800) * env(n, 0.001, 0.025)
body = np.sin(2 * np.pi * 95 * t) * env(n, 0.001, 0.06)
ding = (np.sin(2 * np.pi * 1320 * t) + 0.6 * np.sin(2 * np.pi * 1980 * t) + 0.3 * np.sin(2 * np.pi * 2640 * t)) * env(n, 0.002, 0.22)
save("bumper.wav", norm(reverb(thwack * 1.2 + body + ding * 0.5, 0.5, 0.2), 0.9))

# Flipper: a heavy solenoid clack and the paddle's thump.
t = t_(0.5)
n = len(t)
clack = hp(rng.standard_normal(n), 900) * env(n, 0.0005, 0.018)
thump = np.sin(2 * np.pi * (70 + 60 * np.exp(-t * 30)) * t) * env(n, 0.001, 0.09)
buzz = square(60, t, 0.3) * env(n, 0.001, 0.05) * 0.2
save("flipper.wav", norm(reverb(clack + thump * 1.3 + lp(buzz, 600), 0.4, 0.25), 0.95))

# The warning click: two quick relay ticks.
t = t_(0.35)
n = len(t)
tick = np.zeros(n)
for at in (0.0, 0.11):
    i = int(at * SR)
    m = n - i
    tick[i:] += hp(rng.standard_normal(m), 2500) * env(m, 0.0003, 0.006)
    tick[i:] += np.sin(2 * np.pi * 2200 * t[:m]) * env(m, 0.0003, 0.012) * 0.4
save("flipper_click.wav", norm(tick, 0.7))

# Rolling steel ball: a low, heavy rumble with a rattling grain.
t = t_(4.0)
n = len(t)
r = lp(rng.standard_normal(n), 160, 4) * 2.0
grain = bp(rng.standard_normal(n), 900, 2400) * (0.5 + 0.5 * np.sin(2 * np.pi * 7 * t)) * 0.25
hum = np.sin(2 * np.pi * 48 * t) * 0.3
save("pinball_roll_loop.wav", norm(make_loop(r + grain + hum, 0.5), 0.8))

# Arcade attract mode: several cabinets bleeping their own loops at once.
t = t_(8.0)
n = len(t)
mix = np.zeros(n)
scales = [[523, 659, 784, 1047], [392, 494, 587, 784, 587, 494], [330, 392, 440, 523, 440], [880, 0, 988, 0, 1175, 1047]]
rates = [6.0, 4.0, 5.0, 8.0]
for k, (notes, rate) in enumerate(zip(scales, rates)):
    step = (t * rate).astype(int)
    f = np.array(notes)[step % len(notes)]
    tone = square(np.maximum(f, 1), t, 0.25 + 0.1 * k) * (f > 0)
    gate = ((t * rate) % 1.0) < 0.7
    pan = 0.12 + 0.05 * k
    mix += lp(tone * gate, 3500) * pan
# Now and then a game's "coin" chirp.
for at in np.arange(0.7, 8.0, 2.3):
    i = int(at * SR)
    m = min(int(0.25 * SR), n - i)
    tt = t[:m]
    mix[i:i + m] += square(988 + 600 * (tt > 0.08), tt, 0.5) * env(m, 0.001, 0.15) * 0.15
save("arcade_loop.wav", norm(make_loop(reverb(mix, 0.6, 0.35), 0.4), 0.6))

# Fluorescent tube buzz: 120 Hz with harmonics and a little crackle.
t = t_(4.0)
n = len(t)
hz = sum(np.sin(2 * np.pi * 120 * h * t) / h for h in range(1, 9))
crack = hp(rng.standard_normal(n), 3000) * (rng.random(n) < 0.0006) * 3.0
save("buzz_loop.wav", norm(make_loop(hz * 0.4 + lp(crack, 8000), 0.3), 0.5))

# The ball pit: lots of hollow plastic balls shifting and clacking.
t = t_(6.0)
n = len(t)
pit = np.zeros(n)
for _ in range(1400):
    i = rng.integers(0, n - 2000)
    f = rng.uniform(1800, 4200)
    m = 1500
    pit[i:i + m] += np.sin(2 * np.pi * f * t[:m]) * env(m, 0.0003, 0.004) * rng.uniform(0.2, 1.0)
swish = bp(rng.standard_normal(n), 400, 1800) * (0.4 + 0.3 * np.sin(2 * np.pi * 0.3 * t)) * 0.3
save("ballpit_loop.wav", norm(make_loop(pit + swish, 0.5), 0.6))

# The animatronic stage's song: a tinny organ and music-box tune with a
# plodding oom-pah, through an old speaker. (Original melody.)
bpm = 112
beat = 60.0 / bpm
melody = [(67, 1), (72, 1), (76, 1), (72, 1), (74, 1), (71, 1), (67, 2),
          (69, 1), (72, 1), (77, 1), (76, 1), (74, 2), (0, 2),
          (67, 1), (72, 1), (76, 1), (79, 1), (77, 1), (74, 1), (71, 2),
          (72, 1), (76, 1), (74, 1), (71, 1), (72, 3), (0, 1)]
total = sum(d for _, d in melody) * beat
t = t_(total)
n = len(t)
song = np.zeros(n)
pos = 0.0
for note, d in melody:
    i = int(pos * SR)
    m = int(d * beat * SR)
    if note:
        f = 440 * 2 ** ((note - 69) / 12)
        tt = t[:m]
        voice = np.sin(2 * np.pi * f * tt) + 0.5 * np.sin(2 * np.pi * 2 * f * tt) + 0.25 * np.sin(2 * np.pi * 3 * f * tt)
        voice *= np.minimum(tt / 0.01, 1) * np.exp(-tt / (d * beat * 0.8))
        bell = np.sin(2 * np.pi * 4 * f * tt) * np.exp(-tt / 0.15) * 0.3
        song[i:i + m] += (voice + bell)[: n - i]
    pos += d * beat
bass_notes = [48, 55]
for k in range(int(total / beat)):
    i = int(k * beat * SR)
    m = min(int(beat * 0.6 * SR), n - i)
    f = 440 * 2 ** ((bass_notes[k % 2] - 69) / 12)
    tt = t[:m]
    song[i:i + m] += square(f, tt, 0.5) * np.exp(-tt / 0.12) * 0.35
    if k % 2 == 1:
        song[i:i + m] += hp(rng.standard_normal(m), 5000) * np.exp(-tt / 0.03) * 0.25
song = bp(song, 300, 3500)   # the old speaker
song = np.tanh(song * 1.5)
save("stage_tune_loop.wav", norm(reverb(song, 0.5, 0.2), 0.7))
