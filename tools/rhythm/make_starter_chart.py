#!/usr/bin/env python3
"""Rough first-pass rhythm chart for one song (rhythm mode, dev only).

Finds note onsets in the audio (spectral flux), estimates the tempo and the
first beat, snaps onsets that sit close to the eighth-note grid, thins them
to a playable density and spreads them over the five lanes by pitch
(low sounds left, high sounds right). The result is a *starting point* to
tidy in the in-game charting tool, not a finished chart.

Needs ffmpeg on the PATH plus numpy and scipy.

    python3 tools/rhythm/make_starter_chart.py <song id> [--gap 0.2] [--title "Good Disasters"]

<song id> is a key of Music.TRACKS (scripts/music.gd), e.g. "race". The
audio path is read from scripts/music.gd; the chart is written to
assets/rhythm/charts/<song id>.json (an existing chart is never overwritten
unless --force is given).
"""
import argparse
import json
import os
import re
import subprocess
import sys

import numpy as np
from scipy import ndimage, signal

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SR = 22050
N_FFT = 2048
HOP = 512


def track_path(song_id):
    text = open(os.path.join(ROOT, "scripts", "music.gd"), encoding="utf-8").read()
    m = re.search(r'^\s*"%s":\s*"res://([^"]+)"' % re.escape(song_id), text, re.M)
    if not m:
        sys.exit("No track %r in scripts/music.gd TRACKS" % song_id)
    return os.path.join(ROOT, m.group(1))


def track_title(song_id):
    text = open(os.path.join(ROOT, "scripts", "music.gd"), encoding="utf-8").read()
    m = re.search(r'^\s*"%s":\s*"Music: \\"(.+?)\\" by' % re.escape(song_id), text, re.M)
    return m.group(1) if m else song_id


def decode(path):
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
        check=True, capture_output=True).stdout
    return np.frombuffer(raw, dtype=np.float32)


def spectrogram(y):
    _, _, z = signal.stft(y, fs=SR, nperseg=N_FFT, noverlap=N_FFT - HOP, boundary=None, padded=False)
    return np.abs(z)


def onset_envelope(mag):
    logm = np.log1p(100.0 * mag)
    flux = np.maximum(0.0, np.diff(logm, axis=1)).sum(axis=0)
    flux = np.concatenate([[0.0], flux])
    flux -= ndimage.uniform_filter1d(flux, 40)   # remove slow loudness swells
    flux = np.maximum(flux, 0.0)
    return flux / (flux.max() or 1.0)


def frame_time(i):
    # A frame's onset strength peaks when the onset reaches the middle of
    # its analysis window, so that's the frame's time (half a window, 46 ms,
    # after the frame start).
    return (i * HOP + N_FFT / 2) / SR


def estimate_tempo(env):
    """BPM between 70 and 180 from the onset envelope's autocorrelation."""
    e = env - env.mean()
    ac = np.correlate(e, e, mode="full")[len(e) - 1:]
    fps = SR / HOP
    lo, hi = int(fps * 60 / 180), int(fps * 60 / 70)
    lag = lo + int(np.argmax(ac[lo:hi]))
    # Refine with a parabola through the peak.
    if 1 <= lag < len(ac) - 1:
        a, b, c = ac[lag - 1], ac[lag], ac[lag + 1]
        denom = a - 2 * b + c
        lag = lag + (0.5 * (a - c) / denom if denom else 0.0)
    return 60.0 * fps / lag


def estimate_first_beat(env, bpm):
    """Phase (seconds) of the beat grid that lines up best with the onsets."""
    period = 60.0 / bpm
    fps = SR / HOP
    best, best_phase = -1.0, 0.0
    for k in range(64):
        phase = period * k / 64
        idx = np.round((np.arange(phase, len(env) / fps, period)) * fps).astype(int)
        idx = idx[idx < len(env)]
        score = env[idx].sum()
        if score > best:
            best, best_phase = score, phase
    return (best_phase + N_FFT / 2 / SR) % period


def pick_onsets(env, gap):
    fps = SR / HOP
    thresh = ndimage.median_filter(env, size=int(fps * 0.5)) + 0.06
    peaks, props = signal.find_peaks(env, height=thresh, distance=max(1, int(fps * 0.05)))
    strength = props["peak_heights"]
    # Keep the strongest peaks, at least `gap` seconds apart.
    order = np.argsort(-strength)
    taken = []
    times = peaks / fps
    for i in order:
        t = times[i]
        if all(abs(t - times[j]) >= gap for j in taken):
            taken.append(i)
    taken.sort()
    return peaks[taken]


