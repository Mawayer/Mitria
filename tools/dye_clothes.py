"""Dyes the hero's painting for each class: tex/hero_guardian.png, hero_maiden.png and hero_novice.png from tools/art/hero_body.png.
Run from the project folder: python tools/dye_clothes.py   (needs numpy and Pillow).
Each part of him (coat, trims, scarf, trousers, boots, belt, hair, eyes) is found by its place and colour, and gets two
new colours: one for its shadows and one for its lights. The folds and the drawing stay."""
import numpy as np
from PIL import Image, ImageFilter

SRC = "tools/art/hero_body.png"
CLASSES = {
    "novice": {"coat": ("a58c62", "f3e6c6"), "trim": ("4a6a84", "8fb4c8"), "scarf": ("4d7a5a", "a8d49a"), "legs": ("4e4a44", "a39a86"),
               "boots": ("4a3424", "a07a50"), "belt": ("5a4a34", "c8ac78"), "hair": ("4a2c1c", "a8683a"), "eyes": ("3a4a2c", "a8c47c")},
    "guardian": {"coat": ("2a3a66", "6f8fc8"), "trim": ("b57a18", "ffd05a"), "scarf": ("a86a10", "ffc640"), "legs": ("23262f", "565d70"),
                 "boots": ("2c2f3a", "8b93a6"), "belt": ("5a3518", "e0a94a"), "hair": ("5a2412", "d0733a"), "eyes": ("1c3f66", "7cc4f0")},
    "maiden": {"coat": ("4f9a70", "c4efb8"), "trim": ("d8b98a", "fff6dc"), "scarf": ("c9566c", "ffb0ba"), "legs": ("7a5c48", "e6cfae"),
               "boots": ("5a3a26", "b98456"), "belt": ("7a4a2c", "e8b878"), "hair": ("a8692a", "ffdf94"), "eyes": ("1f6a3a", "8fe08a")},
}


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float) / 255


im = np.asarray(Image.open(SRC).convert("RGB"), float) / 255
n = im.shape[0]
y, x = np.mgrid[0:n, 0:n] * 1024 / n
top, low = im.max(2), im.min(2)
sat = np.where(top > 0, (top - low) / np.maximum(top, 1e-6), 0)
r, g, b = im[..., 0], im[..., 1], im[..., 2]
d = np.maximum(top - low, 1e-6)
hue = np.where(top == r, ((g - b) / d) % 6, np.where(top == g, (b - r) / d + 2, (r - g) / d + 4)) * 60

parts = {}
face = (x > 640) & (y < 340)
parts["scarf"] = ((x > 632) & (y > 255) & (y < 662) & (hue > 330) | (x > 632) & (y > 255) & (y < 662) & (hue < 14)) & (sat > 0.45) | (y < 46) & (x < 640) & ((hue > 335) | (hue < 12)) & (sat > 0.5)
embroidery = (x > 800) & (y > 500) & (y < 650) & (sat < 0.45)
parts["scarf"] &= ~embroidery
parts["legs"] = (x > 336) & (x < 637) & (y > 417) & (y < 597)
parts["boots"] = (x > 333) & (x < 640) & (y >= 597) & (y < 772)
parts["belt"] = (x < 634) & (y > 340) & (y < 396)
parts["trim"] = (x < 640) & (y < 628) & (hue > 195) & (hue < 250) & (sat > 0.38) & ~parts["legs"]
patch = (x > 100) & (x < 201) & (y > 46) & (y < 169) | (x > 432) & (x < 531) & (y > 46) & (y < 169)
skin = (hue > 8) & (hue < 34) & (sat > 0.18) & (top > 0.72)
parts["coat"] = (x < 640) & (y < 584) & ~parts["belt"] & ~parts["legs"] & ~parts["trim"] & ~parts["scarf"] & ~patch
cool = (hue > 195) & (hue < 265) & (sat < 0.42) & (top > 0.45)
parts["hair"] = (cool | (sat < 0.10) & (top > 0.6)) & ((y > 655) | patch | face & ((y < 125) & ((x < 760) | (x > 925)) | (y > 66) & (y < 98)) | (x > 232) & (x < 336) & (y > 624)) & ~parts["boots"] & ~skin
parts["eyes"] = face & (y > 108) & (y < 188) & (hue > 14) & (hue < 52) & (sat > 0.55) & (((x > 752) & (x < 806)) | ((x > 858) & (x < 912)))

for name, dyes in CLASSES.items():
    out = im.copy()
    for part, (dark, light) in dyes.items():
        m = parts[part]
        v = im[m] @ np.array([0.30, 0.55, 0.15])
        a, z = np.percentile(v, 3), np.percentile(v, 97)
        k = np.clip((v - a) / max(z - a, 1e-6), 0, 1)[:, None] ** (0.8 if part != "eyes" else 1.0)
        out[m] = rgb(dark) * (1 - k) + rgb(light) * k
        soft = np.asarray(Image.fromarray((m * 255).astype("u1")).filter(ImageFilter.GaussianBlur(0.6)), float)[..., None] / 255
        out = np.where(m[..., None], out * soft + im * (1 - soft) * 0.4 + out * (1 - soft) * 0.6, out)
    Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype("u1")).save("tex/hero_%s.png" % name)
    print(name, {p: int(m.sum()) for p, m in parts.items()})
