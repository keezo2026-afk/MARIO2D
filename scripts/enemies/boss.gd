extends CharacterBody2D
## Boss: Ember the Ash Warlock. A three-phase arena fight.
## Phase 1: fireball volleys and ground-slamming hops.
## Phase 2: enraged — denser volleys, ember rain, summons vexlings.
## Phase 3: inferno — faster everything plus a sweeping dash.

const MAX_HP := 24.0
const PHASE2_AT := 16.0
const PHASE3_AT := 8.0
const FIREBALL_SCENE := preload("res://scenes/enemies/fireball.tscn")
const VEXLING_SCENE := preload("res://scenes/enemies/chaser.tscn")

enum State { ENTER, IDLE, TELEGRAPH, HOP_TELEGRAPH, VOLLEY, HOP_RISE, RAIN, SWEEP, DAZED, DYING }

var hp := MAX_HP
var state: int = State.ENTER
var phase := 1
var _t := 0.0
var _timer := 0.0
var _target_x := 0.0
var _dir := -1.0
var _vexlings_spawned := false
var _dead := false
var _intro_done := false
var _sweeping := false

var arena_min_x := 60.0
var arena_max_x := 860.0
var ground_y := 640.0
var hover_y := 470.0

@onready var anim: AnimatedSprite2D = $Anim
@onready var contact_area: Area2D = $Contact


func _ready() -> void:
	add_to_group("enemy")
	anim.sprite_frames = SpriteFactory.make_sprite_frames(_animations())
	anim.play("hover")
	contact_area.body_entered.connect(_on_contact)
	_show_intro()


func _on_contact(body: Node2D) -> void:
	if _dead or state == State.DYING:
		return
	if body.is_in_group("player") and body.has_method("hurt_player"):
		var dir := 1.0
		if body.global_position.x < global_position.x:
			dir = -1.0
		body.hurt_player(1, dir)


func _animations() -> Dictionary:
	var base := "res://assets/sprites/boss/"
	return {
		"hover": {"frames": [base + "hover_0.png", base + "hover_1.png"], "fps": 6, "loop": true},
		"slam": {"frames": [base + "slam_0.png"], "fps": 1, "loop": false},
		"dazed": {"frames": [base + "dazed_0.png"], "fps": 1, "loop": false},
		"die": {"frames": [base + "die_0.png", base + "die_1.png", base + "die_2.png"], "fps": 6, "loop": false},
	}


func _show_intro() -> void:
	AudioManager.play_sfx(&"boss_roar")
	var layer := CanvasLayer.new()
	layer.layer = 20
	var overlay := ColorRect.new()
	overlay.color = Color(0.02, 0.01, 0.01, 0.85)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(overlay)
	var label := Label.new()
	label.text = "EMBER, THE ASH WARLOCK"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 64)
	label.add_theme_color_override("font_color", Color(1, 0.5, 0.25))
	label.add_theme_color_override("font_outline_color", Color(0.05, 0, 0))
	label.add_theme_constant_override("outline_size", 12)
	label.set_anchors_preset(Control.PRESET_CENTER)
	label.position = Vector2(-400, -60)
	label.size = Vector2(800, 80)
	overlay.add_child(label)
	var sub := Label.new()
	sub.text = "The final battle"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 26)
	sub.add_theme_color_override("font_color", Color(1, 0.85, 0.7))
	sub.set_anchors_preset(Control.PRESET_CENTER)
	sub.position = Vector2(-200, 20)
	sub.size = Vector2(400, 40)
	overlay.add_child(sub)
	get_tree().root.add_child(layer)
	var tw := create_tween()
	tw.tween_interval(2.4)
	tw.tween_property(overlay, "color:a", 0.0, 0.6)
	tw.tween_callback(layer.queue_free)
	tw.tween_callback(func(): _intro_done = true)


func setup_arena(min_x: float, max_x: float, ground: float) -> void:
	arena_min_x = min_x
	arena_max_x = max_x
	ground_y = ground
	hover_y = ground - 170.0


