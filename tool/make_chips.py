#!/usr/bin/env python3
"""Turns photos of processors into the tiles of the home page: python3 tool/make_chips.py

Each photo is straightened from the four corners of the package, so that only the processor is
left, and mapped to one palette. Sources and licenses are in tool/chips/CREDITS.md.
"""
from pathlib import Path
from PIL import Image, ImageChops, ImageFilter, ImageOps

ROOT = Path(__file__).resolve().parent.parent
SIZE = 560
# black, shadow, brand purple, brand pink, highlight
PALETTE = [(0, (9, 5, 13)), (70, (44, 14, 58)), (140, (156, 39, 176)), (205, (255, 92, 170)), (255, (255, 232, 246))]
# name -> (photo, corners of the package: top left, top right, bottom right, bottom left)
CHIPS = {
    "x86_64": ("tool/chips/ryzen.jpg", [(28, 68), (914, 66), (920, 950), (42, 960)]),
    "aarch64": ("assets/arm.png", [(364, 258), (1016, 104), (1384, 466), (640, 690)]),
    "apple": ("tool/chips/apple-m1.jpg", [(4, 120), (1244, 120), (1244, 1360), (4, 1360)]),
    "stm32": ("tool/chips/stm32f103.jpg", [(246, 34), (1052, 34), (1056, 838), (246, 838)]),
    "esp32": ("tool/chips/esp32.jpg", [(458, 297), (848, 240), (914, 632), (522, 700)]),
    "riscv": ("assets/risc-v.png", [(397, 66), (684, 190), (518, 448), (219, 303)]),
    "atmega328p": ("assets/atmega.png", [(784, 250), (1100, 250), (1194, 578), (856, 578)]),
}


def coefficients(corners):
    """The 8 numbers of the perspective that maps the output square to the corners."""
    square = [(0, 0), (SIZE, 0), (SIZE, SIZE), (0, SIZE)]
    m = []
    for (x, y), (u, v) in zip(square, corners):
        m.append([x, y, 1, 0, 0, 0, -u * x, -u * y, u])
        m.append([0, 0, 0, x, y, 1, -v * x, -v * y, v])
    for i in range(8):  # Gauss-Jordan
        p = max(range(i, 8), key=lambda r: abs(m[r][i]))
        m[i], m[p] = m[p], m[i]
        m[i] = [a / m[i][i] for a in m[i]]
        for r in range(8):
            if r != i:
                m[r] = [a - m[r][i] * b for a, b in zip(m[r], m[i])]
    return [row[8] for row in m]


def ramp():
    out = []
    for c in range(3):
        for v in range(256):
            (a, ca), (b, cb) = next((p, q) for p, q in zip(PALETTE, PALETTE[1:]) if v <= q[0])
            out.append(round(ca[c] + (cb[c] - ca[c]) * (v - a) / (b - a)))
    return out


for name, (photo, corners) in CHIPS.items():
    img = Image.open(ROOT / photo).convert("L")
    img = img.transform((SIZE, SIZE), Image.Transform.PERSPECTIVE, coefficients(corners), Image.Resampling.BICUBIC)
    # half of the uneven light of the photo goes away; the texture and the text stay
    light = img.filter(ImageFilter.GaussianBlur(SIZE / 5))
    flat = ImageChops.subtract(img, light, 1, 128)
    img = Image.blend(ImageOps.autocontrast(img), ImageOps.autocontrast(flat, cutoff=(1, 1)), 0.6)
    img = ImageOps.autocontrast(img, cutoff=(1, 1))
    # the same average light in every tile
    gamma = 1.0
    for _ in range(40):
        now = sum((i / 255) ** gamma * n for i, n in enumerate(img.histogram())) / SIZE**2
        gamma *= 1.05 if now > 0.36 else 0.95
    img = img.point([round(255 * (i / 255) ** gamma) for i in range(256)])
    Image.merge("RGB", [img] * 3).point(ramp()).save(ROOT / f"assets/chips/{name}.webp", quality=84)
    print(f"{name}: gamma {gamma:.2f}")
