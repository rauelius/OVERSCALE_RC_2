"""Synthesize the set-piece sounds: Dudleytown's cursed tunnel (whispers,
a child laughing, a man sobbing, a dog barking, a drill), the mud grabbers
(hand slam, head chomp, hook drag, mud squelch), the snake's exploding
eggs, Meriden Square's glass, and Captain Kidd's UFO. Generated from
scratch like make_sfx.py (voices are formant-synthesised, so they come out
eerie rather than real, which suits a haunted tunnel).
Run: python3 tools/make_cursed_sfx.py assets/sfx
"""
import sys, os, wave
import numpy as np
from scipy import signal

SR = 44100
rng = np.random.default_rng(66)
OUT = sys.argv[1] if len(sys.argv) > 1 else "."


def lp(x, f, order=2):
    return signal.sosfilt(signal.butter(order, f, btype="low", fs=SR, output="sos"), x)


def hp(x, f, order=2):
    return signal.sosfilt(signal.butter(order, f, btype="high", fs=SR, output="sos"), x)


def bp(x, lo, hi, order=2):
    return signal.sosfilt(signal.butter(order, [lo, hi], btype="band", fs=SR, output="sos"), x)


def resonator(x, f, q):
    b, a = signal.iirpeak(min(f, SR / 2 - 100), q, fs=SR)
    return signal.lfilter(b, a, x)


def norm(x, peak):
    m = np.max(np.abs(x))
    return x / m * peak if m > 0 else x


def reverb(x, sec, wet, tone=3000):
    n = int(sec * SR)
    ir = rng.standard_normal(n) * np.exp(-np.linspace(0, 6, n))
    ir = lp(ir, tone)
    w = signal.fftconvolve(x, ir)[: len(x)]
    return x * (1 - wet) + norm(w, np.max(np.abs(x)) + 1e-9) * wet


def make_loop(x, fade):
    f = int(fade * SR)
    head, body, tail = x[:f], x[f:-f], x[-f:]
    ramp = np.linspace(0, 1, f)
    return np.concatenate([body, tail * (1 - ramp) + head * ramp])


def save(name, x):
    x = np.clip(x, -1, 1)
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())
    print(f"{name:22s} {len(x) / SR:5.2f}s")


def t_of(sec):
    return np.arange(int(sec * SR)) / SR


def glottal(f0, sec, jitter=0.01):
    """A buzzy voice source following the pitch curve f0 (array or float)."""
    n = int(sec * SR)
    f = np.broadcast_to(np.asarray(f0, dtype=float), (n,)).copy()
    f *= 1.0 + jitter * lp(rng.standard_normal(n), 30) * 8
    ph = np.cumsum(f) / SR
    saw = 2.0 * (ph % 1.0) - 1.0
    return lp(saw, 4000) + 0.02 * rng.standard_normal(n)


VOWELS = {  # F1, F2, F3 (adult male); scaled up for children
    "a": (800, 1250, 2600), "o": (500, 900, 2500), "u": (350, 800, 2300),
    "e": (500, 1800, 2600), "i": (300, 2200, 3000), "uh": (600, 1100, 2500),
}


def vowel(src, v, scale=1.0, q=6.0):
    f1, f2, f3 = VOWELS[v]
    return (resonator(src, f1 * scale, q) + 0.7 * resonator(src, f2 * scale, q * 1.4)
            + 0.35 * resonator(src, f3 * scale, q * 2.0))


# ---------------------------------------------------------------- tunnel

