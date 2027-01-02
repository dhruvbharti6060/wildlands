class_name WorldObject
extends Node3D
## Interactive world objects: campfire, beacons, chests, crystals, signs, Brann, dummy, gate, watchtower.

var kind := ""
var obj_id := ""
var data: Dictionary = {}
var radius := 2.6
var lit := false
var opened := false
var collected := false
var gate_open := false
var parts: Dictionary = {}
var light: OmniLight3D
var flame: CPUParticles3D
var beam: MeshInstance3D
var beam_mat: ShaderMaterial
var core_mat: StandardMaterial3D
var seal_mat: ShaderMaterial
var t := 0.0
var wobble := 0.0
var base_y := 0.0
var tower_base_y := 0.0


func setup(p_kind: String, p_id: String, p_data: Dictionary = {}) -> void:
	kind = p_kind
	obj_id = p_id
	data = p_data


func _ready() -> void:
	t = obj_id.length() * 0.37 + position.x * 0.11
	match kind:
		"campfire":
			radius = 3.4
			_build_campfire()
		"beacon":
			radius = 3.6
			_build_beacon()
		"chest":
			radius = 2.5
			_build_chest()
		"crystal":
			radius = 2.0
			_build_crystal()
		"sign":
			radius = 2.6
			_build_sign()
		"npc":
			radius = 3.0
			_build_npc()
		"dummy":
			radius = 2.9
			_build_dummy()
		"vine":
			radius = 4.2
			_build_tower()
		"gate":
			radius = 5.0
			_build_gate()
		"crystal_spire":
			radius = 0.0
			_build_crystal_spire()
		"echo":
			radius = 2.4
			_build_echo()
		"stew":
			radius = 2.6


func get_prompt() -> String:
	match kind:
		"campfire":
			return "Rest at the campfire"
		"beacon":
			if lit:
				return "Beacon burning"
			if Game.main.can_light_beacon(obj_id):
				return "Light the beacon"
			if not Game.main.beacon_unlocked(obj_id):
				return "Examine the beacon"
			return "Defeat the Gloom first"
		"chest":
			return "" if opened else "Open " + str(data.get("name", "chest"))
		"crystal":
			return "" if collected else "Collect Aether Crystal"
		"sign":
			return "Read signpost"
		"npc":
			return "Talk to Brann"
		"dummy":
			return "Strike the training dummy"
		"vine":
			return "Climb the vines" if not is_at_top() else ""
		"gate":
			return "Examine the seal" if not gate_open else ""
		"echo":
			return "" if Game.has_secret(obj_id) else "Touch the rune stone"
		"stew":
			return "" if Game.has_secret("stew") else "Inspect the cooking pot"
	return ""


func is_at_top() -> bool:
	if Game.player == null:
		return false
	return Vector2(Game.player.position.x - position.x, Game.player.position.z - position.z).length() < 4.2 and Game.player.position.y > tower_base_y + 8.5


func interact() -> void:
	var p: Player = Game.player as Player
	match kind:
		"campfire":
			Game.main.open_campfire_menu()
		"beacon":
			_try_light()
		"chest":
			_open_chest()
		"crystal":
			collect()
		"sign":
			Game.main.show_lore(str(data.get("title", "Signpost")), str(data.get("text", "")))
		"npc":
			Game.main.talk_to_brann()
		"dummy":
			if p != null:
				p.press_attack()
		"vine":
			if p != null and not is_at_top():
				var by := tower_base_y
				var pts := [
					p.position,
					Vector3(position.x + 0.2, by + 1.5, position.z + 3.72),
					Vector3(position.x - 0.3, by + 4.2, position.z + 3.74),
					Vector3(position.x + 0.2, by + 7.0, position.z + 3.7),
					Vector3(position.x, by + 9.7, position.z + 3.45),
					Vector3(position.x, by + 10.14, position.z + 1.9),
				]
				p.start_climb(pts, 3.6)
		"gate":
			if gate_open:
				Game.toast.emit("The seal is broken. The Caldera awaits.", "info")
			else:
				Game.toast.emit("Five flames unseal this gate. %d of 5 lit." % Game.beacons_lit(), "info")
		"echo":
			_touch_rune()
		"stew":
			_inspect_stew()


