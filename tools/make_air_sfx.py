"""Synthesize Falcon Field's sounds: giant drone rotors (a deep blade-pass
thump with a whoosh), the airliner's engine roar heard from inside, and the
structural hum inside the drones. Generated from scratch like make_sfx.py.
Run: python3 tools/make_air_sfx.py assets/sfx
"""
import sys, os, wave
import numpy as np
from scipy import signal

SR = 44100
rng = np.random.default_rng(57)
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


# Rotor: blade passes at 6 Hz, each a low thump plus a swish of air.
dur = 4.0
n = int(dur * SR)
t = np.arange(n) / SR
bpf = 6.0
phase = (t * bpf) % 1.0
pulse = np.exp(-phase * 9.0)
thump = np.sin(2 * np.pi * 38 * t) * pulse
air = lp(rng.standard_normal(n), 900) * (0.35 + 0.65 * pulse)
whine = np.sin(2 * np.pi * 210 * t + 0.3 * np.sin(2 * np.pi * 0.5 * t)) * 0.05
save("rotor_loop.wav", norm(make_loop(thump * 1.2 + air * 0.6 + whine, 0.3), 0.85))

# Jet engines from inside the fuselage: a broadband roar, a turbine tone,
# and the low rumble of the airframe.
dur = 5.0
n = int(dur * SR)
t = np.arange(n) / SR
roar = lp(rng.standard_normal(n), 1400, 3)
rumble = lp(rng.standard_normal(n), 90, 4) * 3.0
tone = (np.sin(2 * np.pi * 820 * t) * 0.04 + np.sin(2 * np.pi * 1640 * t) * 0.02) * (1 + 0.1 * np.sin(2 * np.pi * 0.7 * t))
save("jet_loop.wav", norm(make_loop(roar + rumble + tone, 0.5), 0.8))

# Structural hum inside the drones: a 50 Hz drone, its harmonics beating,
# and faint rattles of panels.
dur = 4.0
n = int(dur * SR)
t = np.arange(n) / SR
hum = sum(np.sin(2 * np.pi * 50 * h * t + h) / h for h in range(1, 6)) * (0.8 + 0.2 * np.sin(2 * np.pi * 6.0 * t))
beat = np.sin(2 * np.pi * 101 * t) * 0.3
rattle = bp(rng.standard_normal(n), 1500, 4000) * (rng.random(n) < 0.002) * 4.0
save("hum_loop.wav", norm(make_loop(hum + beat + lp(rattle, 6000), 0.3), 0.6))
