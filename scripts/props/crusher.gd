extends Area2D
## Crusher: a piston-style hazard that repeatedly rises and falls.
## Timing is the challenge — it deals one heart on contact.

@export var travel := 64.0
@export var period := 1.8
@export var offset_phase := 0.0

var _base := Vector2.ZERO
var _t := 0.0


func _ready() -> void:
	_base = global_position
	_t = offset_phase
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	_t += delta * TAU / period
	global_position = _base + Vector2(0, (sin(_t) * 0.5 + 0.5) * travel)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("hurt_player"):
		AudioManager.play_sfx(&"crusher")
		var dir := 1.0
		if body.global_position.x < global_position.x:
			dir = -1.0
		body.hurt_player(1, dir)
