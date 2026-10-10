"""Generate the original rubber dodgeball impact; no outside samples.
Run: python tools/make_dodgeball_sfx.py [output WAV]
"""
import math
import random
import struct
import sys
import wave
from pathlib import Path

path = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[1] / 'assets/sfx/dodgeball_impact.wav'
rate = 44100
rng = random.Random(31)
samples = []
phase = 0.0
for i in range(int(rate * 0.32)):
    t = i / rate
    phase += math.tau * (105 + 95 * math.exp(-t * 28)) / rate
    attack = min(1.0, t / 0.0015)
    rubber = (math.sin(phase) + 0.32 * math.sin(phase * 2.73) + 0.15 * math.sin(phase * 4.12)) * math.exp(-t * 19)
    slap = rng.uniform(-1, 1) * 0.3 * math.exp(-t * 150)
    samples.append(attack * (rubber + slap))
peak = max(abs(x) for x in samples)
path.parent.mkdir(parents=True, exist_ok=True)
with wave.open(str(path), 'wb') as output:
    output.setnchannels(1)
    output.setsampwidth(2)
    output.setframerate(rate)
    output.writeframes(b''.join(struct.pack('<h', round(x / peak * 28000)) for x in samples))
print(path)
