extends Node2D
## BossArena: builds the enclosed arena for the Ash Warlock fight.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const BOSS_SCENE := preload("res://scenes/enemies/boss.tscn")
const HUD_SCENE := preload("res://scenes/ui/hud.tscn")

const THEME := "fortress"
const BG_THEME := "emberdusk"
const BG_AUTOSCROLL := {  # slow ambient drift so the dusk sky feels alive
	"far": Vector2(5, 0),
	"mid": Vector2(11, 0),
	"near": Vector2(0, 0),
}
const COLS := 28
const ROWS := 26
const GROUND_Y := 20

@onready var parallax_far: Parallax2D = $ParallaxFar
@onready var parallax_mid: Parallax2D = $ParallaxMid
@onready var parallax_near: Parallax2D = $ParallaxNear
@onready var ground: TileMapLayer = $Ground
@onready var entities: Node2D = $Entities


func _ready() -> void:
	_build_background()
	_build_terrain()
	_spawn_entities()
	_setup_camera_and_kill()
	AudioManager.play_music(&"boss")
	var hud: CanvasLayer = HUD_SCENE.instantiate()
	add_child(hud)


func _build_background() -> void:
	_set_parallax(parallax_far, "far", 0.12)
	_set_parallax(parallax_mid, "mid", 0.25)
	_set_parallax(parallax_near, "near", 0.5)


func _set_parallax(px: Parallax2D, layer: String, scale: float) -> void:
	var path := "res://assets/backgrounds/%s_%s.png" % [BG_THEME, layer]
	if not ResourceLoader.exists(path):
		push_warning("Missing parallax texture: " + path)
		return
	px.scroll_scale = Vector2(scale, scale)
	px.repeat_size = Vector2(960, 540)
	px.autoscroll = BG_AUTOSCROLL.get(layer, Vector2.ZERO)
	var spr := px.get_node_or_null("Sprite")
	if spr:
		spr.texture = load(path)


func _build_terrain() -> void:
	var ts: TileSet = TileDB.get_tileset(THEME)
	ground.tile_set = ts
	ground.collision_enabled = true

	# Floor.
	for x in COLS:
		for y in range(GROUND_Y, ROWS):
			ground.set_cell(Vector2i(x, y), 0, TileDB.GROUND_TOP if y == GROUND_Y else TileDB.GROUND_FILL)
	# Side walls.
	for x in [0, 1, COLS - 2, COLS - 1]:
		for y in ROWS:
			ground.set_cell(Vector2i(x, y), 0, TileDB.WALL)
	# Floating platforms.
	for plat_cells in [[Vector2i(4, 16), Vector2i(5, 16), Vector2i(6, 16)],
			[Vector2i(12, 13), Vector2i(13, 13), Vector2i(14, 13), Vector2i(15, 13)],
			[Vector2i(21, 16), Vector2i(22, 16), Vector2i(23, 16)]]:
		for i in plat_cells.size():
			var cell: Vector2i = plat_cells[i]
			var tile := TileDB.PLATFORM_MID
			if i == 0:
				tile = TileDB.PLATFORM_LEFT
			elif i == plat_cells.size() - 1:
				tile = TileDB.PLATFORM_RIGHT
			ground.set_cell(cell, 0, tile)


func _spawn_entities() -> void:
	var player := PLAYER_SCENE.instantiate()
	player.position = Vector2(3.5 * 32.0, 19.5 * 32.0)
	entities.add_child(player)

	var boss := BOSS_SCENE.instantiate()
	boss.position = Vector2(14.5 * 32.0, 16.0 * 32.0)
	boss.setup_arena(80.0, COLS * 32.0 - 80.0, GROUND_Y * 32.0)
	entities.add_child(boss)


func _setup_camera_and_kill() -> void:
	var world_rect := Rect2(0, 0, COLS * 32.0, ROWS * 32.0)
	var player := get_tree().get_first_node_in_group("player")
	if player:
		player.setup_camera_limits(world_rect)
	var kill := Area2D.new()
	kill.name = "KillPlane"
	kill.collision_layer = 0
	kill.collision_mask = 2
	var kill_shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(COLS * 32.0 * 2.0, 40.0)
	kill_shape.shape = rect
	kill.add_child(kill_shape)
	kill.position = Vector2(COLS * 32.0 * 0.5, ROWS * 32.0 + 40.0)
	kill.body_entered.connect(_on_kill_plane)
	add_child(kill)


func _on_kill_plane(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("die"):
		body.die()
