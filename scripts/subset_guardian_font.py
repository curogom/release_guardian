#!/usr/bin/env python3
"""Make two app fonts from the upstream Noto Sans KR variable font.

Usage: python scripts/subset_guardian_font.py /path/to/NotoSansKR.ttf
Requires fonttools. Keep the upstream OFL.txt next to the generated fonts.
"""
from pathlib import Path
import sys

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

ROOT = Path(__file__).resolve().parents[1]


def characters():
    codepoints = set(range(0x20, 0x100))
    codepoints.update(range(0x1100, 0x1200))
    codepoints.update(range(0x3130, 0x3190))
    for file in (ROOT / "lib").rglob("*.dart"):
        codepoints.update(ord(char) for char in file.read_text(encoding="utf-8"))
    return codepoints


def make(source, weight, style):
    font = instantiateVariableFont(TTFont(source), {"wght": weight})
    names = {1: "Guardian KR", 2: style, 3: f"Guardian KR {style} 1.0",
             4: f"Guardian KR {style}", 6: f"GuardianKR-{style}",
             16: "Guardian KR", 17: style}
    table = font["name"]
    for item in table.names:
        if item.nameID in names:
            item.string = names[item.nameID].encode(item.getEncoding())
    font["OS/2"].usWeightClass = weight
    font["OS/2"].fsSelection = (font["OS/2"].fsSelection & ~0x60) | (0x20 if weight >= 700 else 0x40)
    font["head"].macStyle = (font["head"].macStyle & ~1) | (1 if weight >= 700 else 0)
    options = subset.Options()
    options.name_IDs = ["*"]
    sub = subset.Subsetter(options=options)
    sub.populate(unicodes=characters())
    sub.subset(font)
    font.recalcTimestamp = False
    font.save(ROOT / "assets" / "fonts" / f"GuardianKR-{style}.ttf")


if __name__ == "__main__":
    make(sys.argv[1], 400, "Regular")
    make(sys.argv[1], 700, "Bold")