# ------------------------------------------------------------- campfire
func _build_campfire() -> void:
	var m_stone := Kit.pbr_mat("res://assets/textures/rock_albedo.png", "res://assets/textures/rock_normal.png", Color(0.72, 0.70, 0.68), 0.9, 1.0)
	var m_wood := Kit.pbr_mat("res://assets/textures/bark_albedo.png", "res://assets/textures/bark_normal.png", Color(0.8, 0.72, 0.62), 0.9, 1.0)
	for i in 9:
		var a := TAU * float(i) / 9.0
		Kit.add_sphere(self, 0.24, Vector3(cos(a) * 0.8, 0.08, sin(a) * 0.8), m_stone, Vector3(1.0, 0.62, 1.0), 8, 5)
	for i in 3:
		Kit.add_cyl(self, 0.08, 0.1, 1.15, Vector3(0, 0.28, 0), m_wood, Vector3(68, float(i) * 60.0, 0), 7)
	Kit.add_cyl(self, 0.05, 0.16, 0.35, Vector3(0.12, 0.06, -0.1), m_wood, Vector3(0, 0, 20), 6)
	Kit.add_cyl(self, 0.05, 0.16, 0.35, Vector3(-0.1, 0.06, 0.12), m_wood, Vector3(0, 90, -25), 6)
	flame = Game.fx.make_fire(self, 1.0)
	flame.position = Vector3(0, 0.3, 0)
	light = OmniLight3D.new()
	light.position = Vector3(0, 1.1, 0)
	light.light_color = Color(1.0, 0.62, 0.32)
	light.light_energy = 2.6
	light.omni_range = 17.0
	light.omni_attenuation = 1.2
	add_child(light)
	# seating logs
	Kit.add_cyl(self, 0.27, 0.29, 2.4, Vector3(2.3, 0.3, 0.9), m_wood, Vector3(0, 0.4, 90), 9)
	Kit.add_cyl(self, 0.27, 0.29, 2.4, Vector3(-2.2, 0.3, 0.5), m_wood, Vector3(0, -0.5, 90), 9)
	Kit.add_cyl(self, 0.27, 0.29, 2.2, Vector3(0.2, 0.3, -2.3), m_wood, Vector3(0, 1.2, 90), 9)


# --------------------------------------------------------------- beacon
func _build_beacon() -> void:
	lit = bool(Game.beacons.get(obj_id, false))
	var m_stone := Kit.pbr_mat("res://assets/textures/rock_albedo.png", "res://assets/textures/rock_normal.png", Color(0.60, 0.58, 0.58), 0.86, 0.8)
	var m_dark := Kit.pbr_mat("res://assets/textures/rock_albedo.png", "res://assets/textures/rock_normal.png", Color(0.34, 0.33, 0.36), 0.8, 0.7)
	var m_metal := Kit.mat(Color(0.22, 0.18, 0.14), 0.45, 0.7)
	# steps + dais
	Kit.add_cyl(self, 3.4, 3.8, 0.3, Vector3(0, 0.15, 0), m_dark, Vector3.ZERO, 10)
	Kit.add_cyl(self, 2.4, 2.7, 0.3, Vector3(0, 0.45, 0), m_stone, Vector3.ZERO, 10)
	# four rune pillars around
	for i in 4:
		var a := TAU * float(i) / 4.0 + PI * 0.25
		var px := cos(a) * 2.5
		var pz := sin(a) * 2.5
		Kit.add_box(self, Vector3(0.5, 2.1, 0.5), Vector3(px, 1.65, pz), m_stone, Vector3(0, -rad_to_deg(a), 0))
		Kit.add_box(self, Vector3(0.62, 0.22, 0.62), Vector3(px, 2.8, pz), m_stone, Vector3(0, -rad_to_deg(a), 0))
		core_mat = Kit.mat(Color(0.3, 0.25, 0.4), 0.4, 0.0, Color(0.55, 0.3, 1.0), 1.2)
		Kit.add_box(self, Vector3(0.14, 0.7, 0.06), Vector3(px * 0.985, 1.8, pz * 0.985), core_mat, Vector3(0, -rad_to_deg(a) + 90.0, 0))
	# central column + brazier
	Kit.add_cyl(self, 0.55, 0.85, 1.7, Vector3(0, 1.45, 0), m_stone, Vector3.ZERO, 10)
	Kit.add_cyl(self, 1.05, 0.5, 0.55, Vector3(0, 2.57, 0), m_metal, Vector3.ZERO, 12)
	Kit.add_cyl(self, 0.8, 0.8, 0.1, Vector3(0, 2.85, 0), Kit.mat(Color(0.08, 0.06, 0.06), 0.9), Vector3.ZERO, 12)
	# flame + light + beam
	flame = Game.fx.make_fire(self, 1.9)
	flame.position = Vector3(0, 2.9, 0)
	light = OmniLight3D.new()
	light.position = Vector3(0, 3.9, 0)
	light.light_color = Color(1.0, 0.58, 0.26)
	light.omni_range = 26.0
	light.omni_attenuation = 1.1
	add_child(light)
	beam = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.5
	cm.bottom_radius = 0.7
	cm.height = 95.0
	cm.radial_segments = 10
	cm.rings = 1
	cm.cap_top = false
	cm.cap_bottom = false
	beam.mesh = cm
	beam_mat = ShaderMaterial.new()
	beam_mat.shader = load("res://shaders/beam.gdshader")
	beam_mat.set_shader_parameter("beam_color", Color(1.0, 0.62, 0.24))
	beam_mat.set_shader_parameter("intensity", 1.0)
	beam_mat.set_shader_parameter("height", 95.0)
	beam.material_override = beam_mat
	beam.position = Vector3(0, 50.0, 0)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.extra_cull_margin = 100.0
	add_child(beam)
	beam.visible = lit
	flame.emitting = lit
	if lit:
		light.light_energy = 4.2
	else:
		light.light_energy = 0.55
		light.light_color = Color(0.55, 0.34, 1.0)
		light.omni_range = 9.0
	Game.world.add_collider(Vector2(position.x, position.z), 1.0, position.y + 3.0)


