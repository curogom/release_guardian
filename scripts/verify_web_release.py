#!/usr/bin/env python3
"""Check the Flutter release assets and set the published social preview URL."""

import argparse
from html import escape
from html.parser import HTMLParser
import json
from pathlib import Path
import struct
from urllib.parse import urljoin, urlsplit


class ReleaseHead(HTMLParser):
    def __init__(self):
        super().__init__()
        self.base = None
        self.meta = {}

    def handle_starttag(self, tag, attributes):
        attrs = dict(attributes)
        if tag == "base":
            self.base = attrs.get("href")
        elif tag == "meta" and "content" in attrs:
            self.meta[attrs.get("property", attrs.get("name"))] = attrs["content"]


def png_size(path):
    header = path.read_bytes()[:24]
    if header[:16] != b"\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR":
        raise ValueError(f"Invalid PNG: {path}")
    return struct.unpack(">II", header[16:24])


def verify(build, base_path, site_url):
    source = build / "index.html"
    html = source.read_text()
    head = ReleaseHead()
    head.feed(html)
    if head.base != base_path or not base_path.startswith("/") or not base_path.endswith("/"):
        raise ValueError(f"Unexpected web base path: {head.base}")
    if "viewport-fit=cover" not in head.meta.get("viewport", ""):
        raise ValueError("Missing viewport-fit=cover")
    for name in ("og:type", "og:title", "og:description", "og:image", "og:locale"):
        if not head.meta.get(name):
            raise ValueError(f"Missing {name}")

    manifest = json.loads((build / "manifest.json").read_text())
    if manifest["start_url"] != "./" or manifest["scope"] != "./":
        raise ValueError("Manifest must stay relative to the deployed path")
    sizes = {(icon.get("purpose", "any"), icon["sizes"]) for icon in manifest["icons"]}
    if sizes != {(purpose, size) for purpose in ("any", "maskable") for size in ("192x192", "512x512")}:
        raise ValueError("Missing a standard or maskable icon size")
    for icon in manifest["icons"]:
        expected = tuple(map(int, icon["sizes"].split("x")))
        if png_size(build / icon["src"]) != expected:
            raise ValueError(f"Wrong dimensions for {icon['src']}")
    if png_size(build / "favicon.png") != (64, 64):
        raise ValueError("Wrong favicon dimensions")
    for path in (
        "flutter_bootstrap.js",
        "main.dart.js",
        "version.json",
        "assets/assets/audio/uplink.m4a",
        "assets/assets/audio/launch.wav",
        "assets/assets/audio/launchReview.wav",
        "assets/assets/audio/launchSandbox.wav",
        "assets/assets/audio/wave.wav",
        "assets/assets/fonts/Pretendard-Regular.ttf",
        "assets/assets/fonts/Pretendard-Bold.ttf",
    ):
        if not (build / path).is_file():
            raise ValueError(f"Missing web asset: {path}")

    if site_url:
        parsed = urlsplit(site_url)
        if parsed.scheme != "https" or not parsed.netloc or parsed.query or parsed.fragment:
            raise ValueError("Expected the HTTPS base URL returned by Pages")
        origin = site_url.rstrip("/") + "/"
        preview = urljoin(origin, "icons/Icon-512.png")
        html = html.replace(f'content="{escape(head.meta["og:image"])}"', f'content="{escape(preview)}"', 1)
        source.write_text(html)
    print(f"Verified web release metadata and assets at {base_path}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("build", type=Path)
    parser.add_argument("base_path")
    parser.add_argument("--site-url")
    args = parser.parse_args()
    verify(args.build, args.base_path, args.site_url)
