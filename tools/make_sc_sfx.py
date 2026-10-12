"""Original synthesis (numpy only, no samples) for:
  sonic_boom.wav  - Soc-Car supersonic: a double crack (N-wave) over a deep boom and rumble.
  intro_whiz.wav  - the intro's toy car whizzing past left to right (doppler engine + air rush), stereo.
Usage: python3 make_sc_sfx.py <out_dir>"""
import sys, wave
import numpy as np

SR = 44100
rng = np.random.default_rng(1011)


def lowpass(x, cutoff):
    # one-pole, run twice
    a = np.exp(-2 * np.pi * cutoff / SR)
    for _ in range(2):
        y = np.empty_like(x)
        acc = 0.0
        for i in range(len(x)):
            acc = (1 - a) * x[i] + a * acc
            y[i] = acc
        x = y
    return x


def lowpass_fast(x, cutoff):
    # FFT brickwall-ish with a soft knee (fast for long buffers)
    n = len(x)
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(n, 1 / SR)
    X *= 1.0 / (1.0 + (f / cutoff) ** 4)
    return np.fft.irfft(X, n)


def bandpass_fast(x, lo, hi):
    n = len(x)
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(n, 1 / SR)
    X *= (1.0 / (1.0 + (f / hi) ** 4)) * (1.0 - 1.0 / (1.0 + (f / lo) ** 4))
    return np.fft.irfft(X, n)


def save(path, data):
    data = np.asarray(data, dtype=np.float64)
    peak = np.max(np.abs(data))
    data = data / peak * 0.89   # -1 dBFS
    pcm = (np.clip(data, -1, 1) * 32767).astype('<i2')
    ch = 1 if data.ndim == 1 else data.shape[1]
    with wave.open(path, 'wb') as w:
        w.setnchannels(ch)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def sonic_boom():
    dur = 1.6
    t = np.arange(int(SR * dur)) / SR
    out = np.zeros_like(t)
    # The crack: an N-wave (a jump up, a ramp down, a jump back) twice,
    # ~12 ms apart (bow and tail shocks), broadband and sharp.
    for start, amp in ((0.0, 1.0), (0.012, 0.8)):
        n_len = 0.006
        m = (t >= start) & (t < start + n_len)
        out[m] += amp * (1.0 - 2.0 * (t[m] - start) / n_len)
    crack_noise = rng.standard_normal(len(t)) * np.exp(-t / 0.018)
    out += 0.5 * bandpass_fast(crack_noise, 1500, 9000)
    # The boom: a low thump falling 78 -> 38 Hz.
    f = 38 + 40 * np.exp(-t / 0.12)
    phase = 2 * np.pi * np.cumsum(f) / SR
    env = (1 - np.exp(-t / 0.004)) * np.exp(-t / 0.42)
    out += 1.1 * np.sin(phase) * env
    out += 0.35 * np.sin(phase * 2.0 + 0.4) * env * np.exp(-t / 0.2)
    # Rumble tail: low noise rolling away.
    rumble = lowpass_fast(rng.standard_normal(len(t)), 180) * 3.0
    out += rumble * (1 - np.exp(-t / 0.03)) * np.exp(-t / 0.55)
    # A short air rush after it.
    rush = bandpass_fast(rng.standard_normal(len(t)), 400, 3000)
    out += 0.25 * rush * np.exp(-((t - 0.09) / 0.08) ** 2)
    # Fade the very end.
    out *= np.clip((dur - t) / 0.15, 0, 1)
    return out


def whiz():
    dur = 1.8
    t = np.arange(int(SR * dur)) / SR
    t_pass = 0.62          # closest approach
    v = 30.0               # m/s (a toy car, fast, close to the "camera")
    d0 = 1.4               # closest distance, m
    c = 343.0
    x = v * (t - t_pass)   # along the path; listener at x=0, d0 off it
    dist = np.sqrt(x * x + d0 * d0)
    # Doppler: received frequency factor from radial speed.
    radial = v * x / dist   # + moving away
    dop = c / (c + radial)
    # The motor: a buzzy toy electric motor + gear whine.
    f0 = 210.0 * dop
    ph = 2 * np.pi * np.cumsum(f0) / SR
    motor = np.zeros_like(t)
    for k, a in ((1, 1.0), (2, 0.6), (3, 0.45), (4, 0.3), (5, 0.22), (7, 0.12), (9, 0.08)):
        motor += a * np.sin(k * ph + 0.3 * k)
    whine = 0.35 * np.sin(2 * np.pi * np.cumsum(1320.0 * dop) / SR)
    motor = np.tanh(1.6 * motor) + whine
    # Air rush: noise brightening at the pass.
    air = bandpass_fast(rng.standard_normal(len(t)), 300, 6000)
    air_hi = bandpass_fast(rng.standard_normal(len(t)), 2500, 11000)
    near = 1.0 / (dist ** 1.3)
    near /= near.max()
    sig = 0.55 * motor * near + 0.9 * air * near ** 1.2 + 0.5 * air_hi * near ** 2.2
    # Soft in/out.
    sig *= np.clip(t / 0.08, 0, 1) * np.clip((dur - t) / 0.3, 0, 1)
    # Left to right: equal-power pan by position.
    pan = np.clip(0.5 + 0.5 * np.tanh(x / 4.0), 0, 1)
    left = sig * np.cos(pan * np.pi / 2)
    right = sig * np.sin(pan * np.pi / 2)
    return np.stack([left, right], axis=1)


if __name__ == '__main__':
    out = sys.argv[1]
    save(out + '/sonic_boom.wav', sonic_boom())
    save(out + '/intro_whiz.wav', whiz())
    print('ok')
