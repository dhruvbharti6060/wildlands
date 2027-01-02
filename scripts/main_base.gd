extends Node3D
## Wildlands: Ember Valley - main scene. Builds the world, runs the game loop.

const CAMPFIRE_POS := Vector2(-30.0, 129.0)
const SPAWN_POS := Vector2(-27.2, 126.6)
const CALDERA_CENTER := Vector2(128.0, -108.0)
const GATE_DIR := Vector2(-0.62, 0.78)

var sky: SkyEnv
var world: World
var player: Player
var ui: UI
var audio: AudioMgr
var fx: FX
var wildlife: Wildlife
var enemies_root: Node3D
var objects_root: Node3D

var interactables: Array = []
var enemies: Array = []
var guards: Dictionary = {}
var roamer_specs: Array = []
var bolts: Array = []
var star_nodes: Array = []
var boss: Enemy = null
var gate: WorldObject = null
var campfire: WorldObject = null
var beacon_objs: Dictionary = {}
var dummies: Array = []
var current_interact: WorldObject = null

var _base_colliders: Dictionary = {}
var _base_platforms: Array = []

var title_t := 0.0
var weather_timer := 90.0
var lightning_t := 5.0
var surge_timer := 60.0
var star_timer := 160.0
var music_t := 0.0
var amb_t := 0.0
var rain_on := false
var in_ending := false
var boss_bar_visible := false
var _shots_dir := ""
var dev_mode := false


func _ready() -> void:
	Game.main = self
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--shots" and i + 1 < args.size():
			_shots_dir = args[i + 1]
		if args[i] == "--test":
			dev_mode = true
	sky = SkyEnv.new()
	sky.name = "SkyEnv"
	add_child(sky)
	world = World.new()
	world.name = "World"
	add_child(world)
	Game.world = world
	sky.world_ref = world

	fx = FX.new()
	fx.name = "FX"
	add_child(fx)
	Game.fx = fx

	audio = AudioMgr.new()
	audio.name = "Audio"
	add_child(audio)
	Game.audio = audio

	objects_root = Node3D.new()
	objects_root.name = "Objects"
	add_child(objects_root)
	enemies_root = Node3D.new()
	enemies_root.name = "Enemies"
	add_child(enemies_root)

	wildlife = Wildlife.new()
	wildlife.name = "Wildlife"
	add_child(wildlife)

	player = Player.new()
	player.name = "Player"
	player.position = world.ground_pos(SPAWN_POS.x, SPAWN_POS.y)
	add_child(player)
	Game.player = player
	player.died.connect(_on_player_died)
	player.cam_override = true

	_base_colliders = world.colliders.duplicate(true)
	_base_platforms = world.platforms.duplicate(true)

	ui = UI.new()
	ui.name = "UI"
	add_child(ui)
	Game.ui = ui

	Game.main_finished.connect(_on_main_finished)
	Game.settings_changed.connect(_apply_settings)
	sky.day_rolled.connect(_on_day_rolled)
	fx.setup_rain(player.cam)
	_apply_settings()
	_enter_title()
	if _shots_dir != "":
		_run_shots.call_deferred(_shots_dir)
	elif dev_mode:
		_run_self_test.call_deferred()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


# ------------------------------------------------------------ title flow
func _enter_title() -> void:
	Game.in_title = true
	in_ending = false
	title_t = 0.0
	get_tree().paused = false
	ui.hide_pause()
	ui.hide_death()
	ui.ending_panel.visible = false
	ui.close_modal()
	ui.show_title()
	player.cam_override = true
	player.cam.fov = 58.0
	player.cam.current = true
	sky.set_weather("clear", true)
	sky.set_time(0.30)
	audio.play_music("music_title", 1.2)
	_update_title_cam(0.0)


func _update_title_cam(_dt: float) -> void:
	var ang := title_t * 0.032 + 0.7
	var cp := Vector3(sin(ang) * 86.0 - 8.0, 44.0 + sin(title_t * 0.09) * 5.0, cos(ang) * 90.0 + 26.0)
	cp.y = maxf(cp.y, world.height(cp.x, cp.z) + 9.0)
	if player.cam != null:
		player.cam.global_position = cp
		player.cam.look_at(Vector3(-26.0, 15.0, 50.0), Vector3.UP)


func new_game() -> void:
	ui.close_modal()
	Game.delete_save()
	_start_game(true)


func continue_game() -> void:
	ui.close_modal()
	if Game.load_game():
		_start_game(false)
	else:
		_start_game(true)


func quit_to_title() -> void:
	if not Game.in_title and player != null and player.alive:
		Game.save_game()
	_close_modals()
	_enter_title()


func _close_modals() -> void:
	ui.close_modal()
	ui.hide_pause()
	ui.hide_death()
	ui.ending_panel.visible = false
	get_tree().paused = false


