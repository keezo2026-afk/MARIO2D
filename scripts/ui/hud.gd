extends CanvasLayer
## HUD: hearts, gem counter, timer, level name, boss bar and pause handling.

var _heart_icons: Array[TextureRect] = []
var _gem_icon: TextureRect
var _gem_label: Label
var _time_label: Label
var _level_label: Label
var _boss_bar: TextureProgressBar
var _boss_name: Label
var _pause_menu: Control
var _pause_ready := false


func _ready() -> void:
	layer = 10
	_build_hud()
	GameManager.hearts_changed.connect(_on_hearts_changed)
	GameManager.gems_changed.connect(_on_gems_changed)
	_on_hearts_changed(GameManager.hearts)
	_on_gems_changed(GameManager.gems_session)
	_level_label.text = GameManager.LEVEL_NAMES.get(GameManager.current_level, "")
	_level_label.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(3.0)
	tw.tween_property(_level_label, "modulate:a", 0.0, 0.8)
	if GameManager.is_boss_fight:
		_boss_bar.visible = true
		_boss_name.visible = true


func _build_hud() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Hearts (top-left)
	var hearts_row := HBoxContainer.new()
	hearts_row.position = Vector2(24, 18)
	hearts_row.add_theme_constant_override("separation", 8)
	root.add_child(hearts_row)
	for i in GameManager.hearts_max:
		var tr := TextureRect.new()
		tr.custom_minimum_size = Vector2(34, 30)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hearts_row.add_child(tr)
		_heart_icons.append(tr)
	_update_heart_textures()

	# Gems (top-right)
	var gems_row := HBoxContainer.new()
	gems_row.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	gems_row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	gems_row.position = Vector2(-160, 20)
	gems_row.add_theme_constant_override("separation", 10)
	var gems_hbox := Control.new()
	gems_hbox.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	gems_hbox.custom_minimum_size = Vector2(400, 60)
	gems_hbox.add_child(gems_row)
	root.add_child(gems_hbox)

	_gem_icon = TextureRect.new()
	_gem_icon.custom_minimum_size = Vector2(26, 26)
	_gem_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_gem_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gems_row.add_child(_gem_icon)
	_gem_label = Label.new()
	_gem_label.add_theme_font_size_override("font_size", 26)
	_gem_label.add_theme_color_override("font_color", Color(1, 1, 1))
	_gem_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_gem_label.add_theme_constant_override("outline_size", 6)
	_gem_label.text = "0"
	gems_row.add_child(_gem_label)

	_time_label = Label.new()
	_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_time_label.position = Vector2(-120, 44)
	_time_label.size = Vector2(120, 30)
	_time_label.add_theme_font_size_override("font_size", 20)
	_time_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	gems_hbox.add_child(_time_label)

	# Level name (top-center)
	_level_label = Label.new()
	_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_level_label.position = Vector2(0, 16)
	_level_label.size = Vector2(960, 40)
	_level_label.add_theme_font_size_override("font_size", 30)
	_level_label.add_theme_color_override("font_color", Color(1, 0.95, 0.8))
	_level_label.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0))
	_level_label.add_theme_constant_override("outline_size", 8)
	root.add_child(_level_label)

	# Boss bar (bottom-center)
	var boss_box := Control.new()
	boss_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	boss_box.position.y = -140
	root.add_child(boss_box)
	_boss_name = Label.new()
	_boss_name.text = "EMBER, THE ASH Warlock".to_upper()
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_name.position = Vector2(-300, 0)
	_boss_name.size = Vector2(600, 30)
	_boss_name.add_theme_font_size_override("font_size", 22)
	_boss_name.add_theme_color_override("font_color", Color(1, 0.7, 0.4))
	_boss_name.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_boss_name.add_theme_constant_override("outline_size", 6)
	boss_box.add_child(_boss_name)
	_boss_bar = TextureProgressBar.new()
	_boss_bar.position = Vector2(-300, 34)
	_boss_bar.size = Vector2(600, 22)
	_boss_bar.min_value = 0.0
	_boss_bar.max_value = 1.0
	_boss_bar.value = 1.0
	_boss_bar.show_percentage = false
	_boss_bar.fill_mode = TextureProgressBar.FILL_LEFT_TO_RIGHT
	_boss_bar.texture_progress = _make_bar_texture()
	boss_box.add_child(_boss_bar)
	_boss_bar.visible = false
	_boss_name.visible = false

	_set_icon_textures()

	# Pause menu (instantiated lazily)
	var pm: PackedScene = load("res://scenes/ui/pause_menu.tscn")
	if pm:
		_pause_menu = pm.instantiate()
		add_child(_pause_menu)
		_pause_menu.visible = false
		_pause_ready = true


func _make_bar_texture() -> GradientTexture2D:
	var gt := GradientTexture2D.new()
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0.9, 0.25, 0.15), Color(1, 0.55, 0.2)])
	gt.gradient = grad
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(1, 0)
	gt.width = 600
	gt.height = 22
	return gt


func _update_heart_textures() -> void:
	var full: Texture2D = load("res://assets/sprites/ui/heart_full.png") if ResourceLoader.exists("res://assets/sprites/ui/heart_full.png") else null
	var empty: Texture2D = load("res://assets/sprites/ui/heart_empty.png") if ResourceLoader.exists("res://assets/sprites/ui/heart_empty.png") else null
	for i in _heart_icons.size():
		_heart_icons[i].texture = full if i < GameManager.hearts else empty


func _set_icon_textures() -> void:
	if _gem_icon:
		_gem_icon.texture = load("res://assets/sprites/ui/gem_icon.png") if ResourceLoader.exists("res://assets/sprites/ui/gem_icon.png") else null


func _on_hearts_changed(_v: int) -> void:
	_update_heart_textures()


func _on_gems_changed(v: int) -> void:
	_gem_label.text = str(v)


func _process(delta: float) -> void:
	if _time_label:
		if GameManager.level_timer_running:
			_time_label.text = _fmt(GameManager.level_time)
	if Input.is_action_just_pressed("pause") and not GameManager.victory_active:
		_toggle_pause()


func _fmt(t: float) -> String:
	var m := int(t) / 60
	var s := int(t) % 60
	return "%02d:%02d" % [m, s]


func _toggle_pause() -> void:
	if not _pause_ready:
		return
	var paused := get_tree().paused
	get_tree().paused = not paused
	_pause_menu.visible = not paused
	if not paused:
		AudioManager.play_sfx(&"click")
		_pause_menu.call("focus_first")


func set_boss_hp(fraction: float) -> void:
	if _boss_bar:
		_boss_bar.value = clampf(fraction, 0.0, 1.0)