func _physics_process(delta: float) -> void:
	if _dead or not _intro_done:
		return
	_t += delta
	match state:
		State.ENTER:
			position.y = move_toward(position.y, hover_y, 60.0 * delta)
			velocity = Vector2.ZERO
			if position.y <= hover_y + 2.0:
				state = State.IDLE
				_timer = 1.0
		State.IDLE:
			_idle(delta)
		State.TELEGRAPH:
			_timer -= delta
			if _timer <= 0.0:
				anim.modulate = Color.WHITE
				match _pending:
					"volley":
						state = State.VOLLEY
					"hop":
						state = State.HOP_RISE
					"rain":
						state = State.RAIN
					"sweep":
						state = State.SWEEP
					_:
						state = State.IDLE
						_timer = 1.0
		State.HOP_TELEGRAPH:
			_timer -= delta
			if _timer <= 0.0:
				_slam()
		State.VOLLEY:
			_volley(delta)
		State.HOP_RISE:
			position.y = move_toward(position.y, hover_y - 90.0, 120.0 * delta)
			if position.y <= hover_y - 88.0:
				state = State.HOP_TELEGRAPH
				_timer = 0.55
		State.RAIN:
			_rain(delta)
		State.SWEEP:
			_sweep(delta)
		State.DAZED:
			_dazed(delta)


func _idle(delta: float) -> void:
	_timer -= delta
	var player := get_tree().get_first_node_in_group("player")
	if player:
		_target_x = clampf(player.global_position.x, arena_min_x + 60, arena_max_x - 60)
	global_position.x = move_toward(global_position.x, _target_x, 70.0 * delta)
	velocity = Vector2.ZERO
	if _timer <= 0.0:
		_start_attack()


func _start_attack() -> void:
	anim.modulate = Color(2.0, 2.0, 2.0)
	var r := randf()
	if phase == 1:
		if r < 0.55:
			_begin_volley()
		else:
			_begin_hop()
	elif phase == 2:
		if r < 0.35:
			_begin_volley()
		elif r < 0.7:
			_begin_hop()
		else:
			_begin_rain()
	else:
		if r < 0.25:
			_begin_volley()
		elif r < 0.55:
			_begin_hop()
		elif r < 0.8:
			_begin_rain()
		else:
			_begin_sweep()


func _begin_volley() -> void:
	state = State.TELEGRAPH
	_timer = 0.45
	_pending = "volley"


func _begin_hop() -> void:
	state = State.TELEGRAPH
	_timer = 0.4
	_pending = "hop"
	var player := get_tree().get_first_node_in_group("player")
	if player:
		_target_x = clampf(player.global_position.x, arena_min_x + 60, arena_max_x - 60)


func _begin_rain() -> void:
	state = State.TELEGRAPH
	_timer = 0.4
	_pending = "rain"


func _begin_sweep() -> void:
	state = State.TELEGRAPH
	_timer = 0.5
	_pending = "sweep"


var _pending := ""


func _volley(_delta: float) -> void:
	var shots := 3
	if phase == 2:
		shots = 5
	elif phase == 3:
		shots = 7
	var player := get_tree().get_first_node_in_group("player")
	var dir := -1.0
	if player:
		dir = 1.0 if player.global_position.x > global_position.x else -1.0
	_dir = dir
	var speed := 240.0 if phase == 1 else (300.0 if phase == 2 else 360.0)
	var spread := 14.0
	for i in shots:
		var fb: CharacterBody2D = FIREBALL_SCENE.instantiate()
		fb.global_position = global_position + Vector2(24 * _dir, -30)
		var angle := deg_to_rad(-(shots - 1) * spread * 0.5 + i * spread)
		fb.setup(_dir, speed, 1, angle)
		get_parent().add_child(fb)
	AudioManager.play_sfx(&"fireball")
	state = State.IDLE
	_timer = 1.4 if phase == 1 else (1.1 if phase == 2 else 0.9)


func _slam() -> void:
	global_position.x = _target_x
	global_position.y = ground_y + 10.0
	_shake(0.35, 10.0)
	AudioManager.play_sfx(&"crusher", 0.8)
	var dirs := [-1.0, 1.0]
	for d in dirs:
		for i in 3:
			var fb: CharacterBody2D = FIREBALL_SCENE.instantiate()
			fb.global_position = global_position + Vector2(0, -40)
			fb.setup(d, 200.0 + i * 40.0, 1, 0.0)
			get_parent().add_child(fb)
	state = State.DAZED
	_timer = 1.8
	anim.play("dazed")


func _dazed(delta: float) -> void:
	velocity = Vector2.ZERO
	_timer -= delta
	anim.modulate = Color(1.6, 1.5, 0.7) if int(_t * 10) % 2 == 0 else Color(1.0, 1.0, 1.0)
	if _timer <= 0.0:
		anim.modulate = Color.WHITE
		anim.play("hover")
		state = State.IDLE
		_timer = 1.0


