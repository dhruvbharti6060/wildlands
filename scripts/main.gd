extends "res://scripts/main_base.gd"
func _count_adds() -> int:
	var n := 0
	for e in enemies:
		if is_instance_valid(e) and e.alive and (e.has_meta("add")):
			n += 1
	return n


func _spawn_starfall() -> void:
	var placed := 0
	var tries := 0
	while placed < 3 and tries < 40:
		tries += 1
		var a := randf_range(0.0, TAU)
		var r := randf_range(14.0, 24.0)
		var p2 := Vector2(player.position.x + cos(a) * r, player.position.z + sin(a) * r)
		if absf(p2.x) > 210.0 or absf(p2.y) > 210.0:
			continue
		var h := world.height(p2.x, p2.y)
		if h < World.WATER + 0.4 or world.slope_at(p2.x, p2.y) > 0.45:
			continue
		var col := Color(1.0, 0.82, 0.32)
		var mat := Kit.mat(col, 0.2, 0.2, col, 3.0)
		mat.rim_enabled = true
		mat.rim = 0.9
		var node := Node3D.new()
		fx.add_child(node)
		Kit.add_cone(node, 0.28, 1.0, Vector3(0, -0.5, 0), mat, Vector3.ZERO, 6)
		Kit.add_cone(node, 0.28, 0.7, Vector3(0, -0.5, 0), mat, Vector3(PI, 0, 0), 6)
		var l := OmniLight3D.new()
		l.light_color = col
		l.light_energy = 2.4
		l.omni_range = 9.0
		node.add_child(l)
		node.position = Vector3(p2.x, h + 0.9, p2.y)
		star_nodes.append({"node": node, "pos": Vector3(p2.x, h, p2.y), "t": 95.0})
		fx.burst(node.position, "spark", col, 20, 4.0, 1.0, 0.18)
		placed += 1
	if placed > 0:
		ui.show_banner("STARFALL", "Collect the fallen starstones before they fade", Color(0.72, 0.86, 1.0))
		audio.play_sfx("sfx_crystal", -3.0, 0.7)


func _clear_starfall() -> void:
	for sn in star_nodes:
		if is_instance_valid(sn["node"]):
			sn["node"].queue_free()
	star_nodes.clear()


func _update_roamers(dt: float) -> void:
	var night: bool = sky.is_night()
	for i in roamer_specs.size():
		var s: Dictionary = roamer_specs[i]
		var e = s["enemy"]
		if e != null and (not is_instance_valid(e) or not e.alive):
			s["enemy"] = null
			e = null
			s["timer"] = randf_range(75.0, 130.0)
		if e == null:
			if night:
				s["timer"] = minf(float(s["timer"]), 12.0)
			s["timer"] = float(s["timer"]) - dt
			if float(s["timer"]) <= 0.0:
				if bool(s["night"]) and not night:
					continue
				var p2: Vector2 = s["pos"]
				var dp := Vector2(player.position.x - p2.x, player.position.z - p2.y).length()
				if dp < 55.0 and not bool(s["night"]):
					s["timer"] = 4.0
					continue
				var ne := _spawn_enemy(str(s["kind"]), p2, "", bool(s["night"]), true)
				ne.set_meta("roamer", i)
				s["enemy"] = ne
				s["timer"] = -1.0


# ---------------------------------------------------------------- combat
func find_target(origin: Vector3, aim: Vector3, max_dist: float, max_angle: float) -> Enemy:
	var best: Enemy = null
	var best_score := 1.0e9
	var af := Vector2(aim.x, aim.z)
	if af.length() > 0.01:
		af = af.normalized()
	for e in enemies:
		if not is_instance_valid(e) or not e.alive or e.spawn_t > 0.0 or not e.is_inside_tree():
			continue
		var d: Vector3 = e.position + Vector3(0, e.height_f * 0.5, 0) - origin
		var flat := Vector2(d.x, d.z)
		var dist := flat.length()
		if dist > max_dist + 1.5:
			continue
		var score := dist + (0.0 if e.aggro else 2.5) + absf(d.y) * 0.4
		if af.length() > 0.01 and dist > 0.8:
			var ang := acos(clampf(af.dot(flat / dist), -1.0, 1.0))
			if ang > max_angle:
				continue
			score += ang * 7.0
		if score < best_score:
			best_score = score
			best = e
	return best