func _try_light() -> void:
	if lit:
		Game.toast.emit("%s already burns." % Game.BEACONS[obj_id]["name"], "info")
		return
	if not Game.main.beacon_unlocked(obj_id):
		Game.toast.emit("The beacon is sealed by the Warden's oath. Follow the trail from the Whisperwood first.", "warn")
		return
	if not Game.main.can_light_beacon(obj_id):
		Game.toast.emit("The Gloom still guards this beacon. Defeat it first.", "warn")
		return
	lit = true
	Game.beacons[obj_id] = true
	flame.emitting = true
	beam.visible = true
	light.light_color = Color(1.0, 0.58, 0.26)
	light.omni_range = 26.0
	light.light_energy = 5.0
	Game.audio.play_sfx("sfx_beacon", 0.0)
	Game.fx.burst(position + Vector3(0, 3.2, 0), "flame", Color(1.0, 0.6, 0.25), 34, 9.0, 1.0, 0.8)
	Game.fx.shockwave(position + Vector3(0, 0.8, 0), 12.0, Color(1.0, 0.66, 0.3))
	if Game.player != null:
		Game.player.add_shake(0.5)
	Game.notify("light", obj_id, 1)
	Game.checkpoint = obj_id
	Game.main.on_beacon_lit(obj_id)
	Game.main.save_game_silent()


# ---------------------------------------------------------------- chest
func _build_chest() -> void:
	opened = bool(Game.chests.get(obj_id, false))
	var m_wood := Kit.pbr_mat("res://assets/textures/bark_albedo.png", "res://assets/textures/bark_normal.png", Color(1.0, 0.72, 0.48), 0.8, 0.8)
	var m_gold := Kit.mat(Color(0.80, 0.62, 0.26), 0.35, 0.8)
	var m_iron := Kit.mat(Color(0.22, 0.22, 0.25), 0.5, 0.8)
	Kit.add_box(self, Vector3(0.98, 0.56, 0.64), Vector3(0, 0.3, 0), m_wood)
	Kit.add_box(self, Vector3(1.0, 0.08, 0.66), Vector3(0, 0.1, 0), m_iron)
	Kit.add_box(self, Vector3(0.1, 0.58, 0.68), Vector3(0.36, 0.3, 0), m_gold)
	Kit.add_box(self, Vector3(0.1, 0.58, 0.68), Vector3(-0.36, 0.3, 0), m_gold)
	var lid := Node3D.new()
	lid.position = Vector3(0, 0.58, 0.32)
	add_child(lid)
	parts["lid"] = lid
	Kit.add_box(lid, Vector3(1.0, 0.2, 0.66), Vector3(0, 0.08, -0.32), m_wood)
	Kit.add_cyl(lid, 0.32, 0.32, 1.0, Vector3(0, 0.16, -0.32), m_wood, Vector3(0, 0, 90), 10)
	Kit.add_box(lid, Vector3(0.12, 0.24, 0.68), Vector3(0, 0.1, -0.32), m_gold)
	Kit.add_box(self, Vector3(0.14, 0.16, 0.06), Vector3(0, 0.42, -0.34), m_gold)
	if opened:
		lid.rotation.x = -1.35
	else:
		# faint golden glint
		core_mat = Kit.mat(Color(1.0, 0.85, 0.4), 0.3, 0.0, Color(1.0, 0.72, 0.25), 2.2)
		var orb := Kit.add_sphere(self, 0.07, Vector3(0, 0.62, -0.36), core_mat, Vector3.ONE, 8, 5)
		parts["glint"] = orb
		Game.world.add_collider(Vector2(position.x, position.z), 0.55, position.y + 1.0)


