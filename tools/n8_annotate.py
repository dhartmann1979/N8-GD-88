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
     [(1, 45), (2, 130), (3, 195), (4, 455), (5, 510), (6, 585)],
     [(7, 55, 60), (8, 108, 30), (9, 162, 40), (10, 205, 40), (11, 292, 30), (12, 400, 40), (13, 462, 30)],
     [(14, 55, 600), (15, 400, 615)]),
    ("empfang_ber.png", "display_dmr_ruf.png",
     [(1, 28)],
     [(2, 57, 40), (3, 112, 30), (4, 160, 20), (5, 197, 30), (6, 233, 30), (7, 400, 40), (8, 462, 30)],
     [(9, 400, 600)]),
    ("dual_rx_a.png", "display_zweikanal.png",
     [(1, 28), (2, 240)],
     [(3, 67, 22), (4, 122, 30), (5, 168, 30), (6, 232, 40), (7, 300, 20), (8, 378, 40), (9, 418, 30), (10, 462, 30)],
     [(11, 62, 612), (12, 127, 600), (13, 232, 590), (14, 315, 600)]),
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
