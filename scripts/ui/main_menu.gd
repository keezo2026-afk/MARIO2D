extends Control
## MainMenu: title screen with animated background, Play / Options / Quit.

var _title: Label
var _t := 0.0
var _options: Control


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_background()
	_build_ui()
	AudioManager.play_music(&"menu")


func _build_background() -> void:
	var bg := Sprite2D.new()
	bg.texture = load("res://assets/backgrounds/grassland_far.png") if ResourceLoader.exists("res://assets/backgrounds/grassland_far.png") else null
	bg.centered = false
	bg.scale = Vector2(2, 2)
	bg.modulate = Color(1, 1, 1, 0.85)
	add_child(bg)
	var bg2 := Sprite2D.new()
	bg2.texture = load("res://assets/backgrounds/grassland_mid.png") if ResourceLoader.exists("res://assets/backgrounds/grassland_mid.png") else null
	bg2.centered = false
	bg2.scale = Vector2(2, 2)
	bg2.modulate = Color(1, 1, 1, 0.7)
	add_child(bg2)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.05, 0.1, 0.35)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)


func _build_ui() -> void:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.add_theme_constant_override("separation", 16)
	add_child(box)

	_title = Label.new()
	_title.text = "CROWN OF EMBERS"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 84)
	_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	_title.add_theme_color_override("font_outline_color", Color(0.15, 0.05, 0))
	_title.add_theme_constant_override("outline_size", 14)
	box.add_child(_title)

	var subtitle := Label.new()
	subtitle.text = "A pixel-platforming quest through four worlds and one final boss"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 24)
	subtitle.add_theme_color_override("font_color", Color(0.9, 0.9, 0.85))
	subtitle.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	subtitle.add_theme_constant_override("outline_size", 6)
	box.add_child(subtitle)

	box.add_child(_make_button("Play", _on_play))
	box.add_child(_make_button("Options", _on_options))
	box.add_child(_make_button("Quit", _on_quit))

	var version := Label.new()
	version.text = "v1.0.0  •  a 2D platformer made with Godot"
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	version.add_theme_font_size_override("font_size", 16)
	version.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	version.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	version.position = Vector2(-360, -28)
	version.size = Vector2(340, 24)
	add_child(version)


func _make_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(320, 56)
	b.add_theme_font_size_override("font_size", 26)
	b.pressed.connect(cb)
	return b


func _process(delta: float) -> void:
	_t += delta
	var s := 1.0 + sin(_t * 1.8) * 0.012
	_title.scale = Vector2(s, s)


func _on_play() -> void:
	AudioManager.play_sfx(&"click")
	GameManager.goto_level_select()


func _on_options() -> void:
	AudioManager.play_sfx(&"click")
	_options = load("res://scenes/ui/options_menu.tscn").instantiate()
	add_child(_options)


func _on_quit() -> void:
	get_tree().quit()
