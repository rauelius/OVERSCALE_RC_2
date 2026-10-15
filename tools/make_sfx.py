"""Synthesize Pocket Racing's placeholder sound effects.

Everything is generated from scratch (no samples), so there are no licensing
questions. Loops are built so their ends match up seamlessly.
Run: python3 make_sfx.py <output_dir>
"""
import sys, os, wave
import numpy as np
from scipy import signal

SR = 44100
rng = np.random.default_rng(18)
OUT = sys.argv[1] if len(sys.argv) > 1 else "."
os.makedirs(OUT, exist_ok=True)


def t_axis(sec):
    return np.arange(int(sec * SR)) / SR


def noise(sec):
    return rng.standard_normal(int(sec * SR))


def bp(x, lo, hi, order=2):
    sos = signal.butter(order, [lo, hi], btype="band", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def lp(x, f, order=2):
    return signal.sosfilt(signal.butter(order, f, btype="low", fs=SR, output="sos"), x)


def hp(x, f, order=2):
    return signal.sosfilt(signal.butter(order, f, btype="high", fs=SR, output="sos"), x)


def resonator(x, f, q):
    b, a = signal.iirpeak(f, q, fs=SR)
    return signal.lfilter(b, a, x)


def env(n, attack, release, shape=1.0):
    e = np.ones(n)
    a = max(int(attack * SR), 1)
    r = max(int(release * SR), 1)
    e[:a] = np.linspace(0, 1, a)
    e[-r:] *= np.linspace(1, 0, r) ** shape
    return e


def make_loop(x, fade=0.25):
    """Crossfade the tail into the head so the sound loops without a click."""
    f = int(fade * SR)
    head, body, tail = x[:f], x[f:-f], x[-f:]
    ramp = np.linspace(0, 1, f)
    blended = tail * (1 - ramp) + head * ramp
    return np.concatenate([body, blended])


def norm(x, peak=0.8):
    m = np.max(np.abs(x))
    return x / m * peak if m > 0 else x


def reverb(x, sec=1.2, wet=0.25):
    n = int(sec * SR)
    ir = rng.standard_normal(n) * np.exp(-np.linspace(0, 7, n))
    ir = lp(ir, 5000)
    w = signal.fftconvolve(x, ir)[: len(x)]
    return x * (1 - wet) + norm(w, np.max(np.abs(x))) * wet


# Files that came from outside this script (see assets/sfx/SOURCES.md). The
# generator leaves these alone.
RECORDED = {"boost_loop.wav", "boost_start.wav",
            # cut from library recordings by tools/cut_library_sounds.py
            "skid_loop.wav", "dirt_skid_loop.wav", "ui_confirm.wav", "countdown.wav", "go.wav", "item_pickup.wav",
            # Rauel's field recordings (Oct 15), tools/make_driving_field_sfx.py
            "road_loop.wav", "grind_loop.wav", "wood_roll_loop.wav", "sand_roll_loop.wav",
            "balloon_throw.wav", "splash.wav", "shield_pop.wav"}


def save(name, x, stereo=False):
    if name in RECORDED:
        print(f"{name:22s} (outside sound, kept)")
        return
    x = np.clip(x, -1, 1)
    data = (x * 32767).astype(np.int16)
    ch = 1
    if stereo:
        ch = 2
        data = data.reshape(-1)  # already interleaved
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(ch)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    print(f"{name:22s} {len(x) / SR / ch:5.2f}s")


def stereo_widen(left, right):
    out = np.empty(len(left) * 2)
    out[0::2] = left
    out[1::2] = right
    return out


# ---------------------------------------------------------------- car
def engine_loop():
    # Brushless RC motor: a bright electric whine (harmonics of the motor
    # frequency), a gear-mesh tone above it, and a little commutator buzz.
    # Integer frequencies over exactly 1 s means every partial loops cleanly.
    t = t_axis(1.0)
    f0 = 180
    x = np.zeros_like(t)
    for k, amp in [(1, 1.0), (2, 0.55), (3, 0.35), (4, 0.22), (6, 0.12), (8, 0.06)]:
        x += amp * np.sin(2 * np.pi * f0 * k * t + rng.uniform(0, 6.28))
    gear = 0.28 * np.sin(2 * np.pi * 1313 * t) * (0.6 + 0.4 * np.sin(2 * np.pi * 30 * t))
    buzz = 0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 60 * t))
    x = x * (0.85 + 0.15 * buzz) + gear
    hiss = bp(noise(1.5), 2500, 7000)[: len(t) + int(0.25 * SR)]
    x = np.concatenate([x, x[: int(0.25 * SR)]]) + 0.08 * norm(hiss, 1.0)
    return norm(make_loop(x), 0.7)


