"""A slow, low chant for Elm City's secret society hall
(assets/sfx/society_chant.wav): a dozen low voices on a drone and a fifth,
moving through hooded vowels (oo, oh, ah, mm) a syllable every couple of
seconds, in a big stone room. Seamless 16 second loop. Made up from
scratch: glottal pulses through vowel formant filters, plus a reverb.
    python3 tools/make_chant_sfx.py
"""
import wave
import numpy as np
from scipy.signal import butter, lfilter

SR = 22050
LEN = 16.0
rng = np.random.default_rng(11)

# Vowel formants (Hz): first three, low male voice.
VOWELS = {
    "oo": (300, 870, 2240),
    "oh": (450, 800, 2830),
    "ah": (700, 1100, 2450),
    "mm": (250, 600, 2200),
}


def bandpass(sig, f, q):
    lo = max(f - f / (2 * q), 30) / (SR / 2)
    hi = min(f + f / (2 * q), SR / 2 - 100) / (SR / 2)
    b, a = butter(2, [lo, hi], btype="band")
    return lfilter(b, a, sig)


def voice(freq, syllables, seed):
    r = np.random.default_rng(seed)
    n = int(SR * LEN)
    t = np.arange(n) / SR
    # A little wander in pitch, like real singers holding a note.
    wob = 1.0 + 0.006 * np.sin(2 * np.pi * (0.2 + 0.1 * r.random()) * t + r.random() * 6) \
        + 0.002 * np.sin(2 * np.pi * 5.0 * t + r.random() * 6)
    ph = np.cumsum(freq * wob) / SR
    src = 2.0 * (ph % 1.0) - 1.0                     # sawtooth "glottal" buzz
    src += 0.04 * r.standard_normal(n)              # breath
    out = np.zeros(n)
    # Each syllable: a vowel with a soft swell in and out.
    step = LEN / len(syllables)
    for k, v in enumerate(syllables):
        f1, f2, f3 = VOWELS[v]
        shaped = bandpass(src, f1, 3.0) * 1.0 + bandpass(src, f2, 5.0) * 0.5 + bandpass(src, f3, 8.0) * 0.12
        env = np.zeros(n)
        c = (k + 0.5) * step
        for wrap in (-LEN, 0.0, LEN):     # (so the loop joins up)
            d = (t - c - wrap) / (step * 0.62)
            env += np.exp(-d ** 4)
        out += shaped * env
    return out


syll = ["oo", "oh", "ah", "oh", "mm", "oo", "ah", "mm"]
mix = np.zeros(int(SR * LEN))
for i in range(12):
    base = [73.4, 73.4, 110.0, 146.8][i % 4]       # D2, D2, A2, D3
    f = base * (1.0 + rng.uniform(-0.006, 0.006))
    shift = int(rng.integers(0, 2))
    s = syll[shift:] + syll[:shift] if i % 4 == 2 else syll
    mix += voice(f, s, 100 + i) * (0.9 if base < 100 else 0.55)

# A big stone hall: a few feedback echoes, wrapped round the loop.
wet = np.zeros_like(mix)
for delay, gain in ((0.043, 0.5), (0.071, 0.45), (0.113, 0.4), (0.167, 0.35), (0.241, 0.3), (0.37, 0.25), (0.53, 0.2)):
    d = int(delay * SR)
    wet += np.roll(mix, d) * gain
    wet += np.roll(mix, d * 2) * gain * 0.5
b, a = butter(1, 2500 / (SR / 2))
wet = lfilter(b, a, wet)
out = mix * 0.6 + wet * 0.55
b, a = butter(2, 60 / (SR / 2), btype="high")
out = lfilter(b, a, out)
out /= np.max(np.abs(out)) * 1.15
pcm = (out * 32767).astype(np.int16)
with wave.open("assets/sfx/society_chant.wav", "wb") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes(pcm.tobytes())
print("assets/sfx/society_chant.wav", len(pcm) / SR, "s")
