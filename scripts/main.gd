extends "res://scripts/main_base.gd"

func _run_self_test() -> void:
	await _wait(0.5)
	new_game()
	await _wait(0.6)
	# spawn all 3 enemy types to exercise character rigs
	for k in ["gloomling", "wolf", "wraith"]:
		var e := _spawn_enemy(k, Vector2(player.position.x + 8.0, player.position.z + 2.0), "add")
		e.spawn_t = 0.01
	# both animal kinds are spawned by Wildlife._ready; step physics for several seconds
	await _wait(6.0)
	var player_rig_ok := player.rig != null
	var animal_count_ok := wildlife.creatures.size() >= 8
	var rig_ok := true
	for e in enemies:
		if is_instance_valid(e) and e.rig == null and (e.kind in ["gloomling", "wolf", "wraith", "sentinel", "hollow_warden"]):
			rig_ok = false
	print("TEST rigs_ok=", rig_ok, " player_rig=", player_rig_ok, " animals=", wildlife.creatures.size(), " enemies=", enemies.size())
	print("Android log check: inspect CI log for errors or warnings")
	if not (player_rig_ok and rig_ok and animal_count_ok):
		push_error("TEST FAILED: a character rig failed to build")
		get_tree().quit(1)
		return
	print("TEST OK")
	print("TEST DONE step=3")
	get_tree().quit(0)
