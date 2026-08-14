#!/usr/bin/env python3
"""Art pipeline: post-processes AI-generated pixel art into game assets.
- Background keying (AI output is RGB, we need transparency)
- Frame extraction from sprite sheets (column detection + normalization)
- Tile atlas assembly (consistent per-theme tilesets)
- Prop tinting for theme consistency

All game assets are written under assets/sprites/ and assets/backgrounds/.
"""

import os
import sys
from collections import Counter

from PIL import Image, ImageChops, ImageOps, ImageFilter

ROOT = os.path.join(os.path.dirname(__file__), "..")
RAW = os.path.join(ROOT, "tools", "raw")
SPR = os.path.join(ROOT, "assets", "sprites")
BG = os.path.join(ROOT, "assets", "backgrounds")

ALPHA_THRESHOLD = 140


# ------------------------------------------------------------------ helpers
def open_rgba(path):
    im = Image.open(path).convert("RGBA")
    return im


def key_out_background(im, tolerance=46):
    """If the image has no real alpha, derive alpha from the border background color."""
    if im.mode != "RGBA":
        im = im.convert("RGBA")
    a = im.getchannel("A")
    if a.getextrema()[0] > 128:
        return im  # already has transparency
    # Sample border pixels to estimate background color.
    w, h = im.size
    border = []
    for x in range(w):
        border.append(im.getpixel((x, 0)))
        border.append(im.getpixel((x, h - 1)))
    for y in range(h):
        border.append(im.getpixel((0, y)))
        border.append(im.getpixel((w - 1, y)))
    bg = tuple(sum(c[i] for c in border) // len(border) for i in range(3))
    px = im.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a0 = px[x, y]
            if abs(r - bg[0]) <= tolerance and abs(g - bg[1]) <= tolerance and abs(b - bg[2]) <= tolerance:
                px[x, y] = (r, g, b, 0)
    return im


def content_columns(im, min_px=3):
    """Returns list of (start, end) runs of columns containing content."""
    a = im.getchannel("A")
    w, h = im.size
    px = a.load()
    counts = [sum(1 for y in range(h) if px[x, y] > 128) for x in range(w)]
    runs = []
    in_run = False
    for x, c in enumerate(counts):
        if c > min_px and not in_run:
            start = x
            in_run = True
        elif c <= min_px and in_run:
            runs.append((start, x - 1))
            in_run = False
    if in_run:
        runs.append((start, w - 1))
    return runs


def content_rows(im, min_px=3):
    a = im.getchannel("A")
    w, h = im.size
    px = a.load()
    counts = [sum(1 for x in range(w) if px[x, y] > 128) for y in range(h)]
    runs = []
    in_run = False
    for y, c in enumerate(counts):
        if c > min_px and not in_run:
            start = y
            in_run = True
        elif c <= min_px and in_run:
            runs.append((start, y - 1))
            in_run = False
    if in_run:
        runs.append((start, h - 1))
    return runs


def trim(im):
    return im.crop(im.getchannel("A").getbbox())


def normalize_frame(im, target_w, target_h, align="bottom", padding=1):
    """Crop + resize (nearest) + center into a target canvas, keeping aspect.
    align: 'bottom' keeps the sprite's feet at the bottom edge.
    """
    trimmed = trim(im)
    if trimmed.size[0] == 0 or trimmed.size[1] == 0:
        return Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    # scale so it fits target with padding, preserving aspect
    scale = min((target_w - 2 * padding) / trimmed.size[0],
                (target_h - 2 * padding) / trimmed.size[1])
    scale = min(scale, 1.0)
    nw = max(1, int(trimmed.size[0] * scale))
    nh = max(1, int(trimmed.size[1] * scale))
    resized = trimmed.resize((nw, nh), Image.NEAREST)
    canvas = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    x = (target_w - nw) // 2
    y = target_h - nh if align == "bottom" else (target_h - nh) // 2
    canvas.paste(resized, (x, y), resized)
    return canvas


def quantize_palette(im, colors=32):
    return im.quantize(colors=colors, method=Image.MEDIANCUT).convert("RGBA")


def save(im, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path, optimize=True)
    print("  ->", os.path.relpath(path, ROOT))


# ------------------------------------------------------------------ sheets
def extract_sheet(path, out_dir, target_w, target_h, align="bottom", bg_key=True,
                  frame_split="columns", quantize=True, out_prefix=""):
    """Split a sprite sheet into frames and save normalized PNGs.
    Returns list of output paths."""
    im = open_rgba(path)
    if bg_key:
        im = key_out_background(im)
    if quantize:
        im = quantize_palette(im, 48)
    if frame_split == "columns":
        runs = content_columns(im)
    else:
        runs = content_rows(im)
    if not runs:
        print(f"  !! no content found in {path}")
        return []
    # merge runs that are very close (gaps < 6 px) — frame spacing
    merged = []
    for r in runs:
        if merged and r[0] - merged[-1][1] <= 6:
            merged[-1] = (merged[-1][0], r[1])
        else:
            merged.append(list(r))
    out_paths = []
    os.makedirs(out_dir, exist_ok=True)
    for i, (x0, x1) in enumerate(merged):
        if frame_split == "columns":
            frame = im.crop((x0, 0, x1 + 1, im.size[1]))
        else:
            frame = im.crop((0, x0, im.size[0], x1 + 1))
        norm = normalize_frame(frame, target_w, target_h, align)
        p = os.path.join(out_dir, f"{out_prefix}{i}.png")
        save(norm, p)
        out_paths.append(p)
    return out_paths


# ------------------------------------------------------------------ atlas
def build_tile_atlas(theme, top_path, fill_path, extra_paths=None, brick_from_fill=True):
    """Build a consistent 8x8 tile atlas (256x256, 32px tiles) from AI art.
    Layout: row0 ground variants (derived from top+fill), row1 platforms,
    row2 solid props, rows 3+ decoration (optional extras).
    """
    T = 32
    canvas = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    top = normalize_frame(key_out_background(open_rgba(top_path)), T, T, align="bottom")
    fill = normalize_frame(key_out_background(open_rgba(fill_path)), T, T, align="bottom")

    def paste(cx, cy, im):
        canvas.paste(im, (cx * T, cy * T), im)

    # Row 0: ground
    paste(0, 0, fill)
    paste(1, 0, top)
    paste(2, 0, top)   # top-left corner: same top (corner blending handled in-game)
    paste(3, 0, top)   # top-right corner
    paste(4, 0, ImageOps.flip(top))    # side-left (flip)
    paste(5, 0, ImageOps.flip(top))    # side-right
    # Row 1: platforms (top strip over fill, with 12px lip)
    plat = fill.copy()
    plat.paste(top, (0, 0), top)
    paste(0, 1, plat)
    plat_l = plat.copy()
    plat_l.paste(top, (0, 0), top)
    paste(1, 1, plat_l)
    plat_r = plat.copy()
    plat_r.paste(top, (0, 0), top)
    paste(2, 1, plat_r)
    # Row 2: brick / pillar / wall
    if brick_from_fill:
        brick = _make_brick(fill)
        paste(0, 2, brick)
        pillar = _make_pillar(fill)
        paste(1, 2, pillar)
        wall = _make_wall(fill)
        paste(2, 2, wall)
    # Optional extra decoration tiles (row 3+)
    if extra_paths:
        for i, p in enumerate(extra_paths[:6]):
            try:
                ex = normalize_frame(key_out_background(open_rgba(p)), T, T, align="bottom")
                paste(i, 3, ex)
            except Exception:
                pass
    return canvas


def _make_brick(fill):
    im = fill.copy()
    px = im.load()
    w, h = im.size
    dark = _darken(px, w, h, 0.8)
    # simple brick mortar lines
    for x in range(0, w, 16):
        _vline(px, x, 0, h, dark)
    for y in range(0, h, 16):
        _hline(px, 0, w, y, dark)
        _hline(px, 0, w // 2, y + 8, dark)
        _hline(px, w // 2, w, y + 8, dark)
    return im


def _make_pillar(fill):
    im = fill.copy()
    px = im.load()
    w, h = im.size
    edge = _darken(px, w, h, 0.7)
    for y in range(h):
        for x in range(w):
            if x < 3 or x >= w - 3:
                px[x, y] = edge(x, y)
    return im


def _make_wall(fill):
    im = fill.copy()
    px = im.load()
    w, h = im.size
    dark = _darken(px, w, h, 0.75)
    for y in range(0, h, 16):
        _hline(px, 0, w, y, dark)
    for x in range(0, w, 16):
        _vline(px, x, 0, h, dark)
    return im


def _darken(px, w, h, factor):
    def f(x, y):
        r, g, b, a = px[x, y]
        return (int(r * factor), int(g * factor), int(b * factor), a)
    return f


def _vline(px, x, y0, y1, color):
    for y in range(y0, y1):
        px[x, y] = color(x, y)


def _hline(px, x0, x1, y, color):
    for x in range(x0, x1):
        px[x, y] = color(x, y)


# ------------------------------------------------------------------ tinting
def tint(im, color, strength=0.55):
    """Tint an RGBA image toward a color while keeping alpha."""
    overlay = Image.new("RGBA", im.size, color + (255,))
    blended = ImageChops.blend(im, overlay, strength)
    blended.putalpha(im.getchannel("A"))
    return blended


# ------------------------------------------------------------------ main
def main():
    what = sys.argv[1] if len(sys.argv) > 1 else "all"
    if what in ("all", "player"):
        print("player frames")
        extract_sheet(os.path.join(RAW, "player_sheet.png"),
                      os.path.join(SPR, "player"), 32, 48, align="bottom")
    if what in ("all", "enemies"):
        for name, tw, th in [("walker", 32, 32), ("flyer", 32, 32)]:
            print(name)
            extract_sheet(os.path.join(RAW, f"{name}_sheet.png"),
                          os.path.join(SPR, "enemies", name), tw, th, align="bottom")
    if what in ("all", "tiles"):
        pass
    print("done")


if __name__ == "__main__":
    main()
