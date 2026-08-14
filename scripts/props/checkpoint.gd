extends Area2D
## Checkpoint: flags the respawn point for the current run.

var _active := false

@onready var anim: AnimatedSprite2D = $Anim


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if _active or not body.is_in_group("player"):
		return
	_activate()


func _activate() -> void:
	_active = true
	GameManager.checkpoint_position = global_position + Vector2(0, -40)
	GameManager.checkpoint_active = true
	AudioManager.play_sfx(&"checkpoint")
	anim.play("active")