def assign_lanes(mag, frames):
    """Lane 0 (left) for the lowest sounds up to lane 4 for the highest."""
    freqs = np.linspace(0, SR / 2, mag.shape[0])
    cents = []
    for f in frames:
        col = mag[:, min(f, mag.shape[1] - 1)]
        cents.append(float((freqs * col).sum() / (col.sum() or 1.0)))
    cents = np.array(cents)
    if len(cents) == 0:
        return []
    # Rank each onset's pitch against its neighbours (about 8 s either side),
    # so quiet intros and loud choruses both use all five lanes.
    times = np.array([frame_time(f) for f in frames])
    lanes = []
    for i, t in enumerate(times):
        near = cents[np.abs(times - t) <= 8.0]
        frac = (near < cents[i]).sum() / max(len(near), 1)
        lanes.append(min(int(frac * 5), 4))
    # Avoid long runs on one lane: nudge the fourth repeat to a neighbour.
    for i in range(3, len(lanes)):
        if lanes[i] == lanes[i - 1] == lanes[i - 2] == lanes[i - 3]:
            lanes[i] = lanes[i] + 1 if lanes[i] < 4 else lanes[i] - 1
    return [int(l) for l in lanes]


def chart_json(chart):
    """Same layout as RhythmChart.save(): header fields, then one note per line."""
    head = {k: v for k, v in chart.items() if k != "notes"}
    lines = ["{"]
    for k, v in head.items():
        lines.append("\t%s: %s," % (json.dumps(k), json.dumps(v)))
    lines.append('\t"notes": [')
    notes = ['\t\t{"t": %s, "lane": %d}' % (json.dumps(n["t"]), n["lane"]) for n in chart["notes"]]
    lines.append(",\n".join(notes))
    lines.append("\t]")
    lines.append("}")
    return "\n".join(lines) + "\n"


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("song_id")
    ap.add_argument("--gap", type=float, default=0.2, help="smallest time between notes, seconds (default 0.2)")
    ap.add_argument("--snap", type=float, default=0.04, help="snap to the eighth-note grid when this close, seconds")
    ap.add_argument("--title", default=None)
    ap.add_argument("--difficulty", default="normal")
    ap.add_argument("--force", action="store_true", help="overwrite an existing chart")
    args = ap.parse_args()

    out = os.path.join(ROOT, "assets", "rhythm", "charts", args.song_id + ".json")
    if os.path.exists(out) and not args.force:
        sys.exit("%s exists (use --force to overwrite it)" % out)

    y = decode(track_path(args.song_id))
    mag = spectrogram(y)
    env = onset_envelope(mag)
    bpm = estimate_tempo(env)
    first_beat = estimate_first_beat(env, bpm)
    frames = pick_onsets(env, args.gap)
    lanes = assign_lanes(mag, frames)

    half = 30.0 / bpm
    notes = []
    last_t = -1.0
    for f, lane in zip(frames, lanes):
        t = frame_time(f)
        g = first_beat + round((t - first_beat) / half) * half
        if abs(g - t) <= args.snap:
            t = g
        if t - last_t < args.gap * 0.5:
            continue
        notes.append({"t": round(t, 3), "lane": lane})
        last_t = t

    chart = {
        "format": 1,
        "song": args.song_id,
        "title": args.title or track_title(args.song_id),
        "difficulty": args.difficulty,
        "bpm": round(bpm, 2),
        "first_beat": round(first_beat, 3),
        "source": "Auto first pass (tools/rhythm/make_starter_chart.py); not hand-tuned yet.",
        "notes": notes,
    }
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with open(out, "w", encoding="utf-8") as fh:
        fh.write(chart_json(chart))
    dur = len(y) / SR
    print("%s: %d notes over %.0f s (%.2f per second), ~%.1f BPM, first beat %.3f s -> %s"
          % (args.song_id, len(notes), dur, len(notes) / dur, bpm, first_beat, os.path.relpath(out, ROOT)))


if __name__ == "__main__":
    main()