func player_melee(pos: Vector3, fwd: Vector3, reach: float, arc: float, dmg: float, heavy := false) -> int:
	var hits := 0
	var f2 := Vector2(fwd.x, fwd.z).normalized()
	for e in enemies.duplicate():
		if not is_instance_valid(e) or not e.alive or e.spawn_t > 0.0:
			continue
		var d := Vector2(e.position.x - pos.x, e.position.z - pos.z)
		var dist := maxf(0.0, d.length() - 0.55 * e.scale_f)
		if dist > reach or absf(e.position.y - pos.y) > 5.0:
			continue
		if dist > 0.35 and d.length() > 0.1 and acos(clampf(f2.dot(d.normalized()), -1.0, 1.0)) > arc:
			continue
		e.take_damage(dmg, pos, heavy)
		hits += 1
	for dm in dummies:
		if not is_instance_valid(dm):
			continue
		var d2 := Vector2(dm.position.x - pos.x, dm.position.z - pos.z)
		if d2.length() <= reach + 0.5 and absf(dm.position.y - pos.y) < 3.0:
			if d2.length() < 0.4 or acos(clampf(f2.dot(d2.normalized()), -1.0, 1.0)) <= arc:
				dm.on_hit(dmg)
				hits += 1
	if hits > 0:
		audio.play_sfx("sfx_hit_heavy" if heavy else "sfx_hit", -2.0, randf_range(0.93, 1.08))
	return hits


func player_nova(pos: Vector3, radius: float, dmg: float) -> int:
	var hits := 0
	for e in enemies.duplicate():
		if not is_instance_valid(e) or not e.alive or e.spawn_t > 0.0:
			continue
		var d: float = Vector2(e.position.x - pos.x, e.position.z - pos.z).length() - 0.5 * e.scale_f
		if d <= radius and absf(e.position.y - pos.y) < 6.0:
			e.take_damage(dmg, pos, true)
			hits += 1
	if hits > 0:
		audio.play_sfx("sfx_hit_heavy", -1.0, 0.9)
	return hits


func spawn_bolt(origin: Vector3, dir: Vector3, dmg: float, from_player: bool, from_enemy := false) -> void:
	var node := Node3D.new()
	var col := Color(1.0, 0.56, 0.2) if from_player else Color(0.62, 0.32, 1.0)
	var m := Kit.mat(col, 0.2, 0.0, col, 6.0)
	Kit.add_sphere(node, 0.17 if from_player else 0.22, Vector3.ZERO, m, Vector3.ONE, 10, 6)
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = 2.0
	l.omni_range = 6.0
	node.add_child(l)
	fx.add_child(node)
	node.global_position = origin
	bolts.append({"node": node, "pos": origin, "vel": dir * (27.0 if from_player else 15.5), "dmg": dmg, "player": from_player, "life": 3.0})


