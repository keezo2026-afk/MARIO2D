extends CharacterBody2D
## Player: responsive platformer controls with coyote time, jump buffering,
## variable jump height, stomp attacks and 3-heart health.

const SPEED := 340.0
const ACCEL := 2600.0
const AIR_ACCEL := 1900.0
const FRICTION := 2600.0
const AIR_FRICTION := 900.0
const GRAVITY := 2300.0
const MAX_FALL := 1050.0
const JUMP_VELOCITY := -760.0
const JUMP_CUT_VELOCITY := -320.0
const COYOTE_TIME := 0.1
const JUMP_BUFFER := 0.12
const STOMP_BOUNCE := -540.0
const INVINCIBLE_TIME := 1.2
const HURT_KNOCKBACK_X := 320.0
const HURT_KNOCKBACK_Y := -380.0

enum State { IDLE, RUN, JUMP, FALL, HURT, DEAD }

var state: int = State.IDLE
var facing := 1
var coyote_timer := 0.0
var jump_buffer_timer := 0.0
var was_on_floor := true
var invincible := false
var _invincible_timer := 0.0
var _dead := false
var _hurt_lock := 0.0

@onready var anim: AnimatedSprite2D = $Anim
@onready var collision: CollisionShape2D = $Collision
@onready var stomp_area: Area2D = $StompArea
@onready var hurtbox: Area2D = $Hurtbox
@onready var dust: CPUParticles2D = $Dust

signal jumped
signal landed


func _ready() -> void:
	add_to_group("player")
	anim.sprite_frames = SpriteFactory.make_sprite_frames(_animations())
	anim.play("idle")
	$Camera.position.y = -80.0
	dust.emitting = false


func _animations() -> Dictionary:
	var base := "res://assets/sprites/player/"
	return {
		"idle": {"frames": [base + "idle_0.png", base + "idle_1.png"], "fps": 4, "loop": true},
		"run": {"frames": [base + "run_0.png", base + "run_1.png", base + "run_2.png", base + "run_3.png"], "fps": 12, "loop": true},
		"jump": {"frames": [base + "jump_0.png"], "fps": 1, "loop": false},
		"fall": {"frames": [base + "fall_0.png"], "fps": 1, "loop": false},
		"hurt": {"frames": [base + "hurt_0.png"], "fps": 1, "loop": false},
		"die": {"frames": [base + "die_0.png", base + "die_1.png"], "fps": 5, "loop": false},
	}


func _physics_process(delta: float) -> void:
	if _dead:
		velocity = Vector2.ZERO
		return
	if state == State.HURT:
		_hurt_lock -= delta
		if _hurt_lock <= 0.0:
			state = State.IDLE
		# Fall out of hurt lock: gravity still applies
		velocity.y += GRAVITY * delta
		velocity.y = minf(velocity.y, MAX_FALL)
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
		move_and_slide()
		_update_invincibility(delta)
		_update_anim()
		return

	# --- timers ---
	if is_on_floor():
		coyote_timer = COYOTE_TIME
	else:
		coyote_timer -= delta
	if Input.is_action_just_pressed("jump"):
		jump_buffer_timer = JUMP_BUFFER
	else:
		jump_buffer_timer -= delta

	# --- gravity ---
	velocity.y += GRAVITY * delta
	velocity.y = minf(velocity.y, MAX_FALL)

	# --- horizontal ---
	var dir := Input.get_axis("move_left", "move_right")
	if dir != 0.0:
		var accel := ACCEL if is_on_floor() else AIR_ACCEL
		velocity.x = move_toward(velocity.x, dir * SPEED, accel * delta)
		facing = 1 if dir > 0 else -1
	else:
		var fric := FRICTION if is_on_floor() else AIR_FRICTION
		velocity.x = move_toward(velocity.x, 0.0, fric * delta)

	# --- jump (coyote + buffer) ---
	if jump_buffer_timer > 0.0 and coyote_timer > 0.0:
		velocity.y = JUMP_VELOCITY
		jump_buffer_timer = 0.0
		coyote_timer = 0.0
		state = State.JUMP
		spawn_dust()
		AudioManager.play_sfx(&"jump", 0.9 + randf() * 0.2)
		jumped.emit()

	# --- variable jump height ---
	if Input.is_action_just_released("jump") and velocity.y < JUMP_CUT_VELOCITY:
		velocity.y = JUMP_CUT_VELOCITY

	# --- landing ---
	if not was_on_floor and is_on_floor():
		state = State.IDLE
		AudioManager.play_sfx(&"land", 0.9 + randf() * 0.2)
		spawn_dust()
		landed.emit()
	was_on_floor = is_on_floor()

	move_and_slide()
	_check_stomps()

	# --- state from movement ---
	if state != State.HURT:
		if not is_on_floor():
			state = State.JUMP if velocity.y < 0.0 else State.FALL
		elif absf(velocity.x) > 10.0:
			state = State.RUN
		else:
			state = State.IDLE

	_update_invincibility(delta)
	_update_anim()


