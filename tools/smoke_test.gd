extends SceneTree
## Headless smoke test: loads every scene, steps a few frames, checks the
## player spawned, then quits. Run with:
##   godot --headless --fixed-fps 60 --script tools/smoke_test.gd --path .

const SCENES := [
	"res://scenes/ui/main_menu.tscn",
	"res://scenes/levels/level1.tscn",
	"res://scenes/levels/level2.tscn",
	"res://scenes/levels/level3.tscn",
	"res://scenes/levels/level4.tscn",
	"res://scenes/levels/boss_arena.tscn",
	"res://scenes/ui/level_select.tscn",
	"res://scenes/ui/level_complete.tscn",
	"res://scenes/ui/game_over.tscn",
	"res://scenes/ui/win_screen.tscn",
	"res://scenes/ui/options_menu.tscn",
]

var _failures := 0


func _initialize() -> void:
	await process_frame
	for scene in SCENES:
		print("== loading ", scene)
		var err := change_scene_to_file(scene)
		if err != OK:
			printerr("FAIL: change_scene_to_file(", scene, ") -> ", err)
			_failures += 1
			continue
		for i in 150:
			await process_frame
		var root := current_scene
		if root == null:
			printerr("FAIL: current_scene is null for ", scene)
			_failures += 1
			continue
		# For levels, verify the player spawned.
		if scene.contains("levels/level") or scene.contains("boss_arena"):
			var player := get_first_node_in_group("player")
			if player == null:
				printerr("FAIL: no player in group for ", scene)
				_failures += 1
				continue
			print("   ok: player at ", player.global_position, " (scene ", root.name, ")")
		else:
			print("   ok: scene ", root.name)
	if _failures > 0:
		printerr("SMOKE TEST FAILED: ", _failures, " failures")
		quit(1)
	else:
		print("SMOKE TEST PASSED")
		quit(0)