func _rain(_delta: float) -> void:
	var drops := 6 if phase == 2 else 9
	for i in drops:
		var fb: CharacterBody2D = FIREBALL_SCENE.instantiate()
		var x := randf_range(arena_min_x + 40, arena_max_x - 40)
		fb.global_position = Vector2(x, 40.0)
		fb.setup(1.0, 260.0, 1, deg_to_rad(80 + randf_range(-10, 10)))
		get_parent().add_child(fb)
	AudioManager.play_sfx(&"fireball")
	state = State.IDLE
	_timer = 1.6


func _sweep(_delta: float) -> void:
	if not _sweeping:
		_sweeping = true
		var player := get_tree().get_first_node_in_group("player")
		if player:
			_dir = 1.0 if player.global_position.x > global_position.x else -1.0
		global_position.y = ground_y + 10.0
		AudioManager.play_sfx(&"boss_roar")
		anim.play("hover")
	velocity.x = _dir * 430.0
	global_position.x += velocity.x * _delta
	if global_position.x <= arena_min_x + 30 or global_position.x >= arena_max_x - 30:
		state = State.IDLE
		_timer = 0.8
		_sweeping = false
		velocity = Vector2.ZERO


# ---------------------------------------------------------------------------
func take_hit(amount: int, _from_dir: int = 1, kind: String = "hit") -> void:
	if _dead or state != State.DAZED:
		return
	hp -= amount
	_emit_hit_particles()
	AudioManager.play_sfx(&"stomp", 1.2)
	_update_hud()
	if hp <= 0.0:
		_die()
		return
	if phase == 1 and hp <= PHASE2_AT:
		_enter_phase(2)
	elif phase == 2 and hp <= PHASE3_AT:
		_enter_phase(3)


func _update_hud() -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("set_boss_hp"):
		hud.set_boss_hp(hp / MAX_HP)


func _enter_phase(new_phase: int) -> void:
	phase = new_phase
	AudioManager.play_sfx(&"boss_roar")
	_shake(0.5, 14.0)
	anim.modulate = Color.WHITE
	anim.play("hover")
	state = State.IDLE
	_timer = 1.6
	if phase == 2 and not _vexlings_spawned:
		_vexlings_spawned = true
		for i in 2:
			var vx: Node2D = VEXLING_SCENE.instantiate()
			vx.global_position = Vector2(arena_min_x + 80 + i * 60, ground_y - 40)
			get_parent().add_child(vx)


func _die() -> void:
	_dead = true
	state = State.DYING
	velocity = Vector2.ZERO
	collision_layer = 0
	contact_area.monitoring = false
	anim.play("die")
	AudioManager.play_sfx(&"explode")
	_shake(0.8, 16.0)
	for i in 14:
		_spawn_ember_particle()
	await get_tree().create_timer(2.2).timeout
	GameManager.finish_boss()


func _spawn_ember_particle() -> void:
	var p := CPUParticles2D.new()
	p.amount = 12
	p.lifetime = 0.8
	p.one_shot = true
	p.explosiveness = 1.0
	p.spread = 180.0
	p.gravity = Vector2(0, -60)
	p.initial_velocity_min = 60.0
	p.initial_velocity_max = 160.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.0
	p.color = Color(1.0, 0.55, 0.15, 0.95)
	p.emitting = true
	get_parent().add_child(p)
	p.global_position = global_position + Vector2(randf_range(-40, 40), randf_range(-60, 0))


func _emit_hit_particles() -> void:
	var p := CPUParticles2D.new()
	p.amount = 8
	p.lifetime = 0.4
	p.one_shot = true
	p.explosiveness = 1.0
	p.spread = 180.0
	p.gravity = Vector2(0, -80)
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 120.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 3.0
	p.color = Color(1.0, 0.85, 0.4, 0.9)
	p.emitting = true
	get_parent().add_child(p)
	p.global_position = global_position + Vector2(0, -50)


func _shake(duration: float, magnitude: float) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var cam: Camera2D = player.get_node_or_null("Camera")
	if cam == null:
		return
	var tw := create_tween()
	var start := cam.offset
	for i in int(duration / 0.04):
		tw.tween_property(cam, "offset", start + Vector2(randf_range(-magnitude, magnitude), randf_range(-magnitude, magnitude)), 0.04)
	tw.tween_property(cam, "offset", start, 0.1)
