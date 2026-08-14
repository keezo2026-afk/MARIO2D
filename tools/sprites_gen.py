#!/usr/bin/env python3
"""Procedural pixel-art sprite generator for Crown of Embers.
Draws characters, enemies, props, effects and UI icons as pixel grids,
applies an auto-outline pass for a cohesive look, upscales 2x (NEAREST)
and writes PNGs to assets/sprites/."""

import math
import os

from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..")
SPR = os.path.join(ROOT, "assets", "sprites")

OUTLINE = (26, 24, 26, 255)

PAL = {
    "O": OUTLINE,
    "F": (232, 133, 45, 255),    # fox fur
    "f": (192, 106, 30, 255),    # fox fur shade
    "C": (247, 228, 192, 255),   # cream
    "S": (62, 156, 79, 255),     # scarf green
    "s": (44, 112, 57, 255),     # scarf dark
    "B": (122, 74, 33, 255),     # boot
    "b": (87, 51, 26, 255),      # boot dark
    "E": (20, 20, 24, 255),      # eye
    "W": (255, 255, 255, 255),
    "N": (20, 20, 24, 255),      # nose
    "G": (110, 160, 84, 255),    # moss green
    "g": (82, 128, 60, 255),     # moss dark
    "P": (150, 90, 190, 255),    # bat purple
    "p": (110, 60, 150, 255),    # bat dark
    "T": (60, 170, 170, 255),    # teal
    "R": (170, 70, 60, 255),     # brick red
    "r": (130, 48, 42, 255),
    "Y": (240, 200, 80, 255),    # gem yellow
    "y": (190, 150, 40, 255),
    "M": (150, 150, 160, 255),   # metal
    "m": (110, 110, 120, 255),
    "K": (90, 90, 100, 255),     # dark metal
    "D": (70, 62, 84, 255),      # fortress stone
    "d": (52, 46, 66, 255),
    "L": (255, 120, 30, 255),    # lava
    "l": (200, 60, 10, 255),     # lava dark
    "X": (255, 80, 60, 255),     # fire
    "x": (200, 60, 40, 255),
    "A": (150, 130, 170, 255),   # ash robe
    "a": (110, 92, 130, 255),
    "H": (120, 60, 40, 255),     # wood
    "h": (90, 44, 30, 255),
    "W2": (230, 230, 240, 255),  # white
}


