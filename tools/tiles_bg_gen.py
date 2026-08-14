#!/usr/bin/env python3
"""Procedural tile fills + parallax backgrounds (AI image limit reached).
Assembles the standard 8x8 tile atlas per theme and writes 960x540
parallax layers. Uses AI textures where available (tools/raw)."""

import math
import os
import random
import sys

from PIL import Image, ImageDraw, ImageOps

sys.path.insert(0, os.path.dirname(__file__))
from art_pipeline import key_out_background, normalize_frame, save  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..")
RAW = os.path.join(ROOT, "tools", "raw")
SPR = os.path.join(ROOT, "assets", "sprites")
BG = os.path.join(ROOT, "assets", "backgrounds")

random.seed(20260814)
T = 32


def noisy_tile(base, variance=26, speckles=26, dark=0.75):
    """Procedural stone/dirt texture tile 32x32."""
    im = Image.new("RGB", (T, T), base)
    px = im.load()
    for y in range(T):
        for x in range(T):
            r, g, b = px[x, y]
            n = random.randint(-variance, variance)
            # horizontal strata
            strata = int(6 * math.sin(y * 0.55 + random.randint(0, 3))) if random.random() < 0.6 else 0
            px[x, y] = (max(0, min(255, r + n + strata)),
                        max(0, min(255, g + n + strata)),
                        max(0, min(255, b + n + strata)))
    for _ in range(speckles):
        x, y = random.randint(0, T - 1), random.randint(0, T - 1)
        r, g, b = px[x, y]
        px[x, y] = (int(r * dark), int(g * dark), int(b * dark))
    return im.convert("RGBA")


def derive_fill_from_top(top_path, base_tint=None):
    """AI top tile -> fill: recolor the lower half toward a base tone."""
    im = key_out_background(Image.open(top_path).convert("RGBA"))
    im = normalize_frame(im, T, T, align="bottom")
    if base_tint:
        im = ImageOps.colorize(im.convert("L"), (0, 0, 0), base_tint).convert("RGBA")
    return im


def ai_tile(path):
    if not path or not os.path.exists(path):
        return None
    im = key_out_background(Image.open(path).convert("RGBA"))
    return normalize_frame(im, T, T, align="bottom")


def make_brick(fill):
    im = fill.copy()
    px = im.load()
    for y in range(T):
        for x in range(T):
            r, g, b, a = px[x, y]
            if (x % 16 == 0 and y % 16 != 0) or (y % 16 == 0):
                px[x, y] = (int(r * 0.6), int(g * 0.6), int(b * 0.6), a)
    return im


def make_pillar(fill):
    im = fill.copy()
    px = im.load()
    for y in range(T):
        for x in range(T):
            r, g, b, a = px[x, y]
            if x < 4 or x >= T - 4:
                px[x, y] = (int(r * 0.55), int(g * 0.55), int(b * 0.55), a)
    return im


def make_wall(fill):
    im = fill.copy()
    px = im.load()
    for y in range(T):
        for x in range(T):
            r, g, b, a = px[x, y]
            if y % 16 == 0 or x % 16 == 0:
                px[x, y] = (int(r * 0.55), int(g * 0.55), int(b * 0.55), a)
    return im


def assemble_atlas(theme, top, fill):
    """8x8 atlas: row0 ground variants, row1 platforms, row2 brick/pillar/wall."""
    canvas = Image.new("RGBA", (256, 256), (0, 0, 0, 0))

    def paste(cx, cy, im):
        canvas.paste(im, (cx * T, cy * T), im)

    # row 0
    paste(0, 0, fill)
    paste(1, 0, top)
    paste(2, 0, top)
    paste(3, 0, top)
    paste(4, 0, ImageOps.flip(top))
    paste(5, 0, ImageOps.flip(top))
    # row 1: platforms
    plat = fill.copy()
    plat.paste(top, (0, 0), top)
    paste(0, 1, plat)
    paste(1, 1, plat)
    paste(2, 1, plat)
    # row 2
    paste(0, 2, make_brick(fill))
    paste(1, 2, make_pillar(fill))
    paste(2, 2, make_wall(fill))
    return canvas


