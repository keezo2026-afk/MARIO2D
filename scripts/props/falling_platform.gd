extends StaticBody2D
## FallingPlatform: shakes briefly when stepped on, then drops away and
## respawns after a delay.

@export var shake_time := 0.35
@export var fall_gravity := 700.0
@export var respawn_time := 2.5

enum Phase { IDLE, SHAKING, FALLING, RESPAWNING }

var phase: int = Phase.IDLE
var _timer := 0.0
var _velocity := Vector2.ZERO
var _start_pos := Vector2.ZERO
var _falling := false

@onready var _area: Area2D = $Area


func _ready() -> void:
	_start_pos = global_position
	_area.body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	match phase:
		Phase.SHAKING:
			_timer -= delta
			position = _start_pos + Vector2(randf_range(-1.5, 1.5), randf_range(-0.5, 0.5))
			if _timer <= 0.0:
				phase = Phase.FALLING
				_falling = true
				collision_layer = 0
		Phase.FALLING:
			_velocity.y += fall_gravity * delta
			global_position += _velocity * delta
			if global_position.y > _start_pos.y + 600.0:
				phase = Phase.RESPAWNING
				_timer = respawn_time
				global_position = Vector2(_start_pos.x, _start_pos.y + 600.0)
		Phase.RESPAWNING:
			_timer -= delta
			position = _start_pos
			if _timer <= 0.0:
				phase = Phase.IDLE
				_falling = false
				collision_layer = 1
				modulate.a = 1.0


func _on_body_entered(body: Node2D) -> void:
	if phase == Phase.IDLE and body.is_in_group("player"):
		phase = Phase.SHAKING
		_timer = shake_time
		AudioManager.play_sfx(&"crusher", 0.6)