def whisper_loop():
    """Several voices whispering at once, words you can't quite make out."""
    sec = 10.0
    n = int(sec * SR)
    out = np.zeros(n)
    for voice in range(5):
        noise = rng.standard_normal(n)
        sig = np.zeros(n)
        t = rng.uniform(0, 0.6)
        scale = rng.uniform(0.9, 1.25)
        while t < sec - 0.3:
            syl = rng.uniform(0.08, 0.2)
            a, b = int(t * SR), int(min(t + syl, sec) * SR)
            seg = noise[a:b]
            if rng.random() < 0.25:
                seg = hp(seg, 3500) * 1.4                  # an "s" or "sh"
            else:
                seg = vowel(seg, rng.choice(list(VOWELS)), scale, 4.0)
            env = np.sin(np.linspace(0, np.pi, b - a)) ** 1.5
            sig[a:b] += seg * env
            t += syl + (rng.uniform(0.02, 0.08) if rng.random() < 0.8 else rng.uniform(0.4, 1.2))
        sig = bp(sig, 500, 7000)
        # Each voice drifts nearer and further.
        sway = 0.5 + 0.5 * np.sin(2 * np.pi * rng.uniform(0.05, 0.15) * t_of(sec) + rng.uniform(0, 6))
        out += norm(sig, 1.0) * (0.3 + 0.7 * sway)
    out = reverb(out, 1.6, 0.45, 4500)
    save("whisper_loop.wav", norm(make_loop(out, 0.8), 0.5))


def child_laugh():
    """A little girl's giggle, far down the tunnel."""
    sylls = 6
    parts = []
    for k in range(sylls):
        dur = rng.uniform(0.09, 0.13)
        f0 = np.linspace(430 - k * 18, 380 - k * 22, int(dur * SR))
        src = glottal(f0, dur, 0.02)
        v = vowel(src, "a" if k % 2 == 0 else "e", 1.3, 5.0)
        h = hp(rng.standard_normal(len(v)), 1500) * 0.5 * np.exp(-np.linspace(0, 12, len(v)))
        env = np.minimum(1.0, np.linspace(0, 6, len(v))) * np.exp(-np.linspace(0, 3.0, len(v)))
        parts.append((v * 0.6 + h) * env)
        parts.append(np.zeros(int(rng.uniform(0.05, 0.09) * SR)))
    x = np.concatenate(parts + [np.zeros(int(1.4 * SR))])
    x = lp(x, 5000)
    save("child_laugh.wav", norm(reverb(x, 2.2, 0.55), 0.6))


def man_sob():
    """A grown man crying: shaky sobs and a catch of breath."""
    parts = []
    for k in range(4):
        dur = rng.uniform(0.35, 0.55)
        tt = np.linspace(0, 1, int(dur * SR))
        f0 = 150 - 35 * tt + 10 * np.sin(2 * np.pi * 7 * tt * dur)
        src = glottal(f0, dur, 0.04)
        v = vowel(src, "uh" if k % 2 else "o", 1.0, 5.0)
        env = np.minimum(1.0, tt * 8) * (1 - tt) ** 1.4 * (0.6 + 0.4 * np.abs(np.sin(2 * np.pi * 6 * tt * dur)))
        parts.append(v * env)
        # The shaky breath in.
        bd = rng.uniform(0.25, 0.4)
        br = bp(rng.standard_normal(int(bd * SR)), 900, 3500) * np.sin(np.linspace(0, np.pi, int(bd * SR))) * 0.35
        br *= 0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 9 * t_of(bd)))
        parts.append(br)
    x = np.concatenate(parts + [np.zeros(int(1.2 * SR))])
    save("man_sob.wav", norm(reverb(lp(x, 4000), 2.0, 0.5), 0.55))


def dog_bark():
    """A dog barking somewhere outside: two barks, then a third."""
    parts = []
    for k, gap in enumerate([0.22, 0.6, 0.0]):
        dur = 0.17
        tt = np.linspace(0, 1, int(dur * SR))
        f0 = 560 - 260 * tt
        src = glottal(f0, dur, 0.05) * 0.7 + 0.5 * rng.standard_normal(len(tt))
        v = resonator(src, 700, 3.0) + 0.8 * resonator(src, 1500, 4.0) + 0.3 * resonator(src, 2600, 5.0)
        env = np.minimum(1, tt * 25) * np.exp(-tt * 5)
        parts.append(v * env)
        parts.append(np.zeros(int(gap * SR)))
    x = np.concatenate(parts + [np.zeros(int(1.0 * SR))])
    save("dog_bark.wav", norm(reverb(lp(x, 2500), 1.8, 0.5, 2000), 0.6))


