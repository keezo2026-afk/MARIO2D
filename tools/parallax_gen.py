#!/usr/bin/env python3
"""32-bit style tiled parallax background generator — "emberdusk" theme.

Three seamlessly tileable 960x540 RGBA layers built for Parallax2D
(repeat_size scrolling):

  far  - opaque dusk sky: ordered-dithered gradient, star field, cloud
         streaks. Loops horizontally AND vertically.
  mid  - translucent: warm horizon glow, dark volcanic mountain range
         with glowing craters, ember-lit crests and lava veins, drifting
         ash.
  near - translucent: basalt spires with lava cracks along the bottom,
         foreground ground silhouette, floating ember sparkles.

Style: high-color ("32-bit" era) pixel art — Bayer-ordered dithered
gradients (no banding), rich palette, 2x pixel grid. Everything is drawn
wrap-aware (feature pixels are folded modulo W/H), so the textures tile
perfectly: horizontally on every layer, and vertically for the far sky.

Usage:
    python3 tools/parallax_gen.py

Outputs:
    assets/backgrounds/emberdusk_{far,mid,near}.png
    tools/previews/emberdusk_stacked.png   (in-game layer stack)
    tools/previews/emberdusk_tiled.png     (3x repeat, proves seamless wrap)
"""

import math
import os
import random

from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(__file__), "..")
BG = os.path.join(ROOT, "assets", "backgrounds")
PREVIEW = os.path.join(ROOT, "tools", "previews")

random.seed(20260814)

# Draw at half resolution, then NEAREST-upscale 2x (1 art px = 2 image px).
W, H = 480, 270
UP = 2

# Bayer 4x4 ordered-dither matrix -> threshold in [-0.5, 0.5).
BAYER = [
    [0, 8, 2, 10],
    [12, 4, 14, 6],
    [3, 11, 1, 9],
    [15, 7, 13, 5],
]


def bayer(x: int, y: int) -> float:
    return (BAYER[y % 4][x % 4] + 0.5) / 16.0 - 0.5


def dither_channel(v: float, x: int, y: int) -> int:
    steps = 64
    q = math.floor(v / 255.0 * steps + bayer(x, y) + 0.5)
    q = max(0, min(steps - 1, q))
    return int(q / (steps - 1) * 255)


# ------------------------------------------------------------------ palette
FAR_STOPS = [  # (t, color) — first == last so the sky wraps vertically.
    (0.00, (14, 8, 38)),
    (0.35, (40, 20, 74)),
    (0.55, (110, 36, 84)),
    (0.68, (198, 68, 92)),
    (0.76, (250, 128, 74)),
    (0.82, (255, 188, 112)),
    (0.90, (120, 40, 76)),
    (1.00, (14, 8, 38)),
]


def gradient_at(stops, t: float):
    t = max(0.0, min(1.0, t))
    for i in range(len(stops) - 1):
        t0, c0 = stops[i]
        t1, c1 = stops[i + 1]
        if t <= t1:
            k = (t - t0) / max(1e-6, t1 - t0)
            return tuple(int(c0[j] + (c1[j] - c0[j]) * k) for j in range(3))
    return stops[-1][1]


# ------------------------------------------------------------------ helpers
def blend_alpha(px, x: int, y: int, color, wrap_x: bool = True, wrap_y: bool = False):
    """Alpha-blend one pixel into `px`, folding it modulo W/H (wrap-aware).

    Features are rasterized over their full extent and every evaluated
    pixel is folded here, so any feature that crosses the tile edge
    re-enters on the opposite side — this is what makes the tile seamless.
    """
    r, g, b, a = color
    if a <= 0:
        return
    for dx in ((0, -W, W) if wrap_x else (0,)):
        for dy in ((0, -H, H) if wrap_y else (0,)):
            xx, yy = x + dx, y + dy
            if 0 <= xx < W and 0 <= yy < H:
                dst = px[xx, yy]
                k = a / 255.0
                px[xx, yy] = (
                    int(dst[0] * (1 - k) + r * k),
                    int(dst[1] * (1 - k) + g * k),
                    int(dst[2] * (1 - k) + b * k),
                    min(255, dst[3] + a),
                )