func _open_chest() -> void:
	if opened:
		return
	opened = true
	Game.chests[obj_id] = true
	Game.stats["chests"] = int(Game.stats.get("chests", 0)) + 1
	var lid: Node3D = parts.get("lid")
	if lid != null:
		var tw := create_tween()
		tw.tween_property(lid, "rotation:x", -1.35, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	if parts.has("glint"):
		parts["glint"].visible = false
	var coins := int(data.get("coins", 0))
	var star := int(data.get("star", 0))
	var ess := int(data.get("essence", 0))
	Game.add_coins(coins)
	Game.add_starstone(star)
	Game.add_essence(ess)
	var msg := "+%d coins" % coins
	if star > 0:
		msg += "  +%d Starstone" % star
	if ess > 0:
		msg += "  +%d Essence" % ess
	Game.audio.play_sfx("sfx_chest", 0.0)
	Game.audio.play_sfx("sfx_coin", -4.0, 1.05)
	Game.fx.burst(position + Vector3(0, 0.9, 0), "spark", Color(1.0, 0.82, 0.38), 22, 4.5, 0.8, 0.16)
	Game.fx.floating_text(position + Vector3(0, 1.4, 0), msg, Color(1.0, 0.88, 0.45), 34)
	if bool(data.get("sigil", false)):
		Game.flags["sigils"] = int(Game.flags.get("sigils", 0)) + 1
		Game.toast.emit("Warden Sigil recovered (%d/3)" % int(Game.flags["sigils"]), "quest")
		Game.fx.burst(position + Vector3(0, 1.0, 0), "spark", Color(0.6, 0.9, 1.0), 18, 3.0, 1.0, 0.18)
		Game.notify("sigil", "", 1)
	Game.notify("chest", obj_id, 1)
	Game.main.save_game_silent()


# --------------------------------------------------------------- crystal
func _build_crystal() -> void:
	collected = bool(data.get("collected", false))
	var idx := int(data.get("index", 0))
	var mat := Kit.mat(Color(0.35, 0.85, 1.0), 0.12, 0.15, Color(0.35, 0.85, 1.0), 2.4)
	mat.rim_enabled = true
	mat.rim = 0.8
	mat.rim_tint = 0.4
	core_mat = mat
	var root := Node3D.new()
	root.position = Vector3(0, 0.2, 0)
	add_child(root)
	parts["root"] = root
	Kit.add_cone(root, 0.34, 1.5, Vector3(0, 0.0, 0), mat, Vector3.ZERO, 6)
	Kit.add_cone(root, 0.22, 1.0, Vector3(0.32, 0.0, 0.1), mat, Vector3(0, 0, -0.45), 6)
	Kit.add_cone(root, 0.2, 0.85, Vector3(-0.26, 0.0, 0.22), mat, Vector3(0.3, 0, 0.5), 6)
	Kit.add_sphere(root, 0.36, Vector3(0, 0.22, 0), Kit.pbr_mat("res://assets/textures/rock_albedo.png", "res://assets/textures/rock_normal.png", Color(0.35, 0.36, 0.42), 0.9, 0.8), Vector3(1.1, 0.45, 1.1), 8, 5)
	light = OmniLight3D.new()
	light.position = Vector3(0, 0.9, 0)
	light.light_color = Color(0.45, 0.85, 1.0)
	light.light_energy = 1.6
	light.omni_range = 7.5
	add_child(light)
	if collected:
		visible = false
		radius = 0.0


func collect() -> void:
	if collected:
		return
	collected = true
	visible = false
	radius = 0.0
	var idx := int(data.get("index", 0))
	if not Game.crystals.has(idx):
		Game.crystals.append(idx)
	Game.stats["crystals"] = int(Game.stats.get("crystals", 0)) + 1
	Game.audio.play_sfx("sfx_crystal", -1.0)
	Game.fx.burst(position + Vector3(0, 1.0, 0), "spark", Color(0.45, 0.85, 1.0), 24, 4.0, 0.9, 0.15)
	Game.fx.floating_text(position + Vector3(0, 2.2, 0), "Aether Crystal %d/%d" % [Game.crystals.size(), Game.crystals_total()], Color(0.55, 0.9, 1.0), 34)
	if Game.player != null and Game.player.has_method("refresh_stats"):
		Game.player.refresh_stats(false)
	Game.notify("crystal", "", 1)
	Game.changed.emit()
	if not Game.in_title:
		Game.save_game()


# ---------------------------------------------------------------- sign
func _build_sign() -> void:
	var m_wood := Kit.pbr_mat("res://assets/textures/bark_albedo.png", "res://assets/textures/bark_normal.png", Color(0.86, 0.74, 0.58), 0.9, 1.0)
	var face: float = float(data.get("yaw", 0.0))
	Kit.add_cyl(self, 0.08, 0.1, 1.7, Vector3(0, 0.85, 0), m_wood, Vector3.ZERO, 7)
	Kit.add_box(self, Vector3(1.25, 0.62, 0.07), Vector3(0, 1.62, 0), m_wood, Vector3(0, face, 3.0))
	Kit.add_box(self, Vector3(0.95, 0.1, 0.09), Vector3(0, 1.35, 0), m_wood, Vector3(0, face, 0.0))
	Game.world.add_collider(Vector2(position.x, position.z), 0.3, position.y + 1.8)


# ----------------------------------------------------------------- npc
func _build_npc() -> void:
	var m_skin := Kit.mat(Color(0.80, 0.58, 0.44), 0.75)
	var m_robe := Kit.mat(Color(0.34, 0.26, 0.19), 0.9)
	var m_cloak := Kit.mat(Color(0.17, 0.24, 0.25), 0.95)
	var m_dark := Kit.mat(Color(0.12, 0.10, 0.09), 0.85)
	var m_beard := Kit.mat(Color(0.82, 0.82, 0.80), 0.95)
	var m_wood := Kit.pbr_mat("res://assets/textures/bark_albedo.png", "res://assets/textures/bark_normal.png", Color(0.85, 0.7, 0.5), 0.9, 1.0)
	var root := Node3D.new()
	add_child(root)
	parts["root"] = root
	Kit.add_cyl(root, 0.3, 0.46, 1.05, Vector3(0, 0.52, 0), m_robe, Vector3.ZERO, 10)
	Kit.add_box(root, Vector3(0.2, 0.16, 0.34), Vector3(0.17, 0.08, -0.02), m_dark)
	Kit.add_box(root, Vector3(0.2, 0.16, 0.34), Vector3(-0.17, 0.08, -0.02), m_dark)
	Kit.add_capsule(root, 0.26, 0.62, Vector3(0, 1.26, 0), m_cloak, Vector3.ZERO, 10).scale = Vector3(1.1, 1.0, 0.85)
	Kit.add_box(root, Vector3(0.58, 0.1, 0.42), Vector3(0, 1.5, 0.0), m_robe)
	Kit.add_sphere(root, 0.165, Vector3(0, 1.72, 0), m_skin, Vector3(0.92, 1.02, 0.95))
	Kit.add_sphere(root, 0.13, Vector3(0, 1.6, -0.1), m_beard, Vector3(1.0, 1.25, 0.7))
	Kit.add_cone(root, 0.21, 0.42, Vector3(0, 1.72, 0.05), m_cloak, Vector3(-0.25, 0, 0), 9)
	Kit.add_capsule(root, 0.085, 0.72, Vector3(0.38, 1.22, 0), m_robe, Vector3(0, 0, 0.25), 8)
	Kit.add_capsule(root, 0.085, 0.72, Vector3(-0.38, 1.22, 0), m_robe, Vector3(0, 0, -0.25), 8)
	# staff with ember tip
	Kit.add_cyl(root, 0.035, 0.05, 2.1, Vector3(0.52, 1.02, -0.1), m_wood, Vector3(0, 0, -0.08), 7)
	core_mat = Kit.mat(Color(1.0, 0.75, 0.35), 0.3, 0.0, Color(1.0, 0.6, 0.25), 2.6)
	Kit.add_sphere(root, 0.09, Vector3(0.6, 2.14, -0.1), core_mat, Vector3.ONE, 9, 6)
	light = OmniLight3D.new()
	light.position = Vector3(0.6, 2.14, -0.1)
	light.light_color = Color(1.0, 0.65, 0.3)
	light.light_energy = 1.2
	light.omni_range = 6.0
	add_child(light)
	Game.world.add_collider(Vector2(position.x, position.z), 0.5, position.y + 2.0)


# --------------------------------------------------------------- dummy
func _build_dummy() -> void:
	var m_wood := Kit.pbr_mat("res://assets/textures/bark_albedo.png", "res://assets/textures/bark_normal.png", Color(0.8, 0.68, 0.5), 0.9, 1.0)
	var m_sack := Kit.mat(Color(0.62, 0.52, 0.34), 0.95)
	var m_paint := Kit.mat(Color(0.75, 0.2, 0.15), 0.9)
	var root := Node3D.new()
	root.position = Vector3(0, 0, 0)
	add_child(root)
	parts["root"] = root
	Kit.add_cyl(root, 0.1, 0.13, 1.15, Vector3(0, 0.57, 0), m_wood, Vector3.ZERO, 7)
	Kit.add_box(root, Vector3(1.25, 0.1, 0.1), Vector3(0, 1.28, 0), m_wood)
	Kit.add_capsule(root, 0.3, 0.8, Vector3(0, 1.2, 0), m_sack)
	Kit.add_sphere(root, 0.22, Vector3(0, 1.82, 0), m_sack)
	Kit.add_sphere(root, 0.07, Vector3(0, 1.84, -0.2), m_paint, Vector3.ONE, 8, 5)
	Kit.add_box(root, Vector3(0.36, 0.05, 0.02), Vector3(0, 1.4, -0.3), m_paint)
	Game.world.add_collider(Vector2(position.x, position.z), 0.35, position.y + 2.0)


func on_hit(_dmg: float) -> void:
	wobble = 1.0
	Game.audio.play_sfx("sfx_dummy_hit", -3.0, randf_range(0.9, 1.1))
	Game.fx.burst(position + Vector3(0, 1.4, 0), "smoke", Color(0.62, 0.52, 0.34), 6, 2.0, 0.6, 0.35)
	Game.notify("hit", "dummy", 1)
	# The poor dummy keeps count. Curious players are rewarded.
	var total := int(Game.flags.get("dummy_total", 0)) + 1
	Game.flags["dummy_total"] = total
	if total == 15:
		Game.toast.emit("The old dummy creaks. It seems to remember every blow.", "info")
	elif total == 40:
		if Game.find_secret("dummy_patient", 12, 0):
			Game.audio.play_sfx("sfx_levelup", -3.0)
			Game.fx.burst(position + Vector3(0, 1.5, 0), "spark", Color(1.0, 0.84, 0.45), 22, 3.6, 0.9, 0.16)
			Game.fx.floating_text(position + Vector3(0, 2.3, 0), "Secret: The Patient Dummy", Color(0.9, 0.78, 1.0), 30)
	elif total == 100:
		Game.toast.emit("The dummy has filed a formal complaint with Brann.", "info")


# ------------------------------------------------------------ rune stone
func _build_echo() -> void:
	var found := Game.has_secret(obj_id)
	var m_stone := Kit.pbr_mat("res://assets/textures/rock_albedo.png", "res://assets/textures/rock_normal.png", Color(0.40, 0.42, 0.46), 0.9, 0.7)
	var m_base := Kit.pbr_mat("res://assets/textures/rock_albedo.png", "res://assets/textures/rock_normal.png", Color(0.28, 0.29, 0.33), 0.92, 0.6)
	Kit.add_cyl(self, 0.62, 0.78, 0.28, Vector3(0, 0.14, 0), m_base, Vector3.ZERO, 9)
	Kit.add_box(self, Vector3(0.62, 1.5, 0.34), Vector3(0, 0.98, 0), m_stone, Vector3(0, 0.4, 0.06))
	Kit.add_box(self, Vector3(0.44, 0.22, 0.4), Vector3(0.03, 1.78, 0), m_stone, Vector3(0, 0.4, 0.24))
	core_mat = Kit.mat(Color(0.45, 0.72, 1.0), 0.3, 0.0, Color(0.55, 0.78, 1.0), 2.2 if not found else 0.15)
	var rune_a := Kit.add_box(self, Vector3(0.06, 0.46, 0.03), Vector3(0.0, 1.12, -0.185), core_mat, Vector3(0, 0.4, 0.0))
	var rune_b := Kit.add_box(self, Vector3(0.30, 0.06, 0.03), Vector3(0.0, 0.92, -0.185), core_mat, Vector3(0, 0.4, 0.0))
	var rune_c := Kit.add_box(self, Vector3(0.06, 0.34, 0.03), Vector3(0.13, 0.72, -0.17), core_mat, Vector3(0, 0.4, 0.0))
	for rn in [rune_a, rune_b, rune_c]:
		rn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light = OmniLight3D.new()
	light.position = Vector3(0, 1.3, 0)
	light.light_color = Color(0.55, 0.78, 1.0)
	light.light_energy = 1.6 if not found else 0.0
	light.omni_range = 8.0
	if not found:
		add_child(light)
	Game.world.add_collider(Vector2(position.x, position.z), 0.55, position.y + 1.9)


func _touch_rune() -> void:
	if Game.has_secret(obj_id):
		return
	var title_str := str(data.get("title", "Rune Stone"))
	var text_str := str(data.get("text", ""))
	Game.audio.play_sfx("sfx_crystal", -5.0, 0.8)
	Game.fx.burst(position + Vector3(0, 1.2, 0), "spark", Color(0.55, 0.78, 1.0), 12, 2.4, 0.8, 0.16)
	Game.ui.show_dialogue(title_str, text_str, func(): _claim_rune())


func _claim_rune() -> void:
	if Game.find_secret(obj_id, 6, 0):
		Game.audio.play_sfx("sfx_levelup", -3.0)
		Game.fx.burst(position + Vector3(0, 1.4, 0), "spark", Color(0.85, 0.75, 1.0), 24, 3.6, 0.9, 0.16)
		Game.fx.floating_text(position + Vector3(0, 2.2, 0), "Secret: %s" % str(data.get("title", "")), Color(0.9, 0.78, 1.0), 30)
	if core_mat != null:
		core_mat.emission_energy_multiplier = 0.15
	if light != null:
		light.light_energy = 0.0


# ------------------------------------------------------------- stew pot
func _inspect_stew() -> void:
	if Game.has_secret("stew"):
		return
	Game.audio.play_sfx("sfx_ui_open", -8.0)
	Game.ui.show_dialogue("Brann's Cooking Pot", "The stew bubbles slowly. You can name every ingredient except one. Brann catches your eye and taps his nose. 'Family recipe,' he says. He does not elaborate. You feel oddly honoured.", func():
		if Game.find_secret("stew", 10, 0):
			Game.audio.play_sfx("sfx_coin", -4.0)
			Game.fx.floating_text(position + Vector3(0, 1.8, 0), "+10 coins for the tip jar", Color(1.0, 0.86, 0.45), 30))


# --------------------------------------------------------- watchtower
func _build_tower() -> void:
	tower_base_y = position.y
	base_y = position.y
	var m_stone := Kit.pbr_mat("res://assets/textures/rock_albedo.png", "res://assets/textures/rock_normal.png", Color(0.58, 0.56, 0.55), 0.9, 0.7)
	var m_stone2 := Kit.pbr_mat("res://assets/textures/rock_albedo.png", "res://assets/textures/rock_normal.png", Color(0.46, 0.45, 0.46), 0.9, 0.6)
	var m_wood := Kit.pbr_mat("res://assets/textures/bark_albedo.png", "res://assets/textures/bark_normal.png", Color(0.8, 0.66, 0.48), 0.9, 1.0)
	var m_ivy := Kit.mat(Color(0.17, 0.34, 0.14), 0.9)
	Kit.add_cyl(self, 3.0, 3.6, 5.4, Vector3(0, 2.7, 0), m_stone, Vector3.ZERO, 14)
	Kit.add_cyl(self, 2.8, 3.0, 0.3, Vector3(0, 5.55, 0), m_stone2, Vector3.ZERO, 14)
	Kit.add_cyl(self, 2.8, 2.95, 4.1, Vector3(0, 7.75, 0), m_stone, Vector3.ZERO, 14)
	Kit.add_cyl(self, 3.25, 3.0, 0.45, Vector3(0, 10.0, 0), m_stone2, Vector3.ZERO, 14)
	# wooden top floor
	Kit.add_cyl(self, 2.9, 2.9, 0.12, Vector3(0, 10.28, 0), m_wood, Vector3.ZERO, 12)
	for i in 10:
		var a := TAU * float(i) / 10.0
		var hgt := 0.75 if i % 2 == 0 else 0.45
		Kit.add_box(self, Vector3(0.7, hgt, 0.36), Vector3(cos(a) * 3.0, 10.6 + hgt * 0.3, sin(a) * 3.0), m_stone2, Vector3(0, -rad_to_deg(a), 0))
	# broken arch window hints
	for i in 4:
		var a2 := TAU * float(i) / 4.0 + 0.4
		Kit.add_box(self, Vector3(0.5, 1.3, 0.3), Vector3(cos(a2) * 3.05, 7.6, sin(a2) * 3.05), m_stone2, Vector3(0, -rad_to_deg(a2), 0))
	# ivy on the south (+Z) side
	for i in 14:
		var y := 0.6 + float(i) * 0.68
		var r := 3.5 - float(i) * 0.035
		var x := sin(float(i) * 1.9) * 0.9
		var z := sqrt(maxf(0.1, r * r - x * x))
		Kit.add_box(self, Vector3(0.55, 0.8, 0.14), Vector3(x, y, z), m_ivy, Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.3, 0.3)))
	Game.world.add_collider(Vector2(position.x, position.z), 3.5, base_y + 9.9)
	Game.world.add_platform(Vector2(position.x, position.z), Vector2(2.75, 2.75), base_y + 10.34, 0.0)