func _update_projectiles(dt: float) -> void:
	for i in range(bolts.size() - 1, -1, -1):
		var b: Dictionary = bolts[i]
		var node: Node3D = b["node"]
		var pos: Vector3 = b["pos"] + b["vel"] * dt
		b["pos"] = pos
		b["life"] = float(b["life"]) - dt
		var gone := false
		if is_instance_valid(node):
			node.global_position = pos
			node.rotation.y += dt * 9.0
		# hits
		if b["player"]:
			for e in enemies.duplicate():
				if not is_instance_valid(e) or not e.alive or e.spawn_t > 0.0:
					continue
				var c: Vector3 = e.position + Vector3(0, e.height_f * 0.55, 0)
				if pos.distance_to(c) < 0.85 + 0.35 * e.scale_f:
					e.take_damage(b["dmg"], pos - b["vel"].normalized() * 2.0)
					for e2 in enemies.duplicate():
						if e2 != e and is_instance_valid(e2) and e2.alive:
							if Vector2(e2.position.x - pos.x, e2.position.z - pos.z).length() < 2.6:
								e2.take_damage(float(b["dmg"]) * 0.55, pos, false)
					fx.explosion(pos, 2.4, Color(1.0, 0.55, 0.2))
					audio.play_sfx("sfx_explode", -5.0, randf_range(1.0, 1.2))
					gone = true
					break
		else:
			var pp: Vector3 = player.position + Vector3(0, 1.1, 0)
			if pos.distance_to(pp) < 1.0 and player.alive:
				player.hurt(b["dmg"], pos - b["vel"].normalized() * 2.0)
				fx.burst(pos, "spark", Color(0.7, 0.4, 1.0), 14, 4.0, 0.5, 0.16)
				gone = true
		if not gone:
			if float(b["life"]) <= 0.0:
				gone = true
			elif pos.y < world.height(pos.x, pos.z) + 0.2 or pos.y < World.WATER + 0.05:
				fx.explosion(pos, 1.8, Color(1.0, 0.55, 0.2) if b["player"] else Color(0.62, 0.32, 1.0))
				audio.play_sfx("sfx_explode", -8.0, randf_range(1.0, 1.3))
				gone = true
		if gone:
			if is_instance_valid(node):
				node.queue_free()
			bolts.remove_at(i)


func spawn_adds(pos: Vector3, count: int) -> void:
	var alive_adds := _count_adds()
	var to_spawn: int = mini(count, 6 - alive_adds)
	for i in to_spawn:
		var a := randf() * TAU
		var r := randf_range(5.0, 9.0)
		var p2 := Vector2(pos.x + cos(a) * r, pos.z + sin(a) * r)
		if p2.distance_to(CALDERA_CENTER) > 26.0:
			p2 = CALDERA_CENTER + (p2 - CALDERA_CENTER).normalized() * 20.0
		if world.height(p2.x, p2.y) < World.WATER:
			continue
		var kind := "gloomling"
		if boss != null and boss.phase >= 3 and randf() < 0.5:
			kind = "wolf"
		var e := _spawn_enemy(kind, p2, "add")
		e.set_meta("add", true)
		e.aggro = true
		e.state = "chase"
		e.spawn_t = 0.6
		fx.burst(Vector3(p2.x, world.height(p2.x, p2.y) + 0.7, p2.y), "smoke", Color(0.28, 0.16, 0.42), 12, 2.5, 0.9, 0.8)


func on_enemy_killed(e: Node) -> void:
	enemies.erase(e)
	var bid: String = e.beacon_id if e != null else ""
	if bid != "" and guards.has(bid):
		guards[bid].erase(e)
		if guards[bid].is_empty() and not Game.beacons.get(bid, false):
			Game.toast.emit("The Gloom guarding %s is defeated. The beacon is open." % Game.BEACONS[bid]["name"], "quest")
	if e == boss:
		boss = null
		_on_boss_defeated(e)
	if e != null and e.has_meta("roamer"):
		var idx: int = e.get_meta("roamer")
		if idx >= 0 and idx < roamer_specs.size():
			roamer_specs[idx]["enemy"] = null
			roamer_specs[idx]["timer"] = randf_range(85.0, 140.0)


func _on_boss_defeated(e: Node) -> void:
	ui.set_boss_bar(0.0, false, "")
	Game.flags["boss_dead"] = true
	audio.play_sfx("sfx_boss_die", 3.0)
	fx.explosion(e.position + Vector3(0, 3.0, 0), 12.0, Color(1.0, 0.55, 0.2))
	fx.burst(e.position + Vector3(0, 3.5, 0), "spark", Color(1.0, 0.8, 0.4), 44, 11.0, 1.5, 0.3)
	player.add_shake(0.9)
	# remaining adds crumble
	for a in enemies.duplicate():
		if is_instance_valid(a) and a.alive and a.has_meta("add"):
			a.take_damage(9999.0, e.position, false)
	if gate != null:
		gate._apply_open(false)