func _start_game(fresh: bool) -> void:
	_close_modals()
	Game.in_title = false
	in_ending = false
	ui.hide_title()
	if fresh:
		Game.reset_state()
		sky.day = 1
		sky.set_time(0.36)
	else:
		sky.day = Game.day
		sky.set_time(Game.day_time)
	Game.apply_pending_secrets()
	sky.set_weather("clear", true)
	weather_timer = randf_range(70.0, 120.0)
	surge_timer = 45.0
	star_timer = 150.0
	_build_content()
	var pos := _checkpoint_pos()
	player.cam_override = false
	player.cam.fov = 62.0
	player.cam.current = true
	player.facing = 0.75
	player.cam_yaw = 0.75
	player.cam_pitch = 0.55
	player.cam_dist = 6.0
	player.respawn(pos)
	player.cam_initialized = false
	amb_t = 0.0
	music_t = 0.0
	update_music(true)
	if fresh:
		ui.show_banner("CAMP AURORA", "The Ember Covenant awaits")
		Game.toast.emit("Tap the ground to move. Tap enemies to auto-attack.", "info")
		Game.toast.emit("Brann waits by the campfire. Stand near him and tap USE.", "info")
	else:
		ui.show_banner("THE VALLEY CALLS", "Welcome back, Wayfinder")
	Game.changed.emit()


func _checkpoint_pos() -> Vector3:
	var id := Game.checkpoint
	if id == "camp" or not Game.BEACONS.has(id):
		return world.ground_pos(SPAWN_POS.x, SPAWN_POS.y)
	var p := Game.poi_pos(id) + Vector2(0.0, 6.2)
	return world.ground_pos(p.x, p.y)


func _apply_settings() -> void:
	var q := int(Game.settings["quality"])
	if sky != null:
		sky.set_quality(q)
	if fx != null:
		fx.set_rain(rain_on, q)
	if world != null:
		world.set_quality(q)
	if audio != null:
		audio.apply_volumes()


# ------------------------------------------------------- content building
func _spawn_obj(kind: String, id: String, pos: Vector3, data: Dictionary = {}, yaw := 0.0) -> WorldObject:
	var o := WorldObject.new()
	o.setup(kind, id, data)
	o.position = pos
	o.rotation.y = yaw
	objects_root.add_child(o)
	interactables.append(o)
	return o


func _spawn_enemy(kind: String, p2: Vector2, beacon_id := "", night_only := false, respawn := true) -> Enemy:
	var pos := Vector3(p2.x, world.height(p2.x, p2.y), p2.y)
	var e := Enemy.new()
	e.setup(kind, pos, beacon_id, night_only, respawn)
	enemies_root.add_child(e)
	enemies.append(e)
	if beacon_id != "" and beacon_id != "boss" and beacon_id != "add":
		if not guards.has(beacon_id):
			guards[beacon_id] = []
		guards[beacon_id].append(e)
	return e


func _build_content() -> void:
	for c in objects_root.get_children():
		c.queue_free()
	for c in enemies_root.get_children():
		c.queue_free()
	for b in bolts:
		if is_instance_valid(b["node"]):
			b["node"].queue_free()
	bolts.clear()
	_clear_starfall()
	interactables.clear()
	enemies.clear()
	guards.clear()
	beacon_objs.clear()
	dummies.clear()
	roamer_specs.clear()
	boss = null
	gate = null
	campfire = null
	current_interact = null
	world.colliders = _base_colliders.duplicate(true)
	world.platforms = _base_platforms.duplicate(true)

	_build_camp()
	_build_bridge()
	_build_ruins()
	_build_caldera()
	_build_crystal_spires()

	# beacons
	for id in Game.BEACONS:
		var bp := Game.poi_pos(id)
		var by := world.height(bp.x, bp.y)
		if id == "ruins":
			by += 0.85
		elif id == "shrine":
			by += 0.4
		var b := _spawn_obj("beacon", id, Vector3(bp.x, by, bp.y), {})
		beacon_objs[id] = b

	# crystals
	for i in Game.crystal_positions.size():
		if Game.crystals.has(i):
			continue
		var cp: Array = Game.crystal_positions[i]
		_spawn_obj("crystal", "crystal_%d" % i, world.ground_pos(cp[0], cp[1], 0.05), {"index": i})

	# chests
	for cd in Game.chest_data:
		if Game.chests.get(cd["id"], false):
			continue
		var cpos: Vector2 = cd["pos"]
		var tp := Game.poi_pos("tower")
		var cy := world.height(cpos.x, cpos.y) + 0.05
		if cd["id"] == "watchtower_top":
			cy = world.height(tp.x, tp.y) + 10.38
		var chest := _spawn_obj("chest", cd["id"], Vector3(cpos.x, cy, cpos.y), cd)
		if cd["id"] == "watchtower_top":
			chest.position = Vector3(tp.x, cy, tp.y + 0.6)

	# watchtower
	var tw := Game.poi_pos("tower")
	_spawn_obj("vine", "tower", world.ground_pos(tw.x, tw.y), {})

	# gate
	var ent := GATE_DIR.normalized()
	var gp := CALDERA_CENTER + ent * 36.0
	gate = _spawn_obj("gate", "gate", world.ground_pos(gp.x, gp.y, 0.0), {}, atan2(ent.x, ent.y))

	# signposts
	var signs := [
		["camp", "Camp Aurora", "Last hearth of the Wayfinders. Rest at the fire to heal, refill Ember Tonics and save your journey. Brann trades upgrades for coins, Starstone and Gloom Essence. They say the valley hides eleven whispers for the curious: touch the rune stones, scratch the old dummy, and look where no path goes.", Vector2(-28.0, 139.0)],
		["whisper", "Whisperwood Glade", "The old pines remember every Warden who walked beneath them. Light the beacon here to wake the forest. At the glade's north edge, a rune stone hums with the trees.", Vector2(-109.0, 42.0)],
		["riven", "Riven Bridge", "The bridge held for three hundred years. It will hold for you. Cross here, or brave the current.", Vector2(13.0, 48.0)],
		["ruins", "Ashen Ruins", "Where the Wardens kept the first flame. The stone sentinel still keeps its watch. Strike it until it staggers.", Vector2(-93.0, 77.0)],
		["frost", "Frostpeak", "The highest beacon. Climb the long slope to the north-west and light it to wake the whole valley.", Vector2(-140.0, -104.0)],
		["shrine", "Sunken Shrine", "The lake took the shrine, not its fire. Wade the shallow causeway from the south shore to the island.", Vector2(58.0, 97.0)],
		["caldera", "Ember Caldera", "The Gloom's heart. Five flames unseal this gate. Inside waits the Hollow Warden.", Vector2(98.0, -72.0)],
		["tower", "Old Watchtower", "Ivy holds what stone forgets. Climb the vines and claim the Warden cache at the top.", Vector2(-66.0, -20.0)],
		["hollow", "Crystal Hollow", "The crystals sing at dusk. A Warden Sigil sleeps in a chest among the spires.", Vector2(141.0, 55.0)],
	]
	for s in signs:
		var sp: Vector2 = s[3]
		_spawn_obj("sign", "sign_" + str(s[0]), world.ground_pos(sp.x, sp.y, -0.05), {"title": s[1], "text": s[2], "yaw": 0.0})

	# hidden rune stones (Easter eggs, off the main path)
	for rs in Game.RUNE_STONES:
		var rp: Array = rs["pos"]
		_spawn_obj("echo", str(rs["id"]), world.ground_pos(float(rp[0]), float(rp[1]), -0.05), {"title": rs["title"], "text": rs["text"]})

	# guards and roamers
	_spawn_guards_and_roamers()


