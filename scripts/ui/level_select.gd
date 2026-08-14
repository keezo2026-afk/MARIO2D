extends Control
## LevelSelect: choose among unlocked levels and the boss fight.

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.08, 0.9)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.add_theme_constant_override("separation", 12)
	add_child(box)

	var title := Label.new()
	title.text = "CHOOSE YOUR PATH"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", Color(1, 0.9, 0.6))
	box.add_child(title)

	var levels := [
		[1, "Verdant Vale"],
		[2, "Cinder Caverns"],
		[3, "Ember Foundry"],
		[4, "Obsidian Keep"],
	]
	for entry in levels:
		var id: int = entry[0]
		var name: String = entry[1]
		var locked := not GameManager.unlocked_levels.has(id)
		var time_str := ""
		if GameManager.best_times.has(id):
			time_str = "   best: " + _fmt(GameManager.best_times[id])
		var b := Button.new()
		b.text = ("🔒  " if locked else "") + ("Level %d — %s" % [id, name]) + time_str
		b.custom_minimum_size = Vector2(560, 52)
		b.add_theme_font_size_override("font_size", 22)
		b.disabled = locked
		b.pressed.connect(_on_level.bind(id))
		box.add_child(b)

	var boss_locked := not GameManager.game_completed
	var boss := Button.new()
	boss.text = ("🔒  " if boss_locked else "") + "Final Boss — The Ash Warlock"
	boss.custom_minimum_size = Vector2(560, 52)
	boss.add_theme_font_size_override("font_size", 22)
	boss.disabled = boss_locked
	boss.pressed.connect(_on_boss)
	box.add_child(boss)

	box.add_child(_make_back())


func _make_back() -> Button:
	var b := Button.new()
	b.text = "Back"
	b.custom_minimum_size = Vector2(240, 46)
	b.add_theme_font_size_override("font_size", 22)
	b.pressed.connect(GameManager.goto_menu)
	return b


func _on_level(id: int) -> void:
	AudioManager.play_sfx(&"click")
	GameManager.start_level(id)


func _on_boss() -> void:
	AudioManager.play_sfx(&"click")
	GameManager.start_boss()


func _fmt(t: float) -> String:
	var m := int(t) / 60
	var s := int(t) % 60
	return "%02d:%02d" % [m, s]
