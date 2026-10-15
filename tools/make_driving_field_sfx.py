"""Driving sounds from Rauel's field recordings (Oct 15, 2026): the Soc-Car
ball and goal net, rail grind, wall scrape, toy-car landings, the surface
rolling loops, balloon throw / pop / water-balloon splash, gum, item pickup,
glass clink and the drone loops.
Run: python3 -I tools/make_driving_field_sfx.py "<folder of his Game SOunds wavs>" assets/sfx
Needs numpy, scipy, soundfile, pyloudnorm and ffmpeg (afftdn).

Each sound: a cut (seconds) of one recording, mono, DC removed, high-passed
(rumble / handling / hum), faded, then set to the loudness of the file it
replaces (BS.1770; 100 ms blocks for very short one-shots), with a lookahead
peak limiter where a sharp transient would otherwise clip. Loops: the cut
point is chosen so the material after it matches the loop's start, and that
material is crossfaded (equal power) into the start, so the end runs
straight into the start.
"""
import os, sys, subprocess, tempfile
import numpy as np
import soundfile as sf
import pyloudnorm as pyln
from scipy.ndimage import minimum_filter1d
from scipy.signal import butter, sosfiltfilt, resample_poly

SR = 44100


def load(raw, name, t0, t1):
    x, sr = sf.read(os.path.join(raw, name + ".wav"), always_2d=True)
    assert sr == SR
    x = x[int(round(t0 * sr)):int(round(t1 * sr))].mean(axis=1)
    return x - x.mean()


def hp(x, f):
    return sosfiltfilt(butter(4, f, "hp", fs=SR, output="sos"), x)


def afftdn(x, nr):
    with tempfile.TemporaryDirectory() as d:
        a, b = os.path.join(d, "a.wav"), os.path.join(d, "b.wav")
        sf.write(a, x, SR, subtype="FLOAT")
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", a, "-af", f"afftdn=nr={nr}:nf=-50:tn=1",
                        "-c:a", "pcm_f32le", b], check=True)
        y, _ = sf.read(b)
    return y


def fades(x, fin, fout):
    x = x.copy()
    a, b = int(fin * SR), int(fout * SR)
    if a:
        x[:a] *= np.sin(np.linspace(0, np.pi / 2, a)) ** 2
    if b:
        x[-b:] *= np.cos(np.linspace(0, np.pi / 2, b)) ** 2
    return x


def tail_fade(x, start):
    x = x.copy()
    s = int(start * SR)
    x[s:] *= 0.5 * (1 + np.cos(np.linspace(0, np.pi, len(x) - s)))
    return x


def flatten(x, win):
    """Even out slow level drift (the car getting closer), keep the texture."""
    n = int(win * SR)
    p = np.convolve(x ** 2, np.ones(n) / n, mode="same")
    g = 1.0 / np.sqrt(p + 1e-12)
    return x * g / np.median(g)


def loud(x, short=False):
    return pyln.Meter(SR, block_size=0.1 if short else 0.4).integrated_loudness(x)


def peak_db(x):
    return 20 * np.log10(np.max(np.abs(x)) + 1e-12)


def limit(x, thr_db, release=0.005, look=0.0015):
    """Lookahead peak limiter (gain falls ahead of a peak, recovers in `release`)."""
    need = minimum_filter1d(np.minimum(1.0, 10 ** (thr_db / 20) / (np.abs(x) + 1e-12)), size=2 * int(look * SR) + 1)
    r = np.exp(-1.0 / (release * SR))
    g = np.empty_like(need)
    cur = 1.0
    for i in range(len(need)):
        cur = min(need[i], cur * r + (1.0 - r))
        g[i] = cur
    return x * g


def to_loudness(x, target, short=False, ceiling=-1.0, middle=None):
    """Gain to `target`, limiting peaks to `ceiling`. `middle` = (a, b): measure
    and return only x[a:b] (a loop limited as three copies end to end)."""
    a, b = middle or (0, len(x))
    y = x * 10 ** ((target - loud(x[a:b], short)) / 20)
    for _ in range(8):
        if peak_db(y[a:b]) <= ceiling + 0.02:
            break
        y = limit(y, ceiling)
        y = y * 10 ** ((target - loud(y[a:b], short)) / 20)
    y = y[a:b]
    if peak_db(y) > ceiling:
        y = y * 10 ** ((ceiling - peak_db(y)) / 20)
    return y


def best_cut(x, length, xf, span=0.25):
    k = int(xf * SR)
    a = x[:k]
    best, bn = -2.0, int(length * SR)
    for n in range(int((length - span) * SR), int((length + span) * SR), 8):
        if n + k > len(x):
            break
        b = x[n:n + k]
        c = np.dot(a, b) / (np.linalg.norm(a) * np.linalg.norm(b) + 1e-12)
        if c > best:
            best, bn = c, n
    return bn


def save(out, name, x):
    sf.write(os.path.join(out, name + ".wav"), np.clip(x, -1, 1), SR, subtype="PCM_16")
    print(f"{name + '.wav':24s} {len(x) / SR:5.2f} s  peak {peak_db(x):5.1f} dBFS")


