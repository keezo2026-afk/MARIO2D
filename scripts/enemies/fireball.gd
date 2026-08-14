extends CharacterBody2D
## Fireball: projectile fired by Spore Spitters (cave spores) and the boss.
## Travels horizontally, explodes on walls or when it hits the player.

const SPEED := 260.0

var _dir := 1.0
var _damage := 1
var _dead := false

@onready var anim: AnimatedSprite2D = $Anim


func _ready() -> void:
	add_to_group("projectile")
	anim.sprite_frames = SpriteFactory.make_sprite_frames(_animations())
	anim.play("fly")


func _animations() -> Dictionary:
	var base := "res://assets/sprites/effects/"
	return {
		"fly": {"frames": [base + "fireball_0.png", base + "fireball_1.png"], "fps": 10, "loop": true},
	}


func setup(dir: float, speed: float, damage: int, angle_deg: float = 0.0) -> void:
	_dir = dir
	var angle := deg_to_rad(angle_deg)
	velocity.x = cos(angle) * speed * dir
	velocity.y = sin(angle) * speed
	_damage = damage


func _physics_process(delta: float) -> void:
	if _dead:
		return
	velocity.y += 600.0 * delta
	velocity.x = _dir * absf(velocity.x)
	var col := move_and_collide(velocity * delta)
	if col:
		_handle_hit(col.get_collider())


func _handle_hit(collider: Node) -> void:
	if collider.is_in_group("player"):
		if collider.has_method("hurt_player"):
			var dir := 1.0
			if collider.global_position.x < global_position.x:
				dir = -1.0
			collider.hurt_player(_damage, dir)
	_explode()


func explode() -> void:
	_explode()


func _explode() -> void:
	if _dead:
		return
	_dead = true
	AudioManager.play_sfx(&"explode", 0.9 + randf() * 0.2)
	var p := CPUParticles2D.new()
	p.amount = 8
	p.lifetime = 0.35
	p.one_shot = true
	p.explosiveness = 1.0
	p.spread = 180.0
	p.gravity = Vector2(0, 0)
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 110.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 3.5
	p.color = Color(1.0, 0.6, 0.2, 0.9)
	p.emitting = true
	get_parent().add_child(p)
	p.global_position = global_position
	queue_free()
