extends Control
## PauseMenu: dim overlay with Resume / Restart / Options (embedded) / Quit.

var _main_page: Control
var _options_page: Control


var _resume_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	_main_page = _build_main_page()
	add_child(_main_page)
	_options_page = _build_options_page()
	_options_page.visible = false
	add_child(_options_page)


func _build_main_page() -> Control:
	var page := Control.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_STOP

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.add_theme_constant_override("separation", 14)
	page.add_child(box)

	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", Color(1, 0.95, 0.85))
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	title.add_theme_constant_override("outline_size", 10)
	box.add_child(title)

	_resume_button = _make_button("Resume", _on_resume)
	box.add_child(_resume_button)
	box.add_child(_make_button("Restart Level", _on_restart))
	box.add_child(_make_button("Options", _on_options))
	box.add_child(_make_button("Quit to Menu", _on_quit))
	return page


func focus_first() -> void:
	if _resume_button:
		_resume_button.grab_focus()


func _process(_delta: float) -> void:
	if visible and Input.is_action_just_pressed("pause"):
		_on_resume()


func _build_options_page() -> Control:
	var page := Control.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.add_child(dim)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.add_theme_constant_override("separation", 12)
	page.add_child(box)

	var title := Label.new()
	title.text = "OPTIONS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color(1, 0.95, 0.85))
	box.add_child(title)

	box.add_child(_make_slider("Music Volume", GameManager.music_volume, _on_music_changed))
	box.add_child(_make_slider("SFX Volume", GameManager.sfx_volume, _on_sfx_changed))
	box.add_child(_make_toggle("Fullscreen", GameManager.fullscreen, _on_fullscreen_toggled))
	box.add_child(_make_toggle("VSync", GameManager.vsync, _on_vsync_toggled))
	box.add_child(_make_button("Back", _on_options_back))
	return page


func _make_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(280, 48)
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(cb)
	return b


func _make_slider(label_text: String, value: float, cb: Callable) -> Control:
	var hb := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(200, 40)
	lbl.add_theme_font_size_override("font_size", 22)
	hb.add_child(lbl)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	slider.custom_minimum_size = Vector2(220, 40)
	slider.value_changed.connect(cb)
	hb.add_child(slider)
	return hb


func _make_toggle(label_text: String, value: bool, cb: Callable) -> Control:
	var hb := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(200, 40)
	lbl.add_theme_font_size_override("font_size", 22)
	hb.add_child(lbl)
	var toggle := CheckButton.new()
	toggle.button_pressed = value
	toggle.toggled.connect(cb)
	hb.add_child(toggle)
	return hb


func _on_resume() -> void:
	AudioManager.play_sfx(&"click")
	visible = false
	get_tree().paused = false


func _on_restart() -> void:
	AudioManager.play_sfx(&"click")
	get_tree().paused = false
	GameManager.retry_level()


func _on_quit() -> void:
	AudioManager.play_sfx(&"click")
	get_tree().paused = false
	GameManager.goto_menu()


func _on_options() -> void:
	AudioManager.play_sfx(&"click")
	_main_page.visible = false
	_options_page.visible = true


func _on_options_back() -> void:
	AudioManager.play_sfx(&"click")
	_options_page.visible = false
	_main_page.visible = true


func _on_music_changed(v: float) -> void:
	GameManager.set_music_volume(v)


func _on_sfx_changed(v: float) -> void:
	GameManager.set_sfx_volume(v)


func _on_fullscreen_toggled(v: bool) -> void:
	GameManager.set_fullscreen(v)


func _on_vsync_toggled(v: bool) -> void:
	GameManager.set_vsync(v)
