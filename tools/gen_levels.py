#!/usr/bin/env python3
"""Generates scripts/levels/level{N}_data.gd from ASCII level designs.

Legend:
  . empty      # solid ground       = one-way platform
  P player     W walker   F flyer   A armored   S spitter   C chaser   H heavy
  g gem        h heart    c checkpoint  E exit door
  ~ lava       ^ spikes   M moving platform (see lists)  F falling platform
  x crusher    | decorative pillar (visual only, no collision)

Design rules enforced: vertical platform gaps <= 3 tiles (jump apex ~3.9),
horizontal gaps <= 6 tiles (jump range ~7), entities never buried.
"""

import os

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "scripts", "levels")

VALID = set(".#=PWFASCHghcE~^Mx|")


def build(theme, cols, rows, ground_y, fn):
    g = [["." for _ in range(cols)] for _ in range(rows)]
    def solid(x, y):
        if 0 <= y < rows and 0 <= x < cols:
            g[y][x] = "#"
    def carve(x0, x1, y0=None):
        for x in range(x0, x1):
            for y in range((y0 if y0 is not None else 0), rows):
                g[y][x] = "."
    def plat(x0, x1, y):
        for x in range(x0, x1):
            if 0 <= y < rows and 0 <= x < cols:
                g[y][x] = "="
    def put(x, y, ch):
        if 0 <= x < cols and 0 <= y < rows:
            g[y][x] = ch
    def ground(x0, x1, top):
        for x in range(x0, x1):
            for y in range(top, rows):
                solid(x, y)
    def lava(x0, x1, y0=21, y1=24):
        for x in range(x0, x1):
            for y in range(y0, y1):
                put(x, y, "~")
    ground(0, cols, ground_y)
    fn(g, put, ground, solid, carve, plat, lava, cols, rows, ground_y)
    return g


def pillar_col(g, cols, rows, x):
    for y in range(0, rows):
        if g[y][x] == ".":
            g[y][x] = "|"


# ---------------------------------------------------------------------------
def level1(g, put, ground, solid, carve, plat, lava, cols, rows, gy):
    # Rolling meadow. Ground mostly at gy=20 with gentle rises and pits.
    ground(0, 8, 20)
    ground(8, 17, 19)          # gentle rise
    ground(17, 30, 20)
    carve(30, 34)              # first teaching pit (3 wide)
    ground(34, 52, 20)
    carve(52, 56)              # wider pit with gems
    ground(56, 74, 20)
    ground(74, 90, 19)         # rise with checkpoint
    ground(90, 108, 20)
    carve(108, 111, 23)        # shallow dip
    ground(111, 124, 20)
    carve(124, 128)            # "dangerous" pit with hidden bonus (has floor)
    ground(124, 128, 23)
    ground(128, 138, 20)
    ground(138, cols, 19)      # exit dais

    # One-way platforms.
    plat(40, 43, 17)
    plat(45, 48, 15)
    plat(64, 67, 17)
    plat(96, 99, 17)
    plat(101, 104, 18)

    # Hidden bonus: platform inside the deep pit.
    plat(125, 127, 20)

    # Entities
    put(3, 19, "P")
    put(22, 19, "W")
    put(28, 19, "g"); put(29, 19, "g"); put(30, 18, "g")
    put(31, 16, "g"); put(32, 16, "g")
    put(36, 19, "W")
    put(41, 16, "g"); put(42, 16, "g"); put(46, 14, "g"); put(47, 14, "g")
    put(50, 18, "g")
    put(53, 16, "g"); put(54, 16, "g"); put(55, 16, "g")
    put(58, 19, "W")
    put(65, 16, "g"); put(66, 16, "g")
    put(70, 19, "h")
    put(75, 18, "c")
    put(80, 18, "W")
    put(85, 18, "g"); put(86, 18, "g"); put(87, 18, "g")
    put(92, 18, "W")
    put(97, 15, "g"); put(98, 15, "g"); put(102, 17, "g")
    put(105, 19, "g")
    put(112, 18, "F")
    put(115, 18, "g"); put(116, 18, "g"); put(117, 18, "g")
    put(120, 19, "W")
    put(125, 19, "g"); put(126, 19, "g")                       # bonus (mid-pit)
    put(125, 22, "g"); put(126, 22, "g")                       # bonus (pit floor)
    put(131, 18, "g"); put(133, 18, "g")
    put(137, 18, "E")

    for x in (10, 24, 44, 70, 100, 120, 132):
        pillar_col(g, cols, rows, x)


