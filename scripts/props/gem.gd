extends Area2D
## Gem: collectible that adds to the gem counter. Bobs and spins.

@export var value := 1

var _t := 0.0
var _base_y := 0.0
var _collected := false

@onready var anim: AnimatedSprite2D = $Anim


func _ready() -> void:
	add_to_group("gems")
	GameManager.gems_in_level_total += 1
	_base_y = position.y
	anim.sprite_frames = SpriteFactory.make_sprite_frames(_animations())
	anim.play("spin")
	body_entered.connect(_on_body_entered)


func _animations() -> Dictionary:
	return {
		"spin": {"frames": [
			"res://assets/sprites/props/gem_0.png",
			"res://assets/sprites/props/gem_1.png",
			"res://assets/sprites/props/gem_2.png",
			"res://assets/sprites/props/gem_3.png",
		], "fps": 8, "loop": true},
	}


func _process(delta: float) -> void:
	_t += delta
	position.y = _base_y + sin(_t * 3.0) * 3.0


func _on_body_entered(body: Node2D) -> void:
	if _collected or not body.is_in_group("player"):
		return
	collect()


func collect() -> void:
	_collected = true
	GameManager.collect_gem(value)
	AudioManager.play_sfx(&"gem", 1.1 + randf() * 0.2)
	monitoring = false
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "scale", Vector2(1.6, 1.6), 0.18)
	tw.tween_property(self, "modulate:a", 0.0, 0.22)
	tw.chain().tween_callback(queue_free)