func _on_main_finished() -> void:
	if in_ending:
		return
	in_ending = true
	await _wait(4.2)
	sky.set_weather("clear", true)
	sky.set_time(0.27)
	Game.flags["ending"] = true
	Game.save_game()
	ui.show_ending()


func on_beacon_lit(id: String) -> void:
	if player != null:
		player.refresh_stats(true)
	if Game.beacons_lit() >= 5:
		if gate != null:
			gate.open_gate()
		Game.flags["gate_open"] = true
		ui.show_banner("THE CALDERA OPENS", "The seal breaks. The Hollow Warden waits.", Color(1.0, 0.8, 0.5))
		sky.set_weather("clear")
	else:
		ui.show_banner(Game.BEACONS[id]["name"] + " LIT", "%d of 5 beacons burn" % Game.beacons_lit(), Color(1.0, 0.82, 0.5))


func can_light_beacon(id: String) -> bool:
	if Game.beacons.get(id, false):
		return false
	if not guards.has(id):
		return true
	for e in guards[id]:
		if is_instance_valid(e) and e.alive:
			return false
	return true


func beacon_unlocked(id: String) -> bool:
	return Game.main_step == int(Game.BEACONS[id]["step"])


func on_climb_finished() -> void:
	if Game.player == null:
		return
	if Vector2(Game.player.position.x - Game.poi_pos("tower").x, Game.player.position.z - Game.poi_pos("tower").y).length() < 4.5:
		Game.flags["tower_climbed"] = true
		Game.toast.emit("You reached the top of the Old Watchtower", "quest")


# ------------------------------------------------------ interactions / UI
func interact_pressed() -> void:
	if current_interact != null and is_instance_valid(current_interact):
		current_interact.interact()


func open_campfire_menu() -> void:
	audio.play_sfx("sfx_ui_open", -8.0)
	ui.open_campfire_menu()


func campfire_rest(until_night: bool) -> void:
	player.refresh_stats(true)
	Game.tonic_count = Game.tonic_max()
	Game.checkpoint = "camp"
	if until_night:
		if sky.time_of_day < 0.78:
			sky.set_time(0.82)
		else:
			sky.set_time(0.84)
			sky.day += 1
			Game.day = sky.day
	else:
		if sky.time_of_day > 0.30 and sky.time_of_day < 0.70:
			sky.set_time(0.27)
			sky.day += 1
			Game.day = sky.day
		else:
			sky.set_time(0.27)
	Game.save_game()
	audio.play_sfx("sfx_heal", -2.0)
	Game.toast.emit("Rested. Health, focus and tonics restored. Progress saved.", "reward")


func campfire_travel(id: String) -> void:
	if not Game.beacons.get(id, false):
		return
	var p := Game.poi_pos(id) + Vector2(0.0, 6.2)
	var pos := world.ground_pos(p.x, p.y)
	player.invuln = 1.5
	player.position = pos
	player.vel = Vector3.ZERO
	player.cam_initialized = false
	Game.checkpoint = id
	Game.save_game()
	fx.burst(pos + Vector3(0, 1.0, 0), "spark", Color(1.0, 0.75, 0.4), 20, 3.5, 0.9, 0.16)
	audio.play_sfx("sfx_interact", -2.0)
	Game.toast.emit("Wayshrine carries you to %s" % Game.BEACONS[id]["region"], "info")