func _build_camp() -> void:
	var base := world.ground_pos(CAMPFIRE_POS.x, CAMPFIRE_POS.y)
	# campfire
	campfire = _spawn_obj("campfire", "campfire", base, {})
	# cooking pot (a small secret waits in it for curious players)
	_spawn_obj("stew", "stew", world.ground_pos(-32.2, 127.4, 0.0), {})
	# Brann
	_spawn_obj("npc", "brann", world.ground_pos(-25.2, 130.4), {})
	# training dummy
	dummies.append(_spawn_obj("dummy", "dummy", world.ground_pos(-21.0, 124.6), {}))
	# tents
	var m_cloth := Kit.mat(Color(0.52, 0.44, 0.33), 0.95)
	var m_cloth2 := Kit.mat(Color(0.38, 0.33, 0.28), 0.95)
	var m_wood := Kit.pbr_mat("res://assets/textures/bark_albedo.png", "res://assets/textures/bark_normal.png", Color(0.85, 0.72, 0.55), 0.9, 1.0)
	var m_dark := Kit.mat(Color(0.045, 0.04, 0.04), 0.95)
	for t in [[Vector2(-38.2, 122.8), 0.7], [Vector2(-37.0, 136.2), 2.3]]:
		var p: Vector2 = t[0]
		var root := Node3D.new()
		root.position = world.ground_pos(p.x, p.y)
		root.rotation.y = t[1]
		objects_root.add_child(root)
		var tent := Kit.add_cone(root, 2.6, 2.5, Vector3(0, 0, 0), m_cloth, Vector3.ZERO, 4)
		tent.rotation.y = PI * 0.25
		tent.scale = Vector3(1.25, 1.0, 1.0)
		Kit.add_cone(root, 2.62, 1.0, Vector3(0, 0, 0), m_cloth2, Vector3.ZERO, 4).rotation.y = PI * 0.25
		Kit.add_box(root, Vector3(0.9, 1.5, 0.1), Vector3(0, 0.75, -1.78), m_dark)
		Kit.add_cyl(root, 0.04, 0.05, 3.1, Vector3(0, 2.4, 0), m_wood, Vector3.ZERO, 6)
		world.add_collider(Vector2(p.x, p.y), 2.0, root.position.y + 2.6)
	# crates & barrels near Brann
	for c in [[Vector2(-26.4, 133.2), 0.8, 0.2], [Vector2(-25.5, 134.1), 0.6, 0.6], [Vector2(-27.4, 132.6), 0.55, 1.1]]:
		var q: Vector2 = c[0]
		var cr := Kit.add_box(objects_root, Vector3(c[1], c[1], c[1]), world.ground_pos(q.x, q.y, c[1] * 0.5), m_wood, Vector3(0, rad_to_deg(c[2]), 0))
		world.add_collider(q, c[1] * 0.6, cr.position.y + c[1])
	for b in [[Vector2(-23.8, 131.6)], [Vector2(-24.4, 132.6)]]:
		var q2: Vector2 = b[0]
		Kit.add_cyl(objects_root, 0.36, 0.36, 0.9, world.ground_pos(q2.x, q2.y, 0.45), m_wood, Vector3.ZERO, 10)
		Kit.add_cyl(objects_root, 0.38, 0.38, 0.07, world.ground_pos(q2.x, q2.y, 0.25), m_dark, Vector3.ZERO, 10)
		Kit.add_cyl(objects_root, 0.38, 0.38, 0.07, world.ground_pos(q2.x, q2.y, 0.7), m_dark, Vector3.ZERO, 10)
		world.add_collider(q2, 0.4, 1.0e9)
	# banner poles at the camp entrance
	var m_banner := Kit.mat(Color(0.55, 0.14, 0.11), 0.9)
	for bp in [Vector2(-21.5, 138.5), Vector2(-35.5, 139.5)]:
		var gy := world.height(bp.x, bp.y)
		Kit.add_cyl(objects_root, 0.06, 0.09, 3.8, Vector3(bp.x, gy + 1.9, bp.y), m_wood, Vector3.ZERO, 7)
		Kit.add_box(objects_root, Vector3(1.0, 1.5, 0.04), Vector3(bp.x + 0.55, gy + 3.0, bp.y), m_banner)
		Kit.add_sphere(objects_root, 0.11, Vector3(bp.x, gy + 3.86, bp.y), Kit.mat(Color(1.0, 0.72, 0.35), 0.3, 0.0, Color(1.0, 0.6, 0.25), 2.4), Vector3.ONE, 8, 5)
		world.add_collider(bp, 0.25, 1.0e9)
	# cooking pot
	var pot_p := world.ground_pos(-32.2, 127.4, 0.0)
	Kit.add_cyl(objects_root, 0.42, 0.34, 0.4, pot_p + Vector3(0, 0.75, 0), Kit.mat(Color(0.12, 0.12, 0.13), 0.5, 0.7), Vector3.ZERO, 10)
	for i in 3:
		var a := TAU * float(i) / 3.0
		Kit.add_cyl(objects_root, 0.03, 0.03, 0.8, pot_p + Vector3(cos(a) * 0.33, 0.4, sin(a) * 0.33), m_wood, Vector3(0, 0, 0), 5)


