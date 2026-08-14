extends Node2D
## LevelBase: builds a full level from ASCII map data (tiles, enemies, props),
## wires the camera, HUD and music. Used by levels 1-4.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const HUD_SCENE := preload("res://scenes/ui/hud.tscn")
const MUSIC_FOR_LEVEL := {1: &"level1", 2: &"level2", 3: &"level3", 4: &"level4"}

const ENTITY_SCENES := {
	"W": "res://scenes/enemies/walker.tscn",
	"F": "res://scenes/enemies/flyer.tscn",
	"A": "res://scenes/enemies/armored.tscn",
	"S": "res://scenes/enemies/shooter.tscn",
	"C": "res://scenes/enemies/chaser.tscn",
	"H": "res://scenes/enemies/heavy.tscn",
	"g": "res://scenes/props/gem.tscn",
	"h": "res://scenes/props/heart_pickup.tscn",
	"c": "res://scenes/props/checkpoint.tscn",
	"E": "res://scenes/props/exit_door.tscn",
	"~": "res://scenes/props/lava.tscn",
	"^": "res://scenes/props/spikes.tscn",
}

const BG_TEXTURES := {
	"far": "res://assets/backgrounds/%s_far.png",
	"mid": "res://assets/backgrounds/%s_mid.png",
	"near": "res://assets/backgrounds/%s_near.png",
}

var level_id := 1
var player: CharacterBody2D

@onready var parallax_far: Parallax2D = $ParallaxFar
@onready var parallax_mid: Parallax2D = $ParallaxMid
@onready var parallax_near: Parallax2D = $ParallaxNear
@onready var ground: TileMapLayer = $Ground
@onready var entities: Node2D = $Entities


func setup(level_id: int) -> void:
	self.level_id = level_id


func _ready() -> void:
	level_id = GameManager.current_level if GameManager.current_level > 0 else level_id
	var data := _load_data()
	if data == null:
		push_error("Level %d: no data script found" % level_id)
		return
	_build(data)
	AudioManager.play_music(MUSIC_FOR_LEVEL.get(level_id, &"menu"))
	var hud: CanvasLayer = HUD_SCENE.instantiate()
	add_child(hud)


func _load_data() -> GDScript:
	var path := "res://scripts/levels/level%d_data.gd" % level_id
	if not ResourceLoader.exists(path):
		return null
	return load(path)


# ---------------------------------------------------------------------------
func _build(data: GDScript) -> void:
	var theme: String = data.THEME
	# Levels may override the background theme independently of the tile
	# theme (e.g. const BG_THEME := "emberdusk" in the level data script).
	var consts: Dictionary = data.get_script_constant_map()
	var bg_theme: String = consts.get("BG_THEME", theme)
	var map: Array = data.MAP
	var rows: int = map.size()
	var cols: int = 0
	for row in map:
		cols = maxi(cols, row.length())

	# Background parallax layers.
	_set_parallax(parallax_far, bg_theme, "far", 0.15)
	_set_parallax(parallax_mid, bg_theme, "mid", 0.3)
	_set_parallax(parallax_near, bg_theme, "near", 0.6)

	# Terrain.
	var ts: TileSet = TileDB.get_tileset(theme)
	if ts == null:
		push_error("No tileset for theme " + theme)
		return
	ground.tile_set = ts
	ground.collision_enabled = true
	ground.modulate = Color(1, 1, 1)

	var solid := {}
	for y in rows:
		var row: String = map[y]
		for x in row.length():
			var ch := row[x]
			if ch == "#":
				solid[Vector2i(x, y)] = true

	for y in rows:
		var row: String = map[y]
		for x in row.length():
			var ch := row[x]
			var cell := Vector2i(x, y)
			match ch:
				"#":
					ground.set_cell(cell, 0, _ground_tile(cell, solid))
				"=":
					ground.set_cell(cell, 0, _platform_tile(cell, map))

	# Entities. Grounded characters sit one row above the surface, so we
	# spawn them half a tile lower (their feet then settle on the surface).
	for y in rows:
		var row: String = map[y]
		for x in row.length():
			var ch := row[x]
			if ch == "." or ch == "#" or ch == "=" or ch == "M" or ch == "F" or ch == "x":
				continue
			if ch == "P":
				_spawn_player(Vector2(x, y))
				continue
			if ENTITY_SCENES.has(ch):
				var grounded := ch in "WASCHcE^"
				_spawn_entity(ENTITY_SCENES[ch], Vector2(x, y), grounded)

	# Special placements.
	_spawn_moving_platforms(data)
	_spawn_falling_platforms(data)
	_spawn_crushers(data)

	# Camera + kill plane.
	var world_rect := Rect2(0, 0, cols * TileDB.TILE_SIZE, rows * TileDB.TILE_SIZE)
	if player:
		player.setup_camera_limits(world_rect)
	var kill := Area2D.new()
	kill.name = "KillPlane"
	kill.collision_layer = 0
	kill.collision_mask = 2
	var kill_shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(cols * TileDB.TILE_SIZE * 2.0, 40.0)
	kill_shape.shape = rect
	kill.add_child(kill_shape)
	kill.position = Vector2(cols * TileDB.TILE_SIZE * 0.5, rows * TileDB.TILE_SIZE + 40.0)
	kill.body_entered.connect(_on_kill_plane)
	add_child(kill)


