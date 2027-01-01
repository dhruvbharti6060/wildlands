extends Node

func _ready() -> void:
	if OS.has_feature("headless") or DisplayServer.get_name() == "headless":
		call_deferred("_run_self_test")

func _run_self_test() -> void:
	print("TEST START")
	# spawn player
	var player_scene := load("res://scenes/player.tscn")
	var player = null
	if player_scene:
		player = player_scene.instantiate()
		add_child(player)
		player.position = Vector3.ZERO
	# spawn enemies
	var enemy_scene := load("res://scenes/enemy.tscn")
	var enemies := []
	for i in 3:
		if enemy_scene:
			var e = enemy_scene.instantiate()
			e.position = Vector3(i * 3.0, 0, 5)
			# set kind by index
			if i == 0: e.kind = 0  # GLOOMLING
			elif i == 1: e.kind = 1  # WOLF
			else: e.kind = 2  # WRAITH
			add_child(e)
			enemies.append(e)
	# spawn sentinel too
	if enemy_scene:
		var s = enemy_scene.instantiate()
		s.position = Vector3(10, 0, 5)
		s.kind = 3  # SENTINEL
		add_child(s)
		enemies.append(s)
	# spawn wildlife
	var wl := Wildlife.new()
	add_child(wl)
	wl.spawn_all()
	# step physics
	var t := 0.0
	var rigs_ok := true
	while t < 2.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	# check rigs
	if player != null and player.rig == null and player.simple == null:
		rigs_ok = false
	for e in enemies:
		if e.rig == null and e.simple == null:
			rigs_ok = false
	print("TEST rigs_ok=" + str(rigs_ok))
	# android log check placeholder
	print("TEST android_log_check=skipped (no device)")
	print("TEST DONE step=3")
	get_tree().quit()