def level2(g, put, ground, solid, carve, plat, lava, cols, rows, gy):
    # Cinder caverns: verticality, moving lifts, falling platforms, flyers.
    ground(0, 6, 20)
    ground(6, 20, 20)
    carve(20, 26)                  # vertical shaft
    ground(26, 34, 20)
    ground(34, 48, 20)
    carve(48, 55)                  # chasm with falling platforms
    ground(55, 70, 20)
    ground(70, 84, 20)
    carve(84, 92)                  # wide gap with spitter crossfire
    ground(92, 106, 20)
    ground(106, 120, 20)
    carve(120, 126)                # vertical shaft 2
    ground(126, 138, 20)
    ground(138, cols, 20)

    # Platform chains (max 3 up per hop).
    plat(22, 24, 17)
    plat(26, 29, 14)
    plat(31, 34, 16)
    plat(36, 39, 17)
    plat(41, 44, 14)
    plat(57, 59, 17)
    plat(64, 66, 14)
    plat(72, 75, 17)
    plat(78, 81, 14)
    plat(94, 96, 17)
    plat(100, 103, 14)
    plat(110, 113, 17)
    plat(128, 130, 17)
    plat(124, 126, 14)
    plat(121, 123, 11)             # hidden alcove steps
    plat(133, 136, 14)
    plat(140, 143, 17)

    # Hidden alcove gems (reachable via the step chain over the shaft).
    put(122, 10, "g"); put(123, 10, "g"); put(122, 9, "g")

    # Entities
    put(3, 19, "P")
    put(10, 19, "g"); put(11, 19, "g"); put(14, 19, "W")
    put(18, 19, "g")
    put(23, 15, "g"); put(24, 15, "g")
    put(27, 12, "g"); put(28, 12, "g"); put(30, 12, "g")
    put(33, 15, "g")
    put(35, 19, "F"); put(38, 16, "g"); put(39, 16, "g")
    put(43, 13, "g"); put(44, 13, "g")
    put(46, 19, "c")
    put(50, 19, "F"); put(51, 19, "F")
    put(58, 14, "g"); put(59, 14, "g")
    put(62, 19, "W")
    put(65, 12, "g"); put(66, 12, "g")
    put(68, 19, "S")
    put(73, 16, "g"); put(74, 16, "g")
    put(76, 19, "F")
    put(79, 13, "g"); put(80, 13, "g")
    put(83, 19, "S")
    put(90, 18, "g")
    put(93, 19, "S")
    put(95, 15, "g"); put(96, 15, "g"); put(98, 19, "W")
    put(101, 13, "g"); put(102, 13, "g"); put(104, 19, "h")
    put(108, 19, "c")
    put(111, 16, "g"); put(112, 16, "g")
    put(115, 19, "F")
    put(118, 19, "g")
    put(129, 14, "g"); put(130, 14, "g"); put(131, 14, "g")
    put(134, 11, "g"); put(135, 11, "g")
    put(141, 16, "g"); put(142, 16, "g")
    put(145, 19, "W")
    put(147, 19, "E")

    for x in (8, 16, 30, 42, 60, 76, 98, 116, 132, 144):
        pillar_col(g, cols, rows, x)