def road_loop():
    # Tiny tires rolling on asphalt: low rumble plus grit.
    x = lp(noise(3.25), 900) * 1.0 + bp(noise(3.25), 1500, 4000) * 0.25
    x *= 1 + 0.15 * np.sin(2 * np.pi * 7 * t_axis(3.25))
    return norm(make_loop(x), 0.6)


def skid_loop():
    # Drift squeal: a wavering tone over filtered noise.
    t = t_axis(2.25)
    wobble = 1 + 0.02 * np.sin(2 * np.pi * 5.3 * t) + 0.01 * np.sin(2 * np.pi * 13 * t)
    phase = np.cumsum(2 * np.pi * 2100 * wobble / SR)
    tone = np.sin(phase) * 0.35 + np.sin(phase * 1.5) * 0.12
    grit = bp(noise(2.25), 1200, 5000) * 0.9
    x = tone * (0.7 + 0.3 * np.abs(np.sin(2 * np.pi * 3 * t))) + grit
    return norm(make_loop(x), 0.6)


def boost_loop():
    # Jet-like rush: low roar + bright hiss with a fluttering edge.
    t = t_axis(2.25)
    roar = lp(noise(2.25), 400, 4) * 2.5
    hiss = bp(noise(2.25), 1800, 9000) * 0.6
    flutter = 1 + 0.25 * np.sin(2 * np.pi * 22 * t)
    return norm(make_loop((roar + hiss) * flutter), 0.7)


def boost_start():
    # Whoosh burst: noise sweeping upward.
    n = int(0.7 * SR)
    t = np.arange(n) / SR
    x = noise(0.7)
    sweep = signal.sosfilt(signal.butter(2, [300, 1200], btype="band", fs=SR, output="sos"), x)
    hi = bp(x, 2500, 9000)
    mix = sweep * np.linspace(1, 0.3, n) + hi * np.linspace(0.2, 1.0, n)
    return norm(mix * env(n, 0.02, 0.4, 2), 0.85)


def grind_loop():
    # Metal on metal: resonant metallic modes excited by noise, with sparks.
    sec = 2.25
    base = noise(sec)
    x = np.zeros_like(base)
    for f, q, a in [(820, 30, 1.0), (1630, 40, 0.7), (2710, 50, 0.5), (4150, 60, 0.35), (5900, 70, 0.2)]:
        x += resonator(base, f, q) * a
    x += bp(noise(sec), 3000, 9000) * 0.5
    crackle = (rng.random(len(base)) > 0.9985).astype(float)
    crackle = signal.lfilter([1], [1, -0.97], crackle) * 0.8
    x = x * (0.8 + 0.2 * np.sin(2 * np.pi * 9 * t_axis(sec))) + hp(crackle, 2000)
    return norm(make_loop(x), 0.65)


def jump():
    # Springy hop: quick pitch bend + soft thump.
    n = int(0.28 * SR)
    t = np.arange(n) / SR
    f = 220 + 500 * (t / t[-1])
    tone = np.sin(np.cumsum(2 * np.pi * f / SR)) * np.exp(-t * 12)
    thump = lp(noise(0.28), 200) * np.exp(-t * 30) * 2
    return norm(tone * 0.7 + thump, 0.75)