def drill_loop():
    """A drill biting into something, on and off: the louder it gets, the
    nearer the way out."""
    sec = 6.0
    n = int(sec * SR)
    t = t_of(sec)
    # On/off pattern, like someone leaning on it.
    gate = np.zeros(n)
    s = 0.0
    while s < sec:
        on = rng.uniform(0.8, 1.6)
        a, b = int(s * SR), int(min(s + on, sec) * SR)
        gate[a:b] = 1.0
        s += on + rng.uniform(0.2, 0.5)
    gate = lp(gate, 12)
    f0 = 165 + 25 * lp(gate, 3) + 6 * np.sin(2 * np.pi * 0.7 * t)
    ph = np.cumsum(f0) / SR
    motor = sum(np.sin(2 * np.pi * ph * h) / h for h in range(1, 9))
    whine = np.sin(2 * np.pi * ph * 7.3) * 0.35
    grind = bp(rng.standard_normal(n), 1800, 6000) * (0.6 + 0.4 * np.sin(2 * np.pi * 31 * t)) * gate
    idle = 0.15
    x = (motor * 0.5 + whine) * (idle + (1 - idle) * gate) + grind * 0.8
    x = reverb(x, 1.2, 0.3)
    save("drill_loop.wav", norm(make_loop(x, 0.4), 0.6))


# ---------------------------------------------------------------- grabbers

def mud_squelch():
    x = np.zeros(int(0.6 * SR))
    for k in range(4):
        a = int(rng.uniform(0, 0.35) * SR)
        d = int(0.12 * SR)
        f = rng.uniform(150, 320)
        tt = np.arange(d) / SR
        burst = np.sin(2 * np.pi * (f + 900 * tt) * tt) * np.exp(-tt * 30)
        burst += lp(rng.standard_normal(d), 900) * np.exp(-tt * 25) * 0.6
        x[a:a + d] += burst
    save("mud_squelch.wav", norm(lp(x, 2500), 0.7))


def hand_slam():
    sec = 1.4
    t = t_of(sec)
    thud = np.sin(2 * np.pi * (70 - 40 * t) * t) * np.exp(-t * 6)
    splat = lp(rng.standard_normal(len(t)), 1800) * np.exp(-t * 9)
    crunch = bp(rng.standard_normal(len(t)), 1500, 5000) * np.exp(-t * 18) * 0.5
    x = thud * 1.2 + splat * 0.6 + crunch
    save("hand_slam.wav", norm(reverb(x, 0.8, 0.2), 0.9))


def chomp():
    sec = 1.2
    x = np.zeros(int(sec * SR))
    for at in [0.0, 0.28]:
        a = int(at * SR)
        d = int(0.25 * SR)
        tt = np.arange(d) / SR
        clack = bp(rng.standard_normal(d), 600, 3000) * np.exp(-tt * 40)
        low = np.sin(2 * np.pi * 90 * tt) * np.exp(-tt * 14)
        x[a:a + d] += clack + low * 0.8
    tt = t_of(sec)
    x += bp(rng.standard_normal(len(tt)), 2000, 6000) * np.exp(-((tt - 0.32) ** 2) / 0.004) * 0.6
    groan_t = t_of(0.8)
    groan = vowel(glottal(np.linspace(70, 55, len(groan_t)), 0.8, 0.03), "o", 0.8, 4.0) * np.sin(np.linspace(0, np.pi, len(groan_t)))
    x[int(0.35 * SR):int(0.35 * SR) + len(groan)] += norm(groan, 0.5)
    save("chomp.wav", norm(reverb(x, 0.9, 0.25), 0.9))


def hook_drag():
    sec = 1.8
    t = t_of(sec)
    clank = np.zeros(len(t))
    d = int(0.4 * SR)
    for f in [520, 1340, 2210, 3870]:
        clank[:d] += np.sin(2 * np.pi * f * t[:d]) * np.exp(-t[:d] * 9)
    scrape_env = np.clip((t - 0.25) * 4, 0, 1) * np.exp(-np.clip(t - 0.9, 0, None) * 3)
    scrape = resonator(rng.standard_normal(len(t)), 1900, 8) + resonator(rng.standard_normal(len(t)), 3100, 10)
    x = clank * 0.6 + scrape * scrape_env * 0.15
    x += lp(rng.standard_normal(len(t)), 900) * np.exp(-np.abs(t - 1.1) * 6) * 0.4   # the gloop
    save("hook_drag.wav", norm(reverb(x, 0.9, 0.25), 0.85))


