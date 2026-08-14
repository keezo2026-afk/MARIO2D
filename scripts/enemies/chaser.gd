extends "res://scripts/enemies/enemy.gd"
## Vexling: patrols slowly, then charges at the player when they get close.
## Loses interest if the player escapes its range.

const PATROL_SPEED := 40.0
const CHASE_SPEED := 150.0
const DETECT_RANGE := 230.0
const LOSE_RANGE := 420.0
const LEDGE_CHECK_DIST := 24.0

var _ray_wall: RayCast2D
var _ray_ledge: RayCast2D
var _chasing := false
var _patrol_dir := -1


func _ready() -> void:
	super()
	_setup_rays()
	anim.sprite_frames = SpriteFactory.make_sprite_frames(_animations())
	anim.play("walk")


func _animations() -> Dictionary:
	var base := "res://assets/sprites/enemies/vexling/"
	return {
		"walk": {"frames": [base + "walk_0.png", base + "walk_1.png"], "fps": 8, "loop": true},
	}


func _setup_rays() -> void:
	_ray_wall = RayCast2D.new()
	_ray_wall.target_position = Vector2(14 * facing, 0)
	_ray_wall.collision_mask = 1
	_ray_wall.position = Vector2(0, -12)
	add_child(_ray_wall)
	_ray_ledge = RayCast2D.new()
	_ray_ledge.target_position = Vector2(16 * facing, 18)
	_ray_ledge.collision_mask = 1
	_ray_ledge.position = Vector2(0, -4)
	add_child(_ray_ledge)


func ai(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var dist := global_position.distance_to(player.global_position)
	if _chasing:
		if dist > LOSE_RANGE:
			_chasing = false
	else:
		if dist < DETECT_RANGE:
			_chasing = true
	var speed := CHASE_SPEED if _chasing else PATROL_SPEED
	var dir := _patrol_dir
	if _chasing:
		dir = signf(player.global_position.x - global_position.x)
		if dir == 0.0:
			dir = facing
	velocity.x = dir * speed
	flip_to(int(dir))
	_ray_wall.target_position = Vector2(14 * facing, 0)
	_ray_ledge.target_position = Vector2(16 * facing, 18)
	_ray_wall.force_raycast_update()
	_ray_ledge.force_raycast_update()
	if _ray_wall.is_colliding() or not _ray_ledge.is_colliding():
		_patrol_dir = -_patrol_dir
		if not _chasing:
			_flip()
