#!/usr/bin/env python3
"""Synthesises Azm's two metal sounds from the vibration modes of a free steel disc.
usage: Design/tools/plate-sounds.py   (needs afconvert, writes Resources/Sounds/*.m4a)"""
import math, os, random, struct, subprocess, tempfile, wave
RATE = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../Resources/Sounds")
MODES = [1, 1.73, 2.33, 3.91, 4.11, 6.3, 6.71]  # free circular plate, relative to its lowest mode

def strike(base, decay, length, thud, click, tilt):
    rng, n, out = random.Random(7), int(RATE * length), []
    phases = [rng.random() * 6.28 for _ in MODES]
    low = 0.0
    for i in range(n):
        t = i / RATE
        v = sum(math.sin(2 * math.pi * base * m * t + p) * math.exp(-t * (1 + k * .55) / decay) * tilt ** k
                for k, (m, p) in enumerate(zip(MODES, phases)))
        v += thud * math.sin(2 * math.pi * 74 * t * (1 - .25 * min(t, 1))) * math.exp(-t / .055)
        low += .35 * (rng.uniform(-1, 1) - low)
        v += click * low * math.exp(-t / .006)
        out.append(v * min(1, t / .0008) * min(1, (n - i) / 900))
    peak = max(map(abs, out))
    return [x / peak * .84 for x in out]

def save(name, samples):
    os.makedirs(OUT, exist_ok=True)
    with tempfile.NamedTemporaryFile(suffix=".wav") as f:
        with wave.open(f.name, "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
            w.writeframes(b"".join(struct.pack("<h", int(s * 32767)) for s in samples))
        subprocess.run(["afconvert", "-f", "m4af", "-d", "aac", "-b", "96000", f.name, f"{OUT}/{name}.m4a"], check=True)

second = strike(505, .13, .5, 1.1, 2.2, .72)      # the plate meets the one behind it
first = strike(430, .16, .6, 2.6, 3.0, .74)
gap = int(.045 * RATE)
save("azm_plate", [a + (second[i - gap] * .35 if i >= gap and i - gap < len(second) else 0) for i, a in enumerate([x * .74 for x in first])])
save("azm_gold", strike(1046.5, .75, 2.2, .7, .9, .62))
