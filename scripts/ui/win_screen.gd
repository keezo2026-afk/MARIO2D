extends Control
## WinScreen: shown after the Ash Warlock is defeated.

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.02, 0.0, 0.94)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.add_theme_constant_override("separation", 14)
	add_child(box)

	var title := Label.new()
	title.text = "THE CROWN IS RESTORED!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 60)
	title.add_theme_color_override("font_color", Color(1, 0.85, 0.35))
	title.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0))
	title.add_theme_constant_override("outline_size", 12)
	box.add_child(title)

	var sub := Label.new()
	sub.text = "The Ash Warlock is defeated, and the ember crown shines once more."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.custom_minimum_size = Vector2(760, 0)
	sub.add_theme_font_size_override("font_size", 26)
	sub.add_theme_color_override("font_color", Color(0.95, 0.92, 0.85))
	box.add_child(sub)

	var stats := Label.new()
	stats.text = "Total gems banked: %d\nBoss time: %s" % [GameManager.total_gems, _fmt(GameManager.level_time)]
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.add_theme_font_size_override("font_size", 24)
	stats.add_theme_color_override("font_color", Color(1, 1, 1))
	box.add_child(stats)

	box.add_child(_make_button("Play Again", _on_play_again))
	box.add_child(_make_button("Main Menu", GameManager.goto_menu))


func _make_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(300, 52)
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(cb)
	return b


func _on_play_again() -> void:
	AudioManager.play_sfx(&"click")
	GameManager.start_level(1)


func _fmt(t: float) -> String:
	var m := int(t) / 60
	var s := int(t) % 60
	return "%02d:%02d" % [m, s]