THEMES = {
    "grassland": {
        "top": os.path.join(RAW, "tile_grass_top.png"),
        "fill": os.path.join(RAW, "tile_grass_fill.png"),
    },
    "cave": {
        "top": os.path.join(RAW, "tile_cave_top.png"),
        "fill": None,  # procedural
        "fill_proc": (96, 108, 138),
    },
    "foundry": {
        "top": os.path.join(RAW, "tile_foundry_top.png"),
        "fill": None,
        "fill_proc": (70, 66, 78),
    },
    "fortress": {
        "top": None,
        "fill": None,
        "top_proc": (120, 112, 142),
        "fill_proc": (96, 88, 118),
    },
}


def gen_tiles():
    for theme, cfg in THEMES.items():
        top = ai_tile(cfg.get("top"))
        if top is None:
            base = cfg.get("top_proc", cfg["fill_proc"])
            top = noisy_tile(base, variance=18, speckles=18)
            # mossy top edge
            px = top.load()
            for x in range(T):
                for y in range(3):
                    r, g, b, a = px[x, y]
                    px[x, y] = (int(r * 0.8), min(255, int(g * 1.15)), int(b * 0.8), a)
        fill = ai_tile(cfg.get("fill"))
        if fill is None:
            fill = noisy_tile(cfg["fill_proc"], variance=22, speckles=24)
        atlas = assemble_atlas(theme, top, fill)
        save(atlas, f"tiles/tiles_{theme}.png")


# ---------------------------------------------------------------- backgrounds
def _sky_gradient(w, h, top_c, bottom_c):
    im = Image.new("RGB", (w, h))
    px = im.load()
    for y in range(h):
        t = y / h
        r = int(top_c[0] + (bottom_c[0] - top_c[0]) * t)
        g = int(top_c[1] + (bottom_c[1] - top_c[1]) * t)
        b = int(top_c[2] + (bottom_c[2] - top_c[2]) * t)
        for x in range(w):
            px[x, y] = (r, g, b)
    return im


def _hills(draw, w, h, base_y, amp, color, seed):
    rnd = random.Random(seed)
    pts = [(0, h)]
    x = 0
    while x <= w:
        pts.append((x, base_y - rnd.uniform(0, amp)))
        x += rnd.randint(60, 130)
    pts.append((w, h))
    draw.polygon(pts, fill=color)


def _cloud(draw, x, y, s, color):
    for dx, dy, r in [(-s, 0, s), (0, -s * 0.6, s * 0.9), (s, 0, s), (s * 1.6, s * 0.2, s * 0.6)]:
        draw.ellipse([x + dx - r, y + dy - r, x + dx + r, y + dy + r], fill=color)


