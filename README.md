# Crown of Embers

A hand-crafted 2D pixel-art platformer made with **Godot 4.x** (GDScript).
Original characters, worlds, music and sound — no third-party IP.

**Milo the fox** must reclaim the **Ember Crown** from **Ember, the Ash
Warlock**, across four worlds and one final boss fight.

---

## Features

- **4 full levels + 1 multi-phase boss arena**
  1. Verdant Vale — bright grassland, teaches the basics
  2. Cinder Caverns — vertical shafts, vine lifts, falling platforms
  3. Ember Foundry — lava, timed crushers, collapsing spans
  4. Obsidian Keep — spike strips, vexlings, golems, lava shafts
  5. The Ash Warlock — a 3-phase boss with telegraphed attacks
- **Responsive platforming feel**
  - Coyote time (~0.1 s) and jump buffering (~0.12 s)
  - Variable jump height (release early = short hop)
  - Acceleration/friction-based movement, stomp bounces
- **6 enemy types**: Mossling (walker), Duskwing (flyer), Boulderback
  (armored, 2 hits), Spore Spitter (ranged), Vexling (chaser), Golem
  (heavy, 3 hits)
- **3-heart health**, invincibility frames, checkpoints, respawn system
- **Collectibles**: spark gems (banked per level), heart pickups,
  hidden bonus rooms in every level
- **Systems**: main menu, level select, pause menu, options (music/SFX
  volume, fullscreen, VSync), level-complete stats, game over, win screen
- **Persistence**: `user://savegame.json` — unlocked levels, best times,
  lifetime gems, completion flag, settings
- **Controls**: A/D or arrows to move, Space/W/Up/Z/X or gamepad A to
  jump, Esc/P or Start to pause, R to restart
- **Presentation**: 1920×1080 (stretchable), pixel-perfect camera zoom,
  parallax backgrounds per world plus a seamless 32-bit style tiled
  ember-dusk sky (boss arena + menu, slow ambient drift), chiptune
  music + SFX (procedurally synthesized), particle effects (dust,
  stomp poofs, explosions, lava)

## System requirements

- Windows 10/11 64-bit (built with the Godot 4.x Windows export template)
- 4 GB RAM, any GPU that supports OpenGL 3.3 / WebGL 2 (web build)
- 60 FPS at 1080p on integrated graphics

## Running

### From the editor (development)

1. Install **Godot 4.4+** (tested with 4.7.1-stable).
2. Open the project: `Project → Import` and select `project.godot`.
3. Press **F5** to run. The first run imports assets automatically.

### Web build

```
godot --headless --path . --export-release "Web" export/web/index.html
# serve export/web/ with any static file server
```

### Windows build

```
godot --headless --path . --export-release "Windows Desktop" export/windows/MARIO2D.exe
```

The exe embeds its data (`embed_pck=true`), so it runs standalone on any
Windows 10/11 x64 machine.

## Project layout

```
project.godot           Engine configuration (1920×1080, GL Compatibility)
export_presets.cfg      Web + Windows export presets
scenes/
  levels/               level1–4 (built from ASCII maps), boss_arena
  player/               Player scene (CharacterBody2D)
  enemies/              Mossling, Duskwing, Boulderback, Spitter,
                        Vexling, Golem, Fireball, boss
  props/                gems, hearts, checkpoints, platforms, hazards, exit
  ui/                   main menu, HUD, pause, options, level select, …
scripts/
  autoload/             GameManager, AudioManager, TileDB, SpriteFactory
  player/  enemies/  props/  levels/  ui/
assets/
  sprites/              pixel-art sprites (procedurally generated)
  sprites/tiles/        per-theme tile atlases (256×256, 32 px tiles)
  backgrounds/          parallax layers (960×540) per world
  audio/                music + SFX (procedural chiptune)
tools/                  generators (levels, sprites, tiles/bg, audio)
docs/                   development documentation
```

## Tips

- Stomp enemies from above; Boulderbacks take two stomps, Golems take three.
- Jump again right after leaving a ledge — coyote time has your back.
- Hidden gem rooms: look for deep pits and high ledges in every level.
- The boss is only vulnerable right after its ground slam — stomp it then.
