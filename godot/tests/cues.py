"""Makes the short tunes and effects for the big moments, as 16-bit mono WAVs in ../music.
They sit in C major / A minor like dig.wav and boss.wav, so they fit over either.
Needs numpy:  python tests/cues.py"""
import os
import wave
import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "music")
rng = np.random.default_rng(7)
NOTES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def hz(name):
    return 440.0 * 2 ** ((NOTES[name[0]] + ("#" in name) + 12 * (int(name[-1]) + 1) - 69) / 12)


def clip(secs):
    return np.zeros(int(secs * SR))


def put(out, at, x):
    i = int(at * SR)
    x = x[: max(0, len(out) - i)]
    out[i : i + len(x)] += x


def tone(freq, secs, bright=0.4, fall=3.0, attack=0.008):
    """a rounded chip-like note; freq is a number or one value per sample"""
    n = int(secs * SR)
    phase = 2 * np.pi * np.cumsum(np.broadcast_to(freq, n)) / SR
    x = sum(np.sin(phase * k) * bright ** (k - 1) for k in (1, 2, 3, 4, 5) if np.max(freq) * k < SR / 2.2)
    t = np.arange(n) / SR
    env = np.minimum(1, t / attack) * np.exp(-fall * t / secs) * np.minimum(1, (secs - t) / 0.03)
    return x * env


def hiss(secs, cut):
    """noise through a one-pole low-pass; cut is in Hz, one value per sample"""
    n = int(secs * SR)
    k = 1 - np.exp(-2 * np.pi * np.broadcast_to(cut, n) / SR)
    x = rng.uniform(-1, 1, n)
    y = np.zeros(n)
    a = b = 0.0
    for i in range(n):
        a += (x[i] - a) * k[i]
        b += (a - b) * k[i]
        y[i] = b
    return y / (np.abs(y).max() + 1e-9)


def ramp(a, b, secs):
    return np.geomspace(a, b, int(secs * SR))


def fade(secs, power):
    return np.linspace(1, 0, int(secs * SR)) ** power


def chord(out, at, names, secs, vol, **kw):
    for i, name in enumerate(names):
        put(out, at + i * 0.012, tone(hz(name), secs, **kw) * vol)


def boss():  # two low warning hits, then a slam that the fight music comes in on
    o = clip(1.25)
    for at, names in ((0.0, ("A2", "E3", "A3")), (0.3, ("A#2", "F3", "A#3"))):
        chord(o, at, names, 0.3, 0.3, bright=0.65, fall=2)
    chord(o, 0.6, ("A2", "E3", "A3", "E4"), 0.65, 0.36, bright=0.65, fall=3)
    put(o, 0.6, hiss(0.5, ramp(2600, 200, 0.5)) * fade(0.5, 2) * 0.6)
    return o


def boom():  # the boss going up; the middle of it is what a phone speaker can play
    o = clip(1.8)
    put(o, 0, hiss(1.8, ramp(4200, 130, 1.8)) * fade(1.8, 2.2))
    put(o, 0, hiss(0.25, ramp(7000, 1500, 0.25)) * fade(0.25, 2) * 0.7)
    put(o, 0, tone(ramp(260, 38, 0.9), 0.9, 0.45, 3, 0.003) * 0.8)
    for at in (0.28, 0.47, 0.72):
        put(o, at, hiss(0.4, ramp(1800, 200, 0.4)) * fade(0.4, 2) * 0.4)
    return o


def win():  # fanfare, after a breath for the bang
    o = clip(3.0)
    for i, name in enumerate(("G4", "G4", "G4", "C5", "E5")):
        put(o, 0.4 + i * 0.13, tone(hz(name), 0.2, 0.5, 2) * 0.4)
    chord(o, 1.05, ("C4", "E4", "G4", "C5", "G5"), 1.9, 0.26, bright=0.5, fall=3.5)
    put(o, 1.05, tone(hz("C3"), 1.9, 0.6, 3.5) * 0.3)
    for i, name in enumerate(("C6", "E6", "G6")):
        put(o, 1.3 + i * 0.1, tone(hz(name), 0.6, 0.2, 5) * 0.14)
    return o