def land():
    # Plastic chassis hitting the ground: thud + rattle.
    n = int(0.45 * SR)
    t = np.arange(n) / SR
    thud = np.sin(2 * np.pi * 75 * t) * np.exp(-t * 18) + lp(noise(0.45), 250) * np.exp(-t * 22) * 2
    rattle = bp(noise(0.45), 1500, 5000) * np.exp(-t * 14) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 38 * t)))
    return norm(thud + rattle * 0.5, 0.85)


def bail():
    # Tumbling off a rail: clatter of hits.
    n = int(1.0 * SR)
    x = np.zeros(n)
    for start in [0.0, 0.12, 0.27, 0.38, 0.55, 0.7]:
        s = int(start * SR)
        m = int(0.25 * SR)
        t = np.arange(m) / SR
        hit = (bp(noise(0.25), 400, 3500) + np.sin(2 * np.pi * rng.uniform(90, 160) * t)) * np.exp(-t * 20)
        hit *= rng.uniform(0.5, 1.0) * (1 - start)
        x[s:s + m] += hit[: len(x[s:s + m])]
    x += resonator(noise(1.0), 1200, 25) * np.exp(-np.linspace(0, 6, n)) * 0.3
    return norm(x, 0.8)


def pad():
    # Boost pad zap: fast rising sweep with a bright edge.
    n = int(0.45 * SR)
    t = np.arange(n) / SR
    f = 300 * (12 ** (t / t[-1]))
    x = signal.sawtooth(np.cumsum(2 * np.pi * f / SR)) * 0.5 + np.sin(np.cumsum(2 * np.pi * f * 2 / SR)) * 0.3
    x = lp(x, 6000) * env(n, 0.005, 0.25, 1.5)
    return norm(x, 0.7)