# ----------------------------------------------------------------- gate
func _build_gate() -> void:
	gate_open = bool(Game.flags.get("gate_open", false))
	var m_stone := Kit.pbr_mat("res://assets/textures/rock_albedo.png", "res://assets/textures/rock_normal.png", Color(0.42, 0.40, 0.42), 0.88, 0.6)
	var m_dark := Kit.pbr_mat("res://assets/textures/rock_albedo.png", "res://assets/textures/rock_normal.png", Color(0.28, 0.26, 0.30), 0.85, 0.5)
	for i in 2:
		var sx := 4.4 if i == 0 else -4.4
		Kit.add_box(self, Vector3(1.5, 6.2, 1.7), Vector3(sx, 3.1, 0), m_stone)
		Kit.add_box(self, Vector3(2.0, 0.5, 2.2), Vector3(sx, 6.45, 0), m_dark)
		Kit.add_box(self, Vector3(2.3, 0.5, 2.4), Vector3(sx, 0.25, 0), m_dark)
	Kit.add_box(self, Vector3(12.4, 1.5, 2.0), Vector3(0, 7.35, 0), m_stone)
	Kit.add_box(self, Vector3(3.2, 1.3, 2.3), Vector3(0, 8.7, 0), m_dark)
	# portcullis
	var bars := Node3D.new()
	add_child(bars)
	parts["bars"] = bars
	for i in 7:
		Kit.add_box(bars, Vector3(0.22, 6.0, 0.22), Vector3(-3.0 + float(i), 9.0, 0), m_dark)
	Kit.add_box(bars, Vector3(7.2, 0.3, 0.3), Vector3(0, 7.2, 0), m_dark)
	Kit.add_box(bars, Vector3(7.2, 0.3, 0.3), Vector3(0, 10.4, 0), m_dark)
	# glowing seal
	seal_mat = ShaderMaterial.new()
	seal_mat.shader = load("res://shaders/beam.gdshader")
	seal_mat.set_shader_parameter("beam_color", Color(0.58, 0.3, 1.0))
	seal_mat.set_shader_parameter("intensity", 0.55)
	seal_mat.set_shader_parameter("height", 6.2)
	var seal := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(7.2, 6.2)
	seal.mesh = q
	seal.material_override = seal_mat
	seal.position = Vector3(0, 3.4, -0.4)
	seal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(seal)
	parts["seal"] = seal
	light = OmniLight3D.new()
	light.position = Vector3(0, 3.5, -1.2)
	light.light_color = Color(0.58, 0.32, 1.0)
	light.light_energy = 2.2
	light.omni_range = 14.0
	add_child(light)
	Game.world.add_collider(Vector2(position.x, position.z) + _gate_axis() * 4.9, 1.2, position.y + 8.0)
	Game.world.add_collider(Vector2(position.x, position.z) - _gate_axis() * 4.9, 1.2, position.y + 8.0)
	if gate_open:
		_apply_open(false)


