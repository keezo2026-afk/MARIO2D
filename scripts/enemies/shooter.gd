extends "res://scripts/enemies/enemy.gd"
## Spore Spitter: stationary enemy that fires projectiles at the player when
## it gets close. Defeated with a stomp (approach from above).

const FIRE_INTERVAL := 2.4
const FIRE_RANGE := 420.0
const PROJECTILE_SCENE := preload("res://scenes/enemies/fireball.tscn")

var _timer := 1.4
var _charge := 0.0


func _ready() -> void:
	super()
	gravity_enabled = true
	anim.sprite_frames = SpriteFactory.make_sprite_frames(_animations())
	anim.play("idle")


func _animations() -> Dictionary:
	var base := "res://assets/sprites/enemies/spitter/"
	return {
		"idle": {"frames": [base + "idle_0.png", base + "idle_1.png"], "fps": 3, "loop": true},
	}


func ai(delta: float) -> void:
	velocity.x = 0.0
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var dist := global_position.distance_to(player.global_position)
	if dist > FIRE_RANGE:
		_timer = FIRE_INTERVAL * 0.6
		return
	var dir := signf(player.global_position.x - global_position.x)
	if dir != 0.0:
		flip_to(int(dir))
	_timer -= delta
	if _timer <= 0.0:
		_timer = FIRE_INTERVAL
		_fire(dir)


func _fire(dir: float) -> void:
	var fb: CharacterBody2D = PROJECTILE_SCENE.instantiate()
	fb.global_position = global_position + Vector2(18 * dir, -16)
	fb.setup(dir, 260.0, 1)
	get_parent().add_child(fb)
	AudioManager.play_sfx(&"fireball", 1.0 + randf() * 0.15)
	anim.play("idle")
	anim.frame = 0
