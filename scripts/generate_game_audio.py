#!/usr/bin/env python3
"""Synthesize Release Guardian's campus loop and cues using the standard library."""

import argparse
from array import array
from math import exp, pi, sin
from pathlib import Path
from random import Random
import shutil
import subprocess
from sys import byteorder
import tempfile
import wave

RATE = 24000
OUT = Path(__file__).resolve().parents[1] / "assets" / "audio"
TAU = 2 * pi
VOICES = {
    "felt": ((1, .79), (2, .15), (3, .06)),
    "marimba": ((1, .82), (3.99, .12), (9.02, .06)),
    "bass": ((1, .78), (2, .17), (3, .05)),
    "glass": ((1, .74), (2.01, .13), (3.12, .09), (5.43, .04)),
    "wood": ((1, .64), (2.38, .22), (4.12, .14)),
}


def wav(name, samples, peak):
    gain = peak / max(.001, max(map(abs, samples)))
    pcm = array("h", (round(sample * gain * 32767) for sample in samples))
    if byteorder != "little":
        pcm.byteswap()
    with wave.open(str(OUT / f"{name}.wav"), "wb") as output:
        output.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        output.writeframes(pcm.tobytes())


def tone(
    dst, start, duration, frequency, volume, voice="felt", sweep=0.0,
    noise=0.0, decay=3.1, *, wrap=False,
):
    first = round(start * RATE)
    rng = Random(first + round(frequency * 4))
    filtered = 0.0
    frames = round(duration * RATE)
    attack = .016 if voice == "felt" else .004
    release = min(.075, duration * .32)
    harmonics = VOICES[voice]
    for index in range(frames):
        out = first + index
        if out >= len(dst) and not wrap:
            break
        time = index / RATE
        u = time / duration
        fade_in = sin(pi * min(1, time / attack) / 2) ** 2
        fade_out = sin(pi * min(1, (duration - time) / release) / 2) ** 2
        envelope = fade_in * fade_out * exp(-decay * u)
        phase = TAU * (frequency * time + sweep * time * u / 2)
        sound = 0.0
        brightness = 1 - .72 * u
        for partial, weight in harmonics:
            sound += weight * sin(partial * phase) * (1 if partial == 1 else brightness)
        if noise:
            filtered = .65 * filtered + .35 * rng.uniform(-1, 1)
            sound = (1 - noise) * sound + noise * filtered * 1.8
        dst[out % len(dst)] += volume * envelope * sound


def hz(note):
    return 440 * 2 ** ((note - 69) / 12)


def cue(name, duration, *notes):
    dst = [0.0] * round(duration * RATE)
    for note in notes:
        tone(dst, *note)
    wav(name, dst, .68 if name in ("breach", "victory", "defeat") else .55)


def music():
    beat = .625  # 96 BPM
    bars = (
        (48, (60, 64, 67, 74), (76, 74, None, 72)),
        (45, (57, 60, 64, 67), (None, 72, 76, 79)),
        (50, (57, 60, 65, 69), (77, None, 74, 72)),
        (43, (59, 62, 67, 76), (71, 74, None, 76)),
        (48, (60, 64, 67, 74), (76, None, 79, 81)),
        (52, (59, 62, 67, 71), (79, 76, None, 74)),
        (41, (57, 60, 65, 76), (72, None, 76, 77)),
        (43, (59, 62, 65, 69), (74, 72, 71, None)),
        (45, (57, 60, 64, 71), (72, 76, None, 79)),
        (41, (57, 60, 65, 67), (81, None, 79, 77)),
        (50, (57, 60, 65, 69), (77, 76, None, 74)),
        (43, (59, 62, 67, 69), (71, 74, 76, None)),
    )
    dst = [0.0] * round(len(bars) * 4 * beat * RATE)
    for index, (root, chord, melody) in enumerate(bars):
        start = index * 4 * beat
        for offset, duration, volume in ((0, 1.55, .108), (2.5, .80, .077)):
            for voice, note in enumerate(chord):
                tone(dst, start + offset * beat + voice * .010, duration,
                     hz(note), volume / len(chord), "felt", decay=1.5, wrap=True)
        for offset, note, volume in ((0, root - 12, .19),
                                      (1.5, root - 12, .13),
                                      (2.5, root - 5, .115)):
            tone(dst, start + offset * beat, .33, hz(note), volume, "bass",
                 decay=2.35, wrap=True)
        for offset, note in zip((.5, 1.25, 2.0, 3.25), melody):
            if note is not None:
                tone(dst, start + offset * beat, .36, hz(note),
                     .115 if offset == .5 else .084, "marimba", decay=2.7, wrap=True)
        for offset in (0, 2):
            tone(dst, start + offset * beat, .145, 112, .095, "bass",
                 sweep=-55, noise=.12, wrap=True)
        for offset in (1, 3):
            tone(dst, start + offset * beat, .095, 412, .062, "wood",
                 sweep=-120, noise=.36, wrap=True)
        for offset in (.75, 2.75, 3.5):
            tone(dst, start + offset * beat, .061, 1600, .027, "wood",
                 sweep=-350, noise=.77, wrap=True)
        if index in (3, 7, 11):
            tone(dst, start + 3.65 * beat, .45, hz(chord[-1] + 12),
                 .052, "glass", decay=2.0, wrap=True)
    m4a("uplink", dst, .51)


