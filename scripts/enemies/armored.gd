extends "res://scripts/enemies/enemy.gd"
## Boulderback: armored walker that takes two stomps. The first hit cracks
## its shell (it briefly speeds up), the second defeats it.

const SPEED := 48.0
const SPEED_ENRAGED := 85.0
const LEDGE_CHECK_DIST := 26.0

var _ray_wall: RayCast2D
var _ray_ledge: RayCast2D
var _enraged := false


func _ready() -> void:
	super()
	max_health = 2
	health = 2
	_setup_rays()
	anim.sprite_frames = SpriteFactory.make_sprite_frames(_animations())
	anim.play("walk")


func _animations() -> Dictionary:
	var base := "res://assets/sprites/enemies/boulderback/"
	return {
		"walk": {"frames": [base + "walk_0.png", base + "walk_1.png"], "fps": 5, "loop": true},
	}


func _setup_rays() -> void:
	_ray_wall = RayCast2D.new()
	_ray_wall.target_position = Vector2(18 * facing, 0)
	_ray_wall.collision_mask = 1
	_ray_wall.position = Vector2(0, -16)
	add_child(_ray_wall)
	_ray_ledge = RayCast2D.new()
	_ray_ledge.target_position = Vector2(20 * facing, 22)
	_ray_ledge.collision_mask = 1
	_ray_ledge.position = Vector2(0, -5)
	add_child(_ray_ledge)


func take_hit(amount: int, from_dir: int = 1, kind: String = "hit") -> void:
	if dead:
		return
	health -= amount
	if health <= 0:
		die(kind)
		return
	if not _enraged:
		_enraged = true
		hurt_flash = 0.3
		anim.modulate = Color(1.4, 1.2, 0.8)
		AudioManager.play_sfx(&"stomp")
	else:
		hurt_flash = 0.18
		anim.modulate = Color(2.0, 0.6, 0.6)
		AudioManager.play_sfx(&"stomp")


func ai(_delta: float) -> void:
	var speed := SPEED_ENRAGED if _enraged else SPEED
	velocity.x = facing * speed
	flip_to(facing)
	_ray_wall.target_position = Vector2(18 * facing, 0)
	_ray_ledge.target_position = Vector2(20 * facing, 22)
	_ray_wall.force_raycast_update()
	_ray_ledge.force_raycast_update()
	if _ray_wall.is_colliding() or not _ray_ledge.is_colliding():
		_flip()
