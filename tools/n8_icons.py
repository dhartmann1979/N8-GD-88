#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Die N8schicht
"""Das N8-Zeichen (Mondsichel, drei Sterne, "N8") in der Geometrie des Startbilds der Firmware (core/ui/ui_screens.c,
draw_n8_mark), als Logo und als vollständiges Icon-Set: App-Icons des N8-CPS (Windows .ico, macOS AppIcon, Linux) und
die Icons des Repositorys (docs/icons: favicon.ico, PNG-Größen, apple-touch-icon, site.webmanifest)."""
import json
import os

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BLUE, BG, WHITE = (0x5A, 0xC8, 0xFA, 255), (0x0B, 0x0F, 0x1A, 255), (255, 255, 255, 255)
SS = 4  # Überabtastung für glatte Kanten


def mark(h):
    """Das Zeichen h Pixel hoch auf transparentem Grund, so breit wie nötig"""
    H = h * SS
    t = max(2, H * 16 // 100)
    moon_w, gap, n_w, gap2, e_w = H, H // 6, H * 62 // 100, H // 10, H * 60 // 100
    W = moon_w + gap + n_w + gap2 + e_w
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    r = H / 2
    d.ellipse([0, 0, H - 1, H - 1], fill=BLUE)
    cut = r * 0.82
    cx, cy = r + r * 0.45, r - r * 0.25
    d.ellipse([cx - cut, cy - cut, cx + cut, cy + cut], fill=(0, 0, 0, 0))
    def star(x, y, s):
        d.polygon([(x, y - s), (x + s * 0.28, y - s * 0.28), (x + s, y), (x + s * 0.28, y + s * 0.28), (x, y + s),
                   (x - s * 0.28, y + s * 0.28), (x - s, y), (x - s * 0.28, y - s * 0.28)], fill=BLUE)
    star(H * 0.78, H * 0.12, H * 0.07)
    star(H * 0.98, H * 0.38, H * 0.05)
    star(H * 0.66, H * 0.44, H * 0.05)
    nx = moon_w + gap
    d.rectangle([nx, 0, nx + t - 1, H - 1], fill=WHITE)
    d.rectangle([nx + n_w - t, 0, nx + n_w - 1, H - 1], fill=WHITE)
    d.polygon([(nx, 0), (nx + t * 1.2, 0), (nx + n_w, H - 1), (nx + n_w - t * 1.2, H - 1)], fill=WHITE)
    ex = nx + n_w + gap2
    top_h, top_w = H * 0.5, e_w * 0.9
    tx = ex + (e_w - top_w) / 2
    by = top_h - t
    d.ellipse([ex, by, ex + e_w - 1, H - 1], fill=WHITE)
    d.ellipse([ex + t, by + t, ex + e_w - 1 - t, H - 1 - t], fill=(0, 0, 0, 0))
    d.ellipse([tx, 0, tx + top_w - 1, top_h], fill=WHITE)
    d.ellipse([tx + t, t, tx + top_w - 1 - t, top_h - t], fill=(0, 0, 0, 0))
    return im.resize((W // SS, h), Image.LANCZOS)


def icon(size):
    """Quadratisches App-Icon: Nachtblau mit abgerundeten Ecken, Zeichen zentriert"""
    S = size * SS
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([0, 0, S - 1, S - 1], radius=S * 0.2, fill=BG)
    d.rounded_rectangle([S * 0.04, S * 0.04, S * 0.96, S * 0.96], radius=S * 0.17, outline=(0x5A, 0xC8, 0xFA, 90),
                        width=max(1, S // 64))
    im = im.resize((size, size), Image.LANCZOS)
    m = mark(max(8, int(size * 0.34)))
    if m.width > size * 0.86:
        m = m.resize((int(size * 0.86), int(m.height * size * 0.86 / m.width)), Image.LANCZOS)
    im.alpha_composite(m, ((size - m.width) // 2, (size - m.height) // 2))
    return im


def save(im, *path):
    full = os.path.join(ROOT, *path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    im.save(full)


if __name__ == "__main__":
    save(mark(256), "cps", "assets", "n8_logo.png")
    big = icon(1024)
    save(big, "cps", "assets", "app_icon.png")
    # Windows
    big.save(os.path.join(ROOT, "cps", "windows", "runner", "resources", "app_icon.ico"),
             sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
    # macOS
    mac = os.path.join("cps", "macos", "Runner", "Assets.xcassets", "AppIcon.appiconset")
    for s in (16, 32, 64, 128, 256, 512, 1024):
        save(icon(s), mac, "app_icon_%d.png" % s)
    # Linux (vom Runner geladen, cps/linux/runner/my_application.cc)
    save(icon(256), "cps", "linux", "runner", "resources", "app_icon.png")
    # Repository: Favicon-Set
    for s in (16, 32, 48, 64, 96, 128, 192, 256, 512):
        save(icon(s), "docs", "icons", "icon-%d.png" % s)
    save(icon(180), "docs", "icons", "apple-touch-icon.png")
    icon(256).save(os.path.join(ROOT, "docs", "icons", "favicon.ico"), sizes=[(16, 16), (32, 32), (48, 48), (64, 64)])
    save(mark(128), "docs", "icons", "n8-logo.png")
    with open(os.path.join(ROOT, "docs", "icons", "site.webmanifest"), "w") as f:
        json.dump({"name": "N8-GD-88", "short_name": "N8-GD-88", "theme_color": "#5ac8fa", "background_color": "#0b0f1a",
                   "display": "standalone", "icons": [{"src": "icon-192.png", "sizes": "192x192", "type": "image/png"},
                                                      {"src": "icon-512.png", "sizes": "512x512", "type": "image/png"}]},
                  f, indent=2)
    print("ok")