func talk_to_brann() -> void:
	var lines := [
		"Ho, Wayfinder! You made it through the storm. The five beacons are dark and the Gloom walks again. Light them in order, and the valley may yet see dawn. Take what you need from my packs.",
		"That old dummy has taken a hundred years of blows. Show it what you've got - three good strikes.",
		"Whisperwood lies north-west, where the pines grow thick. Light its beacon and the forest will breathe again.",
		"Riven Bridge is west of here, across the river. Mind the Gloom Wolves - they hunt in threes.",
		"The Ashen Ruins hold a stone sentinel. Steel alone won't break it; stagger it with heavy blows, then strike true.",
		"Frostpeak is far to the north-west. Climb high and the beacon will guide the whole valley.",
		"Mirror Lake hides the Sunken Shrine on its island. Wade the shallow causeway from the south shore.",
		"The Caldera gate stands open. End this, Wayfinder. We will keep the fire burning for you.",
		"You did it. Listen - the valley sings again. Stay as long as you like, the road is yours.",
	]
	var idx := clampi(Game.main_step, 0, lines.size() - 1)
	audio.play_sfx("sfx_ui_open", -8.0)
	ui.show_dialogue("Wayfinder Brann", lines[idx], func(): _brann_talked(idx), "Trade", func(): ui.open_shop())


func _brann_talked(idx: int) -> void:
	if idx == 0 and Game.main_step == 0:
		Game.notify("talk", "brann", 1)


func show_lore(title: String, text: String) -> void:
	audio.play_sfx("sfx_ui_open", -8.0)
	ui.show_lore(title, text)


func respawn_player() -> void:
	_close_modals()
	var pos := _checkpoint_pos()
	player.respawn(pos)
	player.cam_initialized = false
	Game.toast.emit("You wake at the last campfire you rested at.", "info")


func save_game_silent() -> void:
	Game.save_game()


func _on_player_died() -> void:
	# called from player.died signal
	ui.show_death()


# ------------------------------------------------------ music & ambience
func update_music(force := false) -> void:
	if Game.in_title:
		return
	if not force and music_t > 0.0:
		return
	var want := "music_day"
	if sky.is_night():
		want = "music_night"
	var combat := false
	if player != null:
		for e in enemies:
			if is_instance_valid(e) and e.alive and e.aggro:
				if Vector2(e.position.x - player.position.x, e.position.z - player.position.z).length() < 28.0:
					combat = true
					break
	if boss != null and is_instance_valid(boss) and boss.aggro:
		want = "music_boss"
	elif combat:
		want = "music_battle"
	audio.play_music(want, 1.6)


func _update_music_ambience(dt: float) -> void:
	music_t -= dt
	if music_t <= 0.0:
		music_t = 1.4
		update_music()
	amb_t -= dt
	if amb_t <= 0.0:
		amb_t = 0.4
		var night: bool = sky.is_night()
		var wind := 0.30 + 0.18 * sky.rain + 0.10 * (1.0 if night else 0.0) + 0.25 * sky.mist
		audio.set_ambience("wind", clampf(wind, 0.0, 0.85), 0.8)
		audio.set_ambience("night", 0.42 if night and sky.rain < 0.3 else 0.0, 1.5)
		var fire := 0.0
		if campfire != null and is_instance_valid(campfire):
			var d := Vector2(player.position.x - campfire.position.x, player.position.z - campfire.position.z).length()
			if d < 18.0:
				fire = maxf(fire, 0.75 * (1.0 - d / 18.0))
		for id in beacon_objs:
			var bo: WorldObject = beacon_objs[id]
			if is_instance_valid(bo) and bo.lit:
				var db := Vector2(player.position.x - bo.position.x, player.position.z - bo.position.z).length()
				if db < 20.0:
					fire = maxf(fire, 0.8 * (1.0 - db / 20.0))
		audio.set_ambience("fire", fire, 0.6)
		var dl := Vector2(player.position.x - world.lake_center.x, player.position.z - world.lake_center.y).length() - world.lake_radius
		var dr := world.dist_to_river(player.position.x, player.position.z) - 5.0
		var dw := minf(dl, dr)
		var water := 0.0
		if dw < 16.0 and player.position.y < 22.0:
			water = 0.6 * (1.0 - maxf(dw, 0.0) / 16.0)
		audio.set_ambience("water", water, 0.6)
	if player != null and player.hp < Game.max_hp() * 0.25 and not player.alive:
		pass