def ellipse(px, cx: float, cy: float, rx: float, ry: float, color,
            wrap_x: bool = True, wrap_y: bool = False):
    x0, x1 = int(cx - rx), int(cx + rx)
    y0, y1 = int(cy - ry), int(cy + ry)
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.0:
                blend_alpha(px, x, y, color, wrap_x, wrap_y)


def polygon(dr: ImageDraw, pts, fill, wrap: bool = False):
    offsets = (0, -W, W) if wrap else (0,)
    for dx in offsets:
        dr.polygon([(x + dx, y) for x, y in pts], fill=fill)


def ridge_h(x: float, freqs, amps, phases, base: float) -> float:
    h = base
    for f, a, p in zip(freqs, amps, phases):
        h -= a * math.sin(2.0 * math.pi * f * x / W + p)
    return h


def fill_ridge(dr: ImageDraw, freqs, amps, phases, base: float, fill):
    """Mountain silhouette — periodic (integer freqs), so it wraps exactly."""
    pts = [(0, H)] + [(x, ridge_h(x, freqs, amps, phases, base)) for x in range(W + 1)] + [(W, H)]
    dr.polygon(pts, fill=fill)


def ridge_y(x: float, freqs, amps, phases, base: float) -> int:
    return int(ridge_h(x, freqs, amps, phases, base))


def fill_dithered_sky() -> Image:
    im = Image.new("RGB", (W, H))
    px = im.load()
    for y in range(H):
        col = gradient_at(FAR_STOPS, y / (H - 1))
        for x in range(W):
            px[x, y] = tuple(dither_channel(col[i], x, y) for i in range(3))
    return im.convert("RGBA")


def glow_band(px, y0: int, y1: int, color, peak_a: int):
    """Full-width horizontal glow (rows are wrap-safe by construction)."""
    for y in range(y0, y1 + 1):
        a = int(peak_a * math.sin(math.pi * (y - y0) / max(1, y1 - y0)))
        if a > 0:
            for x in range(W):
                blend_alpha(px, x, y, color + (a,), wrap_x=False)


def upscale_and_save(im: Image, path: str) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.resize((W * UP, H * UP), Image.NEAREST).save(path, optimize=True)
    print("  bg ->", os.path.relpath(path, ROOT))


def check_seam(im: Image, ref: Image, name: str, vertical: bool = False) -> None:
    """Structural seam test against the layer's decoration-free reference.

    Boundary pixels that carry decorations (stars, ash, veins, glows) are
    skipped; the remaining pixels are structural and must match across the
    seam within the dither tolerance. The far layer is fully opaque and
    also gets the vertical check (its gradient endpoints are equal).
    """
    px, rpx = im.load(), ref.load()
    w, h = im.size
    worst, checked = 0, 0

    def deviates(p, q) -> bool:
        return max(abs(p[c] - q[c]) for c in range(4)) > 24

    for y in range(h):
        if deviates(px[0, y], rpx[0, y]) or deviates(px[w - 1, y], rpx[w - 1, y]):
            continue
        checked += 1
        worst = max(worst, max(abs(px[0, y][c] - px[w - 1, y][c]) for c in range(3)))
    if vertical:
        for x in range(w):
            if deviates(px[x, 0], rpx[x, 0]) or deviates(px[x, h - 1], rpx[x, h - 1]):
                continue
            checked += 1
            worst = max(worst, max(abs(px[x, 0][c] - px[x, h - 1][c]) for c in range(3)))
    verdict = "OK" if worst <= 8 else "SEAM!"
    print("  seam %-6s max diff %d  %s  (%d structural px checked)"
          % (name, worst, verdict, checked))


