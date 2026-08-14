# Development Guide — Crown of Embers

Architecture, conventions, and the asset pipeline for contributors.

## Engine & versions

- **Godot 4.x** (developed against 4.7.1-stable; 4.4+ required for
  `TileMapLayer` / `Parallax2D`).
- Renderer: **GL Compatibility** (WebGL2-compatible, ideal for 2D pixel art).
- 1920×1080 viewport, `canvas_items` stretch, nearest texture filter,
  camera zoom 2 (world space is 960×540 on screen).

## Node architecture

Every level is one `Node2D` (`scenes/levels/level.tscn`) with:

```
Level (Node2D) — level_base.gd
 ├── ParallaxFar / ParallaxMid / ParallaxNear (Parallax2D + Sprite)
 ├── Ground (TileMapLayer)   — painted at runtime from the level map
 └── Entities (Node2D)       — player, enemies, props, hazards
```

The HUD (`CanvasLayer`, layer 10) is added at runtime; it owns the pause
menu. Autoloads (in load order): `GameManager`, `AudioManager`, `TileDB`,
`SpriteFactory`.

## Level format (ASCII maps)

Level data lives in `scripts/levels/level{N}_data.gd` (generated — edit
`tools/gen_levels.py`, then run it). Each map is an array of strings, one
string per row, one character per 32 px tile:

| char | meaning            | char | meaning          |
|------|--------------------|------|------------------|
| `.`  | empty              | `g`  | gem              |
| `#`  | solid ground       | `h`  | heart pickup     |
| `=`  | one-way platform   | `c`  | checkpoint       |
| `P`  | player spawn       | `E`  | exit door        |
| `W`  | Mossling (walker)  | `~`  | lava             |
| `F`  | Duskwing (flyer)   | `^`  | spikes           |
| `A`  | Boulderback        | `M`  | moving platform  |
| `S`  | Spore Spitter      | `F`  | falling platform |
| `C`  | Vexling (chaser)   | `x`  | crusher          |
| `H`  | Golem (heavy)      | `\|` | deco pillar      |

`M`, `F` and `x` are placed via the `MOVING_PLATFORMS`, `FALLING_PLATFORMS`
and `CRUSHERS` constants in the same file (tile coordinates + tuning).

Design rules enforced by the generator:
- vertical platform hops ≤ 3 tiles (jump apex ≈ 3.9 tiles),
- horizontal gaps ≤ 6 tiles (jump range ≈ 7 tiles),
- exactly one `P` and one `E` per map.

`LevelBase` (`scripts/levels/level_base.gd`) paints the `TileMapLayer`
(auto-selecting top/corner tiles), instantiates entities, wires camera
limits + kill plane, and starts the level music.

## Physics & game feel (`scripts/player/player.gd`)

- `SPEED = 340`, `GRAVITY = 2300`, `JUMP_VELOCITY = -760`
- Coyote time `0.1 s`, jump buffer `0.12 s`
- Jump cut: releasing jump clamps upward velocity to `-320`
- Stomps: player checks slide-collision normals + a foot `Area2D`;
  only while falling (`velocity.y > 0`)
- 3 hearts; invincibility 1.2 s after taking damage
- Death: fall with checkpoint → respawn (hearts refilled);
  no checkpoint → game-over screen

Physics layers: 1 world · 2 player · 4 enemy · 8 projectile ·
16 trigger · 32 hazard · 64 boss.

## Enemies & boss

All enemies extend `scripts/enemies/enemy.gd` (CharacterBody2D) and
implement `ai(delta)`. Contact damage is handled by the base class; stomps
call `take_hit(n, dir, "stomp")`.

`boss.gd` is a hand-rolled state machine:
`ENTER → IDLE → TELEGRAPH → {VOLLEY | HOP | RAIN | SWEEP} → DAZED → …`
- Vulnerable **only** in `DAZED` (after its ground slam).
- Phase 2 at ≤16 HP (enraged volleys, ember rain, spawns 2 Vexlings),
  Phase 3 at ≤8 HP (inferno: faster everything + ground sweep).
- Arena: `boss_arena.tscn` + `boss_arena.gd` (28×26 tiles, walls + 3
  platforms) with the tiled `emberdusk` parallax backdrop
  (`BG_THEME` / `BG_AUTOSCROLL` constants in `boss_arena.gd`).
- Levels can override their background independently of the tile theme:
  add `const BG_THEME := "emberdusk"` to a `level{N}_data.gd` script.

## Asset pipeline

All assets are reproducible from `tools/`:

```text
python3 tools/gen_levels.py      # level maps -> scripts/levels/*.gd
python3 tools/sprites_gen.py     # procedural pixel sprites (player, enemies,
                                 #   boss, props, effects, UI) -> assets/sprites/
python3 tools/tiles_bg_gen.py    # tile atlases + parallax backgrounds
python3 tools/parallax_gen.py    # 32-bit style tiled parallax set
                                 #   ("emberdusk") + previews
python3 tools/audio_gen.py       # chiptune music + SFX (WAV) -> assets/audio/
```

- Sprite scale: 1 art pixel = 2 screen pixels (drawn at 16×24 etc.,
  upscaled with NEAREST to 32×48 etc.). Player frames are 32×48.
- Tile atlases are 256×256 (8×8 grid of 32 px tiles); layout is defined in
  `scripts/autoload/tile_db.gd` (row 0 ground, row 1 platforms, row 2 props).
- Parallax layers are 960×540 (one camera-view at zoom 2), repeated by
  `Parallax2D.repeat_size`. The `emberdusk` set (`tools/parallax_gen.py`)
  is *seamlessly tileable*: features are folded modulo the tile size, and
  gradients use Bayer-ordered dithering for a high-color "32-bit" look.
  Layers are translucent (far sky → mid mountains → near spires) and get a
  slow `Parallax2D.autoscroll` drift in the boss arena; the main menu pans
  them infinitely with `fposmod`.
- Audio: 16-bit 44.1 kHz mono WAV. Music loops; SFX are pooled
  (`AudioManager`, 12 players) on the `Music`/`SFX` buses.

`SpriteFactory` builds `SpriteFrames` at runtime from PNG paths — adding a
new animation means adding frames to the asset folder and the entity's
`_animations()` dict.

## Save data

`user://savegame.json` (see `GameManager`):
`unlocked_levels`, `best_times`, `total_gems`, `game_completed`, `settings`.

## Export & testing

```
# import resources (also catches script errors on load)
godot --headless --path . --import

# run a scene headless for a few frames (smoke test)
godot --headless --path . --quit-after 120

# web + windows exports
godot --headless --path . --export-release "Web" export/web/index.html
godot --headless --path . --export-release "Windows Desktop" export/windows/MARIO2D.exe
```

Manual test checklist (per level): complete the level, reach the hidden
room, die at a checkpoint (respawn), die without a checkpoint (game over),
pause/resume, options sliders, exit-door stats, and (boss) all three
phases + stomp windows.