def ring():
    # Boost ring: a bright chime chord.
    n = int(1.2 * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for f, a, d in [(1046.5, 1.0, 4), (1318.5, 0.7, 4.5), (1568, 0.6, 5), (2093, 0.4, 6), (3136, 0.2, 8)]:
        x += a * np.sin(2 * np.pi * f * t) * np.exp(-t * d)
    x *= env(n, 0.003, 0.3)
    return norm(reverb(x, 0.8, 0.2), 0.7)


# ---------------------------------------------------------------- ambience
def wind_loop():
    sec = 20.5
    t = t_axis(sec)
    brown = np.cumsum(noise(sec)) / 300
    brown = hp(brown, 30)
    gust = 0.55 + 0.25 * np.sin(2 * np.pi * t / 7.3) + 0.2 * np.sin(2 * np.pi * t / 3.1 + 1.0)
    whistle = bp(noise(sec), 700, 1100, 2) * (0.3 + 0.3 * np.sin(2 * np.pi * t / 5.2) ** 2)
    x = lp(brown, 600) * gust + whistle * 0.15
    return norm(make_loop(x, 1.0), 0.6)


def voice_babble(sec, voices, excitement=0.0, pitch_lo=110, pitch_hi=260):
    """Crowd of people talking/cheering: each voice is a buzzy vocal tone
    shaped by vowel formants and chopped into syllables."""
    n = int(sec * SR)
    mix = np.zeros(n)
    vowels = [(730, 1090), (530, 1840), (270, 2290), (570, 840), (440, 1020), (660, 1720)]
    for v in range(voices):
        f0 = rng.uniform(pitch_lo, pitch_hi) * (1 + excitement * 0.35)
        jitter = 1 + 0.03 * signal.lfilter([1], [1, -0.999], rng.standard_normal(n)) / 30
        glide = 1 + excitement * 0.15 * np.sin(2 * np.pi * rng.uniform(0.2, 0.6) * np.arange(n) / SR + rng.uniform(0, 6))
        phase = np.cumsum(2 * np.pi * f0 * jitter * glide / SR)
        src = signal.sawtooth(phase) + 0.3 * rng.standard_normal(n)
        f1, f2 = vowels[rng.integers(len(vowels))]
        voiced = resonator(src, f1, 6) + 0.7 * resonator(src, f2, 9)
        # Syllable envelope: bursts of 0.1-0.4 s (long, held "yeahhh" when excited).
        e = np.zeros(n)
        pos = int(rng.uniform(0, 0.5) * SR)
        while pos < n:
            length = int(rng.uniform(0.1, 0.4) * (1 + excitement * 3) * SR)
            gap = int(rng.uniform(0.05, 0.5) * (1 - excitement * 0.8) * SR)
            seg = np.hanning(max(length, 2))
            end = min(pos + length, n)
            e[pos:end] = seg[: end - pos]
            pos = end + gap
        mix += voiced * e * rng.uniform(0.4, 1.0)
    return mix


def claps(sec, rate):
    n = int(sec * SR)
    x = np.zeros(n)
    count = int(sec * rate)
    for _ in range(count):
        s = int(rng.uniform(0, sec - 0.05) * SR)
        m = int(0.03 * SR)
        burst = bp(rng.standard_normal(m), 800, 3500) * np.exp(-np.linspace(0, 8, m))
        x[s:s + m] += burst * rng.uniform(0.3, 1.0)
    return x


def whistles(sec, count):
    n = int(sec * SR)
    x = np.zeros(n)
    for _ in range(count):
        dur = rng.uniform(0.4, 0.9)
        m = int(dur * SR)
        s = int(rng.uniform(0.2, sec - dur) * SR)
        t = np.arange(m) / SR
        f = rng.uniform(1900, 2600) + 500 * np.sin(np.pi * t / dur) * rng.choice([-1, 1])
        w = np.sin(np.cumsum(2 * np.pi * f / SR)) * np.hanning(m)
        x[s:s + m] += w * rng.uniform(0.2, 0.5)
    return x


def crowd_murmur():
    sec = 12.5
    l = voice_babble(sec, 40)
    r = voice_babble(sec, 40)
    l = reverb(lp(l, 4000), 1.5, 0.4)
    r = reverb(lp(r, 4000), 1.5, 0.4)
    l, r = make_loop(l, 1.0), make_loop(r, 1.0)
    peak = max(np.max(np.abs(l)), np.max(np.abs(r)))
    return stereo_widen(l / peak * 0.6, r / peak * 0.6)


def crowd_cheer(sec=4.5, big=False):
    n = int(sec * SR)
    swell = np.interp(np.arange(n) / SR, [0, 0.35, 1.2, sec - 1.5, sec], [0, 1.0, 0.9, 0.6, 0])
    chans = []
    for _ in range(2):
        x = voice_babble(sec, 70 if big else 50, excitement=1.0, pitch_lo=140, pitch_hi=330)
        x = norm(lp(x, 5000), 1.0) + norm(claps(sec, 160 if big else 90), 0.5) + whistles(sec, 6 if big else 3)
        chans.append(reverb(x * swell, 1.8, 0.35))
    peak = max(np.max(np.abs(c)) for c in chans)
    return stereo_widen(chans[0] / peak * 0.85, chans[1] / peak * 0.85)


# ---------------------------------------------------------------- ui
def ui_move():
    n = int(0.06 * SR)
    t = np.arange(n) / SR
    return norm(np.sin(2 * np.pi * 1400 * t) * np.exp(-t * 60), 0.35)


def ui_confirm():
    n = int(0.18 * SR)
    t = np.arange(n) / SR
    x = np.sin(2 * np.pi * 880 * t) * (t < 0.07) + np.sin(2 * np.pi * 1320 * t) * (t >= 0.07)
    return norm(x * np.exp(-t * 14) * env(n, 0.003, 0.03), 0.45)


engine_loop()  # old RC motor whine, no longer used (still run so later sounds come out the same)
save("road_loop.wav", road_loop())
save("skid_loop.wav", skid_loop())
save("boost_loop.wav", boost_loop())
save("boost_start.wav", boost_start())
save("grind_loop.wav", grind_loop())
save("jump.wav", jump())
save("land.wav", land())
save("bail.wav", bail())
save("pad.wav", pad())
save("ring.wav", ring())
save("wind_loop.wav", wind_loop())
save("crowd_murmur_loop.wav", crowd_murmur(), stereo=True)
save("crowd_cheer.wav", crowd_cheer(), stereo=True)
save("crowd_cheer_big.wav", crowd_cheer(6.5, True), stereo=True)
save("ui_move.wav", ui_move())
save("ui_confirm.wav", ui_confirm())


# ---------------------------------------------------------------- surfaces + wind
def wind_rush_loop():
    # Air rushing past a small car: broadband hiss with slow buffeting.
    sec = 4.5
    t = t_axis(sec)
    body = bp(noise(sec), 250, 2500) * 1.0 + hp(noise(sec), 2500) * 0.35
    buffet = 0.75 + 0.15 * np.sin(2 * np.pi * 1.7 * t) + 0.1 * np.sin(2 * np.pi * 4.3 * t + 1.3)
    flutter = 1 + 0.12 * lp(noise(sec), 12) / 0.05
    return norm(make_loop(body * buffet * np.clip(flutter, 0.6, 1.4), 0.5), 0.7)


def wood_roll_loop():
    # Plastic tires over wooden planks: hollow thumps at each seam + rumble.
    sec = 2.25
    n = int(sec * SR)
    x = lp(noise(sec), 500) * 0.6
    seam_every = 0.125
    for k in range(int(sec / seam_every)):
        s0 = int((k * seam_every + rng.uniform(-0.004, 0.004)) * SR)
        m = int(0.05 * SR)
        tt = np.arange(m) / SR
        thump = (np.sin(2 * np.pi * rng.uniform(140, 175) * tt) + 0.4 * np.sin(2 * np.pi * 420 * tt)) * np.exp(-tt * 55)
        x[s0:s0 + m] += thump[: len(x[s0:s0 + m])] * 1.2
    x += resonator(noise(sec), 260, 8) * 0.25
    return norm(make_loop(x), 0.65)


def sand_roll_loop():
    # Rolling through loose sand: soft crunchy hiss with grain clicks.
    sec = 3.25
    x = bp(noise(sec), 400, 3500) * 0.8 + lp(noise(sec), 300) * 0.5
    grains = (rng.random(int(sec * SR)) > 0.992).astype(float) * rng.uniform(0.2, 1.0, int(sec * SR))
    x += hp(signal.lfilter([1], [1, -0.8], grains), 1500) * 0.6
    x *= 1 + 0.2 * np.sin(2 * np.pi * 5 * t_axis(sec))
    return norm(make_loop(x), 0.6)


def magnet_roll_loop():
    # Magnetic surfaces: smooth glide with an electric hum underneath.
    sec = 1.25
    t = t_axis(1.0)
    hum = sum(a * np.sin(2 * np.pi * f * t) for f, a in [(110, 1.0), (220, 0.5), (330, 0.25), (440, 0.15)])
    hum = hum * (0.8 + 0.2 * np.sin(2 * np.pi * 6 * t))
    hum = np.concatenate([hum, hum[: int(0.25 * SR)]])
    glide = lp(noise(sec), 700) * 0.4
    return norm(make_loop(hum * 0.5 + glide), 0.55)


def dirt_skid_loop():
    # Sliding sideways in sand: scrubbing spray, no rubber squeal.
    sec = 2.25
    t = t_axis(sec)
    spray = bp(noise(sec), 600, 6000) * (0.7 + 0.3 * np.abs(np.sin(2 * np.pi * 7 * t)))
    rumble = lp(noise(sec), 250) * 0.8
    return norm(make_loop(spray + rumble), 0.65)


save("wind_rush_loop.wav", wind_rush_loop())
save("wood_roll_loop.wav", wood_roll_loop())
save("sand_roll_loop.wav", sand_roll_loop())
save("magnet_roll_loop.wav", magnet_roll_loop())
save("dirt_skid_loop.wav", dirt_skid_loop())


# ---- Weapons (M4 part 2) ----

def item_pickup():
    # Bright little arpeggio: you got something.
    out = []
    for f in (880, 1175, 1480, 1760):
        t = t_axis(0.07)
        tone = np.sin(2 * np.pi * f * t) + 0.3 * np.sin(2 * np.pi * 2 * f * t)
        out.append(tone * env(len(t), 0.003, 0.05))
    return norm(np.concatenate(out + [np.zeros(int(0.1 * SR))]), 0.7)


def dart_fire():
    # Foam dart launcher: a soft "thwup" of air plus a spring twang.
    n = int(0.35 * SR)
    t = np.arange(n) / SR
    puff = bp(noise(0.35), 400, 2500) * np.exp(-t * 25)
    f = 300 * np.exp(-t * 6) + 120
    twang = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 14) * 0.5
    return norm(puff + twang, 0.8)