func _check_stomps() -> void:
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var collider := col.get_collider()
		if collider != null and collider.is_in_group("enemy") and not collider.is_queued_for_deletion():
			var normal := col.get_normal()
			# Stomp only when moving downward onto the enemy's top.
			if velocity.y > 0.0 and normal.y < -0.5:
				_stomp(collider)
				break
	# Fallback: foot-area detection while falling (catches small enemies).
	if velocity.y > 0.0:
		for body in stomp_area.get_overlapping_bodies():
			if body != null and body.is_in_group("enemy") and not body.is_queued_for_deletion():
				_stomp(body)


func _stomp(enemy: Node) -> void:
	if _dead or not enemy.has_method("take_hit"):
		return
	velocity.y = STOMP_BOUNCE
	AudioManager.play_sfx(&"stomp", 0.9 + randf() * 0.2)
	enemy.take_hit(1, facing, "stomp")


func hurt_player(amount: int = 1, from_dir: int = 1) -> void:
	if _dead or invincible or state == State.HURT:
		return
	invincible = true
	_invincible_timer = INVINCIBLE_TIME
	state = State.HURT
	_hurt_lock = 0.4
	velocity.x = HURT_KNOCKBACK_X * from_dir
	velocity.y = HURT_KNOCKBACK_Y
	GameManager.change_hearts(-amount)
	AudioManager.play_sfx(&"hurt")
	if GameManager.hearts <= 0:
		die()
	_update_anim()


func die() -> void:
	if _dead:
		return
	_dead = true
	state = State.DEAD
	velocity = Vector2.ZERO
	collision.set_deferred("disabled", true)
	anim.play("die")
	AudioManager.play_sfx(&"death")
	await get_tree().create_timer(1.1).timeout
	if GameManager.checkpoint_active:
		_respawn_at_checkpoint()
	else:
		GameManager.player_died()


func _respawn_at_checkpoint() -> void:
	_dead = false
	state = State.IDLE
	velocity = Vector2.ZERO
	global_position = GameManager.checkpoint_position
	GameManager.hearts = GameManager.hearts_max
	GameManager.hearts_changed.emit(GameManager.hearts)
	invincible = true
	_invincible_timer = 2.0
	collision.set_deferred("disabled", false)
	anim.play("idle")
	_show_checkpoint_popup()


func _show_checkpoint_popup() -> void:
	var lbl := Label.new()
	lbl.text = "CHECKPOINT"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 28)
	lbl.position = Vector2(-160, -220)
	lbl.modulate = Color(1, 0.95, 0.6, 0)
	add_child(lbl)
	var tw := create_tween()
	tw.tween_property(lbl, "modulate:a", 1.0, 0.2)
	tw.tween_interval(0.7)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.4)
	tw.tween_callback(lbl.queue_free)


func _update_invincibility(delta: float) -> void:
	if not invincible:
		return
	_invincible_timer -= delta
	if _invincible_timer <= 0.0:
		invincible = false
		anim.modulate = Color.WHITE
	else:
		anim.modulate = Color(1, 1, 1, 0.4) if int(_invincible_timer * 14.0) % 2 == 0 else Color(1, 1, 1, 0.9)


func _update_anim() -> void:
	anim.flip_h = facing < 0
	match state:
		State.HURT:
			anim.play("hurt")
		State.DEAD:
			anim.play("die")
		_:
			if not is_on_floor():
				anim.play("jump" if velocity.y < 0.0 else "fall")
			elif absf(velocity.x) > 10.0:
				anim.play("run")
			else:
				anim.play("idle")


func spawn_dust() -> void:
	dust.restart()
	dust.emitting = true


## Called by the level builder after the level is constructed.
func setup_camera_limits(rect: Rect2) -> void:
	$Camera.limit_left = int(rect.position.x)
	$Camera.limit_top = int(rect.position.y)
	$Camera.limit_right = int(rect.end.x)
	$Camera.limit_bottom = int(rect.end.y)
