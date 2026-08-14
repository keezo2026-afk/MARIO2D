extends CharacterBody2D
## EnemyBase: shared behavior for all enemies — health, stomp/damage handling,
## death poofs, and player side-contact damage.

@export var max_health := 1
@export var touch_damage := 1
@export var gravity_enabled := true
@export var gravity_scale := 1.0

var health := 1
var facing := -1
var dead := false
var hurt_flash := 0.0

@onready var anim: AnimatedSprite2D = $Anim


func _ready() -> void:
	add_to_group("enemy")
	health = max_health


func _physics_process(delta: float) -> void:
	if dead:
		return
	if gravity_enabled:
		velocity.y += ProjectSettings.get_setting("physics/2d/default_gravity") * gravity_scale * delta
		velocity.y = minf(velocity.y, 900.0)
	if hurt_flash > 0.0:
		hurt_flash -= delta
		if hurt_flash <= 0.0:
			anim.modulate = Color.WHITE
	ai(delta)
	move_and_slide()
	_check_touch_damage()


## Overridden by each enemy type.
func ai(_delta: float) -> void:
	pass


func _check_touch_damage() -> void:
	if dead or anim == null:
		return
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var collider := col.get_collider()
		if collider != null and collider.is_in_group("player") and collider.has_method("hurt_player"):
			# Only hurt when hitting the player's side (feet below our top).
			var half := 12.0
			var top := global_position.y - half
			if collider.global_position.y > top:
				_hurt_player(collider)
			break


func _hurt_player(player: Node) -> void:
	var dir := 1.0
	if player.global_position.x < global_position.x:
		dir = -1.0
	player.hurt_player(touch_damage, dir)


func take_hit(amount: int, _from_dir: int = 1, kind: String = "hit") -> void:
	if dead:
		return
	health -= amount
	if health <= 0:
		die(kind)
		return
	hurt_flash = 0.18
	if anim:
		anim.modulate = Color(2.0, 0.6, 0.6)
	if kind == "stomp":
		AudioManager.play_sfx(&"stomp")
	else:
		AudioManager.play_sfx(&"enemy_die")


func die(kind: String = "hit") -> void:
	if dead:
		return
	dead = true
	AudioManager.play_sfx(&"enemy_die" if kind != "stomp" else &"stomp")
	_spawn_poof()
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	queue_free()


func _spawn_poof() -> void:
	if not is_inside_tree():
		return
	var p := CPUParticles2D.new()
	p.amount = 10
	p.lifetime = 0.5
	p.one_shot = true
	p.explosiveness = 1.0
	p.spread = 180.0
	p.gravity = Vector2(0, -80)
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 90.0
	p.scale_amount_min = 1.5
	p.scale_amount_max = 3.0
	p.color = Color(1, 1, 1, 0.8)
	p.position = Vector2(0, -12)
	p.emitting = true
	get_parent().add_child(p)
	p.global_position = global_position + Vector2(0, -12)


func flip_to(dir: int) -> void:
	facing = 1 if dir >= 0 else -1
	if anim:
		anim.flip_h = facing < 0


func _flip() -> void:
	flip_to(-facing)
