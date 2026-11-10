"""Engine voices from Rauel's friends' car recordings (Oct 7, 2026).

    python3 tools/make_engine_voices.py <Cleaned_Friends_Cars_Recordings dir> assets/sfx

Each usable recording is a rev sweep (the revs climbing and/or falling).
For each one this follows a strong harmonic of the engine note through the
recording, picks spots at a few different pitches, flattens the pitch inside
each spot (so it holds one steady note) and turns it into a seamless loop:
<voice>_idle_loop / _low_loop / _mid_loop / _high_loop.wav. CarAudio
crossfades them by RPM like the Mustang layers. The RPMs it should use are
printed (and written to tools/engine_voices.json) - they keep the true pitch
ratios between the loops, so crossfades never sound like two notes at once.

The recordings are 16 kHz phone audio (nothing above 8 kHz), so the loops are
upsampled to 44.1 kHz with no new top end.
"""
import os, sys, json
import numpy as np
import soundfile as sf
from scipy.ndimage import gaussian_filter1d
from scipy.signal import resample_poly, butter, sosfilt

SRC, OUT = sys.argv[1], sys.argv[2]
SR = 44100
# voice: (file, usable seconds, band to look for the ridge in)
VOICES = {
    "civic": ("Car_01_Jeffs_Civic_CLEAN.wav", (7.0, 20.5), (150, 900)),
    "impala": ("Car_02_Carls_Impala_CLEAN.wav", (5.0, 16.0), (140, 320)),
    "rx7": ("Car_04_Berts_RX-7_CLEAN.wav", (0.3, 4.4), (250, 900)),
    # (Nov 10) Doctrine, Ernesto's full-size car: Rauel's recording of a
    # local Dodge (DOCTRINE_SOUNDS.wav), its first rev sweep.
    "dodge": ("DOCTRINE_SOUNDS.wav", (0.35, 2.3), (105, 185)),
}
PLAIN_RIDGE = {"dodge"}
# ONLY=dodge makes just that voice (the others' entries in the json stay).
if os.environ.get("ONLY"):
    VOICES = {k: v for k, v in VOICES.items() if k in os.environ["ONLY"].split(",")}
LOOP = 0.5          # seconds per loop
PARTS = ["idle", "low", "mid", "high"]


def logspec(x, sr, hop, win, lo, hi, nb=400):
    n, h, N = int(win * sr), int(hop * sr), 1 << 15
    fr = np.fft.rfftfreq(N, 1 / sr)
    grid = np.exp(np.linspace(np.log(lo), np.log(hi), nb))
    frames = []
    for i in range(0, len(x) - n, h):
        sp = np.abs(np.fft.rfft(x[i:i + n] * np.hanning(n), N))
        l = np.log(np.interp(grid, fr, sp) + 1e-7)
        frames.append(l - gaussian_filter1d(l, 30))
    return np.array(frames), grid


def viterbi(F, maxstep=4, lam=0.6):
    T, B = F.shape
    cost = -F[0].copy()
    back = np.zeros((T, B), int)
    for t in range(1, T):
        new = np.full(B, 1e9)
        arg = np.zeros(B, int)
        for d in range(-maxstep, maxstep + 1):
            sh = np.roll(cost, d) + lam * abs(d)
            if d > 0:
                sh[:d] = 1e9
            if d < 0:
                sh[d:] = 1e9
            m = sh < new
            new[m] = sh[m]
            arg[m] = (np.arange(B) - d)[m]
        cost = new - F[t]
        back[t] = arg
    path = [int(np.argmin(cost))]
    for t in range(T - 1, 0, -1):
        path.append(back[t][path[-1]])
    return np.array(path[::-1])


def flatten(x, sr, f_of_t, t0, length, target):
    """Read `length` s of output starting at t0, varying the read speed so
    the ridge stays at `target` Hz the whole way."""
    out = np.zeros(int(length * sr))
    p = t0 * sr
    xi = np.arange(len(x))
    for n in range(len(out)):
        out[n] = np.interp(p, xi, x)
        p += target / f_of_t(p / sr)
    return out


def make_loop(y, sr, xf=0.08):
    n = int(xf * sr)
    w = np.sin(np.linspace(0, np.pi / 2, n)) ** 2
    return np.concatenate([y[n:-n], y[-n:] * (1 - w) + y[:n] * w])


JSON = os.path.join(os.path.dirname(os.path.abspath(__file__)), "engine_voices.json")
report = json.load(open(JSON)) if os.path.exists(JSON) else {}
for voice, (fname, (a, b), band) in VOICES.items():
    x, sr = sf.read(os.path.join(SRC, fname))
    if x.ndim > 1:
        x = x.mean(1)
    hop = 0.02
    F, grid = logspec(x, sr, hop, 0.16, *band)
    if voice in PLAIN_RIDGE:
        # (A short, clean blip: the loudest pitch in the band each moment.)
        fr = gaussian_filter1d(grid[np.argmax(F, axis=1)], 4)
    else:
        fr = gaussian_filter1d(grid[viterbi(F)], 3)
    t = np.arange(len(fr)) * hop + 0.08
    use = (t >= a) & (t <= b)
    tu, fu = t[use], fr[use]
    f_of_t = lambda s: float(np.interp(s, t, fr))
    lo, hi = np.percentile(fu, 4), np.percentile(fu, 96)
    targets = np.exp(np.linspace(np.log(lo), np.log(hi), len(PARTS)))
    slope = np.abs(np.gradient(fu, tu))
    picked = []
    for k, ft in enumerate(targets):
        # Nearest spot to this pitch where the revs are changing slowest.
        score = np.abs(np.log(fu / ft)) * 40 + slope / max(fu.mean(), 1) * 3
        score[(tu < a + LOOP) | (tu > b - LOOP)] = 1e9
        i = int(np.argmin(score))
        ft = float(fu[i])
        y = flatten(x, sr, f_of_t, tu[i] - LOOP / 2, LOOP + 0.16, ft)
        y = sosfilt(butter(2, 35, "highpass", fs=sr, output="sos"), y)
        y = resample_poly(make_loop(y, sr), SR // 100, sr // 100) if sr != SR else make_loop(y, sr)
        y *= 10 ** (-16.5 / 20) / (np.sqrt((y ** 2).mean()) + 1e-12)
        pk = np.abs(y).max()
        if pk > 0.95:
            y *= 0.95 / pk
        sf.write(os.path.join(OUT, "%s_%s_loop.wav" % (voice, PARTS[k])), y.astype(np.float32), SR, subtype="PCM_16")
        picked.append((float(tu[i]), ft))
    # Game RPMs: keep the true ratios, centred on the game's idle..redline.
    ratios = [p[1] / picked[0][1] for p in picked]
    centre = np.sqrt(700.0 * 3800.0)
    rpm_lo = centre / np.sqrt(ratios[-1])
    rpms = [round(rpm_lo * r) for r in ratios]
    report[voice] = {"source": fname, "spots_s": [round(p[0], 2) for p in picked], "ridge_hz": [round(p[1]) for p in picked], "layer_rpm": rpms}
    print(voice, report[voice])
json.dump(report, open(JSON, "w"), indent=1)