func _build_bridge() -> void:
	var z := 40.0
	var xc := world.river_x(z)
	var half_len := 13.6
	var top := 8.5
	var m_stone := Kit.pbr_mat("res://assets/textures/rock_albedo.png", "res://assets/textures/rock_normal.png", Color(0.62, 0.60, 0.57), 0.9, 0.5)
	var m_stone2 := Kit.pbr_mat("res://assets/textures/rock_albedo.png", "res://assets/textures/rock_normal.png", Color(0.48, 0.47, 0.46), 0.92, 0.4)
	# deck slabs
	for i in 6:
		var cx := xc - half_len + 2.3 + float(i) * 4.55
		Kit.add_box(objects_root, Vector3(4.5, 0.5, 5.4), Vector3(cx, top - 0.25, z), m_stone)
	# parapets
	for side in 2:
		var zz := z - 2.55 if side == 0 else z + 2.55
		Kit.add_box(objects_root, Vector3(half_len * 2.0, 0.75, 0.42), Vector3(xc, top + 0.38, zz), m_stone2)
		for k in 7:
			var px := xc - half_len + 0.5 + float(k) * ((half_len * 2.0 - 1.0) / 6.0)
			Kit.add_box(objects_root, Vector3(0.62, 1.35, 0.62), Vector3(px, top + 0.68, zz), m_stone)
			Kit.add_box(objects_root, Vector3(0.8, 0.16, 0.8), Vector3(px, top + 1.42, zz), m_stone2)
		# colliders along the parapet (only while on/near the deck)
		var x2 := -half_len
		while x2 <= half_len:
			world.add_collider(Vector2(xc + x2, zz), 0.38, top + 1.2)
			x2 += 1.25
	# piers and arches
	for pi in 2:
		var px2 := xc - 4.6 + float(pi) * 9.2
		Kit.add_box(objects_root, Vector3(1.5, 9.0, 5.6), Vector3(px2, 4.0, z), m_stone2)
	for ai in 3:
		var ax := xc - 9.2 + float(ai) * 9.2
		if ai == 1:
			continue
		var arch := Kit.add_cyl(objects_root, 3.9, 3.9, 5.5, Vector3(ax, 4.3, z), m_stone2, Vector3(0, 0, 90), 14)
		arch.scale = Vector3(1.0, 1.0, 1.0)
	world.add_platform(Vector2(xc, z), Vector2(half_len, 2.5), top, 0.0)