func _gate_axis() -> Vector2:
	# local X axis in world space
	return Vector2(cos(rotation.y), -sin(rotation.y))


func _apply_open(animate := true) -> void:
	gate_open = true
	var bars: Node3D = parts.get("bars")
	var seal: MeshInstance3D = parts.get("seal")
	light.light_color = Color(1.0, 0.55, 0.25)
	light.light_energy = 1.2
	if seal != null:
		seal.visible = false
	if bars != null:
		if animate:
			var tw := create_tween()
			tw.tween_property(bars, "position:y", -6.6, 2.0).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
		else:
			bars.position.y = -6.6


func open_gate() -> void:
	if gate_open:
		return
	_apply_open(true)
	Game.audio.play_sfx("sfx_gate", 0.0)
	Game.fx.burst(position + Vector3(0, 2.5, 0), "smoke", Color(0.3, 0.25, 0.36), 18, 3.0, 1.4, 1.0)
	Game.fx.burst(position + Vector3(0, 2.0, 0), "spark", Color(1.0, 0.6, 0.3), 26, 6.0, 0.9, 0.18)


# --------------------------------------------------------- crystal spire
func _build_crystal_spire() -> void:
	t = obj_id.length() * 0.7 + position.x
	var cols := [Color(0.45, 0.55, 1.0), Color(0.55, 0.35, 0.95), Color(0.3, 0.85, 0.9), Color(0.8, 0.4, 0.95)]
	var col: Color = cols[int(data.get("variant", 0)) % cols.size()]
	core_mat = Kit.mat(col, 0.1, 0.1, col, 2.0)
	core_mat.rim_enabled = true
	core_mat.rim = 0.7
	core_mat.rim_tint = 0.4
	var s := float(data.get("scale", 1.0))
	var root := Node3D.new()
	add_child(root)
	parts["root"] = root
	Kit.add_cone(root, 0.75 * s, 4.6 * s, Vector3(0, 0, 0), core_mat, Vector3(0, 0, 0.06), 6)
	Kit.add_cone(root, 0.5 * s, 3.0 * s, Vector3(0.9 * s, 0, 0.3 * s), core_mat, Vector3(0.1, 0, -0.4), 6)
	Kit.add_cone(root, 0.45 * s, 2.5 * s, Vector3(-0.8 * s, 0, -0.35 * s), core_mat, Vector3(-0.3, 0, 0.45), 6)
	Kit.add_cone(root, 0.35 * s, 1.8 * s, Vector3(0.1 * s, 0, 0.9 * s), core_mat, Vector3(0.45, 0, 0.1), 6)
	light = OmniLight3D.new()
	light.position = Vector3(0, 2.2 * s, 0)
	light.light_color = col
	light.light_energy = 2.2
	light.omni_range = 14.0
	add_child(light)
	if radius > 0.0:
		Game.world.add_collider(Vector2(position.x, position.z), 0.75 * s, position.y + 4.0)


