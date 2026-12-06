#!/usr/bin/env python3
"""Synthesises the game's few short sounds into assets/sfx/*.wav."""
import math, os, struct, wave
R = 44100
out = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets/sfx")
def tone(freqs, dur, vol=0.35, decay=18.0, attack=0.004, noise=0.0):
    import random
    random.seed(1)
    s = []
    for i in range(int(R * dur)):
        t = i / R
        env = min(1.0, t / attack) * math.exp(-decay * t)
        v = sum(math.sin(2 * math.pi * f * t) * a for f, a in freqs)
        v += noise * (random.random() * 2 - 1)
        s.append(v * env * vol)
    return s
def seq(parts):
    total = max(int(R * st) + len(p) for st, p in parts)
    buf = [0.0] * total
    for st, p in parts:
        o = int(R * st)
        for i, v in enumerate(p):
            buf[o + i] += v
    return buf
def save(name, s):
    w = wave.open(os.path.join(out, name + ".wav"), "wb")
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
    w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, v)) * 32000)) for v in s))
    w.close()
save("place", tone([(220, 1.0), (440, 0.3)], 0.09, 0.45, 55, noise=0.25))
save("draw", tone([(330, 0.6)], 0.07, 0.3, 70, noise=0.35))
save("select", tone([(660, 1.0)], 0.06, 0.18, 60))
save("error", seq([(0, tone([(150, 1.0), (155, 0.6)], 0.16, 0.4, 22)), (0.09, tone([(120, 1.0)], 0.16, 0.35, 22))]))
save("complete", seq([(0, tone([(659, 1.0), (1318, 0.2)], 0.35, 0.28, 9)), (0.1, tone([(880, 1.0), (1760, 0.2)], 0.45, 0.28, 8))]))
save("win", seq([(i * 0.11, tone([(f, 1.0), (f * 2, 0.2)], 0.6, 0.24, 6)) for i, f in enumerate([523, 659, 784, 1047])]))
save("hint", tone([(988, 1.0), (1480, 0.3)], 0.25, 0.2, 14))