func _ground_tile(cell: Vector2i, solid: Dictionary) -> Vector2i:
	var above := solid.has(cell + Vector2i.UP)
	var left := solid.has(cell + Vector2i.LEFT)
	var right := solid.has(cell + Vector2i.RIGHT)
	if not above:
		if not left:
			return TileDB.GROUND_TOP_LEFT
		if not right:
			return TileDB.GROUND_TOP_RIGHT
		return TileDB.GROUND_TOP
	return TileDB.GROUND_FILL


func _platform_tile(cell: Vector2i, map: Array) -> Vector2i:
	var left := _is_platform(map, cell + Vector2i.LEFT)
	var right := _is_platform(map, cell + Vector2i.RIGHT)
	if not left:
		return TileDB.PLATFORM_LEFT
	if not right:
		return TileDB.PLATFORM_RIGHT
	return TileDB.PLATFORM_MID


func _is_platform(map: Array, cell: Vector2i) -> bool:
	if cell.y < 0 or cell.y >= map.size():
		return false
	var row: String = map[cell.y]
	return cell.x >= 0 and cell.x < row.length() and row[cell.x] == "="


# ---------------------------------------------------------------------------
func _spawn_player(cell: Vector2i) -> void:
	player = PLAYER_SCENE.instantiate()
	player.position = _cell_center(cell) + Vector2(0, TileDB.TILE_SIZE * 0.5)
	entities.add_child(player)


func _spawn_entity(scene_path: String, cell: Vector2i, grounded: bool = false) -> void:
	var scene: PackedScene = load(scene_path)
	var inst := scene.instantiate()
	var pos := _cell_center(cell)
	if grounded:
		pos += Vector2(0, TileDB.TILE_SIZE * 0.5)
	inst.position = pos
	entities.add_child(inst)


func _spawn_moving_platforms(data: GDScript) -> void:
	if not data.MOVING_PLATFORMS:
		return
	for entry in data.MOVING_PLATFORMS:
		var scene: PackedScene = load("res://scenes/props/moving_platform.tscn")
		var mp := scene.instantiate()
		var from_cell: Vector2i = entry["from"]
		var to_cell: Vector2i = entry["to"]
		mp.position = _cell_center(from_cell)
		mp.offset_a = Vector2.ZERO
		mp.offset_b = Vector2(to_cell - from_cell) * TileDB.TILE_SIZE
		mp.speed = entry.get("speed", 70.0)
		mp.wait_time = entry.get("wait", 0.0)
		_set_platform_texture(mp, data.THEME)
		entities.add_child(mp)


func _spawn_falling_platforms(data: GDScript) -> void:
	if not data.FALLING_PLATFORMS:
		return
	for cell: Vector2i in data.FALLING_PLATFORMS:
		var scene: PackedScene = load("res://scenes/props/falling_platform.tscn")
		var fp := scene.instantiate()
		fp.position = _cell_center(cell)
		_set_platform_texture(fp, data.THEME)
		entities.add_child(fp)


func _spawn_crushers(data: GDScript) -> void:
	if not data.CRUSHERS:
		return
	for entry in data.CRUSHERS:
		var scene: PackedScene = load("res://scenes/props/crusher.tscn")
		var cr := scene.instantiate()
		if entry is Vector2i:
			cr.position = _cell_center(entry)
		else:
			cr.position = _cell_center(entry["cell"])
			cr.period = entry.get("period", 1.8)
			cr.travel = entry.get("travel", 64.0)
			cr.offset_phase = entry.get("phase", 0.0)
		entities.add_child(cr)


func _set_platform_texture(node: Node, theme: String) -> void:
	var path := "res://assets/sprites/props/platform_%s.png" % theme
	if ResourceLoader.exists(path):
		var spr: Sprite2D = node.get_node_or_null("Sprite")
		if spr:
			spr.texture = load(path)


func _set_parallax(px: Parallax2D, theme: String, layer: String, scale: float) -> void:
	var path: String = BG_TEXTURES[layer] % theme
	if not ResourceLoader.exists(path):
		push_warning("Missing parallax texture: " + path)
		return
	px.scroll_scale = Vector2(scale, scale)
	px.repeat_size = Vector2(960, 540)
	var spr := px.get_node_or_null("Sprite")
	if spr:
		spr.texture = load(path)


func _on_kill_plane(_body: Node2D) -> void:
	if player and not player.is_queued_for_deletion() and player.has_method("die"):
		player.die()


func _cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * TileDB.TILE_SIZE + TileDB.TILE_SIZE * 0.5, cell.y * TileDB.TILE_SIZE + TileDB.TILE_SIZE * 0.5)