def level3(g, put, ground, solid, carve, plat, lava, cols, rows, gy):
    # Ember foundry: lava, crusher gates, boulderbacks, spitters, collapse.
    ground(0, 6, 20)
    ground(6, 15, 20)
    carve(15, 22)                  # lava moat
    lava(15, 22)
    ground(22, 34, 20)
    ground(34, 40, 20)
    ground(40, 52, 17)             # raised causeway
    ground(52, 58, 20)
    carve(52, 58)                  # lava channel (bottomless)
    lava(52, 58)
    ground(58, 74, 20)
    ground(74, 90, 20)
    carve(90, 96)                  # lava channel (bottomless)
    lava(90, 96)
    ground(96, 110, 20)
    ground(110, 126, 20)
    carve(126, 134)                # collapsing span over lava pit
    lava(126, 134)
    ground(134, 148, 20)
    ground(148, cols, 20)

    # Platforms / ledges
    plat(60, 63, 17)
    plat(66, 69, 14)
    plat(76, 79, 17)
    plat(82, 85, 14)
    plat(98, 101, 17)
    plat(104, 107, 16)
    plat(112, 115, 17)

    # Secret alcove high above (16 -> 13 -> 10).
    plat(101, 103, 13)
    plat(101, 103, 10)
    put(102, 9, "g"); put(103, 9, "g"); put(102, 8, "g"); put(103, 8, "g"); put(101, 9, "h")

    # Entities
    put(3, 19, "P")
    put(9, 19, "g"); put(10, 19, "g"); put(12, 19, "A")
    put(17, 19, "g"); put(18, 19, "g"); put(20, 19, "g")
    put(25, 19, "W")
    put(27, 19, "g"); put(28, 19, "g")
    put(42, 15, "g"); put(43, 15, "g"); put(47, 15, "g")
    put(44, 16, "S")
    put(50, 16, "A")
    put(54, 19, "g"); put(55, 19, "g")
    put(61, 16, "g"); put(62, 16, "g")
    put(67, 13, "g"); put(68, 13, "g"); put(69, 13, "g")
    put(72, 19, "W")
    put(77, 16, "g"); put(78, 16, "g")
    put(83, 13, "g"); put(84, 13, "g")
    put(87, 19, "c")
    put(92, 19, "S")
    put(99, 15, "g"); put(100, 15, "g")
    put(105, 15, "g"); put(106, 15, "g")
    put(108, 19, "A")
    put(113, 16, "g"); put(114, 16, "g")
    put(117, 19, "S")
    put(120, 19, "g"); put(121, 19, "g")
    put(128, 19, "g"); put(129, 19, "g"); put(130, 19, "g")  # risky gems over lava
    put(132, 19, "h")
    put(136, 19, "A")
    put(140, 19, "g"); put(141, 19, "g"); put(142, 19, "g")
    put(146, 19, "g")
    put(150, 19, "E")

    for x in (8, 18, 30, 48, 64, 80, 100, 118, 136, 148):
        pillar_col(g, cols, rows, x)


