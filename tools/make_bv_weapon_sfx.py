"""Battlesville weapon sounds (bv_*.wav) from Rauel's field recordings (Oct 15).
Run: python3 -I tools/make_bv_weapon_sfx.py "<folder of his Game SOunds wavs>" assets/sfx
Needs numpy, scipy, soundfile, pyloudnorm and ffmpeg (adeclip for Wreck.wav).
"""
import sys, os, subprocess, tempfile
import numpy as np, soundfile as sf, pyloudnorm as pyln
from scipy.signal import butter, sosfiltfilt, resample_poly

RAW, OUT = sys.argv[1], sys.argv[2]
SR = 44100
os.makedirs(OUT, exist_ok=True)
_cache = {}


def load(name, declip=False):
    key = (name, declip)
    if key in _cache:
        return _cache[key]
    path = os.path.join(RAW, name + ".wav")
    if declip:
        # Wreck.wav has clipped transients: repair them first (ffmpeg adeclip).
        tmp = tempfile.mktemp(suffix=".wav")
        subprocess.run(["ffmpeg", "-nostats", "-loglevel", "error", "-y", "-i", path,
                        "-af", "adeclip", "-c:a", "pcm_f32le", tmp], check=True)
        x, sr = sf.read(tmp)
        os.remove(tmp)
    else:
        x, sr = sf.read(path)
    assert sr == SR
    if x.ndim > 1:
        x = x.mean(axis=1)
    x = x - x.mean()   # DC
    _cache[key] = x
    return x


def cut(name, a, b, declip=False):
    x = load(name, declip)
    return x[int(a * SR):int(b * SR)].copy()


def hp(x, f, order=4):
    return sosfiltfilt(butter(order, f, "highpass", fs=SR, output="sos"), x)


def lp(x, f, order=4):
    return sosfiltfilt(butter(order, f, "lowpass", fs=SR, output="sos"), x)


