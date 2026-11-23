#!/usr/bin/env python3
"""Generate the original Release Guardian sounds using the standard library."""
from array import array
from math import exp, pi, sin
from pathlib import Path
from random import Random
from sys import byteorder
import wave

RATE = 24000
OUT = Path(__file__).resolve().parents[1] / "assets" / "audio"
TAU = 2 * pi


def wav(name, samples):
    pcm = array("h", (round(max(-1, min(1, s)) * 32767) for s in samples))
    if byteorder != "little":
        pcm.byteswap()
    with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
        f.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        f.writeframes(pcm.tobytes())


def tone(dst, start, duration, frequency, volume, sweep=0.0, noise=0.0, decay=4.0):
    first = round(start * RATE)
    rng = Random(first + int(frequency))
    low_noise = 0.0
    for n in range(min(round(duration * RATE), len(dst) - first)):
        t = n / RATE
        u = t / duration
        envelope = min(1, t / .008, (duration - t) / .028) * exp(-decay * u)
        phase = TAU * (frequency * t + sweep * t * u / 2)
        low_noise = .72 * low_noise + .28 * rng.uniform(-1, 1)
        wave_sample = .72 * sin(phase) + .20 * sin(2 * phase) + .08 * sin(3 * phase)
        dst[first + n] += volume * envelope * ((1 - noise) * wave_sample + noise * low_noise * 2)


def hz(note):
    return 440 * 2 ** ((note - 69) / 12)


def cue(name, duration, *notes):
    dst = [0.0] * round(duration * RATE)
    for note in notes:
        tone(dst, *note)
    wav(name, dst)


def music():
    beat = .5
    dst = [0.0] * (RATE * 16)
    for i, (root, third, fifth, upper) in enumerate(
        [(45, 60, 64, 67), (41, 57, 60, 64), (48, 64, 67, 71), (43, 59, 62, 67)] * 2
    ):
        start = i * 4 * beat
        for j, note in enumerate((root + 12, fifth, third, upper, fifth, third, upper, fifth)):
            tone(dst, start + j * beat / 2, .21, hz(note), .137, decay=2.3)
        for j in (0, 2.5):
            tone(dst, start + j * beat, .6, hz(root - 12), .19, decay=2.6)
        for j in (0, 2):
            tone(dst, start + j * beat, .14, 75, .135, -45, .15)
        for j in (.75, 1.75, 2.75, 3.75):
            tone(dst, start + j * beat, .045, 1720, .052, -510, .8)
    wav("uplink", dst)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    cue("select", .10, (0, .10, 880, .30, 480))
    cue("deploy", .27, (0, .20, 260, .52, -70, .15), (.07, .20, 740, .34, 210))
    cue("swap", .26, (0, .12, 560, .49, -330), (.085, .16, 880, .43, 210))
    cue("upgrade", .33, (0, .14, 440, .48), (.075, .15, 660, .42), (.16, .17, 880, .39))
    cue("hotfix", .37, (0, .27, 300, .36, 520, .2), (.09, .28, 140, .39, -35))
    cue("launch", .10, (0, .10, 530, .42, -410, .33))
    cue("impact", .15, (0, .15, 190, .46, -99, .40))
    cue("weak", .23, (0, .20, 1200, .48, -350, .15), (.024, .18, 1540, .24, -210))
    cue("destroy", .38, (0, .29, 125, .66, -88, .52), (.044, .27, 760, .26, -570, .85))
    cue("breach", .62, (0, .31, 220, .60, -50), (.24, .35, 154, .48, -41))
    cue("wave", .55, (0, .18, 440, .43), (.1, .19, 554, .43), (.2, .33, 659, .45))
    cue("victory", .96, (0, .30, 523, .42), (.15, .35, 659, .42), (.30, .38, 784, .40), (.47, .48, 1046, .34))
    cue("defeat", .82, (0, .35, 277, .49), (.14, .41, 207, .47), (.34, .45, 139, .49, -29))
    music()


if __name__ == "__main__":
    main()
