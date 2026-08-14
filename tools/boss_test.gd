extends SceneTree
## Headless boss test: loads the arena, verifies the boss spawns and phases,
## forces stomps, checks phase transitions and HP bar wiring.

var _failures := 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		print("ok: ", msg)
	else:
		printerr("FAIL: ", msg)
		_failures += 1


func _initialize() -> void:
	await process_frame
	change_scene_to_file("res://scenes/levels/boss_arena.tscn")
	for i in 240:
		await process_frame
	var boss: Node = get_first_node_in_group("enemy")
	_check(boss != null and boss.has_method("take_hit"), "boss spawned")
	if boss == null:
		quit(1)
		return
	_check(boss.phase == 1, "boss starts in phase 1")

	# Force the boss vulnerable and stomp it repeatedly (take_hit handles phases).
	for i in 10:
		boss.state = boss.State.DAZED
		boss.take_hit(1, 1, "stomp")
		await process_frame
	_check(boss.phase == 2, "boss entered phase 2 after damage")
	for i in 10:
		boss.state = boss.State.DAZED
		boss.take_hit(1, 1, "stomp")
		await process_frame
	_check(boss.phase == 3, "boss entered phase 3 after more damage")
	_check(not boss._dead, "boss still alive at phase 3")

	# HUD boss bar exists and responds.
	var hud := get_first_node_in_group("hud")
	_check(hud != null and hud.has_method("set_boss_hp"), "HUD boss bar present")

	# Kill the boss.
	boss.take_hit(99, 1, "stomp")
	_check(boss._dead or boss.hp <= 0.0, "boss can be defeated")
	print("boss hp after kill: ", boss.hp)

	if _failures > 0:
		printerr("BOSS TEST FAILED: ", _failures, " failures")
		quit(1)
	else:
		print("BOSS TEST PASSED")
		quit(0)