func _build_ruins() -> void:
	var c := Game.poi_pos("ruins")
	var base := world.height(c.x, c.y)
	var m_stone := Kit.pbr_mat("res://assets/textures/rock_albedo.png", "res://assets/textures/rock_normal.png", Color(0.66, 0.63, 0.60), 0.9, 0.5)
	var m_stone2 := Kit.pbr_mat("res://assets/textures/rock_albedo.png", "res://assets/textures/rock_normal.png", Color(0.50, 0.48, 0.47), 0.92, 0.4)
	var root := Node3D.new()
	root.position = Vector3(c.x, base, c.y)
	objects_root.add_child(root)
	# dais
	Kit.add_cyl(root, 6.4, 6.8, 0.45, Vector3(0, 0.22, 0), m_stone2, Vector3.ZERO, 16)
	Kit.add_cyl(root, 5.0, 5.3, 0.45, Vector3(0, 0.64, 0), m_stone, Vector3.ZERO, 16)
	world.add_platform(c, Vector2(4.7, 4.7), base + 0.86, 0.0)
	# steps facing the camp
	for s in 3:
		Kit.add_box(root, Vector3(4.6, 0.3, 1.0), Vector3(5.6 + float(s) * 0.9, 0.75 - float(s) * 0.3, 2.8 + float(s) * 0.9), m_stone2, Vector3(0, 45, 0))
	# broken column ring
	var gap_dir := atan2(62.0, -46.0)  # toward the camp (x+, z-)
	for i in 9:
		var a := TAU * float(i) / 9.0 + 0.2
		var diff := absf(wrapf(a - atan2(-0.6, 0.85), -PI, PI))
		if diff < 0.45:
			continue
		var px := cos(a) * 12.5
		var pz := sin(a) * 12.5
		var h: float = [6.4, 4.2, 7.0, 3.0, 5.6, 6.8, 2.4, 5.0, 6.2][i]
		Kit.add_box(root, Vector3(1.7, 0.55, 1.7), Vector3(px, 0.28, pz), m_stone2, Vector3(0, -rad_to_deg(a), 0))
		Kit.add_cyl(root, 0.5, 0.6, h - 1.2, Vector3(px, 0.55 + (h - 1.2) * 0.5, pz), m_stone, Vector3.ZERO, 10)
		if h >= 6.0:
			Kit.add_box(root, Vector3(1.6, 0.5, 1.6), Vector3(px, h - 0.1, pz), m_stone2, Vector3(0, -rad_to_deg(a), 0))
		else:
			var brk := Kit.add_cyl(root, 0.32, 0.56, 1.1, Vector3(px + 0.1, h - 0.6, pz), m_stone, Vector3(0.25, 0, 0.3), 9)
			brk.name = "BrokenTop%d" % i
		world.add_collider(Vector2(c.x + px, c.y + pz), 0.95, base + h)
	# crumbled walls on the far side
	for w in [[-15.0, -5.0, 5.5, 2.6, 0.4], [-12.5, -11.5, 4.5, 1.8, 1.1], [5.5, -14.0, 6.2, 2.2, -0.3], [14.5, 4.0, 4.0, 1.4, 0.9]]:
		Kit.add_box(root, Vector3(w[2], w[3], 0.9), Vector3(w[0], w[3] * 0.5, w[1]), m_stone2, Vector3(0, rad_to_deg(w[4]), 0))
		world.add_collider(Vector2(c.x + w[0], c.y + w[1]), w[2] * 0.42, base + w[3])
	# fallen block debris
	for i in 10:
		var a2 := randf() * TAU
		var r2 := randf_range(6.5, 17.0)
		var b := Kit.add_box(root, Vector3(randf_range(0.7, 1.7), randf_range(0.5, 0.9), randf_range(0.7, 1.4)), Vector3(cos(a2) * r2, 0.3, sin(a2) * r2), m_stone, Vector3(randf_range(-12, 12), randf() * 90.0, randf_range(-12, 12)))
		b.name = "Debris%d" % i


