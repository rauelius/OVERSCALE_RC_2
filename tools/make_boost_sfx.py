"""Rocket boost, wall scrape and Drone Attack sounds (Oct 7, 2026).

    python3 tools/make_boost_sfx.py <Kenney folder> assets/sfx

Kenney folder: the unzipped Kenney packs (kenney_sci-fi-sounds/, ...), CC0.
Made here:
  boost_loop.wav      rocket roar: two Kenney thrusterFire takes layered, a
                      low rumble under them and electric crackle on top
  boost_start.wav     ignition: low thump + the roar swelling in + a zap
  wall_scrape_loop    synthesized: gritty scrape noise with metal ring
  drone_loop.wav      synthesized: four detuned rotors
  drone_launch.wav    Kenney laserLarge + a rising rotor whine
  drone_hit.wav       Kenney lowFrequency_explosion + forceField zap
Mono, 44.1 kHz. Levels are set for the game mix (see car_audio.gd).
"""
import os, sys
import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt, resample_poly

SR = 44100
KEN, OUT = sys.argv[1], sys.argv[2]
rng = np.random.default_rng(7)


def ken(name):
    x, sr = sf.read(os.path.join(KEN, "kenney_sci-fi-sounds", "Audio", name + ".ogg"))
    if x.ndim > 1:
        x = x.mean(1)
    if sr != SR:
        x = resample_poly(x, SR, sr)
    return x


def band(x, lo, hi, order=4):
    if lo <= 0:
        return sosfilt(butter(order, hi, "lowpass", fs=SR, output="sos"), x)
    if hi >= SR / 2:
        return sosfilt(butter(order, lo, "highpass", fs=SR, output="sos"), x)
    return sosfilt(butter(order, [lo, hi], "bandpass", fs=SR, output="sos"), x)


def rms(x):
    return float(np.sqrt((x ** 2).mean()) + 1e-12)


def level(x, db):
    return x * (10 ** (db / 20) / rms(x))


def fade(x, a=0.005, b=0.005):
    n = len(x)
    ia, ib = int(a * SR), int(b * SR)
    if ia:
        x[:ia] *= np.linspace(0, 1, ia)
    if ib:
        x[n - ib:] *= np.linspace(1, 0, ib)
    return x


def loopable(x, xf=0.25):
    """Crossfade the tail into the head so the file loops without a click."""
    n = int(xf * SR)
    head, body, tail = x[:n], x[n:-n], x[-n:]
    w = np.sin(np.linspace(0, np.pi / 2, n)) ** 2
    return np.concatenate([body, tail * (1 - w) + head * w])


def crackle(n, rate, lo=1800, hi=7000):
    """Electric static: sparse sharp clicks and short buzzy bursts."""
    out = np.zeros(n)
    t = 0
    while t < n:
        t += int(rng.exponential(SR / rate))
        if t >= n:
            break
        ln = int(rng.uniform(0.002, 0.03) * SR)
        burst = rng.standard_normal(ln) * np.exp(-np.linspace(0, rng.uniform(3, 9), ln))
        if rng.random() < 0.3:      # a short buzz (mains-like arc)
            ln = int(rng.uniform(0.03, 0.08) * SR)
            tt = np.arange(ln) / SR
            burst = np.sign(np.sin(2 * np.pi * rng.uniform(90, 140) * tt)) * rng.standard_normal(ln) * 0.6 * np.hanning(ln)
        e = min(n, t + len(burst))
        out[t:e] += burst[: e - t] * rng.uniform(0.3, 1.0)
    return band(out, lo, hi)


def save(name, x):
    pk = np.abs(x).max()
    if pk > 0.95:           # keep peaks clean (no clipping)
        x = x * (0.95 / pk)
    sf.write(os.path.join(OUT, name + ".wav"), x.astype(np.float32), SR, subtype="PCM_16")
    print(name, "%.2f s" % (len(x) / SR), "rms %.1f dBFS" % (20 * np.log10(rms(x))))


# ---- boost loop: rocket roar
a = ken("thrusterFire_000")
b = ken("thrusterFire_002")
n = min(len(a), len(b))
roar = a[:n] + 0.8 * b[:n][::-1].copy()          # second take reversed: less repetition
rumble = band(rng.standard_normal(n), 25, 140, 2)
rumble = level(rumble, -20) * (1 + 0.25 * np.sin(2 * np.pi * 7.3 * np.arange(n) / SR))
roar = level(roar, -16) + rumble + level(band(roar, 2500, 9000), -27)
roar += level(crackle(n, 24), -28)
loop = loopable(roar[int(0.2 * SR): int(4.6 * SR)])
save("boost_loop", level(loop, -14))

