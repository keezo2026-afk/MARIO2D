extends "res://scripts/enemies/enemy.gd"
## Duskwing: flying enemy that hovers in a sine-wave pattern around its
## spawn point. Stomping it is the only way to defeat it safely.

const SPEED := 55.0
const AMPLITUDE := 30.0

var _home := Vector2.ZERO
var _t := 0.0


func _ready() -> void:
	super()
	gravity_enabled = false
	_home = global_position
	anim.sprite_frames = SpriteFactory.make_sprite_frames(_animations())
	anim.play("fly")


func _animations() -> Dictionary:
	var base := "res://assets/sprites/enemies/duskwing/"
	return {
		"fly": {"frames": [base + "fly_0.png", base + "fly_1.png"], "fps": 8, "loop": true},
	}


func ai(delta: float) -> void:
	_t += delta
	var target := _home + Vector2(sin(_t * 1.6) * AMPLITUDE * facing, sin(_t * 2.3) * 14.0)
	velocity = (target - global_position) * 3.0
	velocity.x = clampf(velocity.x, -SPEED, SPEED)
	velocity.y = clampf(velocity.y, -SPEED * 0.6, SPEED * 0.6)
	flip_to(facing)