def balloon_throw():
    # Lob: a short rising whoosh with a rubbery wobble.
    n = int(0.45 * SR)
    t = np.arange(n) / SR
    w = bp(noise(0.45), 500, 3000) * env(n, 0.05, 0.3, 2)
    wobble = np.sin(2 * np.pi * (180 + 120 * t) * t) * (1 + 0.5 * np.sin(2 * np.pi * 18 * t)) * np.exp(-t * 6) * 0.4
    return norm(w + wobble, 0.7)


def splash():
    # Water balloon bursting: pop, then a spray of droplets.
    n = int(0.9 * SR)
    t = np.arange(n) / SR
    pop = bp(noise(0.9), 200, 1500) * np.exp(-t * 40) * 1.5
    spray = bp(noise(0.9), 1500, 9000) * np.exp(-t * 5) * 0.6
    drops = np.zeros(n)
    for _ in range(40):
        s = int(rng.uniform(0.05, 0.7) * SR)
        f = rng.uniform(900, 2400)
        k = np.arange(int(0.04 * SR)) / SR
        d = np.sin(2 * np.pi * f * (1 + 6 * k) * k) * np.exp(-k * 90) * rng.uniform(0.1, 0.35)
        drops[s:s + len(d)] += d[: n - s]
    return norm(pop + spray + drops, 0.85)


