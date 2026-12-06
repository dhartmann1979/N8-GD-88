#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Die N8schicht
"""Numbered callouts on the manual's display screenshots.

    python3 tools/n8_annotate.py

Reads the simulator screenshots in docs/screenshots/firmware and writes display_*.png next to them: the picture with a
margin and a numbered marker beside each part of the display (above it for the status strip). The numbers are the rows of the tables in
docs/anleitung/de/README.md, section 2. Run it again after the screenshots changed.
"""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "docs", "screenshots", "firmware")
M = 64                      # margin around the picture
BG, LINE, DOT, INK = (11, 18, 32), (79, 195, 247), (79, 195, 247), (11, 18, 32)

# (source, output, top, left, right): a top marker is (number, x in the picture), a side marker (number, y, unused)
SHEETS = [
    ("home_gps.png", "display_start.png",
     [(1, 45), (2, 130), (3, 195), (4, 490), (5, 585)],
     [(6, 55, 0), (7, 108, 0), (8, 162, 0), (9, 205, 0), (10, 292, 0), (11, 392, 0), (12, 431, 0), (13, 462, 0)],
     [(14, 55, 0), (15, 400, 0)]),
    ("empfang_ber.png", "display_dmr_ruf.png",
     [(1, 28)],
     [(2, 57, 0), (3, 112, 0), (4, 160, 0), (5, 197, 0), (6, 233, 0), (7, 400, 0), (8, 462, 0)],
     [(9, 400, 0)]),
    ("dual_rx_a.png", "display_zweikanal.png",
     [(1, 28), (2, 240)],
     [(3, 67, 0), (4, 122, 0), (5, 168, 0), (6, 226, 0), (7, 263, 0), (8, 300, 0), (9, 378, 0), (10, 462, 0)],
     [(11, 62, 0), (12, 127, 0), (13, 232, 0), (14, 315, 0)]),
]


def font(size):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "/Library/Fonts/Arial Bold.ttf"):
        if os.path.exists(p):
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def marker(d, f, n, x, y):
    r = 15
    d.ellipse((x - r, y - r, x + r, y + r), fill=DOT)
    t = str(n)
    w = d.textlength(t, font=f)
    d.text((x - w / 2, y - 11), t, font=f, fill=INK)


def sheet(src, out, top, left, right):
    im = Image.open(os.path.join(ROOT, src)).convert("RGB")
    w, h = im.size
    c = Image.new("RGB", (w + 2 * M, h + M + 16), BG)
    c.paste(im, (M, M))
    d = ImageDraw.Draw(c)
    d.rectangle((M - 1, M - 1, M + w, M + h), outline=(40, 60, 90))
    f = font(18)
    for n, x in top:
        d.line((M + x, 40, M + x, M - 3), fill=LINE, width=2)
        marker(d, f, n, M + x, 26)
    for n, y, tx in left:
        d.line((40, M + y, M - 3, M + y), fill=LINE, width=2)
        marker(d, f, n, 26, M + y)
    for n, y, tx in right:
        d.line((M + w + 2, M + y, M + w + 24, M + y), fill=LINE, width=2)
        marker(d, f, n, M + w + 38, M + y)
    c.save(os.path.join(ROOT, out), optimize=True)
    print(out, c.size)


if __name__ == "__main__":
    for s in SHEETS:
        sheet(*s)
