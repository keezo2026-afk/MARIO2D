extends StaticBody2D
## MovingPlatform: shuttles between two points at a set speed.
## The player is carried automatically by CharacterBody2D floor logic.

@export var offset_a := Vector2.ZERO
@export var offset_b := Vector2(128, 0)
@export var speed := 70.0
@export var wait_time := 0.0

var _origin := Vector2.ZERO
var _target := 0
var _wait := 0.0
var _dir := 1


func _ready() -> void:
	_origin = global_position


func _physics_process(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		return
	var points: Array[Vector2] = [_origin + offset_a, _origin + offset_b]
	var target: Vector2 = points[_target]
	var to_target: Vector2 = target - global_position
	var dist: float = to_target.length()
	var step := speed * delta
	if dist <= step:
		global_position = target
		_target = 1 - _target
		_wait = wait_time
	else:
		global_position += to_target.normalized() * step