def shield_up():
    # Shimmering bubble forming: rising chord with chorus.
    n = int(0.6 * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for f in (523, 659, 784, 1046):
        x += np.sin(2 * np.pi * f * (1 + 0.15 * t) * t) + 0.5 * np.sin(2 * np.pi * f * 1.004 * (1 + 0.15 * t) * t)
    return norm(x * env(n, 0.08, 0.35, 1.5), 0.6)


def shield_pop():
    # Bubble bursting: a pop and a descending glassy ping.
    n = int(0.5 * SR)
    t = np.arange(n) / SR
    pop = hp(noise(0.5), 1500) * np.exp(-t * 60)
    ping = np.sin(2 * np.pi * np.cumsum(1800 * np.exp(-t * 3)) / SR) * np.exp(-t * 8) * 0.6
    return norm(pop + ping, 0.8)


def spin_out():
    # Hit! A bonk, then a cartoon spin (wobbling falling tone).
    n = int(1.1 * SR)
    t = np.arange(n) / SR
    bonk = lp(noise(1.1), 600) * np.exp(-t * 30) * 2.0 + np.sin(2 * np.pi * 110 * t) * np.exp(-t * 18)
    f = 700 * np.exp(-t * 1.2) * (1 + 0.15 * np.sin(2 * np.pi * 9 * t))
    whirl = np.sin(2 * np.pi * np.cumsum(f) / SR) * env(n, 0.05, 0.4) * 0.35
    return norm(bonk + whirl, 0.85)


save("item_pickup.wav", item_pickup())
save("dart_fire.wav", dart_fire())
save("balloon_throw.wav", balloon_throw())
save("splash.wav", splash())
save("shield_up.wav", shield_up())
save("shield_pop.wav", shield_pop())
save("spin_out.wav", spin_out())


# ---- weapons round 2: Magnet, Battery Surge


def magnet_lock():
    # Magnet grabbing on: a clank, then a rising electric hum.
    n = int(0.7 * SR)
    t = np.arange(n) / SR
    clank = bp(noise(0.7), 900, 3000) * np.exp(-t * 40) * 1.5
    f = 90 + 140 * (1 - np.exp(-t * 4))
    hum = signal.sawtooth(2 * np.pi * np.cumsum(f) / SR) * 0.5
    hum = lp(hum, 1400) * env(n, 0.06, 0.25)
    wobble = 1 + 0.3 * np.sin(2 * np.pi * 11 * t)
    return norm(clank + hum * wobble, 0.75)


def magnet_release():
    # Let go: a twang and a whoosh as you slingshot past.
    n = int(0.6 * SR)
    t = np.arange(n) / SR
    twang = np.sin(2 * np.pi * np.cumsum(420 * np.exp(-t * 2.5)) / SR) * np.exp(-t * 7) * 0.7
    whoosh = bp(noise(0.6), 500, 3000) * np.sin(np.pi * np.clip(t / 0.6, 0, 1)) * 0.6
    return norm(twang + whoosh, 0.8)


def surge_start():
    # Fresh battery: an electric crackle that charges up into a buzz.
    n = int(0.9 * SR)
    t = np.arange(n) / SR
    f = 120 * np.exp(t * 2.2)
    buzz = signal.square(2 * np.pi * np.cumsum(f) / SR) * 0.25
    buzz = lp(buzz, 3000)
    crackle = hp(noise(0.9), 3000) * (rng.random(n) < 0.004).astype(float) * 8.0
    crackle = lp(crackle, 9000)
    return norm((buzz + crackle) * env(n, 0.02, 0.3), 0.75)


def zap():
    # Touching a surging car: a short electric snap.
    n = int(0.35 * SR)
    t = np.arange(n) / SR
    snap = hp(noise(0.35), 2000) * np.exp(-t * 25) * 1.4
    tone = signal.square(2 * np.pi * 180 * t) * np.exp(-t * 14) * 0.35
    return norm(snap + lp(tone, 2500), 0.85)


save("magnet_lock.wav", magnet_lock())
save("magnet_release.wav", magnet_release())
save("surge_start.wav", surge_start())
save("zap.wav", zap())


# ---- stand-in car engine (replaced by real recordings, see
# tools/cut_library_sounds.py; kept for reference, not saved)
# A V8 fires 4 times per revolution. Each firing is an exhaust pulse that
# rings the exhaust's resonances; a crossplane V8's uneven firing order gives
# the burble. Each loop is a steady RPM; the game blends them and changes
# their pitch to follow the engine's RPM (see car_audio.gd).

ENGINE_PATTERN = [1.0, 0.78, 0.93, 0.7, 0.97, 0.82, 0.9, 0.74]


def engine_rpm_loop(rpm, sec=2.0, load=1.0, crackle=0.0):
    fire = rpm / 60.0 * 4.0
    n = int(sec * SR) + int(0.25 * SR)
    t = np.arange(n) / SR
    # Exhaust pulses at each firing.
    pulses = np.zeros(n)
    k = 0
    pos = 0.0
    while pos < n:
        i = int(pos)
        amp = ENGINE_PATTERN[k % 8] * (0.9 + 0.2 * rng.random()) * load
        pulses[i] += amp
        if crackle and rng.random() < crackle:
            j = min(i + int(rng.uniform(0.002, 0.02) * SR), n - 1)
            pulses[j] += rng.uniform(0.8, 1.8)   # overrun pop
        pos += SR / fire * (1 + rng.uniform(-0.012, 0.012))
        k += 1
    # Exhaust ringing: a few damped resonances (scaled a little with RPM).
    kt = np.arange(int(0.05 * SR)) / SR
    kernel = (np.sin(2 * np.pi * 95 * kt) * np.exp(-kt * 60) * 1.0
              + np.sin(2 * np.pi * 240 * kt) * np.exp(-kt * 90) * 0.6
              + np.sin(2 * np.pi * 620 * kt) * np.exp(-kt * 160) * 0.3)
    body = signal.fftconvolve(pulses, kernel)[:n]
    # Combustion roar: noise shaped by each pulse.
    shaped = np.convolve(pulses, np.exp(-np.arange(int(0.006 * SR)) / (0.0015 * SR)))[:n]
    roar = bp(noise(n / SR), 300, 2500 + rpm * 0.4) * shaped * (0.25 + 0.25 * load)
    # Intake/mechanical hum at the firing frequency and its harmonics.
    hum = sum(a * np.sin(2 * np.pi * fire * h * t) for h, a in [(0.5, 0.25), (1, 0.4), (2, 0.15)]) * 0.15 * load
    x = body + roar + hum
    x = np.tanh(2.2 * x / (np.max(np.abs(x)) + 1e-9))   # a little grit
    x = lp(x, 1800 + rpm * 0.9)
    return norm(make_loop(x), 0.75)


def gear_shift():
    # Clutch and gearbox: a low clunk with a short mechanical click.
    n = int(0.22 * SR)
    t = np.arange(n) / SR
    thud = lp(noise(0.22), 300) * np.exp(-t * 40) * 2.0
    click = bp(noise(0.22), 2000, 6000) * np.exp(-t * 120) * 0.6
    return norm(thud + click, 0.7)


def backfire():
    # A sharp exhaust pop with a low boom.
    n = int(0.4 * SR)
    t = np.arange(n) / SR
    crack = hp(noise(0.4), 800) * np.exp(-t * 70) * 1.5
    boom = np.sin(2 * np.pi * 70 * t) * np.exp(-t * 18)
    return norm(crack + boom, 0.85)




# ---- snakes (Backyard Canyon)


def rattle():
    # Rattlesnake rattle: a fast train of dry clicks.
    n = int(0.9 * SR)
    t = np.arange(n) / SR
    clicks = np.zeros(n)
    rate = 55.0
    for k in range(int(0.9 * rate)):
        i = int(k / rate * SR + rng.uniform(-0.002, 0.002) * SR)
        if 0 <= i < n:
            clicks[i] = rng.uniform(0.6, 1.0)
    x = signal.fftconvolve(clicks, hp(noise(0.01), 3000))[:n]
    return norm(x * env(n, 0.03, 0.25), 0.7)


def hiss():
    # A big snake's hiss: breathy noise, swelling then fading.
    n = int(2.0 * SR)
    t = np.arange(n) / SR
    x = bp(noise(2.0), 2500, 9000, order=3) * np.sin(np.pi * np.clip(t / 2.0, 0, 1)) ** 0.6
    x += bp(noise(2.0), 600, 1500) * 0.25 * np.sin(np.pi * np.clip(t / 2.0, 0, 1))
    return norm(x, 0.8)


def rumble():
    # Ground rumble as something huge bursts out of the sand.
    n = int(2.5 * SR)
    t = np.arange(n) / SR
    x = lp(noise(2.5), 120, order=3) * 3.0 + lp(noise(2.5), 500) * 0.4
    return norm(x * env(n, 0.15, 1.2), 0.85)


save("rattle.wav", rattle())
save("hiss.wav", hiss())
save("rumble.wav", rumble())