def _tree(draw, x, base_y, hgt, trunk_c, leaf_c):
    draw.rectangle([x - 2, base_y - hgt // 2, x + 2, base_y], fill=trunk_c)
    for dx, r in [(-hgt * 0.28, hgt * 0.3), (hgt * 0.28, hgt * 0.3), (0, hgt * 0.38)]:
        draw.ellipse([x + dx - r, base_y - hgt - r, x + dx + r, base_y - hgt * 0.5 + r], fill=leaf_c)


def _grass_blades(draw, w, h, color):
    rnd = random.Random(77)
    for _ in range(140):
        x = rnd.randint(0, w)
        bh = rnd.randint(14, 42)
        lean = rnd.randint(-6, 6)
        draw.polygon([(x, h), (x + lean, h - bh), (x + 2, h - bh - 4), (x + 4, h - bh), (x + 6, h)], fill=color)


def _dither(im, strength=6):
    """Add pixel-noise texture so gradients look pixel-art."""
    px = im.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b = px[x, y]
            n = random.randint(-strength, strength)
            px[x, y] = (max(0, min(255, r + n)), max(0, min(255, g + n)), max(0, min(255, b + n)))
    return im


def _pixelate(im, block=4):
    w, h = im.size
    im = im.resize((w // block, h // block), Image.BOX)
    return im.resize((w, h), Image.NEAREST)


def bg_grassland(layer):
    w, h = 960, 540
    if layer == "far":
        im = _sky_gradient(w, h, (120, 190, 240), (190, 225, 245))
        d = ImageDraw.Draw(im)
        _cloud(d, 180, 90, 34, (255, 255, 255))
        _cloud(d, 520, 150, 26, (245, 250, 255))
        _cloud(d, 800, 70, 30, (255, 255, 255))
        d.ellipse([830, 60, 900, 130], fill=(255, 244, 170))
        _hills(d, w, h, 420, 90, (110, 160, 110), 1)
        _hills(d, w, h, 470, 60, (90, 140, 95), 2)
    elif layer == "mid":
        im = _sky_gradient(w, h, (150, 200, 235), (170, 215, 230))
        d = ImageDraw.Draw(im)
        _hills(d, w, h, 420, 80, (96, 140, 92), 3)
        for x in range(60, w, 140):
            _tree(d, x, 430, 90, (110, 80, 50), (70, 130, 75))
        for x in range(110, w, 140):
            _tree(d, x, 460, 70, (110, 80, 50), (80, 145, 85))
    else:
        im = _sky_gradient(w, h, (120, 170, 110), (90, 150, 80))
        d = ImageDraw.Draw(im)
        _hills(d, w, h, 500, 40, (70, 120, 65), 4)
        _grass_blades(d, w, h, (55, 105, 55))
    return _pixelate(_dither(im, 4), 4)


def bg_cave(layer):
    w, h = 960, 540
    if layer == "far":
        im = _sky_gradient(w, h, (24, 22, 48), (40, 36, 70))
        d = ImageDraw.Draw(im)
        # stalactites
        for x in range(40, w, 110):
            ln = random.randint(60, 150)
            d.polygon([(x - 26, 0), (x + 26, 0), (x, ln)], fill=(48, 44, 84))
        # glowing mushrooms
        for _ in range(16):
            x, y = random.randint(40, w - 40), random.randint(240, 500)
            d.ellipse([x - 9, y - 7, x + 9, y + 7], fill=(70, 200, 180))
            d.ellipse([x - 5, y - 4, x + 5, y + 4], fill=(140, 255, 230))
    elif layer == "mid":
        im = _sky_gradient(w, h, (30, 28, 58), (52, 48, 86))
        d = ImageDraw.Draw(im)
        for x in range(0, w, 90):
            d.polygon([(x - 40, 540), (x + 40, 540), (x + 18, 300), (x - 18, 300)], fill=(56, 50, 92))
        for _ in range(10):
            x, y = random.randint(60, w - 60), random.randint(300, 500)
            d.ellipse([x - 6, y - 5, x + 6, y + 5], fill=(50, 170, 160))
    else:
        im = _sky_gradient(w, h, (38, 34, 66), (60, 54, 96))
        d = ImageDraw.Draw(im)
        d.rectangle([0, 430, w, 540], fill=(44, 40, 74))
        for x in range(20, w, 80):
            hgt = random.randint(60, 160)
            d.polygon([(x - 24, 540), (x + 24, 540), (x + 12, 540 - hgt), (x - 12, 540 - hgt)], fill=(52, 46, 84))
        for _ in range(14):
            x, y = random.randint(40, w - 40), random.randint(330, 500)
            d.ellipse([x - 4, y - 4, x + 4, y + 4], fill=(120, 230, 210))
    return _pixelate(_dither(im, 5), 4)


def bg_foundry(layer):
    w, h = 960, 540
    if layer == "far":
        im = _sky_gradient(w, h, (60, 22, 20), (150, 60, 30))
        d = ImageDraw.Draw(im)
        for x in range(60, w, 150):
            _cloud(d, x, random.randint(60, 160), 24, (70, 40, 36))
        d.ellipse([440, 380, 520, 460], fill=(255, 150, 50))  # glow
        d.ellipse([460, 400, 500, 440], fill=(255, 220, 120))
        d.rectangle([0, 470, w, 540], fill=(50, 34, 40))
        for x in range(30, w, 120):
            d.polygon([(x - 26, 540), (x + 26, 540), (x + 10, 470), (x - 10, 470)], fill=(70, 44, 44))
    elif layer == "mid":
        im = _sky_gradient(w, h, (70, 28, 24), (140, 60, 34))
        d = ImageDraw.Draw(im)
        # factory silhouettes
        for x in range(0, w, 160):
            d.rectangle([x, 380, x + 90, 540], fill=(46, 34, 46))
            d.polygon([(x + 20, 380), (x + 45, 330), (x + 70, 380)], fill=(46, 34, 46))
            for gy in range(400, 540, 36):
                d.rectangle([x + 10, gy, x + 18, gy + 12], fill=(255, 140, 50))
        d.rectangle([0, 510, w, 540], fill=(40, 30, 42))
    else:
        im = _sky_gradient(w, h, (60, 26, 22), (110, 48, 30))
        d = ImageDraw.Draw(im)
        d.rectangle([0, 470, w, 540], fill=(38, 28, 38))
        for x in range(0, w, 90):
            d.rectangle([x + 14, 430, x + 22, 540], fill=(58, 44, 50))
            d.rectangle([x, 430, x + 36, 440], fill=(58, 44, 50))
        # ember sparks
        for _ in range(30):
            x, y = random.randint(20, w - 20), random.randint(240, 500)
            d.rectangle([x, y, x + 2, y + 2], fill=(255, 160, 60))
    return _pixelate(_dither(im, 5), 4)


def bg_fortress(layer):
    w, h = 960, 540
    if layer == "far":
        im = _sky_gradient(w, h, (24, 16, 44), (70, 46, 90))
        d = ImageDraw.Draw(im)
        d.ellipse([700, 80, 820, 200], fill=(210, 200, 230))   # moon
        d.ellipse([715, 95, 805, 185], fill=(110, 100, 140))
        for x in range(20, w, 170):
            d.polygon([(x - 30, 470), (x + 30, 470), (x, 320)], fill=(40, 32, 62))
            d.rectangle([x - 8, 250, x + 8, 320], fill=(40, 32, 62))
        d.rectangle([0, 470, w, 540], fill=(34, 28, 54))
    elif layer == "mid":
        im = _sky_gradient(w, h, (30, 22, 52), (80, 56, 100))
        d = ImageDraw.Draw(im)
        for x in range(0, w, 140):
            d.rectangle([x, 400, x + 100, 540], fill=(44, 36, 66))
            for gy in range(380, 540, 24):
                d.rectangle([x + 6, gy, x + 12, gy + 8], fill=(120, 90, 60))
            for b in range(0, 100, 20):
                d.rectangle([x + b, 400, x + b + 10, 412], fill=(44, 36, 66))
        d.rectangle([0, 500, w, 540], fill=(38, 30, 56))
    else:
        im = _sky_gradient(w, h, (36, 26, 58), (90, 62, 104))
        d = ImageDraw.Draw(im)
        d.rectangle([0, 460, w, 540], fill=(42, 34, 62))
        for x in range(0, w, 80):
            d.rectangle([x, 420, x + 44, 540], fill=(50, 42, 72))
            for b in range(0, 44, 11):
                d.rectangle([x + b, 420, x + b + 8, 432], fill=(50, 42, 72))
        # torch glows
        for x in range(30, w, 160):
            d.ellipse([x - 10, 400, x + 10, 420], fill=(255, 160, 60))
    return _pixelate(_dither(im, 5), 4)


BG_GEN = {
    "grassland": bg_grassland,
    "cave": bg_cave,
    "foundry": bg_foundry,
    "fortress": bg_fortress,
}


def gen_backgrounds():
    for theme, fn in BG_GEN.items():
        for layer in ["far", "mid", "near"]:
            path = os.path.join(BG, f"{theme}_{layer}.png")
            # prefer AI assets
            ai_path = os.path.join(RAW, f"bg_{theme}_{layer}.png")
            if layer in ("far", "mid") and os.path.exists(ai_path):
                im = Image.open(ai_path).convert("RGB").resize((960, 540), Image.NEAREST)
            else:
                im = fn(layer)
            os.makedirs(os.path.dirname(path), exist_ok=True)
            im.save(path, optimize=True)
            print("  bg ->", os.path.relpath(path, ROOT))


def main():
    print("tiles:")
    gen_tiles()
    print("backgrounds:")
    gen_backgrounds()
    print("done")


if __name__ == "__main__":
    main()
