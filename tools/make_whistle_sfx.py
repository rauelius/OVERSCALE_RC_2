"""Dudleytown's shortcut whistle: an eerie, breathy, descending whistle.
Original synthesis, no outside samples. 44.1 kHz mono 16-bit, ~1.6 s.
Run: python3 make_whistle_sfx.py <out.wav>"""
import sys, wave
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve

SR = 44100
rng = np.random.default_rng(1011)
dur_tone = 1.25
total = 1.6
n = int(SR * total)
t = np.arange(n) / SR

# Pitch: a small upward scoop, then a slow eased glide down (~1 octave).
k = np.clip(t / dur_tone, 0.0, 1.0)
scoop = 1.0 - 0.06 * np.exp(-t / 0.035)
glide = 1180.0 * (0.52 ** (k ** 1.6))
vib_depth = 0.004 + 0.016 * np.clip((t - 0.15) / 0.6, 0.0, 1.0)   # vibrato grows in
vib = 1.0 + vib_depth * np.sin(2 * np.pi * 5.4 * t + 0.3 * np.sin(2 * np.pi * 0.7 * t))
drift = 1.0 + 0.004 * np.sin(2 * np.pi * 1.3 * t + 1.0)
f0 = glide * scoop * vib * drift
phase = 2 * np.pi * np.cumsum(f0) / SR
tone = np.sin(phase) + 0.025 * np.sin(2 * phase + 0.4)

# Envelope: soft breathy onset, a little swell, a long fade.
env = np.clip(t / 0.14, 0, 1) ** 1.5
env *= 1.0 + 0.15 * np.sin(np.pi * np.clip(t / dur_tone, 0, 1))
env *= np.clip((dur_tone + 0.05 - t) / 0.45, 0, 1) ** 1.3
env *= 1.0 + 0.06 * np.sin(2 * np.pi * 3.1 * t)   # unsteady breath

# Breath: noise band-passed round the whistle (time-varying: a few bands
# crossfaded as the pitch falls), plus a wide airy hiss.
noise = rng.standard_normal(n)
breath = np.zeros(n)
centres = np.geomspace(1300, 560, 6)
for i, c in enumerate(centres):
    sos = butter(2, [c * 0.82 / (SR / 2), c * 1.2 / (SR / 2)], btype="band", output="sos")
    band = sosfilt(sos, noise)
    mid = i / (len(centres) - 1) * dur_tone
    w = np.exp(-((t - mid) / (dur_tone / (len(centres) - 1))) ** 2)
    breath += band * w
hiss = sosfilt(butter(2, [2500 / (SR / 2), 9000 / (SR / 2)], btype="band", output="sos"), noise)
breath_env = np.clip(t / 0.06, 0, 1) * np.clip((dur_tone + 0.1 - t) / 0.5, 0, 1)
dry = env * tone * 0.8 + env * breath * 0.55 + breath_env * hiss * 0.025
# A touch of air at the very start (the lips).
dry += np.exp(-t / 0.05) * sosfilt(butter(2, 1800 / (SR / 2), btype="high", output="sos"), noise) * 0.04

# Reverb: a decaying noise tail (a dark, damp space), pre-delayed.
rl = int(SR * 0.9)
rt = np.arange(rl) / SR
ir = rng.standard_normal(rl) * np.exp(-rt / 0.28)
ir = sosfilt(butter(1, 3200 / (SR / 2), btype="low", output="sos"), ir)
ir[: int(SR * 0.018)] = 0.0
ir /= np.sqrt(np.sum(ir ** 2))
wet = fftconvolve(dry, ir)[:n]
out = dry * 0.78 + wet * 0.42

# Gentle high-pass (no rumble), fade the tail, normalise.
out = sosfilt(butter(2, 180 / (SR / 2), btype="high", output="sos"), out)
out *= np.clip((total - t) / 0.12, 0, 1)
out /= np.max(np.abs(out)) + 1e-9
out *= 0.84
pcm = (out * 32767).astype(np.int16)
with wave.open(sys.argv[1], "wb") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes(pcm.tobytes())
print("wrote", sys.argv[1], len(pcm) / SR, "s")
