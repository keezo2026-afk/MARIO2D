extends "res://scripts/enemies/enemy.gd"
## Mossling: basic ground walker that patrols back and forth and turns at
## walls and ledges. Defeated with a single stomp.

const SPEED := 60.0
const LEDGE_CHECK_DIST := 26.0

var _ray_turn_wall: RayCast2D
var _ray_ledge: RayCast2D


func _ready() -> void:
	super()
	_setup_rays()
	anim.sprite_frames = SpriteFactory.make_sprite_frames(_animations())
	anim.play("walk")


func _animations() -> Dictionary:
	var base := "res://assets/sprites/enemies/mossling/"
	return {
		"walk": {"frames": [base + "walk_0.png", base + "walk_1.png"], "fps": 6, "loop": true},
	}


func _setup_rays() -> void:
	_ray_turn_wall = RayCast2D.new()
	_ray_turn_wall.target_position = Vector2(16 * facing, 0)
	_ray_turn_wall.collision_mask = 1
	_ray_turn_wall.position = Vector2(0, -14)
	add_child(_ray_turn_wall)
	_ray_ledge = RayCast2D.new()
	_ray_ledge.target_position = Vector2(18 * facing, 20)
	_ray_ledge.collision_mask = 1
	_ray_ledge.position = Vector2(0, -4)
	add_child(_ray_ledge)
	_ray_turn_wall.force_raycast_update()
	_ray_ledge.force_raycast_update()


func ai(_delta: float) -> void:
	velocity.x = facing * SPEED
	flip_to(facing)
	_ray_turn_wall.target_position = Vector2(16 * facing, 0)
	_ray_ledge.target_position = Vector2(18 * facing, 20)
	_ray_turn_wall.force_raycast_update()
	_ray_ledge.force_raycast_update()
	if _ray_turn_wall.is_colliding() or not _ray_ledge.is_colliding():
		_flip()