# ------------------------------------------------------------------ far layer
def build_far():
    im = fill_dithered_sky()
    ref = im.copy()
    px = im.load()

    # Star field (wraps both axes — the sky loops vertically too).
    for _ in range(90):
        x, y = random.randint(0, W - 1), random.randint(0, int(H * 0.58))
        c = random.choice([(210, 215, 255), (230, 230, 255), (255, 190, 130), (190, 205, 255)])
        if random.random() < 0.12:  # bright sparkle with cross arms
            blend_alpha(px, x, y, c + (255,), True, True)
            for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1), (-2, 0), (2, 0)]:
                blend_alpha(px, x + dx, y + dy, c + (140,), True, True)
        else:
            blend_alpha(px, x, y, c + (random.randint(120, 220),), True, True)
            if random.random() < 0.3:
                blend_alpha(px, x + 1, y, c + (90,), True, True)

    # Distant cloud streaks with ember-lit undersides.
    for _ in range(5):
        cx, cy = random.randint(60, W - 60), random.randint(26, 120)
        for i in range(random.randint(4, 6)):
            ellipse(px, cx + i * random.randint(10, 20), cy + random.randint(-3, 3),
                    random.randint(18, 30), random.randint(4, 6),
                    (58, 38, 92, 66), True, True)
            ellipse(px, cx + i * random.randint(10, 20), cy + 6,
                    random.randint(14, 22), 2,
                    (255, 140, 80, 26), True, True)
    return im, ref


# ------------------------------------------------------------------ mid layer
MID_FREQS = [1, 2, 3, 4, 6]
MID_AMPS = [24, 16, 11, 7, 5]
MID_PHASES = [0.9, 2.3, 3.8, 5.1, 1.2]
MID_BASE = H - 6.0


def build_mid():
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()

    # Structural: warm horizon glow + mountain range.
    glow_band(px, int(H * 0.60), int(H * 0.72), (255, 140, 70), 70)
    glow_band(px, int(H * 0.50), int(H * 0.62), (205, 72, 96), 34)
    dr = ImageDraw.Draw(im)
    fill_ridge(dr, MID_FREQS, MID_AMPS, MID_PHASES, MID_BASE, (34, 16, 54, 255))
    ref = im.copy()

    # Decorations: crest rim-light, craters, lava veins, ash.
    for x in range(W):
        y = ridge_y(x, MID_FREQS, MID_AMPS, MID_PHASES, MID_BASE)
        if y < H - 4 and random.random() < 0.65:
            blend_alpha(px, x, max(0, y - 1), (255, 150, 80, 200), False, False)
    for _ in range(9):  # glowing craters sprinkled along the ridge
        x = random.randint(0, W - 1)
        y = ridge_y(x, MID_FREQS, MID_AMPS, MID_PHASES, MID_BASE)
        blend_alpha(px, x, y - 2, (255, 120, 60, 200), True, False)
        blend_alpha(px, x, y - 1, (255, 200, 120, 255), True, False)
        blend_alpha(px, x - 1, y - 1, (255, 150, 70, 160), True, False)
        blend_alpha(px, x + 1, y - 1, (255, 150, 70, 160), True, False)
    for _ in range(16):  # lava veins dripping from the crest
        x = random.randint(0, W - 1)
        y = ridge_y(x, MID_FREQS, MID_AMPS, MID_PHASES, MID_BASE)
        for k in range(random.randint(6, 20)):
            blend_alpha(px, x, min(H - 1, y + k),
                        (255, 150, 60, 200 - k * 9) if k < 3 else (170, 60, 40, 120 - k * 4),
                        True, False)
    for _ in range(46):  # drifting ash and stray embers above the ridge
        x = random.randint(0, W - 1)
        y = random.randint(int(H * 0.34), int(H * 0.66))
        if random.random() < 0.35:
            blend_alpha(px, x, y, (255, 170, 90, random.randint(90, 170)), True, False)
        else:
            blend_alpha(px, x, y, (30, 20, 44, random.randint(60, 130)), True, False)
    return im, ref