def shot(raw, out, name, src, t0, t1, target, hpf, fade_from, short=False, nr=None, fin=0.003, fout=0.02):
    x = hp(load(raw, src, t0, t1), hpf)
    if nr:
        x = afftdn(x, nr)
    x = fades(tail_fade(x, fade_from), fin, fout)
    save(out, name, to_loudness(x, target, short))


def loop(raw, out, name, src, t0, t1, target, hpf, length, xf, flat=None, pitch=1.0):
    x = hp(load(raw, src, t0, t1), hpf)
    if pitch != 1.0:
        x = resample_poly(x, int(round(1000 / pitch)), 1000)   # lower = longer
    if flat:
        x = flatten(x, flat)
    n, k = best_cut(x, length, xf), int(xf * SR)
    y = x[:n].copy()
    t = np.linspace(0, np.pi / 2, k)
    y[:k] = x[n:n + k] * np.cos(t) + x[:k] * np.sin(t)
    save(out, name, to_loudness(np.concatenate([y, y, y]), target, middle=(n, 2 * n)))


# Target loudness (LUFS) = the replaced file's (measured before replacing;
# "100ms" = 100 ms blocks) unless noted.
SHOTS = [
    # name, recording, from, to, target, high-pass Hz, fade-out from (s), options
    # Soc-Car ball, three takes (soc_ball.gd picks one); 4 dB under the old
    # synth hit (-18.7, 100ms) to keep the crack: soc_ball.gd adds the 4 dB.
    ("dodgeball_impact", "Soc-Car ball hits", 0.756, 1.31, -22.66, 60, 0.33, {"short": True}),
    ("dodgeball_impact_2", "Soc-Car ball hits", 2.761, 3.31, -22.66, 60, 0.33, {"short": True}),
    ("dodgeball_impact_3", "Soc-Car ball hits", 4.767, 5.31, -22.66, 60, 0.33, {"short": True}),
    # New: ball into the net (hit, rustle, second touch) for the goal.
    ("goal_net", "Ball in the net", 1.47, 2.42, -21.0, 320, 0.7, {"nr": 10}),
    # Toy-car landings, played next to the bought land.wav / bail.wav.
    ("land_2", "Landing", 1.29, 1.72, -19.49, 90, 0.3, {}),
    ("land_3", "Landing", 4.925, 5.6, -19.49, 90, 0.5, {}),
    ("bail_2", "Landing", 2.83, 3.85, -24.10, 90, 0.75, {}),
    ("balloon_throw", "Balloon STretching", 18.17, 18.62, -16.71, 80, 0.3, {}),   # 1 dB under the old whoosh
    ("shield_pop", "Balloon popping", 8.186, 8.47, -24.89, 100, 0.16, {"short": True, "fin": 0.001}),
    ("splash", "Water balloon", 8.80, 9.70, -19.49, 150, 0.6, {}),
    # New: stuck in gum (car.gd get_gummed); mud_squelch's loudness.
    ("gum_stick", "Gum Drop v1", 9.72, 10.45, -18.05, 250, 0.6, {"nr": 8}),
    ("item_pickup", "Item Pick up v1", 3.745, 4.85, -18.70, 250, 0.7, {}),
    ("glass_crack", "glass sounds", 1.172, 1.75, -28.27, 400, 0.35, {}),
]
LOOPS = [
    # name, recording, from, to, target, high-pass, loop length, crossfade, options
    ("grind_loop", "Rail grind", 0.8, 4.4, -15.03, 150, 2.5, 0.06, {}),
    ("wall_scrape_loop", "Wall scrape", 0.75, 3.2, -15.11, 70, 2.3, 0.06, {}),
    ("road_loop", "Rolling Asphalt", 8.2, 11.3, -17.83, 120, 2.5, 0.06, {"flat": 0.3}),
    ("grass_roll_loop", "Rolling Over Grass", 1.7, 4.85, -21.83, 200, 2.5, 0.06, {}),   # new (road_loop - 4 dB)
    ("sand_roll_loop", "Rolling over sand", 0.12, 1.78, -15.72, 150, 1.5, 0.05, {"flat": 0.3}),
    ("wood_roll_loop", "Rolling over wood", 2.0, 5.0, -20.64, 70, 2.4, 0.05, {}),
    ("drone_loop", "Drone Sounds", 31.6, 33.95, -18.95, 150, 1.85, 0.05, {}),
    # The Hartford transport drone: the same toy drone a third lower (bigger).
    ("rotor_loop", "Drone Sounds", 28.6, 31.6, -22.48, 120, 3.4, 0.08, {"pitch": 0.8}),
]

if __name__ == "__main__":
    raw, out = sys.argv[1], sys.argv[2]
    only = set(sys.argv[3:])
    for name, src, a, b, target, f, ff, opt in SHOTS:
        if not only or name in only:
            shot(raw, out, name, src, a, b, target, f, ff, **opt)
    for name, src, a, b, target, f, length, xf, opt in LOOPS:
        if not only or name in only:
            loop(raw, out, name, src, a, b, target, f, length, xf, **opt)