# ---------------------------------------------------------------- snake eggs

def egg_pop():
    sec = 0.9
    t = t_of(sec)
    boom = np.sin(2 * np.pi * (110 - 70 * t) * t) * np.exp(-t * 8)
    crack = hp(rng.standard_normal(len(t)), 1200) * np.exp(-t * 30)
    fizz = bp(rng.standard_normal(len(t)), 2000, 7000) * np.exp(-t * 6) * 0.25
    save("egg_pop.wav", norm(reverb(boom + crack * 0.7 + fizz, 0.6, 0.2), 0.85))


# ---------------------------------------------------------------- glass

def glass_crack():
    sec = 0.5
    t = t_of(sec)
    tick = hp(rng.standard_normal(len(t)), 3000) * np.exp(-t * 60)
    ring = sum(np.sin(2 * np.pi * f * t) * np.exp(-t * r) for f, r in [(2800, 18), (4300, 25), (6100, 30)]) * 0.3
    crackle = np.zeros(len(t))
    for k in range(8):
        a = int(rng.uniform(0.0, 0.25) * SR)
        crackle[a:a + 200] += hp(rng.standard_normal(200), 4000) * rng.uniform(0.2, 0.6)
    save("glass_crack.wav", norm(tick + ring + crackle, 0.75))


def glass_shatter():
    sec = 1.6
    t = t_of(sec)
    x = hp(rng.standard_normal(len(t)), 2500) * np.exp(-t * 7) * 0.8
    for k in range(40):
        a = int(rng.uniform(0.0, 0.9) * SR)
        f = rng.uniform(2500, 9000)
        d = int(0.15 * SR)
        if a + d > len(t):
            continue
        tt = np.arange(d) / SR
        x[a:a + d] += np.sin(2 * np.pi * f * tt) * np.exp(-tt * rng.uniform(25, 60)) * rng.uniform(0.2, 0.5)
    x += np.sin(2 * np.pi * 80 * t) * np.exp(-t * 12) * 0.6
    save("glass_shatter.wav", norm(reverb(x, 0.8, 0.25, 6000), 0.9))


# ---------------------------------------------------------------- UFO

def ufo_hum_loop():
    sec = 4.0
    t = t_of(sec)
    hum = np.sin(2 * np.pi * 55 * t) + 0.8 * np.sin(2 * np.pi * 56.5 * t) + 0.4 * np.sin(2 * np.pi * 110.25 * t)
    wob = np.sin(2 * np.pi * 300 * t + 3.0 * np.sin(2 * np.pi * 0.5 * t)) * 0.25
    x = hum * 0.6 + wob * (0.6 + 0.4 * np.sin(2 * np.pi * 0.25 * t))
    save("ufo_hum_loop.wav", norm(make_loop(x, 0.5), 0.6))


def ufo_beam_loop():
    sec = 4.0
    t = t_of(sec)
    x = np.zeros(len(t))
    for k, f in enumerate([660, 830, 990, 1245]):
        x += np.sin(2 * np.pi * f * t + 2.0 * np.sin(2 * np.pi * (5 + k) * t)) * 0.25
    x += bp(rng.standard_normal(len(t)), 3000, 9000) * 0.12 * (0.6 + 0.4 * np.sin(2 * np.pi * 8 * t))
    save("ufo_beam_loop.wav", norm(make_loop(reverb(x, 1.0, 0.3), 0.5), 0.5))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    whisper_loop()
    child_laugh()
    man_sob()
    dog_bark()
    drill_loop()
    mud_squelch()
    hand_slam()
    chomp()
    hook_drag()
    egg_pop()
    glass_crack()
    glass_shatter()
    ufo_hum_loop()
    ufo_beam_loop()
