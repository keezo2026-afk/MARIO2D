extends SceneTree
## Headless flow test: collect a gem, finish level 1 via the exit door,
## verify unlock of level 2, save file written, checkpoint respawn works.

var _failures := 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		print("ok: ", msg)
	else:
		printerr("FAIL: ", msg)
		_failures += 1


func _initialize() -> void:
	await process_frame
	root.get_node("GameManager").reset_save()
	root.get_node("GameManager").start_level(1)
	for i in 60:
		await process_frame
	var player := get_first_node_in_group("player")
	_check(player != null, "level 1 loaded")
	if player == null:
		quit(1)
		return

	# Collect a gem.
	var gems := get_nodes_in_group("gems")
	_check(gems.size() > 0, "gems exist in level 1")
	if gems.size() > 0:
		gems[0].collect()
		_check(root.get_node("GameManager").gems_session == 1, "gem counted in session")

	# Finish the level as if the player touched the exit door.
	root.get_node("GameManager").finish_level()
	for i in 30:
		await process_frame
	_check(current_scene != null and current_scene.name == "LevelComplete", "level complete screen shown")
	_check(root.get_node("GameManager").unlocked_levels.has(2), "level 2 unlocked")
	_check(root.get_node("GameManager").total_gems >= 1, "gems banked")
	_check(FileAccess.file_exists("user://savegame.json"), "save file written")

	# Start level 2.
	root.get_node("GameManager").start_level(2)
	for i in 60:
		await process_frame
	_check(get_first_node_in_group("player") != null, "level 2 loads")

	# Checkpoint respawn test.
	var cp: Node = null
	if current_scene:
		var found := current_scene.find_children("*", "Area2D", true, false)
		for n in found:
			if n.name == "Checkpoint":
				cp = n
				break
	_check(cp != null, "checkpoint exists in level 2")
	if cp != null:
		root.get_node("GameManager").checkpoint_position = cp.global_position
		root.get_node("GameManager").checkpoint_active = true
		root.get_node("GameManager").hearts = 1
		var player2 := get_first_node_in_group("player")
		if player2:
			player2.die()
			for i in 90:
				await process_frame
			_check(root.get_node("GameManager").hearts == root.get_node("GameManager").hearts_max, "hearts refilled after respawn")

	if _failures > 0:
		printerr("FLOW TEST FAILED: ", _failures, " failures")
		quit(1)
	else:
		print("FLOW TEST PASSED")
		quit(0)
