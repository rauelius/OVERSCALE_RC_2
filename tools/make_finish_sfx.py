"""The winning finish jingle (assets/sfx/finish_win.wav): a quick rising
brassy arpeggio into a bright held major chord with a sparkle on top. (The
old finish.wav, a falling jingle, is kept for finishing off the podium.)
    python3 tools/make_finish_sfx.py
"""
import wave
import numpy as np

SR = 44100


def brass(freq, dur, amp=1.0, attack=0.02):
    t = np.arange(int(SR * dur)) / SR
    vib = 1.0 + 0.004 * np.sin(2 * np.pi * 5.5 * t) * np.clip(t / 0.2, 0, 1)
    ph = 2 * np.pi * freq * np.cumsum(vib) / SR
    tone = sum((0.9 ** k) / k * np.sin(k * ph) for k in range(1, 9))
    env = np.clip(t / attack, 0, 1) * np.exp(-t * 1.4)
    rel = np.clip((dur - t) / 0.08, 0, 1)
    return tone * env * rel * amp


def put(buf, sig, at):
    i = int(at * SR)
    buf[i:i + len(sig)] += sig[: max(0, len(buf) - i)]


total = 1.7
out = np.zeros(int(SR * total))
notes = [523.25, 659.25, 783.99, 1046.5]
for k, f in enumerate(notes):
    put(out, brass(f, 0.16, 0.55), k * 0.085)
chord_at = 0.36
for f, a in [(523.25, 0.45), (659.25, 0.38), (783.99, 0.38), (1046.5, 0.32), (261.63, 0.35)]:
    put(out, brass(f, 1.25, a, attack=0.03), chord_at)
# Sparkle: little high bell pings.
rng = np.random.default_rng(3)
for k in range(9):
    f = rng.choice([2093.0, 2637.0, 3136.0, 4186.0])
    t = np.arange(int(SR * 0.35)) / SR
    put(out, np.sin(2 * np.pi * f * t) * np.exp(-t * 14) * 0.12, chord_at + 0.05 + k * 0.09)
out /= np.max(np.abs(out)) * 1.12
w = wave.open("assets/sfx/finish_win.wav", "wb")
w.setnchannels(1)
w.setsampwidth(2)
w.setframerate(SR)
w.writeframes((out * 32767).astype(np.int16).tobytes())
w.close()
print("wrote assets/sfx/finish_win.wav")
