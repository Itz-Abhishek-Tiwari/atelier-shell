#!/usr/bin/env python3
"""Write one of the Atelier boot sounds. All are original and made from scratch here.

    make-sound.py sparkle OUT.wav    a rising run of glassy chimes into a shimmering chord
    make-sound.py koto OUT.wav       plucked strings in a Japanese scale, a taiko hit, wind chimes
    make-sound.py opening OUT.wav    bright J-pop chords and a lead, like an anime title card
"""
import sys
import wave

import numpy as np

RATE, LEN = 48000, 3.6
N = int(RATE * LEN)
rng = np.random.default_rng(11)
dry, send = np.zeros((N, 2)), np.zeros((N, 2))       # what you hear directly / what goes to the reverb


def hz(note):                                        # MIDI note number: 69 = A4 = 440 Hz
    return 440 * 2 ** ((note - 69) / 12)


def put(sig, at, level=1.0, pan=0.0, wet=0.3):
    i = int(at * RATE)
    sig = sig[:max(0, N - i)] * level
    st = np.stack([sig * np.cos((pan + 1) * np.pi / 4), sig * np.sin((pan + 1) * np.pi / 4)], axis=1)
    dry[i:i + len(sig)] += st
    send[i:i + len(sig)] += st * wet


def time(sec):
    return np.arange(int(sec * RATE)) / RATE


def chime(note, sec=1.4, bright=1.0):
    """A music-box / celesta tone (FM)."""
    t, f = time(sec), hz(note)
    mod = np.sin(2 * np.pi * f * 3.99 * t) * 1.3 * bright * np.exp(-t * 14)
    body = np.sin(2 * np.pi * f * t + mod) * np.exp(-t * 4.2)
    return (body + 0.22 * np.sin(2 * np.pi * f * 2.003 * t) * np.exp(-t * 6)) * np.minimum(t / 0.002, 1)


def pluck(note, sec=2.0, soft=0.5):
    """A plucked string (Karplus-Strong), with a koto's small bend at the start."""
    f, n = hz(note), int(sec * RATE)
    p = RATE / f
    size = int(p) + 2
    buf = rng.uniform(-1, 1, size)
    for _ in range(2):
        buf = soft * buf + (1 - soft) * np.roll(buf, 1)
    out, frac = np.zeros(n + size), p - 0.5
    out[:size] = buf - buf.mean()
    k = int(frac)
    a = frac - k
    for i in range(size, n + size):                  # fractional delay keeps it in tune
        x = out[i - k] * (1 - a) + out[i - k - 1] * a
        y = out[i - k - 1] * (1 - a) + out[i - k - 2] * a if i - k - 2 >= 0 else x
        out[i] = 0.4985 * (x + y)
    out = out[size:]
    t = np.arange(n) / RATE
    warped = np.interp(t + 0.0009 * np.exp(-t * 18), t, out)
    return warped * np.exp(-t * 1.5) * np.minimum((sec - t) / 0.05, 1)


def saw(note, sec, attack=0.01, release=0.2, dark=7.0, voices=5, spread=0.006):
    """Detuned saws, built from harmonics so nothing aliases; `dark` = how fast the top fades."""
    t, out = time(sec), 0
    for d in np.linspace(-spread, spread, voices):
        f, ph = hz(note) * (1 + d), rng.uniform(0, 2 * np.pi)
        for h in range(1, min(24, int(9000 / f)) + 1):
            out = out + np.sin(2 * np.pi * f * h * t + ph * h) / h * np.exp(-h / dark)
    return out / voices * np.minimum(t / attack, 1) * np.clip((sec - t) / release, 0, 1)


def taiko(sec=1.1, f=62):
    t = time(sec)
    ph = 2 * np.pi * (f * t + 55 * (1 - np.exp(-t * 26)) / 26)
    hit = rng.normal(size=len(t)) * np.exp(-t * 90) * 0.25
    # the overtones are what small laptop speakers can actually play
    return (np.sin(ph) + 0.5 * np.sin(2.1 * ph) + 0.28 * np.sin(3.4 * ph) * np.exp(-t * 9)) * np.exp(-t * 5.5) + hit


def air(sec, rising=False):
    """Bright filtered noise: a cymbal's wash, or the breath before one."""
    n = int(sec * RATE)
    spec = np.fft.rfft(rng.normal(size=n))
    fr = np.fft.rfftfreq(n, 1 / RATE)
    sig = np.fft.irfft(spec * np.clip((fr - 4500) / 2500, 0, 1) * np.clip((15000 - fr) / 4000, 0, 1), n)
    t = np.arange(n) / RATE
    return sig / np.abs(sig).max() * ((t / sec) ** 3 if rising else np.exp(-t * 3.2) * np.clip((sec - t) / 0.2, 0, 1))