def m4a(name, samples, peak):
    gain = peak / max(.001, max(map(abs, samples)))
    pcm = array("h", (round(sample * gain * 32767) for sample in samples))
    if byteorder != "little":
        pcm.byteswap()
    target = OUT / f"{name}.m4a"
    legacy_wav = OUT / f"{name}.wav"
    with tempfile.TemporaryDirectory() as tmp:
        raw = Path(tmp) / f"{name}.wav"
        with wave.open(str(raw), "wb") as output:
            output.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
            output.writeframes(pcm.tobytes())
        if shutil.which("ffmpeg"):
            subprocess.run(
                [
                    "ffmpeg", "-y", "-v", "error", "-i", str(raw),
                    "-c:a", "aac", "-b:a", "64k", "-movflags", "+faststart",
                    str(target),
                ],
                check=True,
            )
        elif shutil.which("afconvert"):
            subprocess.run(
                ["afconvert", "-f", "m4af", "-d", "aac", str(raw), str(target)],
                check=True,
            )
        else:
            raise RuntimeError("ffmpeg or afconvert is required to encode uplink.m4a")
    if legacy_wav.exists():
        legacy_wav.unlink()


def phase_a_cues():
    cue("launchReview", .125, (0, .09, 1030, .34, "glass", 180),
        (.035, .08, 630, .19, "marimba", -240))
    cue("launchSandbox", .18, (0, .17, 248, .43, "bass", -110, .10),
        (.021, .11, 498, .22, "wood", -175, .18))
    cue("wave", .77, (0, .22, hz(69), .36, "marimba"),
        (.105, .24, hz(74), .31, "glass"),
        (.22, .31, hz(77), .27, "glass"),
        (.37, .38, hz(81), .30, "glass"),
        (.37, .38, hz(74), .18, "felt"))


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    cue("select", .10, (0, .086, 915, .24, "wood", 165))
    cue("deploy", .27, (0, .15, 360, .36, "wood", -95, .17),
        (.065, .18, 784, .28, "marimba", 45))
    cue("swap", .26, (0, .115, 675, .32, "wood", -250, .19),
        (.077, .15, 886, .29, "felt", 125))
    cue("upgrade", .33, (0, .15, hz(72), .32, "marimba"),
        (.072, .17, hz(76), .28, "marimba"),
        (.145, .18, hz(81), .24, "glass"))
    cue("hotfix", .37, (0, .25, 452, .38, "felt", 510, .22),
        (.12, .24, 335, .35, "glass", -36))
    cue("launch", .10, (0, .097, 590, .38, "wood", -330, .28))
    cue("impact", .15, (0, .13, 285, .34, "wood", -116, .27))
    cue("weak", .23, (0, .11, 820, .32, "wood", -158, .12),
        (.027, .20, 1318, .22, "glass", -116))
    cue("destroy", .38, (0, .16, 230, .45, "wood", -134, .35),
        (.055, .28, 975, .30, "marimba", -450, .19),
        (.105, .23, 1520, .14, "glass", -470))
    cue("breach", .62, (0, .23, 404, .36, "wood", -48, .18),
        (.155, .25, 361, .33, "wood", -44, .09),
        (.31, .28, 292, .31, "felt", -19))
    phase_a_cues()
    cue("victory", .96, (0, .27, hz(72), .39, "marimba"),
        (.14, .30, hz(76), .34, "marimba"), (.27, .35, hz(79), .32, "glass"),
        (.42, .51, hz(84), .29, "glass"), (.42, .51, hz(76), .19, "felt"))
    cue("defeat", .82, (0, .30, hz(69), .33, "felt"),
        (.15, .32, hz(65), .29, "marimba"),
        (.31, .48, hz(62), .30, "felt"),
        (.32, .47, hz(53), .23, "bass"))
    music()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--phase-a-cues-only", action="store_true")
    if parser.parse_args().phase_a_cues_only:
        phase_a_cues()
    else:
        main()