class Sprite:
    def __init__(self, w, h):
        self.w = w
        self.h = h
        self.grid = [[None] * w for _ in range(h)]

    def px(self, x, y, color):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.grid[y][x] = color

    def rect(self, x, y, w, h, color, fill=True):
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.px(xx, yy, color)

    def circle(self, cx, cy, r, color, fill=True):
        for yy in range(int(cy - r), int(cy + r) + 1):
            for xx in range(int(cx - r), int(cx + r) + 1):
                if (xx - cx) ** 2 + (yy - cy) ** 2 <= r * r + 0.5:
                    self.px(xx, yy, color)

    def line(self, x0, y0, x1, y1, color, thick=1):
        dx, dy = x1 - x0, y1 - y0
        steps = max(abs(dx), abs(dy), 1)
        for i in range(steps + 1):
            t = i / steps
            x = round(x0 + dx * t)
            y = round(y0 + dy * t)
            for ox in range(-(thick // 2), thick - thick // 2):
                for oy in range(-(thick // 2), thick - thick // 2):
                    self.px(x + ox, y + oy, color)

    def tri(self, x0, y0, x1, y1, x2, y2, color):
        minx = min(x0, x1, x2)
        maxx = max(x0, x1, x2)
        miny = min(y0, y1, y2)
        maxy = max(y0, y1, y2)

        def sign(ax, ay, bx, by, cx, cy):
            return (bx - ax) * (cy - ay) - (by - ay) * (cx - ax)

        for yy in range(miny, maxy + 1):
            for xx in range(minx, maxx + 1):
                d1 = sign(xx, yy, x0, y0, x1, y1)
                d2 = sign(xx, yy, x1, y1, x2, y2)
                d3 = sign(xx, yy, x2, y2, x0, y0)
                neg = d1 < 0 or d2 < 0 or d3 < 0
                pos = d1 > 0 or d2 > 0 or d3 > 0
                if not (neg and pos):
                    self.px(xx, yy, color)

    def outline_pass(self):
        grid = [row[:] for row in self.grid]
        for y in range(self.h):
            for x in range(self.w):
                if grid[y][x] is not None:
                    continue
                nbrs = 0
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < self.w and 0 <= ny < self.h and grid[ny][nx] is not None:
                        nbrs += 1
                if nbrs > 0:
                    self.grid[y][x] = OUTLINE

    def render(self, scale=2):
        img = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
        for y in range(self.h):
            for x in range(self.w):
                c = self.grid[y][x]
                if c is not None:
                    img.putpixel((x, y), c)
        if scale > 1:
            img = img.resize((self.w * scale, self.h * scale), Image.NEAREST)
        return img


def save(img, rel):
    path = os.path.join(SPR, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path, optimize=True)


# ------------------------------------------------------------------ FOX
def fox(idle=True, leg_phase=0, tuck=False, lying=False, hurt=False, tail_up=0,
        scarf_flow=0, blink=False, sad=False):
    """16x24 fox facing right. Returns Sprite."""
    s = Sprite(16, 24)
    ly = 2 if lying else 0
    # tail (behind, left)
    tx = 3 - tail_up
    if lying:
        s.rect(0, 19, 7, 2, PAL["F"])
        s.rect(0, 19, 3, 2, PAL["C"])
    else:
        s.line(3, 13 + ly, tx, 18 + tail_up, PAL["F"], 3)
        s.px(tx, 18 + tail_up, PAL["C"])
    # body
    by = 10 + ly
    if lying:
        s.rect(7, 20, 8, 3, PAL["F"])
        s.rect(10, 21, 3, 2, PAL["C"])
    else:
        s.rect(5, by, 7, 6, PAL["F"])
        s.rect(6, by + 2, 5, 4, PAL["C"])
    # legs
    if not lying:
        if tuck:
            s.rect(6, by + 6, 2, 2, PAL["F"])
            s.rect(9, by + 6, 2, 2, PAL["F"])
            s.rect(6, by + 8, 2, 2, PAL["B"])
            s.rect(9, by + 8, 2, 2, PAL["B"])
        else:
            # two legs; leg_phase shifts front leg forward
            s.rect(6, by + 6, 2, 2, PAL["F"])
            s.rect(10 - leg_phase, by + 6, 2, 2, PAL["F"])
            s.rect(6, by + 8, 2, 2, PAL["B"])
            s.rect(10 - leg_phase, by + 8, 2, 2, PAL["b"])
            if leg_phase == 1:
                s.rect(11, by + 6, 2, 2, PAL["F"])
                s.rect(11, by + 8, 2, 2, PAL["b"])
    # scarf
    if hurt:
        s.rect(2, 9, 6, 2, PAL["s"])
        s.rect(0, 10, 3, 2, PAL["S"])
    else:
        s.rect(4 - scarf_flow, 9, 6, 2, PAL["S"])
        s.rect(2 - scarf_flow, 10, 3, 2, PAL["s"])
    # head
    hy = 3 + ly
    if lying:
        s.rect(13, 18, 3, 3, PAL["F"])
        s.tri(15, 16, 16, 19, 13, 19, PAL["F"])
        s.px(14, 19, PAL["N"])
    else:
        s.circle(10.5, hy + 3, 3.4, PAL["F"])
        s.rect(12, hy + 1, 4, 3, PAL["F"])      # snout
        s.px(15, hy + 2, PAL["N"])
        s.tri(8, hy - 1, 9, hy - 4, 11, hy - 1, PAL["F"])   # ear back
        s.tri(10, hy - 1, 11, hy - 4, 13, hy - 1, PAL["F"])  # ear front
        s.px(10, hy - 2, PAL["f"])
        if sad:
            s.rect(11, hy + 2, 2, 1, PAL["E"])
        elif blink:
            s.rect(11, hy + 2, 2, 1, PAL["E"])
        else:
            s.px(11, hy + 2, PAL["W"])
            s.px(12, hy + 2, PAL["E"])
    return s


def save_fox():
    frames = {
        "idle_0": fox(idle=True, tail_up=0),
        "idle_1": fox(idle=True, tail_up=1, blink=True),
        "run_0": fox(leg_phase=1, tail_up=1),
        "run_1": fox(leg_phase=0, tail_up=0),
        "run_2": fox(leg_phase=1, tail_up=2, scarf_flow=1),
        "run_3": fox(leg_phase=0, tail_up=0, scarf_flow=1),
        "jump_0": fox(tuck=True, tail_up=2, scarf_flow=1),
        "fall_0": fox(tuck=True, tail_up=1, scarf_flow=0),
        "hurt_0": fox(hurt=True, tail_up=1, sad=True),
        "die_0": fox(lying=False, tuck=True, sad=True),
        "die_1": fox(lying=True, sad=True),
    }
    for name, sp in frames.items():
        sp.outline_pass()
        save(sp.render(2), f"player/{name}.png")


# ------------------------------------------------------------------ ENEMIES
def walker(facing_right=True, step=0):
    """Moss golem 14x14 -> 28x28-ish, rendered 16x16."""
    s = Sprite(16, 16)
    s.circle(8, 8, 5.2, PAL["G"])
    s.rect(6, 10, 5, 3, PAL["g"])
    s.tri(5, 5, 6, 1, 8, 5, PAL["G"])          # sprout
    s.tri(7, 5, 8, 2, 10, 5, PAL["G"])
    s.px(7, 3, PAL["g"])
    # face
    ex = 9 if facing_right else 6
    s.px(ex - 1, 7, PAL["E"])
    s.px(ex + 1, 7, PAL["E"])
    s.px(ex, 8, PAL["E"])
    # legs
    s.rect(5 + step, 13, 2, 2, PAL["g"])
    s.rect(9 - step, 13, 2, 2, PAL["g"])
    s.rect(5 + step, 15, 2, 1, PAL["G"])
    s.rect(9 - step, 15, 2, 1, PAL["G"])
    return s


def bat(wings_up=True, facing_right=True):
    s = Sprite(16, 16)
    cx = 8
    # wings
    if wings_up:
        s.tri(cx - 1, 7, cx - 6, 2, cx - 1, 6, PAL["P"])
        s.tri(cx + 1, 7, cx + 6, 2, cx + 1, 6, PAL["P"])
        s.tri(cx - 6, 2, cx - 3, 1, cx - 2, 4, PAL["p"])
        s.tri(cx + 6, 2, cx + 3, 1, cx + 2, 4, PAL["p"])
    else:
        s.tri(cx - 1, 8, cx - 7, 12, cx - 1, 9, PAL["P"])
        s.tri(cx + 1, 8, cx + 7, 12, cx + 1, 9, PAL["P"])
    # body
    s.circle(cx, 9, 3.6, PAL["P"])
    # ears/horns
    s.tri(cx - 2, 5, cx - 3, 2, cx, 5, PAL["P"])
    s.tri(cx + 2, 5, cx + 3, 2, cx, 5, PAL["P"])
    # eyes
    ex = cx + 2 if facing_right else cx - 2
    s.px(ex, 8, PAL["W"])
    s.px(ex, 8, PAL["E"]) if facing_right else s.px(ex, 8, PAL["E"])
    s.px(ex + 1, 8, PAL["E"]) if facing_right else s.px(ex - 1, 8, PAL["E"])
    # fangs
    s.px(ex, 11, PAL["W2"])
    return s


def tortoise(step=0, cracked=False):
    """Armored walker 16x16."""
    s = Sprite(16, 16)
    # shell dome
    s.circle(8, 7, 5.4, PAL["M"] if not cracked else PAL["R"])
    s.rect(5, 9, 7, 3, PAL["m"] if not cracked else PAL["r"])
    s.line(5, 7, 11, 7, PAL["K"], 1)
    s.line(8, 3, 8, 7, PAL["K"], 1)
    if cracked:
        s.line(6, 6, 9, 9, PAL["K"], 1)
        s.line(9, 9, 8, 11, PAL["K"], 1)
    # head
    s.rect(12, 8, 3, 3, PAL["M"] if not cracked else PAL["R"])
    s.px(14, 9, PAL["E"])
    # legs
    s.rect(4 + step, 13, 2, 2, PAL["m"] if not cracked else PAL["r"])
    s.rect(9 - step, 13, 2, 2, PAL["m"] if not cracked else PAL["r"])
    s.rect(4 + step, 15, 2, 1, PAL["M"] if not cracked else PAL["R"])
    s.rect(9 - step, 15, 2, 1, PAL["M"] if not cracked else PAL["R"])
    return s


def spitter(open_mouth=False):
    """Spore mushroom 16x16."""
    s = Sprite(16, 16)
    # cap
    s.circle(8, 7, 5.4, PAL["R"])
    s.rect(4, 8, 9, 2, PAL["r"])
    s.px(4, 8, PAL["W2"]); s.px(5, 9, PAL["W2"]); s.px(11, 8, PAL["W2"]); s.px(12, 9, PAL["W2"])
    # stem
    s.rect(7, 10, 3, 4, PAL["C"])
    # eyes on stem
    s.px(7, 11, PAL["E"]); s.px(9, 11, PAL["E"])
    # mouth
    if open_mouth:
        s.rect(7, 13, 3, 1, PAL["E"])
    return s


def imp(step=0):
    """Vexling imp 14x14."""
    s = Sprite(16, 16)
    s.circle(8, 9, 4.0, PAL["P"])
    s.tri(5, 5, 6, 1, 8, 5, PAL["P"])
    s.tri(8, 5, 10, 1, 11, 5, PAL["P"])
    s.px(6, 8, PAL["Y"]); s.px(10, 8, PAL["Y"])
    s.px(7, 10, PAL["E"]); s.px(9, 10, PAL["E"])
    s.tri(7, 11, 8, 13, 9, 11, PAL["W2"])
    s.line(3, 7, 1, 4, PAL["P"], 1)   # little wings
    s.line(13, 7, 15, 4, PAL["P"], 1)
    s.rect(6 + step, 13, 2, 2, PAL["p"])
    s.rect(9 - step, 13, 2, 2, PAL["p"])
    return s


def golem(step=0):
    """Heavy golem 18x20 (rendered 16x16 base, bigger via scale)."""
    s = Sprite(20, 22)
    s.rect(3, 4, 14, 12, PAL["M"])
    s.rect(4, 4, 12, 2, PAL["m"])
    s.rect(5, 8, 2, 3, PAL["Y"]); s.rect(13, 8, 2, 3, PAL["Y"])   # eyes
    s.rect(9, 12, 2, 2, PAL["K"])                                   # mouth
    s.rect(3, 17, 4, 3, PAL["K"]); s.rect(13, 17, 4, 3, PAL["K"])   # legs
    s.rect(3 + step, 16, 4, 1, PAL["m"]); s.rect(13 - step, 16, 4, 1, PAL["m"])
    s.rect(0, 6, 3, 6, PAL["m"]); s.rect(17, 6, 3, 6, PAL["m"])     # arms
    return s


def boss_ember(phase=1, slam=False):
    """Ash Warlock 24x32, big presence."""
    s = Sprite(24, 32)
    # robe
    s.tri(2, 14, 12, 26, 22, 14, PAL["A"])
    s.rect(5, 24, 14, 4, PAL["a"])
    # hood
    s.circle(12, 10, 6.0, PAL["A"])
    s.tri(6, 12, 2, 2, 12, 8, PAL["A"])     # hood point
    s.tri(18, 12, 22, 2, 12, 8, PAL["A"])
    # face (dark void)
    s.rect(8, 9, 8, 6, PAL["d"])
    # ember eyes
    s.px(10, 11, PAL["L"]); s.px(13, 11, PAL["L"])
    if phase >= 2:
        s.px(10, 12, PAL["X"]); s.px(13, 12, PAL["X"])
        s.px(11, 13, PAL["X"]); s.px(12, 13, PAL["X"])
    # crown
    poly_crown(s, 10, 4)
    # flames at the base
    s.tri(4, 30, 6, 26, 8, 30, PAL["L"])
    s.tri(16, 30, 18, 26, 20, 30, PAL["L"])
    if slam:
        s.rect(2, 15, 20, 2, PAL["l"])
    return s


def poly_crown(s, x, y):
    for i in range(5):
        s.px(x + i, y, PAL["Y"])
        if i % 2 == 0:
            s.px(x + i, y - 1, PAL["Y"])


def save_enemies():
    for i in range(2):
        sp = walker(step=i)
        sp.outline_pass()
        save(sp.render(2), f"enemies/mossling/walk_{i}.png")
    for i in range(2):
        sp = bat(wings_up=i == 0)
        sp.outline_pass()
        save(sp.render(2), f"enemies/duskwing/fly_{i}.png")
    for i in range(2):
        sp = tortoise(step=i, cracked=False)
        sp.outline_pass()
        save(sp.render(2), f"enemies/boulderback/walk_{i}.png")
    sp = tortoise(step=0, cracked=True)
    sp.outline_pass()
    save(sp.render(2), "enemies/boulderback/walk_0_crack.png")
    for i in range(2):
        sp = spitter(open_mouth=i == 1)
        sp.outline_pass()
        save(sp.render(2), f"enemies/spitter/idle_{i}.png")
    for i in range(2):
        sp = imp(step=i)
        sp.outline_pass()
        save(sp.render(2), f"enemies/vexling/walk_{i}.png")
    for i in range(2):
        sp = golem(step=i)
        sp.outline_pass()
        save(sp.render(2), f"enemies/golem/walk_{i}.png")
    # boss frames
    for name, phase, slam in [("hover_0", 1, False), ("hover_1", 2, False),
                              ("slam_0", 3, True), ("dazed_0", 3, False),
                              ("die_0", 3, False), ("die_1", 2, True), ("die_2", 1, True)]:
        sp = boss_ember(phase, slam)
        sp.outline_pass()
        save(sp.render(2), f"boss/{name}.png")


def save_props_effects():
    # gem spin frames (diamond, yellow)
    for i in range(4):
        s = Sprite(12, 12)
        cx, cy = 6, 6
        shrink = abs(i - 1.5)
        s.tri(cx, cy - 3, cx - 3, cy, cx, cy + 3, PAL["Y"])
        s.tri(cx, cy - 3, cx + 3, cy, cx, cy + 3, PAL["y"])
        s.px(cx, cy - 2, PAL["W2"])
        s.outline_pass()
        save(s.render(2), f"props/gem_{i}.png")
    # heart pickup
    s = Sprite(14, 12)
    s.circle(4.5, 4, 2.6, PAL["X"])
    s.circle(9.5, 4, 2.6, PAL["X"])
    s.tri(2, 5, 12, 5, 7, 11, PAL["X"])
    s.px(4, 3, PAL["W2"]); s.px(9, 3, PAL["W2"])
    s.outline_pass()
    save(s.render(2), "props/heart_0.png")
    # spikes
    s = Sprite(16, 10)
    for i in range(5):
        bx = 1 + i * 3
        s.tri(bx, 9, bx + 1, 2, bx + 2, 9, PAL["M"])
        s.tri(bx, 9, bx + 1, 2, bx + 1, 9, PAL["W2"])
    s.outline_pass()
    save(s.render(2), "props/spikes.png")
    # crusher piston
    s = Sprite(16, 22)
    s.rect(2, 0, 12, 6, PAL["M"])
    s.rect(3, 1, 10, 2, PAL["m"])
    s.rect(3, 5, 10, 3, PAL["K"])
    s.tri(2, 8, 3, 14, 5, 8, PAL["M"])
    s.tri(5, 8, 6, 14, 8, 8, PAL["M"])
    s.tri(8, 8, 9, 14, 11, 8, PAL["M"])
    s.tri(11, 8, 12, 14, 14, 8, PAL["M"])
    s.rect(3, 14, 10, 8, PAL["K"])
    s.outline_pass()
    save(s.render(2), "props/crusher.png")
    # checkpoint flag
    for active in [False, True]:
        s = Sprite(16, 24)
        s.rect(3, 4, 2, 18, PAL["M"])
        s.rect(2, 4, 4, 2, PAL["m"])
        color = PAL["Y"] if active else PAL["D"]
        dark = PAL["y"] if active else PAL["d"]
        s.tri(5, 4, 14, 7, 5, 11, color)
        s.tri(5, 4, 14, 7, 5, 7, dark)
        if active:
            s.px(7, 6, PAL["W2"]); s.px(8, 7, PAL["W2"]); s.px(7, 8, PAL["W2"])
        s.outline_pass()
        save(s.render(2), f"props/flag_{'active' if active else 'inactive'}.png")
    # exit door
    for opened in [False, True]:
        s = Sprite(16, 26)
        s.rect(2, 2, 12, 22, PAL["H"])
        s.rect(4, 4, 8, 18, PAL["h"])
        if opened:
            s.rect(5, 10, 6, 10, PAL["K"])
            s.px(8, 12, PAL["L"]); s.px(8, 14, PAL["L"]); s.px(8, 16, PAL["L"])
        else:
            s.rect(6, 10, 4, 4, PAL["Y"])
            s.px(9, 12, PAL["E"])
            s.rect(7, 14, 2, 6, PAL["H"])
        s.outline_pass()
        save(s.render(2), f"props/door_{'open' if opened else 'closed'}.png")
    # fireball
    for i in range(2):
        s = Sprite(12, 12)
        s.circle(6, 6, 4.2, PAL["X"])
        s.circle(6, 6, 2.6, PAL["L"])
        s.circle(6, 6, 1.2, PAL["Y"])
        s.tri(6, 0, 8, 4, 4, 4, PAL["L"]) if i == 0 else s.tri(6, 12, 8, 8, 4, 8, PAL["L"])
        s.outline_pass()
        save(s.render(2), f"effects/fireball_{i}.png")
    # lava
    for i in range(2):
        s = Sprite(16, 10)
        s.rect(0, 2, 16, 8, PAL["L"])
        s.rect(0, 8, 16, 2, PAL["l"])
        s.px(2 + i * 3, 3, PAL["Y"]); s.px(9 + i, 5, PAL["Y"]); s.px(13 - i, 4, PAL["Y"])
        s.outline_pass()
        save(s.render(2), f"effects/lava_{i}.png")


def save_ui():
    # heart full/empty
    for full, name in [(True, "heart_full"), (False, "heart_empty")]:
        s = Sprite(14, 12)
        c = PAL["X"] if full else PAL["K"]
        s.circle(4.5, 4, 2.6, c)
        s.circle(9.5, 4, 2.6, c)
        s.tri(2, 5, 12, 5, 7, 11, c)
        if full:
            s.px(4, 3, PAL["W2"]); s.px(9, 3, PAL["W2"])
        s.outline_pass()
        save(s.render(2), f"ui/{name}.png")
    # gem icon
    s = Sprite(12, 12)
    s.tri(6, 1, 2, 6, 6, 11, PAL["Y"])
    s.tri(6, 1, 10, 6, 6, 11, PAL["y"])
    s.px(6, 3, PAL["W2"])
    s.outline_pass()
    save(s.render(2), "ui/gem_icon.png")
    # platform per theme (stone base with theme tint)
    themes = {
        "grassland": (90, 150, 80),
        "cave": (80, 100, 130),
        "foundry": (150, 90, 70),
        "fortress": (110, 100, 130),
    }
    for theme, tint_c in themes.items():
        s = Sprite(48, 10)
        s.rect(0, 2, 48, 8, PAL["M"])
        s.rect(0, 2, 48, 2, PAL["m"])
        s.rect(0, 8, 48, 2, PAL["K"])
        s.px(6, 5, tint_c); s.px(14, 6, tint_c); s.px(24, 4, tint_c)
        s.px(32, 6, tint_c); s.px(40, 5, tint_c)
        s.outline_pass()
        save(s.render(2), f"props/platform_{theme}.png")


def main():
    for fn in [save_fox, save_enemies, save_props_effects, save_ui]:
        fn()
    print("sprites done")


if __name__ == "__main__":
    main()