def glitter(start, count, span, low=91):
    """A handful of tiny high chimes scattered in time, like a mark tree."""
    scale = [0, 2, 4, 7, 9]
    for i in range(count):
        put(chime(low + scale[i * 2 % 5] + 12 * (i // 5 % 2), 0.7, 0.4), start + span * i / count + rng.uniform(0, 0.02),
            0.07 * (1 - 0.5 * i / count), rng.uniform(-0.8, 0.8), 0.9)


def sparkle():
    # E major pentatonic, sweeping up faster and faster
    run = [64, 66, 68, 71, 73, 76, 78, 80, 83, 85, 88, 92]
    at = 0.05
    for i, n in enumerate(run):
        put(chime(n, 1.2), at, 0.30 + 0.015 * i, -0.6 + 1.2 * i / len(run), 0.5)
        at += 0.135 * 0.93 ** i
    hit = at + 0.04
    put(air(hit - 0.2, True), 0.2, 0.05, 0, 0.5)
    for n, p in ((64, -0.3), (71, 0.3), (76, -0.5), (80, 0.5), (83, -0.1), (87, 0.2)):       # Emaj7
        put(chime(n, 2.2, 0.8), hit, 0.30, p, 0.6)
    for n, p in ((52, 0), (59, -0.4), (64, 0.4), (68, -0.6), (71, 0.6)):
        put(saw(n, 2.0, 0.12, 1.3, 2.2), hit - 0.06, 0.16, p, 0.5)
    put(air(1.4), hit, 0.06, 0, 0.5)
    glitter(hit + 0.12, 12, 0.9)
    put(chime(95, 1.2, 0.5), hit + 0.62, 0.16, 0.3, 0.8)


def koto():
    # the in scale (D Eb G A Bb): instantly Japanese
    for at, n, v, p in ((0.05, 62, 0.8, -0.3), (0.25, 69, 0.7, 0.2), (0.45, 70, 0.75, -0.1), (0.65, 74, 0.8, 0.3),
                        (0.78, 75, 0.6, -0.2), (0.91, 74, 0.7, 0.2), (1.10, 69, 0.7, -0.2)):
        put(pluck(n, 1.6), at, v * 0.8, p, 0.35)
    hit = 1.42
    put(taiko(), hit, 0.75, 0, 0.4)
    put(taiko(0.6, 78), 0.05, 0.28, 0, 0.4)
    for i, n in enumerate((50, 57, 62, 67, 69, 74, 79, 81)):          # a fast strum across the strings
        put(pluck(n, 2.1), hit + 0.022 * i, 0.62, -0.5 + i / 7, 0.4)
    for at, n in ((1.98, 86), (2.14, 87), (2.30, 81)):
        put(pluck(n, 1.2), at, 0.5, 0.2, 0.6)
    put(air(1.2), hit, 0.03, 0, 0.5)
    glitter(hit + 0.3, 9, 1.0, 93)


def opening():
    # IV - V - iii - vi, the "royal road" of J-pop, landing on an open I chord
    step = 0.36
    chords = ((53, 60, 64, 69, 72), (55, 59, 62, 67, 74), (52, 59, 62, 67, 71), (57, 60, 64, 67, 72))
    for i, ch in enumerate(chords):
        for j, n in enumerate(ch):
            put(saw(n, step * 1.05, 0.005, 0.07, 5), 0.05 + i * step, 0.20, -0.6 + 0.3 * j, 0.25)
            put(chime(n + 12, 0.6), 0.05 + i * step, 0.10, 0.6 - 0.3 * j, 0.4)
        put(taiko(0.35, 70), 0.05 + i * step, 0.30, 0, 0.1)
    for i, n in enumerate((76, 77, 79, 79, 81, 79, 83)):             # the lead climbs to the last chord
        at = 0.05 + (0, 1, 2, 3, 4, 6, 7)[i] * step / 2
        put(saw(n, step * (0.55 if i != 4 else 1.0), 0.008, 0.06, 8, 3, 0.003), at, 0.20, 0, 0.35)
    hit = 0.05 + 4 * step
    put(air(0.6, True), hit - 0.6, 0.06, 0, 0.3)
    for j, n in enumerate((48, 55, 60, 64, 67, 74)):                 # C add9
        put(saw(n, 1.9, 0.006, 1.5, 5), hit, 0.22, -0.7 + 0.28 * j, 0.5)
    put(saw(84, 1.7, 0.008, 1.4, 8, 3, 0.003), hit, 0.20, 0, 0.5)
    for j, n in enumerate((72, 79, 84, 88, 91)):
        put(chime(n, 1.8), hit + 0.05 * j, 0.20, -0.5 + 0.25 * j, 0.6)
    put(taiko(), hit, 0.6, 0, 0.3)
    put(air(1.5), hit, 0.09, 0, 0.4)
    glitter(hit + 0.3, 10, 0.8)


def main():
    styles = {"sparkle": sparkle, "koto": koto, "opening": opening}
    if len(sys.argv) != 3 or sys.argv[1] not in styles:
        sys.exit(__doc__)
    styles[sys.argv[1]]()
    # a bright hall: the send, convolved with decaying noise
    n = int(1.6 * RATE)
    room = rng.normal(size=(n, 2)) * np.exp(-np.arange(n) / RATE * 4.6)[:, None]
    room /= np.sqrt((room ** 2).sum(axis=0))
    size = 2 ** int(np.ceil(np.log2(N + n)))
    wet = np.fft.irfft(np.fft.rfft(send, size, axis=0) * np.fft.rfft(room, size, axis=0), size, axis=0)[:N]
    out = dry + 0.8 * wet
    t = np.arange(N) / RATE
    out *= np.clip((LEN - t) / 0.7, 0, 1)[:, None]
    out = np.tanh(out / np.abs(out).max() * 1.4)                     # glue, and tames the hits
    out *= 10 ** (-9 / 20) / np.abs(out).max()                       # peaks at -9 dB
    with wave.open(sys.argv[2], "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((out * 32767).astype("<i2").tobytes())


if __name__ == "__main__":
    main()