def lost():  # the drill's motor running down
    o = clip(1.0)
    f = ramp(420, 45, 1.0) * (1 + 0.03 * np.sin(np.arange(SR) / SR * 2 * np.pi * 17))
    put(o, 0, tone(f, 1.0, 0.7, 1.2) * 0.6)
    return o


def crash():  # the strike landing: a thud, tearing metal and bits falling
    o = clip(1.5)
    put(o, 0, hiss(1.1, ramp(5000, 160, 1.1)) * fade(1.1, 2.5))
    put(o, 0, tone(ramp(220, 40, 0.5), 0.5, 0.5, 3, 0.003) * 0.8)
    for f in (523, 811, 1207, 1733, 2391):
        put(o, 0.01, tone(f, 0.9, 0.2, 5, 0.002) * 0.14)
    for at in (0.42, 0.58, 0.7, 0.88, 1.0):
        put(o, at, tone(rng.uniform(900, 2200), 0.22, 0.4, 6, 0.002) * 0.14 * (1.3 - at))
    return o


def lose():  # four steps down to a low A minor
    o = clip(3.1)
    for i, name in enumerate(("A4", "G4", "F4")):
        put(o, 0.55 + i * 0.27, tone(hz(name), 0.34, 0.45, 2) * 0.42)
    chord(o, 1.36, ("A2", "E3", "A3", "C4", "E4"), 1.7, 0.25, bright=0.5, fall=3.5)
    return o


def end():  # a calm finish
    o = clip(2.3)
    for i, name in enumerate(("G5", "E5", "D5")):
        put(o, i * 0.17, tone(hz(name), 0.45, 0.25, 3.5) * 0.36)
    chord(o, 0.51, ("C3", "G3", "C4", "E4", "C5"), 1.75, 0.24, bright=0.35, fall=3.5)
    return o


def best():  # the same finish turned upwards, for a new best depth
    o = clip(2.9)
    for i, name in enumerate(("C5", "E5", "G5", "C6", "G5", "C6")):
        put(o, i * 0.12, tone(hz(name), 0.3, 0.35, 3) * 0.36)
    chord(o, 0.78, ("C3", "G3", "C4", "E4", "G4", "C5", "E5"), 2.1, 0.2, bright=0.45, fall=3.5)
    for i, name in enumerate(("E6", "G6", "C7", "G6", "C7")):
        put(o, 1.0 + i * 0.09, tone(hz(name), 0.5, 0.15, 5) * 0.1)
    return o


def warp():  # five seconds, like WARP_S in main.gd: speeding up all the way to the flash
    o = clip(5.0)
    k = np.linspace(0, 1, len(o))
    o += hiss(5.0, 250 * 20 ** k) * (0.08 + 0.55 * k ** 1.6)
    o += tone(110 * 8 ** (k ** 1.3), 5.0, 0.35, 0, 0.4) * (0.1 + 0.16 * k)
    steps = [hz(n) for n in ("A3", "C4", "E4", "G4", "A4", "C5", "E5", "G5")]
    at, i = 0.0, 0
    while at < 4.85:
        f = steps[i % 8] * (2 if at > 3.3 else 1)
        put(o, at, tone(f, 0.16, 0.4, 3) * (0.16 + 0.2 * at / 5))
        at += 0.24 - 0.17 * at / 5
        i += 1
    n = int(0.12 * SR)
    o[-n:] *= np.linspace(1, 0, n)
    return o


def land():  # out of the warp: a rush dropping away under a bright chord
    o = clip(1.6)
    put(o, 0, hiss(0.8, ramp(5000, 200, 0.8)) * fade(0.8, 2) * 0.7)
    put(o, 0, tone(ramp(300, 65, 0.35), 0.35, 0.4, 3, 0.003) * 0.5)
    chord(o, 0.03, ("C4", "G4", "C5", "E5", "G5"), 1.5, 0.26, bright=0.4, fall=4)
    return o


for make in (boss, boom, win, lost, crash, lose, end, best, warp, land):
    x = make()
    x = np.tanh(x * 1.1 / np.abs(x).max()) # soft clip, so the loud start is not a spike
    x *= 0.8 / np.abs(x).max()
    x[-200:] *= np.linspace(1, 0, 200)
    path = os.path.join(OUT, make.__name__ + "_cue.wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    print("%-6s %.2f s  loudness %.3f" % (make.__name__, len(x) / SR, np.sqrt((x**2).mean())))