func _build_caldera() -> void:
	var base := world.height(CALDERA_CENTER.x, CALDERA_CENTER.y)
	var m_stone := Kit.pbr_mat("res://assets/textures/rock_albedo.png", "res://assets/textures/rock_normal.png", Color(0.30, 0.27, 0.30), 0.85, 0.5)
	var m_glow := Kit.mat(Color(1.0, 0.45, 0.15), 0.3, 0.0, Color(1.0, 0.45, 0.14), 2.4)
	var root := Node3D.new()
	root.position = Vector3(CALDERA_CENTER.x, base, CALDERA_CENTER.y)
	objects_root.add_child(root)
	var ent_ang := atan2(GATE_DIR.y, GATE_DIR.x)
	for i in 10:
		var a := TAU * float(i) / 10.0 + 0.15
		if absf(wrapf(a - ent_ang, -PI, PI)) < 0.5:
			continue
		var r := 22.0
		var stone := Kit.add_box(root, Vector3(1.7, randf_range(4.6, 6.8), 1.1), Vector3(cos(a) * r, 2.4, sin(a) * r), m_stone, Vector3(randf_range(-6, 6), -rad_to_deg(a), randf_range(-5, 5)))
		Kit.add_box(root, Vector3(0.16, 2.2, 0.1), Vector3(cos(a) * (r - 0.6), 2.6, sin(a) * (r - 0.6)), m_glow, Vector3(0, -rad_to_deg(a), 0))
		world.add_collider(Vector2(CALDERA_CENTER.x + cos(a) * r, CALDERA_CENTER.y + sin(a) * r), 1.2, base + 6.0)
	# ember braziers
	for i in 4:
		var a2 := TAU * float(i) / 4.0 + 0.6
		var bx := cos(a2) * 14.0
		var bz := sin(a2) * 14.0
		Kit.add_cyl(root, 0.38, 0.55, 1.5, Vector3(bx, 0.75, bz), m_stone, Vector3.ZERO, 8)
		Kit.add_cyl(root, 0.7, 0.4, 0.4, Vector3(bx, 1.65, bz), m_stone, Vector3.ZERO, 10)
		Kit.add_sphere(root, 0.32, Vector3(bx, 1.92, bz), m_glow, Vector3(1.0, 0.6, 1.0), 8, 5)
		var l := OmniLight3D.new()
		l.position = Vector3(bx, 2.3, bz)
		l.light_color = Color(1.0, 0.48, 0.18)
		l.light_energy = 1.8
		l.omni_range = 11.0
		root.add_child(l)
		world.add_collider(Vector2(CALDERA_CENTER.x + bx, CALDERA_CENTER.y + bz), 0.7, base + 2.0)
	# cracked floor runes (emissive strips)
	for i in 6:
		var a3 := TAU * float(i) / 6.0
		Kit.add_box(root, Vector3(4.4, 0.06, 0.16), Vector3(cos(a3) * 6.0, 0.04, sin(a3) * 6.0), m_glow, Vector3(0, -rad_to_deg(a3) + 90.0, 0))


func _build_crystal_spires() -> void:
	var spots := [
		[137.0, 51.0, 1.25, 0], [163.0, 46.0, 1.0, 1], [150.0, 28.5, 0.8, 2], [166.0, 60.0, 1.1, 3],
		[132.0, 36.0, 0.7, 1], [152.0, 57.0, 0.65, 2], [147.0, 34.0, 0.9, 0], [173.0, 38.0, 1.3, 2],
		[118.0, -70.0, 0.9, 3], [100.0, -92.0, 0.8, 1], [-166.0, -128.0, 0.75, 2],
	]
	for i in spots.size():
		var s: Array = spots[i]
		if Vector2(s[0], s[1]).distance_to(Vector2(158.0, 38.0)) < 2.6:
			continue
		_spawn_obj("crystal_spire", "spire_%d" % i, world.ground_pos(s[0], s[1], -0.2), {"scale": s[2], "variant": s[3]})


func _spawn_guards_and_roamers() -> void:
	var guard_defs := [
		["whisper", "gloomling", Vector2(-124.0, 27.0)], ["whisper", "gloomling", Vector2(-112.0, 42.0)],
		["whisper", "gloomling", Vector2(-125.0, 41.0)], ["whisper", "gloomling", Vector2(-111.0, 25.5)],
		["riven", "wolf", Vector2(31.0, 50.0)], ["riven", "wolf", Vector2(13.0, 32.0)], ["riven", "wolf", Vector2(36.0, 29.0)],
		["ruins", "sentinel", Vector2(-103.5, 76.0)], ["ruins", "gloomling", Vector2(-121.0, 77.0)],
		["ruins", "gloomling", Vector2(-102.0, 93.0)], ["ruins", "gloomling", Vector2(-122.0, 95.0)],
		["frost", "sentinel", Vector2(-143.0, -112.0)], ["frost", "wraith", Vector2(-153.0, -121.0)], ["frost", "wraith", Vector2(-139.0, -124.0)],
		["shrine", "wraith", Vector2(69.0, 100.0)], ["shrine", "wraith", Vector2(59.0, 112.0)],
		["shrine", "gloomling", Vector2(71.0, 110.0)], ["shrine", "gloomling", Vector2(56.0, 101.0)],
	]
	for g in guard_defs:
		var bid: String = g[0]
		if Game.beacons.get(bid, false):
			continue
		_spawn_enemy(g[1], g[2], bid)
	var roamer_defs := [
		["wolf", Vector2(138.0, 52.0), false], ["wolf", Vector2(162.0, 34.0), false], ["wolf", Vector2(133.0, 28.0), false],
		["gloomling", Vector2(-62.0, 18.0), false], ["gloomling", Vector2(-88.0, 8.0), false],
		["gloomling", Vector2(-100.0, -12.0), false], ["gloomling", Vector2(-140.0, 18.0), false],
		["wolf", Vector2(96.0, -40.0), false], ["wolf", Vector2(78.0, -70.0), false],
		["sentinel", Vector2(121.0, -95.0), false], ["gloomling", Vector2(134.0, -96.0), false], ["gloomling", Vector2(142.0, -118.0), false],
		["wraith", Vector2(40.0, 72.0), false],
		["gloomling", Vector2(-20.0, -60.0), true], ["wolf", Vector2(20.0, -100.0), true], ["wraith", Vector2(-60.0, 70.0), true],
		["wolf", Vector2(60.0, 20.0), true], ["gloomling", Vector2(100.0, 80.0), true],
	]
	for r in roamer_defs:
		var p2: Vector2 = r[1]
		if world.height(p2.x, p2.y) < World.WATER + 0.3:
			continue
		roamer_specs.append({"kind": r[0], "pos": p2, "night": r[2], "timer": 0.0 if not r[2] else 30.0, "enemy": null})
	# boss
	if not Game.flags.get("boss_dead", false):
		var e := _spawn_enemy("hollow_warden", CALDERA_CENTER, "boss", false, false)
		e.def["aggro"] = 18.0
		e.spawn_t = 1.2
		boss = e


