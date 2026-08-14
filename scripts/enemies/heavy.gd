extends "res://scripts/enemies/enemy.gd"
## Golem: slow, massive walker that takes three stomps and deals two hearts
## of damage on contact. Found deep in the Obsidian Keep.

const SPEED := 26.0
const LEDGE_CHECK_DIST := 34.0

var _ray_wall: RayCast2D
var _ray_ledge: RayCast2D


func _ready() -> void:
	super()
	max_health = 3
	health = 3
	touch_damage = 2
	_setup_rays()
	anim.sprite_frames = SpriteFactory.make_sprite_frames(_animations())
	anim.play("walk")


func _animations() -> Dictionary:
	var base := "res://assets/sprites/enemies/golem/"
	return {
		"walk": {"frames": [base + "walk_0.png", base + "walk_1.png"], "fps": 4, "loop": true},
	}


func _setup_rays() -> void:
	_ray_wall = RayCast2D.new()
	_ray_wall.target_position = Vector2(22 * facing, 0)
	_ray_wall.collision_mask = 1
	_ray_wall.position = Vector2(0, -22)
	add_child(_ray_wall)
	_ray_ledge = RayCast2D.new()
	_ray_ledge.target_position = Vector2(24 * facing, 26)
	_ray_ledge.collision_mask = 1
	_ray_ledge.position = Vector2(0, -6)
	add_child(_ray_ledge)


func ai(_delta: float) -> void:
	velocity.x = facing * SPEED
	flip_to(facing)
	_ray_wall.target_position = Vector2(22 * facing, 0)
	_ray_ledge.target_position = Vector2(24 * facing, 26)
	_ray_wall.force_raycast_update()
	_ray_ledge.force_raycast_update()
	if _ray_wall.is_colliding() or not _ray_ledge.is_colliding():
		_flip()
