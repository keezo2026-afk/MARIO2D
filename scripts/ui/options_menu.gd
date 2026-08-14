extends Control
## OptionsMenu: music/SFX sliders, fullscreen and VSync toggles, reset progress.

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.92)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.add_theme_constant_override("separation", 14)
	add_child(box)

	var title := Label.new()
	title.text = "OPTIONS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", Color(1, 0.9, 0.6))
	box.add_child(title)

	box.add_child(_make_slider("Music Volume", GameManager.music_volume, _on_music))
	box.add_child(_make_slider("SFX Volume", GameManager.sfx_volume, _on_sfx))
	box.add_child(_make_toggle("Fullscreen", GameManager.fullscreen, _on_fullscreen))
	box.add_child(_make_toggle("VSync", GameManager.vsync, _on_vsync))
	box.add_child(_make_button("Reset Progress", _on_reset))
	box.add_child(_make_button("Back", _on_back))


func _make_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(300, 48)
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(cb)
	return b


func _make_slider(label_text: String, value: float, cb: Callable) -> Control:
	var hb := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(220, 40)
	lbl.add_theme_font_size_override("font_size", 22)
	hb.add_child(lbl)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	slider.custom_minimum_size = Vector2(260, 40)
	slider.value_changed.connect(cb)
	hb.add_child(slider)
	return hb


func _make_toggle(label_text: String, value: bool, cb: Callable) -> Control:
	var hb := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(220, 40)
	lbl.add_theme_font_size_override("font_size", 22)
	hb.add_child(lbl)
	var toggle := CheckButton.new()
	toggle.button_pressed = value
	toggle.toggled.connect(cb)
	hb.add_child(toggle)
	return hb


func _on_music(v: float) -> void:
	GameManager.set_music_volume(v)


func _on_sfx(v: float) -> void:
	GameManager.set_sfx_volume(v)


func _on_fullscreen(v: bool) -> void:
	GameManager.set_fullscreen(v)


func _on_vsync(v: bool) -> void:
	GameManager.set_vsync(v)


var _confirm := false


func _on_reset() -> void:
	if not _confirm:
		_confirm = true
		AudioManager.play_sfx(&"click")
		await get_tree().create_timer(2.0).timeout
		_confirm = false
		return
	GameManager.reset_save()
	_confirm = false
	AudioManager.play_sfx(&"click")


func _on_back() -> void:
	AudioManager.play_sfx(&"click")
	queue_free()