# --------------------------------------------------------------- per frame
func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	if Game.in_title:
		title_t += dt
		_update_title_cam(dt)
		return
	if get_tree().paused:
		return
	Game.play_seconds += dt
	Game.day_time = sky.time_of_day
	_update_weather(dt)
	_update_events(dt)
	_update_roamers(dt)
	_update_projectiles(dt)
	_update_interactables(dt)
	_update_boss_bar()
	_update_music_ambience(dt)
	_update_camera_limits()


func _update_camera_limits() -> void:
	if player == null:
		return
	# soft world boundary
	var r := Vector2(player.position.x, player.position.z).length()
	if r > 461.5:
		var p2 := player.position
		p2.x *= 461.5 / r
		p2.z *= 461.5 / r
		player.position.x = p2.x
		player.position.z = p2.z
	# gate barrier
	if gate != null and not gate.gate_open:
		var local: Vector3 = gate.global_transform.affine_inverse() * player.position
		if absf(local.x) < 3.65 and absf(local.z) < 1.3 and player.position.y < gate.position.y + 8.0:
			local.z = 1.3 if local.z >= 0.0 else -1.3
			var back: Vector3 = gate.global_transform * local
			player.position.x = back.x
			player.position.z = back.z


func _update_interactables(_dt: float) -> void:
	current_interact = null
	if player == null or not player.alive:
		ui.set_prompt("", false)
		return
	var best_d := 1.0e9
	var pp := player.position
	for o in interactables:
		if not is_instance_valid(o) or not o.visible or o.radius <= 0.0:
			continue
		var pr: String = o.get_prompt()
		if pr == "":
			continue
		var dx: float = pp.x - o.position.x
		var dz: float = pp.z - o.position.z
		var flat := sqrt(dx * dx + dz * dz)
		if o.kind == "crystal":
			if flat < 1.9 and absf(pp.y - o.position.y) < 2.6:
				o.collect()
			continue
		var dy: float = (pp.y + 1.0) - o.position.y
		if absf(dy) > 3.4 and o.kind != "chest":
			continue
		if o.kind == "chest" and absf(dy) > 3.0:
			continue
		var d := flat - (2.2 if o.kind == "vine" or o.kind == "gate" or o.kind == "sign" else 0.0)
		if d <= o.radius and d < best_d:
			best_d = d
			current_interact = o
	if current_interact != null:
		var key_hint := "" if OS.has_feature("mobile") else "[E]  "
		ui.set_prompt(key_hint + current_interact.get_prompt(), true)
	else:
		ui.set_prompt("", false)


func _update_boss_bar() -> void:
	var show := false
	if boss != null and is_instance_valid(boss) and boss.alive and player != null:
		var d := Vector2(boss.position.x - player.position.x, boss.position.z - player.position.z).length()
		show = boss.aggro or d < 30.0
		ui.set_boss_bar(boss.hp / boss.max_hp, show)
	else:
		ui.set_boss_bar(0.0, false, "")


func _update_weather(dt: float) -> void:
	weather_timer -= dt
	if weather_timer <= 0.0:
		weather_timer = randf_range(80.0, 150.0)
		var opts: Array
		if Game.beacons_lit() >= 5:
			opts = ["clear", "clear", "cloudy", "mist"]
		elif sky.is_night():
			opts = ["clear", "clear", "cloudy", "mist", "rain"]
		else:
			opts = ["clear", "clear", "clear", "cloudy", "cloudy", "rain", "mist"]
		var nw: String = opts[randi() % opts.size()]
		if nw != sky.weather:
			sky.set_weather(nw)
			var msgs := {"clear": "The clouds part over the valley.", "cloudy": "Clouds roll across the sky.", "rain": "Rain begins to fall.", "storm": "A thunderstorm breaks over the valley.", "mist": "A thick mist settles in the valley."}
			Game.toast.emit(msgs.get(nw, ""), "info")
	if sky.weather == "storm":
		lightning_t -= dt
		if lightning_t <= 0.0:
			lightning_t = randf_range(3.0, 8.0)
			sky.lightning(randf_range(0.7, 1.0))
			audio.play_sfx("sfx_thunder%d" % (randi() % 2 + 1), -2.0, randf_range(0.85, 1.15))
	var raining: bool = sky.rain > 0.35
	if raining != rain_on:
		rain_on = raining
		fx.set_rain(raining, int(Game.settings["quality"]))
		audio.set_ambience("rain", 0.75 if raining else 0.0)
	world.water_mat.set_shader_parameter("rain", sky.rain)
	world.terrain_mat.set_shader_parameter("wetness", clampf(sky.rain * 1.1, 0.0, 1.0))