# --------------------------------------------------------------- process
func _process(delta: float) -> void:
	t += delta
	match kind:
		"campfire":
			if light != null:
				light.light_energy = 2.5 + sin(t * 9.0) * 0.25 + sin(t * 23.0) * 0.12
		"beacon":
			if lit:
				if light != null:
					light.light_energy = 4.4 + sin(t * 7.0) * 0.4 + sin(t * 19.0) * 0.2
			else:
				if light != null:
					light.light_energy = 0.5 + sin(t * 1.8) * 0.12
				if core_mat != null:
					core_mat.emission_energy_multiplier = 1.0 + sin(t * 2.2) * 0.5
		"crystal":
			if not collected:
				var root: Node3D = parts.get("root")
				if root != null:
					root.position.y = 0.25 + sin(t * 1.7) * 0.14
					root.rotation.y = t * 0.6
				if light != null:
					light.light_energy = 1.5 + sin(t * 3.0) * 0.35
		"crystal_spire":
			var r2: Node3D = parts.get("root")
			if r2 != null:
				r2.position.y = sin(t * 0.8) * 0.06
			if core_mat != null:
				core_mat.emission_energy_multiplier = 1.9 + sin(t * 1.6) * 0.45
		"dummy":
			if wobble > 0.001:
				wobble = maxf(0.0, wobble - delta * 2.4)
				var root2: Node3D = parts.get("root")
				if root2 != null:
					root2.rotation.x = sin(t * 22.0) * 0.16 * wobble
					root2.rotation.z = cos(t * 17.0) * 0.1 * wobble
		"npc":
			var r3: Node3D = parts.get("root")
			if r3 != null:
				r3.position.y = sin(t * 1.2) * 0.015
				r3.rotation.y = 0.25 + sin(t * 0.4) * 0.12
			if core_mat != null:
				core_mat.emission_energy_multiplier = 2.4 + sin(t * 2.6) * 0.5
		"gate":
			if not gate_open and light != null:
				light.light_energy = 2.0 + sin(t * 1.9) * 0.5
		"chest":
			if not opened and core_mat != null:
				core_mat.emission_energy_multiplier = 2.0 + sin(t * 3.2) * 0.7
