extends Node
## GameManager: global game state, input setup, persistence and scene flow.
## Autoloaded as the first singleton.

signal hearts_changed(value: int)
signal gems_changed(value: int)
signal level_completed(level_id: int)
signal game_over_triggered
signal boss_defeated
signal settings_changed

const SAVE_PATH := "user://savegame.json"
const LEVEL_SCENES := {
	1: "res://scenes/levels/level1.tscn",
	2: "res://scenes/levels/level2.tscn",
	3: "res://scenes/levels/level3.tscn",
	4: "res://scenes/levels/level4.tscn",
}
const BOSS_SCENE := "res://scenes/levels/boss_arena.tscn"
const LEVEL_NAMES := {
	1: "Verdant Vale",
	2: "Cinder Caverns",
	3: "Ember Foundry",
	4: "Obsidian Keep",
	5: "The Ash Warlock",
}
const MAX_HEARTS := 3

var hearts := MAX_HEARTS
var hearts_max := MAX_HEARTS
## Gems collected during the current level run (for stats + HUD).
var gems_session := 0
## Gems collected in the current level specifically.
var gems_level := 0
var gems_in_level_total := 0

# --- persistence -----------------------------------------------------------
var unlocked_levels: Array[int] = [1]
var best_times: Dictionary = {}          # level_id -> float (seconds)
var total_gems := 0                      # lifetime gems banked
var game_completed := false

# --- settings ---------------------------------------------------------------
var music_volume := 0.8
var sfx_volume := 0.9
var fullscreen := false
var vsync := true

# --- runtime ----------------------------------------------------------------
var current_level := 0                   # 1..4, 5 = boss
var level_time := 0.0
var level_timer_running := false
var checkpoint_position := Vector2.ZERO
var checkpoint_active := false
var is_boss_fight := false
var victory_active := false

var _level_gem_count_at_start := 0


func _ready() -> void:
	_setup_input_map()
	load_save()
	apply_settings()
	process_mode = Node.PROCESS_MODE_ALWAYS


# ---------------------------------------------------------------------------
# Input map (defined in code so project.godot stays lean and portable)
# ---------------------------------------------------------------------------
func _setup_input_map() -> void:
	_add_action("move_left", [KEY_A, KEY_LEFT])
	_add_action("move_right", [KEY_D, KEY_RIGHT])
	_add_action("jump", [KEY_SPACE, KEY_W, KEY_UP, KEY_Z, KEY_X])
	_add_action("pause", [KEY_ESCAPE, KEY_P])
	_add_action("restart", [KEY_R])
	_add_action("ui_back2", [KEY_ESCAPE])
	# Gamepad: jump = face button south (0 on most pads), pause = start (6)
	var joy_jump := InputEventJoypadButton.new()
	joy_jump.button_index = JOY_BUTTON_A
	_add_event("jump", joy_jump)
	var joy_pause := InputEventJoypadButton.new()
	joy_pause.button_index = JOY_BUTTON_START
	_add_event("pause", joy_pause)
	var joy_left := InputEventJoypadMotion.new()
	joy_left.axis = JOY_AXIS_LEFT_X
	joy_left.axis_value = -1.0
	_add_event("move_left", joy_left)
	var joy_right := InputEventJoypadMotion.new()
	joy_right.axis = JOY_AXIS_LEFT_X
	joy_right.axis_value = 1.0
	_add_event("move_right", joy_right)