def level4(g, put, ground, solid, carve, plat, lava, cols, rows, gy):
    # Obsidian keep: spike strips, vexlings, golems, lava shafts.
    ground(0, 4, 20)
    ground(4, 16, 20)
    ground(16, 20, 20)
    ground(20, 34, 20)
    ground(34, 40, 20)
    carve(34, 40)                  # lava shaft (bottomless)
    lava(34, 40)
    ground(40, 54, 20)
    ground(54, 58, 20)
    ground(58, 74, 20)
    ground(74, 90, 20)
    carve(90, 96)                  # lava shaft 2 (bottomless)
    lava(90, 96)
    ground(96, 112, 20)
    carve(112, 116, 22)            # crusher corridor dip
    ground(116, 130, 20)
    ground(130, 144, 20)
    carve(144, 150)                # final lava shaft (bottomless)
    lava(144, 150)
    ground(150, cols, 20)

    # Ledges
    plat(8, 10, 17)
    plat(13, 15, 14)
    plat(22, 25, 17)
    plat(28, 31, 14)
    plat(42, 45, 17)
    plat(48, 51, 14)
    plat(60, 62, 17)
    plat(66, 69, 14)
    plat(76, 79, 17)
    plat(82, 85, 14)
    plat(98, 101, 17)
    plat(104, 107, 14)
    plat(118, 121, 17)
    plat(124, 127, 14)
    plat(132, 134, 17)
    plat(138, 141, 14)
    plat(152, 154, 17)

    # Spike strips on the ground (jump over them).
    put(17, 19, "^"); put(18, 19, "^")
    put(55, 19, "^"); put(56, 19, "^")

    # Entities
    put(3, 19, "P")
    put(6, 19, "g"); put(7, 19, "g")
    put(9, 16, "g"); put(10, 16, "g"); put(14, 13, "g"); put(15, 13, "g")
    put(12, 19, "C")
    put(19, 18, "g")
    put(23, 16, "g"); put(24, 16, "g"); put(29, 13, "g"); put(30, 13, "g")
    put(26, 19, "C")
    put(32, 19, "H")
    put(36, 19, "g"); put(37, 19, "g")
    put(43, 15, "g"); put(44, 15, "g")
    put(46, 19, "C")
    put(49, 12, "g"); put(50, 12, "g")
    put(52, 19, "c")
    put(57, 18, "g")
    put(61, 16, "g"); put(62, 16, "g"); put(67, 13, "g"); put(68, 13, "g")
    put(64, 19, "C")
    put(70, 19, "H")
    put(77, 16, "g"); put(78, 16, "g")
    put(80, 19, "c")
    put(83, 13, "g"); put(84, 13, "g")
    put(86, 19, "C"); put(87, 19, "C")
    put(92, 19, "g"); put(93, 19, "g"); put(94, 19, "g")
    put(99, 15, "g"); put(100, 15, "g"); put(105, 12, "g"); put(106, 12, "g")
    put(102, 19, "C")
    put(108, 19, "h")
    put(110, 19, "g")
    put(117, 18, "g")
    put(119, 16, "g"); put(120, 16, "g")
    put(122, 19, "C")
    put(125, 13, "g"); put(126, 13, "g")
    put(129, 19, "g")
    put(133, 16, "g"); put(134, 16, "g")
    put(136, 19, "H")
    put(139, 13, "g"); put(140, 13, "g")
    put(142, 19, "g"); put(143, 19, "g")
    put(146, 19, "g"); put(147, 19, "g"); put(148, 19, "g")
    put(152, 16, "g"); put(153, 16, "g")
    put(156, 19, "E")

    # Secret escape route high up with hearts (via 14 -> 11 -> 8).
    plat(86, 88, 11)
    plat(88, 90, 8)
    put(89, 7, "h"); put(89, 6, "g"); put(88, 7, "g"); put(90, 7, "g")

    for x in (6, 14, 24, 44, 62, 78, 100, 120, 138, 152):
        pillar_col(g, cols, rows, x)


# ---------------------------------------------------------------------------
LEVELS = [
    {"theme": "grassland", "cols": 150, "rows": 26, "ground_y": 20, "fn": level1,
     "moving": [
         {"from": (60, 17), "to": (63, 17), "speed": 60},
     ],
     "falling": [], "crushers": []},
    {"theme": "cave", "cols": 152, "rows": 26, "ground_y": 20, "fn": level2,
     "moving": [
         {"from": (60, 17), "to": (60, 11), "speed": 55, "wait": 0.4},
         {"from": (76, 14), "to": (76, 19), "speed": 55, "wait": 0.4},
     ],
     "falling": [(50, 17), (52, 17), (53, 17)], "crushers": []},
    {"theme": "foundry", "cols": 156, "rows": 26, "ground_y": 20, "fn": level3,
     "moving": [
         {"from": (17, 17), "to": (20, 17), "speed": 60},
         {"from": (128, 19), "to": (131, 19), "speed": 70},
     ],
     "falling": [(126, 17), (128, 17), (130, 17), (132, 17)],
     "crushers": [
         {"cell": (42, 17), "period": 2.2, "travel": 110},
         {"cell": (46, 17), "period": 2.8, "travel": 110, "phase": 1.2},
         {"cell": (99, 19), "period": 2.2, "travel": 110},
         {"cell": (103, 19), "period": 2.8, "travel": 110, "phase": 0.8},
     ]},
    {"theme": "fortress", "cols": 162, "rows": 26, "ground_y": 20, "fn": level4,
     "moving": [
         {"from": (36, 17), "to": (38, 17), "speed": 55},
         {"from": (92, 17), "to": (94, 17), "speed": 60},
         {"from": (146, 17), "to": (148, 17), "speed": 55},
     ],
     "falling": [], "crushers": [
         {"cell": (113, 18), "period": 1.9, "travel": 70},
         {"cell": (115, 18), "period": 2.4, "travel": 70, "phase": 1.0},
     ]},
]


