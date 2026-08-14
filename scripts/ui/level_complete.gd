extends Control
## LevelComplete: stats for the finished level, then Next / Retry / Menu.

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.08, 0.92)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.add_theme_constant_override("separation", 14)
	add_child(box)

	var title := Label.new()
	title.text = "LEVEL COMPLETE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 54)
	title.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6))
	title.add_theme_color_override("font_outline_color", Color(0, 0.1, 0))
	title.add_theme_constant_override("outline_size", 10)
	box.add_child(title)

	var level_name := Label.new()
	level_name.text = GameManager.LEVEL_NAMES.get(GameManager.current_level, "")
	level_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_name.add_theme_font_size_override("font_size", 28)
	level_name.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	box.add_child(level_name)

	var stats := Label.new()
	var time_s := _fmt(GameManager.level_time)
	var gems_s := "%d / %d" % [GameManager.gems_level, GameManager.gems_in_level_total]
	stats.text = "Time: %s      Gems: %s      Banked: %d" % [time_s, gems_s, GameManager.total_gems]
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.add_theme_font_size_override("font_size", 26)
	stats.add_theme_color_override("font_color", Color(1, 1, 1))
	box.add_child(stats)

	var next_id := GameManager.current_level + 1
	if GameManager.current_level < 4:
		var next := Button.new()
		next.text = "Next Level"
		next.custom_minimum_size = Vector2(340, 52)
		next.add_theme_font_size_override("font_size", 24)
		next.pressed.connect(GameManager.start_level.bind(next_id))
		box.add_child(next)
	elif not GameManager.is_boss_fight and GameManager.game_completed:
		var boss := Button.new()
		boss.text = "Face the Ash Warlock"
		boss.custom_minimum_size = Vector2(340, 52)
		boss.add_theme_font_size_override("font_size", 24)
		boss.pressed.connect(GameManager.start_boss)
		box.add_child(boss)

	box.add_child(_make_button("Retry Level", GameManager.retry_level))
	box.add_child(_make_button("Main Menu", GameManager.goto_menu))


func _make_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(280, 48)
	b.add_theme_font_size_override("font_size", 22)
	b.pressed.connect(cb)
	return b


func _fmt(t: float) -> String:
	var m := int(t) / 60
	var s := int(t) % 60
	return "%02d:%02d" % [m, s]