def pitch(x, factor):
    """Varispeed: factor > 1 = higher and shorter (like a sped-up tape)."""
    up, down = int(round(1000 / factor)), 1000
    g = np.gcd(up, down)
    return resample_poly(x, up // g, down // g)


def fade(x, fin=0.008, fout=0.02):
    x = x.copy()
    ni, no = int(fin * SR), int(fout * SR)
    if ni:
        x[:ni] *= np.sin(np.linspace(0, np.pi / 2, ni)) ** 2
    if no:
        x[-no:] *= np.cos(np.linspace(0, np.pi / 2, no)) ** 2
    return x


def decay(x, tau, hold=0.0):
    t = np.arange(len(x)) / SR
    env = np.where(t < hold, 1.0, np.exp(-(t - hold) / tau))
    return x * env


def mmax(x):
    m = pyln.Meter(SR, block_size=0.4)
    pad = np.concatenate([np.zeros(int(0.2 * SR)), x, np.zeros(int(0.4 * SR))])
    w, hop = int(0.4 * SR), int(0.05 * SR)
    best = -120.0
    for i in range(0, len(pad) - w, hop):
        seg = pad[i:i + w]
        if np.abs(seg).max() < 1e-6:
            continue
        best = max(best, m.integrated_loudness(seg))
    return best


def limit(x, ceiling_db=-1.0):
    """Gentle soft-knee peak limit (tanh above the knee) so normalising
    doesn't clip."""
    c = 10 ** (ceiling_db / 20)
    knee = c * 0.7
    y = x.copy()
    over = np.abs(y) > knee
    y[over] = np.sign(y[over]) * (knee + (c - knee) * np.tanh((np.abs(y[over]) - knee) / (c - knee)))
    return y


def save(name, x, target_mmax):
    for _ in range(4):
        g = target_mmax - mmax(x)
        x = limit(x * 10 ** (g / 20))
    sf.write(os.path.join(OUT, name + ".wav"), x, SR, subtype="PCM_16")
    print(f"{name:26s} {len(x)/SR:5.2f}s Mmax {mmax(x):6.1f} peak {20*np.log10(np.abs(x).max()):5.1f}")


def mix(*parts):
    n = max(len(p) for p, _ in parts)
    y = np.zeros(n)
    for p, off in parts:
        o = int(off * SR)
        y[o:o + len(p)] += p[:n - o]
    return y


def rms(x):
    return np.sqrt(np.mean(x ** 2) + 1e-12)


# ------------------------------------------------------------ machine gun
# One round = a range shot's crack (thinned: high-passed, sped up 1.6x, cut
# to its first ~70 ms) + a slice of the toy blaster rattle (Machine GUn,
# its 1 s burst at 5.6-6.6 s) for the plasticky body.
RANGE = "At the rage with rifle"
MG = "Machine GUn"
for i, (shot, rattle) in enumerate([(4.676, 5.86), (6.242, 6.12), (7.930, 6.37)]):
    c = cut(RANGE, shot - 0.004, shot + 0.18)
    c = hp(c, 1400)
    c = pitch(c, 1.6)[:int(0.11 * SR)]
    c = decay(c, 0.018, hold=0.004)
    r = hp(cut(MG, rattle, rattle + 0.11), 450)
    r = decay(r, 0.03)
    y = c / rms(c[:int(0.03 * SR)]) + 0.35 * r / rms(r)
    y = fade(y, 0.002, 0.03)
    save("bv_mg_shot" + ("" if i == 0 else "_%d" % (i + 1)), y, -20.3)

# ------------------------------------------------------------ missiles
MIS = "Missle and Rocket Sound"
# Launch: the can's hiss from its first burst (0.62 s), sped up a touch so
# it's a toy's "pssshh", tailing off.
x = cut(MIS, 0.57, 1.75)
x = hp(x, 180)
x = pitch(x, 1.12)
x = decay(x, 0.32, hold=0.12)
save("bv_missile_launch", fade(x, 0.004, 0.12), -13.7)

# Rocket whoosh (the small rockets, volleys): the steady hiss later on,
# sped up 1.35x, swelled in and out.
x = cut(MIS, 4.7, 5.6)
x = hp(x, 400)
x = pitch(x, 1.35)
t = np.arange(len(x)) / SR
env = np.minimum(t / 0.05, 1.0) * np.exp(-np.maximum(t - 0.08, 0) / 0.16)
save("bv_rocket_whoosh", fade(x * env, 0.002, 0.06), -13.7)

# Overheat: the same hiss, band-limited to a sizzle and slowed a little.
x = cut(MIS, 5.4, 6.6)
x = lp(hp(x, 1200), 9000)
x = pitch(x, 0.92)
x = decay(x, 0.35, hold=0.15)
save("bv_overheat", fade(x, 0.01, 0.15), -18.0)

# ------------------------------------------------------------ explosions
# Big (size >= 7): the recordings as they are, about 1.3-1.9 s.
LIN, TUN, CHG, BIG, GND, ROL = ("Explosion Linger", "Explosion Tunnel", "Explosion Charging",
                                "Big explosion", "Ground Explosions tiny", "Rolling Explosion")
big = [
    cut(LIN, 0.325, 2.3),
    cut(TUN, 2.745, 4.45),
    cut(CHG, 2.215, 4.0),
]
for i, x in enumerate(big):
    x = hp(x, 30, 2)
    x = decay(x, 0.9, hold=0.6)
    save("bv_explosion_big" + ("" if i == 0 else "_%d" % (i + 1)), fade(x, 0.003, 0.35), -15.9)

# Medium (4-7: missiles, mines, wrecks): bigger booms sped up 1.25x (a toy-
# sized bang), ~0.9 s.
med = [
    (cut(BIG, 0.09, 0.97), 1.15),
    (cut(TUN, 7.375, 8.6), 1.25),
    (cut(LIN, 0.325, 1.6), 1.3),
]
for i, (x, f) in enumerate(med):
    x = pitch(hp(x, 40, 2), f)
    x = decay(x, 0.35, hold=0.25)
    save("bv_explosion_medium" + ("" if i == 0 else "_%d" % (i + 1)), fade(x, 0.003, 0.15), -15.9)

# Small (< 4: rockets, props, little pops): the firecracker-ish ground pops,
# and a boom sped right up.
small = [
    (cut(GND, 6.865, 7.30), 1.0),
    (cut(GND, 8.515, 8.95), 1.0),
    (cut(CHG, 2.215, 3.1), 1.6),
]
for i, (x, f) in enumerate(small):
    x = pitch(hp(x, 80, 2), f)
    x = decay(x, 0.15, hold=0.08)
    save("bv_explosion_small" + ("" if i == 0 else "_%d" % (i + 1)), fade(x, 0.003, 0.08), -15.9)

# Tails (big ones only): rolling rumble that swells in under the bang.
tails = [cut(ROL, 0.0, 2.85), cut(LIN, 1.6, 5.4)]
for i, x in enumerate(tails):
    x = lp(hp(x, 30, 2), 6000, 2)
    t = np.arange(len(x)) / SR
    env = np.minimum(t / 0.35, 1.0) ** 2 * np.exp(-np.maximum(t - 0.6, 0) / 0.9)
    save("bv_explosion_tail" + ("" if i == 0 else "_%d" % (i + 1)), fade(x * env, 0.01, 0.3), -19.0)

# ------------------------------------------------------------ mine
MINE = "Mine sounds"
x = cut(MINE, 17.77, 18.20)
save("bv_mine_drop", fade(decay(hp(x, 120), 0.12, 0.05), 0.003, 0.05), -22.0)
x = cut(MINE, 27.585, 27.77)
save("bv_mine_arm", fade(hp(x, 300), 0.002, 0.03), -24.0)

# ------------------------------------------------------------ wreck
WR = "Wreck"
for i, (a, b) in enumerate([(1.19, 2.95), (6.43, 8.0)]):
    x = hp(cut(WR, a, b, declip=True), 60, 2)
    x = decay(x, 0.6, hold=0.8)
    save("bv_wreck" + ("" if i == 0 else "_%d" % (i + 1)), fade(x, 0.003, 0.2), -17.0)