# ------------------------------------------------------------------ near layer
def build_near():
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()
    dr = ImageDraw.Draw(im)

    # Structural: foreground ground silhouette (periodic jagged top) + spires.
    strip_pts = [(0, H)]
    for x in range(W + 1):
        strip_pts.append((x, H - 13 + 4 * math.sin(2 * math.pi * 3 * x / W + 1.3)
                          + 2 * math.sin(2 * math.pi * 5 * x / W + 0.2)))
    strip_pts.append((W, H))
    dr.polygon(strip_pts, fill=(22, 12, 36, 255))
    N = 8
    spires = []
    for i in range(N):
        cx = (i + 0.5) * W / N + random.randint(-10, 10)
        half_w = random.randint(9, 16)
        hgt = random.randint(70, 122)
        top = H - hgt
        spires.append((cx, half_w, top))
        pts = [(cx - half_w, H), (cx + half_w, H),
               (cx + half_w * 0.45, top), (cx - half_w * 0.45, top)]
        polygon(dr, pts, (26, 14, 42, 255), wrap=True)
    ref = im.copy()

    # Decorations: glowing crests, lava cracks, ember sparkles.
    for cx, half_w, top in spires:
        blend_alpha(px, int(cx), max(0, top - 1), (255, 170, 90, 200), True, False)
    for i, (cx, half_w, top) in enumerate(spires):
        if i % 3 != 1:
            continue
        x, y = cx, float(top + 2)
        for _ in range(14):
            blend_alpha(px, int(x), int(y), (255, 140, 60, 190), True, False)
            blend_alpha(px, int(x), int(y) + 1, (200, 70, 40, 110), True, False)
            x += random.randint(-2, 2)
            y += random.randint(3, 7)
            if y >= H - 10:
                break
    for _ in range(26):
        x = random.randint(0, W - 1)
        y = random.randint(int(H * 0.30), H - 16)
        c = random.choice([(255, 190, 110), (255, 150, 70), (255, 220, 150)])
        blend_alpha(px, x, y, c + (220,), True, False)
        blend_alpha(px, x - 1, y, c + (80,), True, False)
        blend_alpha(px, x + 1, y, c + (80,), True, False)
    return im, ref


# ------------------------------------------------------------------ previews
def previews(layers: dict) -> None:
    os.makedirs(PREVIEW, exist_ok=True)
    stacked = Image.new("RGBA", (W * UP, H * UP), (0, 0, 0, 0))
    for name in ["far", "mid", "near"]:
        im = Image.open(layers[name]).convert("RGBA")
        stacked = Image.alpha_composite(stacked, im)
    stacked.save(os.path.join(PREVIEW, "emberdusk_stacked.png"), optimize=True)

    tiled = Image.new("RGBA", (W * UP * 3, H * UP), (0, 0, 0, 0))
    for i in range(3):
        tiled.paste(stacked, (i * W * UP, 0), stacked)
    tiled.save(os.path.join(PREVIEW, "emberdusk_tiled.png"), optimize=True)
    print("  preview -> tools/previews/emberdusk_stacked.png")
    print("  preview -> tools/previews/emberdusk_tiled.png")


def main() -> None:
    print("emberdusk tiled parallax (%dx%d -> %dx%d):" % (W, H, W * UP, H * UP))
    layers = {}
    for name, fn, vert in [("far", build_far, True), ("mid", build_mid, False), ("near", build_near, False)]:
        im, ref = fn()
        check_seam(im, ref, name, vertical=vert)
        path = os.path.join(BG, "emberdusk_%s.png" % name)
        upscale_and_save(im, path)
        layers[name] = path
    previews(layers)
    print("done")


if __name__ == "__main__":
    main()