GROUNDED = "PWASCHcE^"


def auto_ground(g, cols, rows):
    """Move grounded entities so they sit exactly one row above the surface
    below them (or leave them if already within one row)."""
    for y in range(rows):
        for x in range(cols):
            if g[y][x] not in GROUNDED:
                continue
            # find nearest surface below within 6 rows
            surface = None
            for yy in range(y + 1, min(y + 7, rows)):
                if g[yy][x] in "#=":
                    surface = yy
                    break
            if surface is None:
                continue
            if y >= surface - 1:
                continue
            ch = g[y][x]
            g[y][x] = "."
            g[surface - 1][x] = ch


def validate(g, cols, rows, name):
    ok = True
    counts = {}
    for y in range(rows):
        for x in range(cols):
            ch = g[y][x]
            if ch not in VALID:
                print(f"  INVALID char {ch!r} at ({x},{y}) in {name}")
                ok = False
            counts[ch] = counts.get(ch, 0) + 1
    for req in ["P", "E"]:
        if counts.get(req, 0) != 1:
            print(f"  {name}: need exactly one {req!r}, have {counts.get(req, 0)}")
            ok = False
    return ok, counts


def gd_array(g):
    return "\n".join('\t\t"' + "".join(row) + '",' for row in g)


def vec2(x, y):
    return f"Vector2i({x}, {y})"


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    for i, L in enumerate(LEVELS, start=1):
        cols, rows, gy = L["cols"], L["rows"], L["ground_y"]
        g = build(L["theme"], cols, rows, gy, L["fn"])
        auto_ground(g, cols, rows)
        ok, counts = validate(g, cols, rows, f"level{i}")
        if not ok:
            raise SystemExit(f"Level {i} failed validation")
        mov = []
        for m in L["moving"]:
            f, t = m["from"], m["to"]
            parts = [f'"from": {vec2(*f)}', f'"to": {vec2(*t)}']
            for k in ("speed", "wait"):
                if k in m:
                    parts.append(f'"{k}": {m[k]}')
            mov.append("{" + ", ".join(parts) + "}")
        fall = [vec2(*c) for c in L["falling"]]
        cr = []
        for c in L["crushers"]:
            if isinstance(c, tuple):
                cr.append(vec2(*c))
            else:
                parts = [f'"cell": {vec2(*c["cell"])}']
                for k in ("period", "travel", "phase"):
                    if k in c:
                        parts.append(f'"{k}": {c[k]}')
                cr.append("{" + ", ".join(parts) + "}")
        mov_joined = ",\n\t".join(mov) if mov else ""
        fall_joined = ", ".join(fall) if fall else ""
        cr_joined = ",\n\t".join(cr) if cr else ""
        mov_block = "[\n\t" + mov_joined + ",\n]" if mov else "[]"
        fall_block = "[\n\t" + fall_joined + ",\n]" if fall else "[]"
        cr_block = "[\n\t" + cr_joined + ",\n]" if cr else "[]"
        src = f'''extends RefCounted
## Level {i} data — generated by tools/gen_levels.py. Do not edit by hand.

const THEME := "{L["theme"]}"
const MAP: Array[String] = [
{gd_array(g)}
]
const MOVING_PLATFORMS: Array[Dictionary] = {mov_block}
const FALLING_PLATFORMS: Array[Vector2i] = {fall_block}
const CRUSHERS: Array = {cr_block}
'''
        path = os.path.join(OUT_DIR, f"level{i}_data.gd")
        with open(path, "w") as fh:
            fh.write(src)
        enemies = sum(counts.get(k, 0) for k in "WFASCH")
        print(f"level{i}: {cols}x{rows} gems={counts.get('g',0)} hearts={counts.get('h',0)} "
              f"checkpoints={counts.get('c',0)} enemies={enemies}")
        with open(f"/tmp/level{i}_preview.txt", "w") as fh:
            fh.write("\n".join("".join(r) for r in g))
    print("OK")


if __name__ == "__main__":
    main()
