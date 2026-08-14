extends Area2D
## Heart pickup: restores one heart, or grants 10 gems when full.

var _collected := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if _collected or not body.is_in_group("player"):
		return
	_collected = true
	if GameManager.hearts < GameManager.hearts_max:
		GameManager.change_hearts(1)
	else:
		GameManager.collect_gem(10)
	AudioManager.play_sfx(&"heart")
	monitoring = false
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "scale", Vector2(1.5, 1.5), 0.18)
	tw.tween_property(self, "modulate:a", 0.0, 0.25)
	tw.chain().tween_callback(queue_free)
