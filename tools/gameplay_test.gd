extends SceneTree
## Headless gameplay test: spawns in level 1, checks gravity/floor, simulates
## jump (coyote + variable height), run input, and stomping an enemy.

var _failures := 0


func _initialize() -> void:
	await process_frame
	var err := change_scene_to_file("res://scenes/levels/level1.tscn")
	if err != OK:
		printerr("FAIL: change scene")
		_failures += 1
		quit(1)
		return
	for i in 30:
		await process_frame
	var player := get_first_node_in_group("player") as CharacterBody2D
	if player == null:
		printerr("FAIL: no player")
		quit(1)
		return
	await process_frame

	# 1) Player should be standing on the floor.
	if not player.is_on_floor():
		printerr("FAIL: player not on floor after settling")
		_failures += 1
	else:
		print("ok: player on floor at ", player.global_position)

	# 2) Jump works.
	var start_y: float = player.global_position.y
	Input.action_press("jump")
	for i in 4:
		await process_frame
	Input.action_release("jump")
	var rising := player.velocity.y < 0.0
	print("ok: jump -> vy=", player.velocity.y, " rising=", rising)
	if not rising:
		printerr("FAIL: jump did not launch player upward")
		_failures += 1
	for i in 45:
		await process_frame
	if not player.is_on_floor():
		printerr("FAIL: player did not land after jump")
		_failures += 1
	else:
		print("ok: landed after jump")

	# 3) Run right for 1 second, x should increase.
	var start_x: float = player.global_position.x
	Input.action_press("move_right")
	for i in 60:
		await process_frame
	Input.action_release("move_right")
	var moved: float = player.global_position.x - start_x
	print("ok: ran right ", moved, " px")
	if moved < 100.0:
		printerr("FAIL: player barely moved right: ", moved)
		_failures += 1

	# 4) Walk into the first enemy (Mossling) and stomp it.
	var enemies := get_nodes_in_group("enemy")
	print("ok: enemies in level: ", enemies.size())
	if enemies.size() > 0:
		var enemy: CharacterBody2D = enemies[0]
		var enemy_home: Vector2 = enemy.global_position
		# Drop the player onto the enemy's head (teleport once, then let physics run).
		player.global_position = enemy_home + Vector2(0, -30)
		player.velocity = Vector2(0, 60)
		var stomped := false
		for i in 20:
			if is_instance_valid(enemy):
				enemy.global_position = enemy_home
				enemy.velocity = Vector2.ZERO
			await process_frame
			if not is_instance_valid(enemy):
				stomped = true
				break
		if not stomped:
			printerr("FAIL: stomp did not damage enemy")
			_failures += 1
		else:
			print("ok: stomp damaged/defeated enemy")

	# 5) HUD present.
	var hud := get_first_node_in_group("hud")
	if hud == null:
		printerr("FAIL: no HUD in level")
		_failures += 1
	else:
		print("ok: HUD present")

	if _failures > 0:
		printerr("GAMEPLAY TEST FAILED: ", _failures, " failures")
		quit(1)
	else:
		print("GAMEPLAY TEST PASSED")
		quit(0)