func _add_action(action: StringName, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.keycode = k
		_add_event(action, ev)


func _add_event(action: StringName, ev: InputEvent) -> void:
	if not InputMap.action_has_event(action, ev):
		InputMap.action_add_event(action, ev)


# ---------------------------------------------------------------------------
# Hearts / gems
# ---------------------------------------------------------------------------
func reset_run_state() -> void:
	hearts = hearts_max
	gems_session = 0
	gems_level = 0
	gems_in_level_total = 0
	victory_active = false
	hearts_changed.emit(hearts)
	gems_changed.emit(gems_session)


func change_hearts(amount: int) -> void:
	hearts = clampi(hearts + amount, 0, hearts_max)
	hearts_changed.emit(hearts)
	if hearts <= 0:
		game_over_triggered.emit()


func collect_gem(value: int = 1) -> void:
	gems_session += value
	gems_level += value
	gems_changed.emit(gems_session)


# ---------------------------------------------------------------------------
# Level flow
# ---------------------------------------------------------------------------
func start_level(level_id: int) -> void:
	current_level = level_id
	is_boss_fight = false
	checkpoint_active = false
	level_time = 0.0
	level_timer_running = true
	reset_run_state()
	get_tree().paused = false
	get_tree().change_scene_to_file(LEVEL_SCENES[level_id])


func start_boss() -> void:
	current_level = 5
	is_boss_fight = true
	checkpoint_active = false
	level_time = 0.0
	level_timer_running = true
	reset_run_state()
	get_tree().paused = false
	get_tree().change_scene_to_file(BOSS_SCENE)


func goto_menu() -> void:
	get_tree().paused = false
	AudioManager.play_music(&"menu")
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func goto_level_select() -> void:
	get_tree().paused = false
	AudioManager.play_music(&"menu")
	get_tree().change_scene_to_file("res://scenes/ui/level_select.tscn")


func _process(delta: float) -> void:
	if level_timer_running:
		level_time += delta


func finish_level() -> void:
	if is_boss_fight:
		return
	level_timer_running = false
	# Bank the gems found in this level.
	total_gems += gems_level
	var best: float = best_times.get(current_level, INF)
	if level_time < best:
		best_times[current_level] = level_time
	if current_level == 4:
		game_completed = true
	if not unlocked_levels.has(current_level + 1) and current_level < 4:
		unlocked_levels.append(current_level + 1)
	save_savegame()
	level_completed.emit(current_level)
	AudioManager.play_sfx(&"level_complete")
	get_tree().change_scene_to_file("res://scenes/ui/level_complete.tscn")


func finish_boss() -> void:
	level_timer_running = false
	game_completed = true
	total_gems += gems_level
	save_savegame()
	boss_defeated.emit()
	AudioManager.play_sfx(&"win")
	get_tree().change_scene_to_file("res://scenes/ui/win_screen.tscn")


func retry_level() -> void:
	if is_boss_fight:
		start_boss()
	else:
		start_level(current_level)


func player_died() -> void:
	level_timer_running = false
	game_over_triggered.emit()
	await get_tree().create_timer(1.0).timeout
	if is_instance_valid(get_tree().current_scene):
		get_tree().change_scene_to_file("res://scenes/ui/game_over.tscn")


# ---------------------------------------------------------------------------
# Settings / persistence
# ---------------------------------------------------------------------------
func apply_settings() -> void:
	var w := get_window()
	if w:
		if fullscreen:
			w.mode = Window.MODE_FULLSCREEN
		else:
			w.mode = Window.MODE_WINDOWED
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	AudioManager.apply_volumes()
	settings_changed.emit()


func set_music_volume(v: float) -> void:
	music_volume = clampf(v, 0.0, 1.0)
	save_savegame()
	apply_settings()


func set_sfx_volume(v: float) -> void:
	sfx_volume = clampf(v, 0.0, 1.0)
	save_savegame()
	apply_settings()


func set_fullscreen(v: bool) -> void:
	fullscreen = v
	save_savegame()
	apply_settings()


func set_vsync(v: bool) -> void:
	vsync = v
	save_savegame()
	apply_settings()


func save_savegame() -> void:
	var data := {
		"unlocked_levels": unlocked_levels,
		"best_times": _serialize_times(),
		"total_gems": total_gems,
		"game_completed": game_completed,
		"settings": {
			"music_volume": music_volume,
			"sfx_volume": sfx_volume,
			"fullscreen": fullscreen,
			"vsync": vsync,
		},
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()


func load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return
	var text := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	if d.has("unlocked_levels"):
		unlocked_levels.clear()
		for id in d["unlocked_levels"]:
			unlocked_levels.append(int(id))
	if d.has("total_gems"):
		total_gems = int(d["total_gems"])
	if d.has("game_completed"):
		game_completed = bool(d["game_completed"])
	if d.has("best_times") and typeof(d["best_times"]) == TYPE_DICTIONARY:
		for k in d["best_times"]:
			best_times[int(k)] = float(d["best_times"][k])
	if d.has("settings") and typeof(d["settings"]) == TYPE_DICTIONARY:
		var s: Dictionary = d["settings"]
		music_volume = float(s.get("music_volume", music_volume))
		sfx_volume = float(s.get("sfx_volume", sfx_volume))
		fullscreen = bool(s.get("fullscreen", fullscreen))
		vsync = bool(s.get("vsync", vsync))


func _serialize_times() -> Dictionary:
	var out := {}
	for k in best_times:
		out[str(k)] = best_times[k]
	return out


func reset_save() -> void:
	unlocked_levels = [1]
	best_times = {}
	total_gems = 0
	game_completed = false
	save_savegame()
