#!/usr/bin/env python3
"""Renders the legacy launcher PNGs (pre-Android 8). The adaptive icon itself is vector XML in
app/android/app/src/main/res; both share the geometry below (108x108 viewport)."""
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw

RES = Path(__file__).resolve().parent.parent / "app/android/app/src/main/res"
TOP, BOTTOM = (0x2B, 0x2F, 0x8F), (0x0F, 0xB5, 0xAE)  # indigo -> teal, diagonal
SS = 4  # supersampling


def gradient(size):
    img = Image.new("RGB", (size, size))
    px = img.load()
    for y in range(size):
        for x in range(size):
            t = (x + y) / (2 * (size - 1))
            px[x, y] = tuple(round(a + (b - a) * t) for a, b in zip(TOP, BOTTOM))
    return img


def arc(cx, cy, r, a0, a1, n=48):
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)),
             cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def render(size, rounded):
    big = size * SS
    img = gradient(big)
    d = ImageDraw.Draw(img, "RGBA")
    k = big / 80.0  # the visible 72dp (+margin) of the 108 viewport fills the icon

    def P(p):
        return ((p[0] - 14) * k, (p[1] - 14) * k)

    def stroke(points, width, color):
        pts = [P(p) for p in points]
        w = width * k
        d.line(pts, fill=color, width=round(w), joint="curve")
        for x, y in (pts[0], pts[-1]):
            d.ellipse([x - w / 2, y - w / 2, x + w / 2, y + w / 2], fill=color)

    white = (255, 255, 255, 255)
    # capsule
    x0, y0 = P((46, 28))
    x1, y1 = P((62, 62))
    d.rounded_rectangle([x0, y0, x1, y1], radius=8 * k, fill=white)
    stroke(arc(54, 52, 14, 0, 180), 3.5, white)  # holder (lower half circle)
    stroke([(54, 66), (54, 72)], 3.5, white)
    stroke([(46, 72), (62, 72)], 3.5, white)
    # sound waves: same arcs as the vector (radius 26, chord 22)
    half = math.degrees(math.asin(11 / 26))
    stroke(arc(52.9, 51, 26, -half, half), 3.2, white)
    stroke(arc(55.1, 51, 26, 180 - half, 180 + half), 3.2, white)
    img = img.resize((size, size), Image.LANCZOS).convert("RGBA")
    if rounded == "circle":
        mask = Image.new("L", (big, big), 0)
        ImageDraw.Draw(mask).ellipse([0, 0, big - 1, big - 1], fill=255)
        img.putalpha(mask.resize((size, size), Image.LANCZOS))
    else:
        mask = Image.new("L", (big, big), 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, big - 1, big - 1], radius=big * 0.22, fill=255)
        img.putalpha(mask.resize((size, size), Image.LANCZOS))
    return img


if __name__ == "__main__":
    for density, px in (("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)):
        out = RES / f"mipmap-{density}"
        out.mkdir(parents=True, exist_ok=True)
        render(px, "square").save(out / "ic_launcher.png")
        render(px, "circle").save(out / "ic_launcher_round.png")
    render(512, "square").save(Path(sys.argv[1]) if len(sys.argv) > 1 else RES.parent / "ic_launcher-playstore.png")
    print("ok")
