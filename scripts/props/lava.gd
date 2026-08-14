extends Area2D
## Lava: deadly hazard. Touching it deals enough damage to empty the hearts
## bar, sending the player to a checkpoint or game over.

@onready var anim: AnimatedSprite2D = $Anim


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	anim.sprite_frames = SpriteFactory.make_sprite_frames(_animations())
	anim.play("flow")


func _animations() -> Dictionary:
	return {
		"flow": {"frames": [
			"res://assets/sprites/effects/lava_0.png",
			"res://assets/sprites/effects/lava_1.png",
		], "fps": 6, "loop": true},
	}


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("hurt_player"):
		AudioManager.play_sfx(&"splash")
		body.hurt_player(GameManager.hearts_max, 0)