# ---- boost start: thump + swell + zap
thump = ken("lowFrequency_explosion_000")[: int(0.9 * SR)]
thump = fade(band(thump, 0, 400, 2), 0.002, 0.3)
sw = a[int(1.0 * SR): int(1.9 * SR)].copy()
env = np.minimum(np.linspace(0, 1, len(sw)) * 6, 1) * np.linspace(1, 0.35, len(sw))
sw = sw * env
zap = ken("forceField_001")[: int(0.5 * SR)]
zap = fade(band(zap, 1200, 12000, 2), 0.002, 0.2)
m = len(sw)
start = np.zeros(m)
start[: len(thump)] += level(thump, -12)[:m]
start += level(sw, -15)
start[: len(zap)] += level(zap, -21)
start += np.pad(level(crackle(int(0.5 * SR), 40), -24), (0, m - int(0.5 * SR)))
save("boost_start", fade(level(start, -13), 0.001, 0.25))

# ---- wall scrape: grinding grit with a metallic ring
n = int(3.0 * SR)
t = np.arange(n) / SR
grit = rng.standard_normal(n)
am = np.abs(band(rng.standard_normal(n), 0, 35, 2))
am = am / am.max()
scrape = band(grit, 900, 6500) * (0.35 + am)
for f0 in (1830.0, 2710.0, 4120.0):       # panel resonances
    scrape += band(grit, f0 * 0.97, f0 * 1.03, 2) * 3.0 * (0.3 + am)
scrape += level(crackle(n, 30, 2500, 9000), -24)
scrape += level(band(rng.standard_normal(n), 60, 300, 2) * (0.5 + am), -26)
save("wall_scrape_loop", level(loopable(scrape), -17))

# ---- drone rotors
n = int(2.0 * SR)
t = np.arange(n) / SR
rot = np.zeros(n)
for k, f0 in enumerate((172.0, 176.5, 181.0, 185.0)):
    ph = 2 * np.pi * f0 * t + 0.3 * np.sin(2 * np.pi * (2.1 + k * 0.4) * t)
    blade = np.sin(ph) + 0.5 * np.sin(2 * ph) + 0.33 * np.sin(3 * ph) + 0.2 * np.sin(4 * ph)
    rot += blade * (0.8 + 0.2 * np.sin(2 * np.pi * f0 / 2 * t))
rot = band(rot, 90, 5000, 2) + level(band(rng.standard_normal(n), 300, 4000), -30)
save("drone_loop", level(loopable(rot, 0.15), -18))

# ---- drone launch: a laser shot and the rotors spinning up
las = fade(ken("laserLarge_002")[: int(0.6 * SR)], 0.002, 0.2)
spin = np.tile(rot, 2)[: int(0.8 * SR)]
f = np.linspace(0.5, 1.0, len(spin)) ** 0.5           # pitch rising: resample by time warp
idx = np.cumsum(f)
idx = np.clip(idx / idx[-1] * (len(spin) - 1), 0, len(spin) - 1)
spin = np.interp(idx, np.arange(len(spin)), spin) * np.linspace(0, 1, len(spin)) ** 0.7
launch = np.zeros(int(0.8 * SR))
launch[: len(las)] += level(las, -14)
launch += level(spin, -20)
save("drone_launch", fade(level(launch, -14), 0.002, 0.2))

# ---- drone hit: explosion + zap
boom = fade(ken("lowFrequency_explosion_001")[: int(1.4 * SR)], 0.001, 0.5)
zap = fade(ken("forceField_003")[: int(0.6 * SR)], 0.002, 0.2)
hit = np.zeros(len(boom))
hit += level(boom, -12)
hit[: len(zap)] += level(zap, -17)
hit[: int(0.6 * SR)] += level(crackle(int(0.6 * SR), 60), -20)
save("drone_hit", fade(level(hit, -12), 0.001, 0.4))

# ---- Track-Sus: a rising power-up chord, a force-field swell and crackle
def kpack(pack, name):
    x, sr = sf.read(os.path.join(KEN, "kenney_" + pack, "Audio", name + ".ogg"))
    if x.ndim > 1:
        x = x.mean(1)
    return resample_poly(x, SR, sr) if sr != SR else x
pu = fade(kpack("digital-audio", "powerUp7"), 0.002, 0.15)
ph = fade(kpack("digital-audio", "phaserUp6"), 0.002, 0.15)
ff = fade(ken("forceField_004"), 0.01, 0.3)
n = max(len(pu), len(ph), len(ff)) + int(0.3 * SR)
sus = np.zeros(n)
sus[: len(pu)] += level(pu, -15)
sus[int(0.05 * SR): int(0.05 * SR) + len(ph)] += level(ph, -18)
sus[int(0.1 * SR): int(0.1 * SR) + len(ff)] += level(ff, -17)
sus[: int(0.6 * SR)] += level(crackle(int(0.6 * SR), 50), -22)
save("sus_start", fade(level(sus, -13), 0.001, 0.3))
