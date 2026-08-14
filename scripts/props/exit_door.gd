extends Area2D
## ExitDoor: touching it finishes the level (or the boss fight).

@export var is_final := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	var anim: AnimatedSprite2D = $Anim
	anim.sprite_frames = SpriteFactory.make_sprite_frames({
		"closed": {"frames": ["res://assets/sprites/props/door_closed.png"], "fps": 1, "loop": false},
		"open": {"frames": ["res://assets/sprites/props/door_open.png"], "fps": 1, "loop": false},
	})
	anim.play("closed")


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	AudioManager.play_sfx(&"door")
	if is_final:
		GameManager.finish_boss()
	else:
		GameManager.finish_level()
