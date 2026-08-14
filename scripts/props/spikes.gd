extends Area2D
## Spikes: static hazard that deals one heart of damage on contact.

@export var damage := 1


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("hurt_player"):
		var dir := 1.0
		if body.global_position.x < global_position.x:
			dir = -1.0
		body.hurt_player(damage, dir)
