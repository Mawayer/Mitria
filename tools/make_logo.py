"""Draws Mitria's name, its icon and its first picture: ui/logo.png, ui/icon.png, ui/splash.png.
Run from the project folder: python tools/make_logo.py   (needs Pillow).
The name is set in the game's own letters, and each i has an umbrella for a dot: a red one and a blue one."""
from math import cos, sin, pi, hypot
from PIL import Image, ImageDraw, ImageFilter, ImageFont

BIG = 4  # everything is drawn this much larger and shrunk, for clean edges
INK, PAPER = (18, 38, 74), (255, 249, 232)
RED, DARK_RED, BLUE, DARK_BLUE, GOLD = (232, 58, 66), (170, 30, 52), (62, 150, 236), (28, 92, 190), (255, 201, 64)


def ellipse_arc(cx, cy, rx, ry, a0, a1, n=48):
    return [(cx + rx * cos(a0 + (a1 - a0) * k / n), cy + ry * sin(a0 + (a1 - a0) * k / n)) for k in range(n + 1)]


def turned(points, at, lean):
    c, s = cos(lean), sin(lean)
    return [(at[0] + x * c - y * s, at[1] + x * s + y * c) for x, y in points]


def line(d, points, wide, col):
    d.line(points, fill=col, width=int(wide), joint="curve")
    for x, y in (points[0], points[-1]):
        d.ellipse([x - wide / 2, y - wide / 2, x + wide / 2, y + wide / 2], fill=col)


def umbrella(im, at, r, light, dark, lean=0.0, edge=0.0, handle=1.0):
    """An open umbrella from the side; `at` is the middle of its rim. `edge` is the width of the ink round it."""
    d = ImageDraw.Draw(im)
    top = r * 0.92
    stick = [(0, -top * 0.9), (0, r * 0.62 * handle)] + ellipse_arc(r * 0.17, r * 0.62 * handle, r * 0.17, r * 0.17, pi, 0, 16)
    spike = [(0, -top * 1.18), (0, -top * 0.9)]
    dome = ellipse_arc(0, 0, r, top, pi, 2 * pi)
    rim = []
    for k in range(4):  # the scallops, from right to left
        x1, x0 = r * (1 - 0.5 * k), r * (1 - 0.5 * (k + 1))
        rim += ellipse_arc((x0 + x1) / 2, 0, (x1 - x0) / 2, r * 0.13, 0, -pi, 14)[0:]
    roof = dome + rim
    if edge > 0:
        line(d, turned(stick, at, lean), r * 0.10 + 2 * edge, INK)
        line(d, turned(spike, at, lean), r * 0.10 + 2 * edge, INK)
        p = turned(roof, at, lean)
        d.polygon(p, fill=INK)
        line(d, p + p[:1], 2 * edge, INK)
    line(d, turned(stick, at, lean), r * 0.10, GOLD)
    line(d, turned(spike, at, lean), r * 0.10, GOLD)
    d.polygon(turned(roof, at, lean), fill=light)
    # every second cloth is darker; the ribs run from the tip to the points of the rim
    def rib(x):
        return [(x * sin(pi / 2 * k / 20), -top * cos(pi / 2 * k / 20)) for k in range(21)]
    for a, b in ((-r, -0.5 * r), (0.0, 0.5 * r)):
        m = (a + b) / 2
        d.polygon(turned(rib(a) + ellipse_arc(m, 0, abs(b - a) / 2, r * 0.13, pi, 2 * pi, 14) + rib(b)[::-1], at, lean), fill=dark)
    # the light on its shoulder
    shine = [(-r * 0.62 * sin(t) - r * 0.10, -top * 0.80 * cos(t)) for t in [0.35 + 0.75 * k / 16 for k in range(17)]]
    line(d, turned(shine, at, lean), r * 0.07, tuple(min(255, int(c + (255 - c) * 0.72)) for c in light))


def soft_shadow(im, blur, down, dark):
    a = im.split()[3].filter(ImageFilter.GaussianBlur(blur))
    s = Image.new("RGBA", im.size, (8, 20, 46, 0))
    s.putalpha(a.point(lambda v: int(v * dark)))
    out = Image.new("RGBA", im.size, (8, 20, 46, 0))
    out.paste(s, (0, down))
    return Image.alpha_composite(out, im)


def logo(height):
    """The name. `height` is the picture's, after shrinking."""
    h = height * BIG
    size = int(h * 0.62)
    font = ImageFont.truetype("ui/Bitter.ttf", size)
    try:
        font.set_variation_by_axes([800])
    except OSError:
        pass
    word = "M\u0131tr\u0131a"
    probe = ImageDraw.Draw(Image.new("L", (8, 8)))
    edge = int(size * 0.052)
    pad = int(size * 0.30)
    wide = int(probe.textlength(word, font=font)) + 2 * pad
    im = Image.new("RGBA", (wide, h), (*INK, 0))
    d = ImageDraw.Draw(im)
    base = int(h * 0.80)
    d.text((pad, base), word, font=font, fill=PAPER, anchor="ls", stroke_width=edge, stroke_fill=INK)
    d.text((pad, base), word, font=font, fill=PAPER, anchor="ls")
    x_height = -probe.textbbox((0, 0), "x", font=font, anchor="ls")[1]
    for i, light, dark, lean in ((1, RED, DARK_RED, -0.20), (4, BLUE, DARK_BLUE, 0.20)):
        x = pad + probe.textlength(word[:i], font=font) + probe.textlength(word[i], font=font) * 0.5
        r = size * 0.205
        umbrella(im, (x, base - x_height - r * 0.62), r, light, dark, lean, edge * 0.8, 0.30)
    im = soft_shadow(im, size * 0.05, int(size * 0.035), 0.55)
    return im.resize((wide // BIG, height), Image.LANCZOS)


def sky(w, h):
    im = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(im)
    a, b = (52, 128, 214), (170, 220, 246)
    for y in range(h):
        k = y / h
        d.line([(0, y), (w, y)], fill=tuple(int(a[i] + (b[i] - a[i]) * k) for i in range(3)))
    return im


def icon(n):
    m = n * BIG
    im = sky(m, m).convert("RGBA")
    rain = Image.new("RGBA", (m, m), (255, 255, 255, 0))
    d = ImageDraw.Draw(rain)
    for x, y in ((0.13, 0.16), (0.33, 0.06), (0.87, 0.18), (0.68, 0.05), (0.07, 0.48), (0.93, 0.52), (0.18, 0.80), (0.83, 0.82)):
        line(d, [(x * m, y * m), ((x - 0.022) * m, (y + 0.085) * m)], m * 0.018, (255, 255, 255, 150))
    im = Image.alpha_composite(im, rain)
    top = Image.new("RGBA", (m, m), (*INK, 0))
    umbrella(top, (m * 0.515, m * 0.545), m * 0.385, RED, DARK_RED, -0.16, m * 0.022)
    im = Image.alpha_composite(im, soft_shadow(top, m * 0.02, int(m * 0.014), 0.5))
    mask = Image.new("L", (m, m), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, m - 1, m - 1], int(m * 0.21), fill=255)
    im.putalpha(mask)
    return im.resize((n, n), Image.LANCZOS)


name = logo(420)
name.save("ui/logo.png")
icon(256).save("ui/icon.png")
first = sky(1600, 900).convert("RGBA")
first.alpha_composite(name, ((1600 - name.width) // 2, 200))
first.convert("RGB").save("ui/splash.png")
print("logo", name.size)
