extends Control
## GameOver: shown after the player runs out of hearts without a checkpoint.

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.08, 0.01, 0.01, 0.92)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.add_theme_constant_override("separation", 16)
	add_child(box)

	var title := Label.new()
	title.text = "GAME OVER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 66)
	title.add_theme_color_override("font_color", Color(1, 0.35, 0.25))
	title.add_theme_color_override("font_outline_color", Color(0.1, 0, 0))
	title.add_theme_constant_override("outline_size", 12)
	box.add_child(title)

	var sub := Label.new()
	sub.text = "The embers grow dim..."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 24)
	sub.add_theme_color_override("font_color", Color(0.9, 0.8, 0.7))
	box.add_child(sub)

	box.add_child(_make_button("Retry Level", GameManager.retry_level))
	box.add_child(_make_button("Main Menu", GameManager.goto_menu))


func _make_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(300, 52)
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(cb)
	return b