# --------------------------------------------------------------- dev: shots
func _shot(dir: String, name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := dir + "/" + name + ".png"
	img.save_png(path)
	print("SHOT ", name, " ", img.get_size())


func _teleport(p2: Vector2, cam_yaw: float, cam_pitch := 0.26, dist := 7.0) -> void:
	player.position = world.ground_pos(p2.x, p2.y)
	player.vel = Vector3.ZERO
	player.cam_yaw = cam_yaw
	player.cam_pitch = cam_pitch
	player.cam_dist = dist
	player.cam_initialized = false


func _run_shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await _wait(2.5)
	await _shot(dir, "01_title")
	new_game()
	await _wait(1.6)
	# camp overview
	_teleport(Vector2(-34.0, 120.5), 2.45, 0.20, 9.5)
	player.facing = 2.4
	await _wait(1.2)
	await _shot(dir, "02_camp_aurora")
	# valley river & bridge
	sky.set_time(0.42)
	_teleport(Vector2(52.0, 51.5), -0.35, 0.22, 9.0)
	player.facing = 3.0
	await _wait(1.2)
	await _shot(dir, "03_riven_bridge")
	# whisperwood
	_teleport(Vector2(-104.0, 44.0), 0.25, 0.16, 8.0)
	player.facing = 0.6
	await _wait(1.0)
	await _shot(dir, "04_whisperwood")
	# ruins
	_teleport(Vector2(-92.0, 68.0), 0.85, 0.2, 8.5)
	await _wait(1.0)
	await _shot(dir, "05_ashen_ruins")
	# frostpeak view from the slope
	_teleport(Vector2(-126.0, -96.0), 0.75, 0.08, 8.0)
	await _wait(1.0)
	await _shot(dir, "06_frostpeak")
	# lake & island
	sky.set_time(0.60)
	_teleport(Vector2(46.0, 78.0), -0.5, 0.2, 8.0)
	await _wait(1.0)
	await _shot(dir, "07_mirror_lake")
	# crystal hollow at sunset
	sky.set_time(0.75)
	_teleport(Vector2(154.0, 70.5), 0.12, 0.10, 8.5)
	await _wait(1.2)
	await _shot(dir, "08_crystal_hollow_sunset")
	# dusk camp
	_teleport(Vector2(-33.0, 121.5), 2.5, 0.18, 9.0)
	await _wait(1.0)
	await _shot(dir, "09_camp_dusk")
	# night at camp
	sky.set_time(0.96)
	await _wait(1.5)
	await _shot(dir, "10_camp_night")
	# rain on the valley
	sky.set_time(0.46)
	sky.set_weather("rain", true)
	main_force_rain()
	_teleport(Vector2(20.0, 60.0), 2.2, 0.15, 8.0)
	await _wait(2.0)
	await _shot(dir, "11_valley_rain")
	main_force_rain()
	sky.set_weather("clear", true)
	await _wait(1.0)
	# combat
	_teleport(Vector2(-58.0, 104.0), 0.4, 0.22, 7.0)
	var e1 := _spawn_enemy("wolf", Vector2(-54.5, 101.0), "add")
	var e2 := _spawn_enemy("gloomling", Vector2(-61.0, 101.5), "add")
	e1.spawn_t = 0.01
	e2.spawn_t = 0.01
	await _wait(1.0)
	player.press_attack()
	await _wait(0.16)
	await _shot(dir, "12_combat")
	if is_instance_valid(e1):
		e1.take_damage(9999.0, player.position)
	if is_instance_valid(e2):
		e2.take_damage(9999.0, player.position)
	await _wait(1.4)
	# boss
	sky.set_time(0.5)
	_teleport(Vector2(128.0, -92.0), 0.0, 0.12, 9.5)
	await _wait(1.8)
	await _shot(dir, "13_caldera_boss")
	# map & shop UI
	_teleport(Vector2(-30.0, 124.0), 2.0, 0.25, 8.0)
	ui.open_map()
	await _wait(0.6)
	await _shot(dir, "14_world_map")
	ui.close_modal()
	Game.coins = 180
	Game.starstone = 6
	Game.essence = 4
	ui.open_shop()
	await _wait(0.6)
	await _shot(dir, "15_shop")
	ui.close_modal()
	# close-up character shot
	_teleport(Vector2(-30.0, 126.0), 0.0, 0.35, 3.2)
	player.facing = 0.0
	await _wait(1.0)
	await _shot(dir, "16_character")
	print("SHOTS DONE")
	get_tree().quit()


func main_force_rain() -> void:
	var raining: bool = sky.rain > 0.35
	if raining != rain_on:
		rain_on = raining
		fx.set_rain(raining, int(Game.settings["quality"]))
	world.water_mat.set_shader_parameter("rain", sky.rain)
	world.terrain_mat.set_shader_parameter("wetness", clampf(sky.rain * 1.1, 0.0, 1.0))


# ------------------------------------------------------------- dev: self test
func _run_self_test() -> void:
	await _wait(0.5)
	print("TEST world height at camp: ", world.height(-27.2, 126.6))
	new_game()
	await _wait(0.6)
	print("TEST started, step=", Game.main_step, " enemies=", enemies.size(), " interactables=", interactables.size())
	# talk to Brann
	player.position = world.ground_pos(-26.4, 129.2)
	await _wait(0.2)
	interact_pressed()
	await _wait(0.2)
	if ui.modal_kind == "dialogue":
		# click Continue via direct call
		ui.close_modal()
		if Game.main_step == 0:
			_brann_talked(0)
	print("TEST after talk step=", Game.main_step, " coins=", Game.coins)
	# hit dummy 3 times
	player.position = world.ground_pos(-21.0, 126.4)
	player.facing = 0.0
	await _wait(0.2)
	for i in 6:
		player.attack_cd = 0.0
		player.state = Player.State.NORMAL
		player.press_attack()
		player.facing = 0.0
		await _wait(0.45)
		if Game.main_step >= 2:
			break
	print("TEST after dummy step=", Game.main_step, " main_have=", Game.main_have)
	# light whisper beacon without guards dead -> must fail
	var wb: WorldObject = beacon_objs["whisper"]
	player.god_mode = true
	player.position = wb.position + Vector3(0, 0, 3.0)
	await _wait(0.2)
	print("TEST can_light (guards alive)=", can_light_beacon("whisper"), " guards=", guards.get("whisper", []).size())
	# kill guards
	for g in guards["whisper"].duplicate():
		g.take_damage(9999.0, player.position)
	await _wait(0.3)
	print("TEST can_light after kills=", can_light_beacon("whisper"), " step=", Game.main_step, " coins=", Game.coins, " essence=", Game.essence)
	wb.interact()
	await _wait(0.3)
	print("TEST after beacon step=", Game.main_step, " beacons_lit=", Game.beacons_lit(), " side=", Game.side)
	# buy upgrade
	Game.coins += 500
	Game.starstone += 20
	Game.essence += 10
	var bought := Game.buy_upgrade("vit")
	print("TEST upgrade vit=", Game.upgrades["vit"], " bought=", bought, " max_hp=", Game.max_hp())
	# crystal collect
	for o in interactables.duplicate():
		if o.kind == "crystal":
			o.collect()
			break
	print("TEST crystals=", Game.crystals.size(), " max_stamina=", Game.max_stamina())
	# save / load
	Game.save_game()
	var c_before := Game.coins
	Game.reset_state()
	var loaded := Game.load_game()
	print("TEST save/load loaded=", loaded, " coins_match=", Game.coins == c_before, " step=", Game.main_step)
	# bolt & nova & heal
	player.focus = 100.0
	var near := _spawn_enemy("gloomling", Vector2(player.position.x + 6.0, player.position.z), "add")
	near.spawn_t = 0.01
	player.cam_yaw = -PI * 0.5
	await _wait(0.1)
	player.bolt_cd = 0.0
	player.press_bolt()
	await _wait(1.0)
	print("TEST bolt target hp=", near.hp if is_instance_valid(near) else -1.0, " focus=", player.focus)
	player.nova_cd = 0.0
	player.focus = 100.0
	var near2 := _spawn_enemy("gloomling", Vector2(player.position.x + 2.0, player.position.z + 1.0), "add")
	near2.spawn_t = 0.01
	await _wait(0.1)
	player.press_nova()
	await _wait(0.3)
	print("TEST nova target alive=", near2.alive if is_instance_valid(near2) else false)
	player.god_mode = false
	player.hp = 40.0
	Game.tonic_count = 2
	player.state = Player.State.NORMAL
	player.press_heal()
	print("TEST heal hp=", player.hp, " tonics=", Game.tonic_count)
	# weather & time
	sky.set_time(0.95)
	await _wait(0.3)
	print("TEST night=", sky.is_night())
	# travel & campfire
	campfire_rest(false)
	print("TEST rest time=", sky.time_of_day, " tonics=", Game.tonic_count)
	# boss spawn test
	var far_before := enemies.size()
	sky.set_weather("storm", true)
	await _wait(0.5)
	print("TEST storm rain=", sky.rain, " enemy_count=", enemies.size(), " before=", far_before)
	# move test: walk forward for 1.5s
	var p0 := player.position
	var ev := InputEventKey.new()
	ev.keycode = KEY_W
	ev.physical_keycode = KEY_W
	ev.pressed = true
	Input.parse_input_event(ev)
	await _wait(1.5)
	var ev2 := InputEventKey.new()
	ev2.keycode = KEY_W
	ev2.physical_keycode = KEY_W
	ev2.pressed = false
	Input.parse_input_event(ev2)
	await _wait(0.2)
	print("TEST moved dist=", p0.distance_to(player.position), " state=", player.state, " alive=", player.alive, " modal=", ui.modal_kind, " title=", ui.title_shown)
	# spawn one of each enemy type to exercise character rigs
	for k in ["wolf", "wraith", "sentinel"]:
		var e := _spawn_enemy(k, Vector2(player.position.x + 8.0, player.position.z + 2.0), "add")
		e.spawn_t = 0.01
	await _wait(3.0)
	var player_rig_ok := player.rig != null
	var animal_rig_ok := true
	var deer_n := 0
	var rabbit_n := 0
	for c in wildlife.creatures:
		if c["kind"] == "deer":
			deer_n += 1
		elif c["kind"] == "rabbit":
			rabbit_n += 1
		if c["kind"] in ["deer", "rabbit"]:
			if c.get("rig") == null or not is_instance_valid(c["rig"]):
				animal_rig_ok = false
	var rig_ok := true
	for e in enemies:
		if is_instance_valid(e) and e.rig == null and (e.kind in ["gloomling", "wolf", "wraith", "sentinel", "hollow_warden"]):
			rig_ok = false
	print("TEST rigs_ok=", rig_ok, " player_rig=", player_rig_ok, " animal_rigs_ok=", animal_rig_ok, " deer=", deer_n, " rabbits=", rabbit_n, " enemies=", enemies.size(), " wildlife=", wildlife.creatures.size())
	if not (player_rig_ok and rig_ok and animal_rig_ok):
		push_error("TEST FAILED: a character rig failed to build")
		get_tree().quit(1)
		return
	player.refresh_stats(true)
	print("TEST OK")
	print("TEST DONE step=", Game.main_step)
	get_tree().quit()