func _on_day_rolled(day_num: int) -> void:
	if Game.in_title:
		return
	Game.day = day_num
	Game.toast.emit("Day %d dawns over Ember Valley" % day_num, "info")


func _update_events(dt: float) -> void:
	var night: bool = sky.is_night()
	# --- Gloom Surge (night event)
	if night:
		surge_timer -= dt
	else:
		surge_timer = minf(maxf(surge_timer, 18.0), 25.0)
	if night and surge_timer <= 0.0 and player.alive and boss == null and not in_ending:
		surge_timer = randf_range(150.0, 220.0)
		var here := Vector2(player.position.x, player.position.z)
		var in_camp := here.distance_to(Game.poi_pos("camp")) < 40.0
		var in_arena := here.distance_to(CALDERA_CENTER) < 34.0
		var in_ruins := here.distance_to(Game.poi_pos("ruins")) < 28.0
		if not in_camp and not in_arena and not in_ruins and _count_adds() < 5:
			ui.show_banner("GLOOM SURGE", "A hunting pack rises from the dark", Color(0.82, 0.64, 1.0))
			audio.play_sfx("sfx_growl", 0.0, 0.7)
			for i in 4:
				var a := randf_range(0.0, TAU)
				var r := randf_range(17.0, 26.0)
				var p2 := Vector2(player.position.x + cos(a) * r, player.position.z + sin(a) * r)
				p2.x = clampf(p2.x, -212.0, 212.0)
				p2.y = clampf(p2.y, -212.0, 212.0)
				if world.height(p2.x, p2.y) < World.WATER - 0.4 or world.slope_at(p2.x, p2.y) > 0.5:
					continue
				var kind := "wolf" if i < 2 else ("wraith" if i == 3 else "gloomling")
				var e := _spawn_enemy(kind, p2, "add")
				e.set_meta("add", true)
				e.night_only = true
				e.spawn_t = 0.9
				fx.burst(Vector3(p2.x, world.height(p2.x, p2.y) + 0.8, p2.y), "smoke", Color(0.25, 0.15, 0.4), 12, 2.5, 1.0, 0.8)
	# night-only adds fade at dawn
	if not night:
		for e in enemies.duplicate():
			if is_instance_valid(e) and e.alive and e.night_only and not e.aggro and e.spawn_t <= 0.0:
				if e.has_meta("add") and not e.has_meta("roamer"):
					enemies.erase(e)
					e.queue_free()
				elif e.has_meta("roamer"):
					var idx: int = e.get_meta("roamer")
					roamer_specs[idx]["enemy"] = null
					roamer_specs[idx]["timer"] = 40.0
					enemies.erase(e)
					e.queue_free()
	# --- Starfall (rare night event)
	if night:
		star_timer -= dt
		if star_timer <= 0.0 and star_nodes.is_empty() and player.alive:
			star_timer = randf_range(190.0, 330.0)
			if randf() < 0.85:
				_spawn_starfall()
	else:
		star_timer = maxf(star_timer, 30.0)
		if not star_nodes.is_empty():
			_clear_starfall()
	# collect star nodes
	for i in range(star_nodes.size() - 1, -1, -1):
		var sn: Dictionary = star_nodes[i]
		sn["t"] = float(sn["t"]) - dt
		var node: Node3D = sn["node"]
		if is_instance_valid(node):
			node.rotation.y += dt * 1.4
			node.position.y = float(sn["pos"].y) + 0.9 + sin(Time.get_ticks_msec() * 0.003 + float(i)) * 0.18
		var dead: bool = float(sn["t"]) <= 0.0 or not is_instance_valid(node)
		if not dead and player.alive:
			var d := Vector3(player.position.x - sn["pos"].x, player.position.y - sn["pos"].y, player.position.z - sn["pos"].z)
			if d.length() < 2.4:
				Game.add_starstone(2)
				Game.audio.play_sfx("sfx_coin", -2.0, 1.2)
				Game.fx.burst(node.position, "spark", Color(1.0, 0.88, 0.45), 18, 3.5, 0.8, 0.16)
				Game.fx.floating_text(node.position + Vector3(0, 0.8, 0), "+2 Starstone", Color(1.0, 0.88, 0.45), 36)
				dead = true
		if dead:
			if is_instance_valid(node):
				node.queue_free()
			star_nodes.remove_at(i)




# ------------------------------------------------- runtime hooks (overridden in scripts/main.gd)
func _count_adds() -> int:
	return 0


func _spawn_starfall() -> void:
	pass


func _clear_starfall() -> void:
	pass


func _update_roamers(_dt: float) -> void:
	pass


func update_music(_force := false) -> void:
	pass


func _update_music_ambience(_dt: float) -> void:
	pass


func _update_projectiles(_dt: float) -> void:
	pass


func _on_player_died() -> void:
	pass


func _on_main_finished() -> void:
	pass


func _run_shots(_dir: String) -> void:
	pass


func _run_self_test() -> void:
	pass
