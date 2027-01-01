class_name Enemy
extends Node3D
## Gloom creatures: gloomling, wolf, wraith, stone sentinel and the Hollow Warden boss.

var kind := "gloomling"
var def: Dictionary = {}
var hp := 30.0
var max_hp := 30.0
var alive := true
var aggro := false
var state := "idle"
var state_t := 0.0
var home := Vector3.ZERO
var beacon_id := ""
var night_only := false
var respawn := true
var enemy_bolt_offset := 0.35
var facing := 0.0
var vel := Vector3.ZERO
var attack_cd := 0.0
var stagger_t := 0.0
var poise_hits := 0
var dead_t := 0.0
var wander_t := 0.0
var wander_target := Vector3.ZERO
var phase := 1
var summon_cd := 7.0
var phase_roared := false
var spawned_boss := false
var anim_phase := 0.0
var body: Node3D
var parts: Dictionary = {}
var mats: Array = []
var core_mat: StandardMaterial3D
var bar_root: Node3D
var bar_fill: MeshInstance3D
var glow_light: OmniLight3D
var shadow_light: OmniLight3D
var spawn_t := 0.0
var slow_t := 0.0
var scale_f := 1.0
var is_ranged := false
var splash := 0.0
var height_f := 2.0
var hit_sfx := "sfx_hit"
var hit_flash := 0.0


func setup(p_kind: String, pos: Vector3, p_beacon := "", p_night := false, p_respawn := true) -> void:
	kind = p_kind
	def = Game.ENEMY_DEFS[kind].duplicate()
	beacon_id = p_beacon
	night_only = p_night
	respawn = p_respawn
	position = pos
	home = pos
	scale_f = float(def["scale"])
	is_ranged = bool(def["ranged"])
	splash = float(def["splash"])


func _ready() -> void:
	var night_boost := 1.0
	if Game.sky_is_night():
		night_boost = 1.22
	max_hp = float(def["hp"]) * night_boost
	hp = max_hp
	_build()
	Kit.add_blob_shadow(self, 2.0 * scale_f, 0.55)
	spawn_t = 0.75
	height_f = 2.2 * scale_f
	body.scale = Vector3.ONE * scale_f * 0.05
	_update_bar()


func _add_collider() -> void:
	height_f = 2.2 * scale_f
	if Game.world != null:
		Game.world.add_collider(Vector2(position.x, position.z), 0.55 * scale_f)
		# keep the collider list from growing: re-add on movement is too costly; movement uses resolve only


func _mk_mat(color: Color, rough := 0.55, rim := 0.85, emis := Color(0.30, 0.12, 0.62), energy := 0.45) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.rim_enabled = true
	m.rim = rim
	m.rim_tint = 0.6
	m.emission_enabled = true
	m.emission = emis
	m.emission_energy_multiplier = energy
	mats.append(m)
	return m


func _mk_glow(color: Color, energy := 3.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	m.roughness = 0.3
	core_mat = m
	mats.append(m)
	return m


var rig: CharRig = null
var is_quad: bool = false


func _build() -> void:
	body = Node3D.new()
	body.name = "Body"
	add_child(body)
	# skinned rig from the character library (with safe fallback to simple models)
	var built: CharRig = null
	if kind == "gloomling" or kind == "wolf":
		built = CharModels.build_quadruped(CharModels.quad_cfg(kind))
		is_quad = true
	elif kind == "wraith":
		built = CharModels.build_humanoid(CharModels.humanoid_cfg("wraith"))
		is_quad = false
	elif kind == "sentinel":
		built = CharModels.build_humanoid(CharModels.humanoid_cfg("sentinel"))
		is_quad = false
	elif kind == "hollow_warden":
		built = CharModels.build_humanoid(CharModels.humanoid_cfg("hollow_warden"))
		is_quad = false
	if built != null:
		rig = built
		rig.name = "Rig"
		body.add_child(rig)
		# materials list for hit flash
		mats = rig.mats.values()
		core_mat = rig.mats.get("glow", null)
	else:
		# fallback: older simple model, no skinned mesh
		push_error("Enemy %s: skinned rig failed, using simple model" % kind)
		rig = null
		is_quad = false
		if kind == "gloomling":
			_build_gloomling()
		elif kind == "wolf":
			_build_wolf()
		elif kind == "wraith":
			_build_wraith()
		elif kind == "sentinel" or kind == "hollow_warden":
			_build_sentinel(kind == "hollow_warden")
		# skip the rig-based glow-light / scale setup below
		body.scale = Vector3.ONE * scale_f
		# health bar
		_build_health_bar()
		return
	# glow light
	var glow_col := Color(0.62, 0.35, 1.0)
	if kind == "wolf":
		glow_col = Color(0.55, 0.32, 1.0)
	elif kind == "wraith":
		glow_col = Color(0.55, 0.4, 1.0)
	elif kind == "sentinel":
		glow_col = Color(0.55, 0.9, 1.0)
	elif kind == "hollow_warden":
		glow_col = Color(1.0, 0.55, 0.15)
	elif kind == "gloomling":
		glow_col = Color(0.85, 0.45, 1.0)
	glow_light = OmniLight3D.new()
	glow_light.light_color = glow_col
	glow_light.light_energy = 0.8
	glow_light.omni_range = 5.5
	glow_light.position = Vector3(0, 1.0 * scale_f, -0.3 * scale_f)
	body.add_child(glow_light)
	body.scale = Vector3.ONE * scale_f
	_build_health_bar()


func _build_health_bar() -> void:
	bar_root = Node3D.new()
	bar_root.position = Vector3(0, height_f + 0.35, 0)
	add_child(bar_root)
	var bm_bg := StandardMaterial3D.new()
	bm_bg.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm_bg.albedo_color = Color(0.05, 0.04, 0.07, 0.75)
	bm_bg.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm_bg.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bm_bg.billboard_keep_scale = true
	bm_bg.no_depth_test = true
	var q := QuadMesh.new(); q.size = Vector2(1.15, 0.13)
	var bg := MeshInstance3D.new(); bg.mesh = q; bg.material_override = bm_bg
	bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bar_root.add_child(bg)
	var bm_fill := StandardMaterial3D.new()
	bm_fill.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm_fill.albedo_color = Color(0.85, 0.28, 0.42) if kind != "hollow_warden" else Color(1.0, 0.55, 0.18)
	bm_fill.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bm_fill.billboard_keep_scale = true
	bm_fill.no_depth_test = true
	var q2 := QuadMesh.new(); q2.size = Vector2(1.06, 0.085)
	bar_fill = MeshInstance3D.new(); bar_fill.mesh = q2; bar_fill.material_override = bm_fill
	bar_fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bar_root.add_child(bar_fill)
	bar_root.visible = kind != "hollow_warden"


func _build_gloomling() -> void:
	glow_light = OmniLight3D.new()
	glow_light.light_color = Color(0.62, 0.35, 1.0)
	glow_light.light_energy = 0.55
	glow_light.omni_range = 4.5
	glow_light.position = Vector3(0, 0.8, -0.2)
	body.add_child(glow_light)
	var m_body := _mk_mat(Color(0.055, 0.045, 0.10))
	Kit.add_sphere(body, 0.46, Vector3(0, 0.52, 0), m_body, Vector3(1.0, 0.78, 1.18))
	var hp := Kit.add_sphere(body, 0.32, Vector3(0, 0.78, -0.38), m_body, Vector3(1.0, 0.92, 1.05))
	hp.name = "Head"
	parts["head"] = hp
	var m_eye := _mk_glow(Color(0.85, 0.45, 1.0), 4.5)
	Kit.add_sphere(body, 0.055, Vector3(0.12, 0.84, -0.66), m_eye, Vector3.ONE, 8, 5)
	Kit.add_sphere(body, 0.055, Vector3(-0.12, 0.84, -0.66), m_eye, Vector3.ONE, 8, 5)
	for i in 6:
		var a := TAU * float(i) / 6.0
		var side := 1.0 if i % 2 == 0 else -1.0
		var ang := 0.75 if i < 3 else 2.4
		var leg := Kit.add_cone(body, 0.075, 0.52, Vector3(cos(a) * 0.36 + side * 0.0, 0.26, sin(a) * 0.42), m_body, Vector3(0, 0, 0), 6)
		leg.rotation = Vector3(-side * 0.55, 0.0, -cos(a) * 0.5)
		leg.name = "Leg%d" % i
		parts["leg%d" % i] = leg
	for i in 4:
		var sp := Kit.add_cone(body, 0.13, 0.34, Vector3(0.0, 0.82 - i * 0.02, -0.22 + i * 0.2), m_body, Vector3(-0.45, 0, 0), 5)
		parts["spike%d" % i] = sp


func _build_wolf() -> void:
	glow_light = OmniLight3D.new()
	glow_light.light_color = Color(0.55, 0.32, 1.0)
	glow_light.light_energy = 0.65
	glow_light.omni_range = 6.0
	glow_light.position = Vector3(0, 1.1, -0.3)
	body.add_child(glow_light)
	var m_body := _mk_mat(Color(0.075, 0.06, 0.11))
	Kit.add_capsule(body, 0.34, 1.5, Vector3(0, 1.02, 0.05), m_body, Vector3(90, 0, 0), 10)
	Kit.add_sphere(body, 0.28, Vector3(0, 1.13, -0.72), m_body, Vector3(1.0, 0.92, 1.05))
	Kit.add_box(body, Vector3(0.24, 0.18, 0.36), Vector3(0, 1.04, -1.02), m_body)
	var head := Node3D.new(); head.position = Vector3(0, 1.15, -0.72); body.add_child(head)
	parts["head"] = head
	Kit.add_cone(head, 0.1, 0.26, Vector3(0.15, 0.16, 0.02), m_body, Vector3(0, 0, -0.25), 5)
	Kit.add_cone(head, 0.1, 0.26, Vector3(-0.15, 0.16, 0.02), m_body, Vector3(0, 0, 0.25), 5)
	var m_eye := _mk_glow(Color(0.95, 0.42, 1.0), 5.0)
	Kit.add_sphere(head, 0.05, Vector3(0.12, 0.02, -0.24), m_eye, Vector3.ONE, 8, 5)
	Kit.add_sphere(head, 0.05, Vector3(-0.12, 0.02, -0.24), m_eye, Vector3.ONE, 8, 5)
	for i in 4:
		var sx := 0.21 if i % 2 == 0 else -0.21
		var sz := -0.45 if i < 2 else 0.5
		var leg := Kit.add_capsule(body, 0.09, 0.8, Vector3(sx, 0.56, sz), m_body, Vector3.ZERO, 7)
		leg.name = "Leg%d" % i
		parts["leg%d" % i] = leg
		Kit.add_box(body, Vector3(0.17, 0.09, 0.26), Vector3(sx, 0.05, sz - 0.05), _mk_mat(Color(0.04, 0.035, 0.06)))
	# glowing spines
	var m_spine := _mk_glow(Color(0.72, 0.35, 1.0), 2.2)
	for i in 3:
		Kit.add_cone(body, 0.075, 0.38, Vector3(0, 1.34, -0.25 + i * 0.28), m_spine, Vector3(-0.5, 0, 0), 5)
	var tail := Kit.add_cone(body, 0.11, 0.7, Vector3(0, 1.15, 0.72), m_body, Vector3(-1.05, 0, 0), 6)
	parts["tail"] = tail


func _build_wraith() -> void:
	var m_robe := _mk_mat(Color(0.07, 0.055, 0.12), 0.6, 0.95)
	Kit.add_cyl(body, 0.42, 0.06, 1.15, Vector3(0, 0.55, 0), m_robe, Vector3.ZERO, 9)
	Kit.add_sphere(body, 0.36, Vector3(0, 1.8, 0), m_robe, Vector3(1.0, 1.05, 1.0))
	var hood := Kit.add_sphere(body, 0.42, Vector3(0, 1.93, 0.06), _mk_mat(Color(0.045, 0.035, 0.085), 0.65, 1.0), Vector3(1.0, 1.05, 1.0), 12, 7)
	# hollow face: dark opening + glowing eyes
	Kit.add_sphere(body, 0.27, Vector3(0, 1.9, -0.16), _mk_mat(Color(0.012, 0.01, 0.02), 0.9, 0.2, Color(0.1, 0.03, 0.2), 0.2), Vector3(0.95, 1.05, 0.6), 10, 6)
	var m_eye := _mk_glow(Color(0.45, 0.9, 1.0), 5.5)
	Kit.add_sphere(body, 0.05, Vector3(0.09, 1.94, -0.36), m_eye, Vector3.ONE, 8, 5)
	Kit.add_sphere(body, 0.05, Vector3(-0.09, 1.94, -0.36), m_eye, Vector3.ONE, 8, 5)
	core_mat = m_eye
	var m_core := _mk_glow(Color(0.55, 0.3, 1.0), 3.2)
	Kit.add_sphere(body, 0.14, Vector3(0.0, 1.52, -0.22), m_core, Vector3.ONE, 10, 6)
	for i in 2:
		var sx := 0.48 if i == 0 else -0.48
		var arm := Kit.add_capsule(body, 0.085, 0.85, Vector3(sx, 1.45, -0.1), m_robe, Vector3(0, 0, (0.9 if i == 0 else -0.9)), 7)
		parts["arm%d" % i] = arm
		Kit.add_sphere(body, 0.11, Vector3(sx + (0.22 if i == 0 else -0.22), 1.2, -0.28), m_robe, Vector3(1.0, 1.3, 1.0))
	glow_light = OmniLight3D.new()
	glow_light.light_color = Color(0.55, 0.4, 1.0)
	glow_light.light_energy = 0.9
	glow_light.omni_range = 6.5
	glow_light.position = Vector3(0, 1.6, -0.2)
	body.add_child(glow_light)


func _build_sentinel(boss: bool) -> void:
	var m_stone := Kit.pbr_mat("res://assets/textures/rock_albedo.png", "res://assets/textures/rock_normal.png", Color(0.62, 0.60, 0.64), 0.88, 0.6)
	m_stone.rim_enabled = true
	m_stone.rim = 0.55
	m_stone.rim_tint = 0.5
	m_stone.emission_enabled = true
	m_stone.emission = Color(0.32, 0.12, 0.55) if not boss else Color(0.75, 0.28, 0.08)
	m_stone.emission_energy_multiplier = 0.28
	mats.append(m_stone)
	var m_dark := _mk_mat(Color(0.07, 0.06, 0.09), 0.7, 0.7, Color(0.2, 0.08, 0.35), 0.3)
	var glow_col := Color(0.55, 0.9, 1.0) if not boss else Color(1.0, 0.55, 0.15)
	var eye_col := Color(0.5, 0.9, 1.0) if not boss else Color(1.0, 0.65, 0.2)
	# legs
	for i in 2:
		var sx := 0.36 if i == 0 else -0.36
		Kit.add_box(body, Vector3(0.42, 0.95, 0.5), Vector3(sx, 0.48, 0), m_dark)
		Kit.add_box(body, Vector3(0.48, 0.22, 0.66), Vector3(sx, 0.11, -0.06), m_stone)
	# hips + torso
	Kit.add_box(body, Vector3(1.0, 0.32, 0.6), Vector3(0, 1.05, 0), m_dark)
	var chest := Kit.add_box(body, Vector3(1.22, 1.12, 0.78), Vector3(0, 1.78, 0), m_stone)
	parts["chest"] = chest
	Kit.add_box(body, Vector3(0.9, 0.2, 0.86), Vector3(0, 2.26, 0), m_stone)
	# shoulders
	for i in 2:
		var sx2 := 0.86 if i == 0 else -0.86
		Kit.add_sphere(body, 0.42, Vector3(sx2, 2.18, 0), m_stone, Vector3(1.0, 0.85, 1.0), 9, 6)
		Kit.add_cone(body, 0.17, 0.55, Vector3(sx2 * 1.08, 2.36, 0.0), m_stone, Vector3(0, 0, (-0.35 if i == 0 else 0.35)), 6)
		var arm := Node3D.new(); arm.position = Vector3(sx2 * 1.08, 2.05, 0); body.add_child(arm)
		Kit.add_box(arm, Vector3(0.36, 1.0, 0.4), Vector3(0, -0.55, 0), m_dark)
		Kit.add_box(arm, Vector3(0.46, 0.52, 0.5), Vector3(0, -1.25, 0), m_stone)
		parts["arm%d" % i] = arm
	# head
	var head := Node3D.new(); head.position = Vector3(0, 2.5, 0); body.add_child(head)
	parts["head"] = head
	Kit.add_box(head, Vector3(0.56, 0.5, 0.56), Vector3(0, 0.2, 0), m_stone)
	var m_eye := _mk_glow(eye_col, 5.5)
	Kit.add_box(head, Vector3(0.12, 0.07, 0.05), Vector3(0.13, 0.24, -0.29), m_eye)
	Kit.add_box(head, Vector3(0.12, 0.07, 0.05), Vector3(-0.13, 0.24, -0.29), m_eye)
	# chest core
	var m_core := _mk_glow(glow_col, 4.0)
	Kit.add_sphere(body, 0.24, Vector3(0, 1.82, -0.42), m_core, Vector3(1.0, 1.25, 0.55), 10, 6)
	core_mat = m_core
	# cracks / glow bands
	var m_band := _mk_glow(glow_col.darkened(0.25), 2.0)
	Kit.add_box(body, Vector3(0.10, 0.85, 0.04), Vector3(0.3, 1.7, -0.40), m_band)
	Kit.add_box(body, Vector3(0.07, 0.6, 0.04), Vector3(-0.34, 1.85, -0.40), m_band)
	if boss:
		# crown of antlers and a tattered mantle
		for i in 6:
			var a := TAU * float(i) / 6.0
			var cr := Kit.add_cone(head, 0.09, 0.95 + 0.25 * (i % 2), Vector3(cos(a) * 0.26, 0.42, sin(a) * 0.26), m_dark, Vector3(sin(a) * 0.4, 0, -cos(a) * 0.4), 5)
			cr.name = "Antler%d" % i
		Kit.add_cyl(body, 0.35, 1.25, 1.9, Vector3(0, 0.2, 0.45), _mk_mat(Color(0.045, 0.03, 0.075), 0.9, 0.9, Color(0.55, 0.2, 0.1), 0.35), Vector3(0.18, 0, 0), 10)
	shadow_light = OmniLight3D.new()
	shadow_light.light_color = glow_col
	shadow_light.light_energy = 1.3
	shadow_light.omni_range = 9.0
	shadow_light.position = Vector3(0, 2.0, -0.7)
	body.add_child(shadow_light)
	glow_light = shadow_light


# ---------------------------------------------------------------- helpers
func _forward() -> Vector3:
	return Vector3(-sin(facing), 0, -cos(facing))


func _player() -> Player:
	return Game.player as Player


func _update_bar() -> void:
	if bar_fill == null:
		return
	var k := clampf(hp / max_hp, 0.0, 1.0)
	bar_fill.scale.x = maxf(k, 0.001)
	bar_fill.position.x = -(1.0 - k) * 0.53
	bar_root.visible = kind != "hollow_warden" and (k < 0.999 or aggro) and alive


func _set_aggro() -> void:
	if aggro:
		return
	aggro = true
	state = "chase"
	state_t = 0.0
	if kind == "wolf" and randf() < 0.5:
		Game.audio.play_sfx("sfx_howl", -10.0, randf_range(0.9, 1.1))
	elif kind == "hollow_warden":
		Game.audio.play_sfx("sfx_boss_roar", 0.0, 0.9)
		Game.banner.emit("The Hollow Warden Awakens", "Champion of the Gloom")
	else:
		Game.audio.play_sfx("sfx_growl", -8.0, randf_range(0.85, 1.15))
	_update_bar()


func take_damage(amount: float, from_pos: Vector3, heavy := false) -> void:
	if not alive:
		return
	_set_aggro()
	var dealt := amount
	if stagger_t > 0.0:
		dealt *= 1.25
	hp -= dealt
	hit_flash = 1.0
	var d := position - from_pos
	d.y = 0
	if d.length() > 0.01 and kind != "hollow_warden" and kind != "sentinel":
		vel += d.normalized() * (2.6 if not heavy else 5.5)
		if kind == "wolf" or kind == "wraith":
			vel += d.normalized() * 1.5
	Game.fx.floating_text(position + Vector3(0, height_f + 0.3, 0), str(int(round(dealt))), Color(1.0, 0.9, 0.55) if not heavy else Color(1.0, 0.7, 0.3), 44 if not heavy else 54)
	Game.fx.burst(position + Vector3(0, height_f * 0.55, 0), "spark", Color(0.78, 0.45, 1.0), 8 if not heavy else 14, 4.5, 0.4, 0.14)
	Game.fx.burst(position + Vector3(0, height_f * 0.55, 0), "smoke", Color(0.22, 0.14, 0.32), 4, 1.6, 0.7, 0.45)
	poise_hits += 1
	var poise_need := 3
	if kind == "sentinel":
		poise_need = 5
	elif kind == "hollow_warden":
		poise_need = 9
	elif kind == "gloomling":
		poise_need = 2
	if poise_hits >= poise_need and kind != "gloomling":
		poise_hits = 0
		stagger_t = 1.0 if kind != "hollow_warden" else 1.4
		state = "stagger"
		state_t = 0.0
		Game.fx.floating_text(position + Vector3(0, height_f + 0.9, 0), "STAGGERED", Color(0.8, 0.9, 1.0), 34)
	_update_bar()
	if hp <= 0.0:
		_die()
	elif kind == "hollow_warden" and not phase_roared:
		pass


func _die() -> void:
	if not alive:
		return
	alive = false
	state = "dead"
	dead_t = 0.0
	hp = 0.0
	aggro = false
	_update_bar()
	bar_root.visible = false
	Game.stats["kills"] = int(Game.stats.get("kills", 0)) + 1
	var coins := int(def["coins"])
	var ess := int(def["essence"])
	Game.add_coins(coins)
	Game.add_essence(ess)
	Game.fx.burst(position + Vector3(0, height_f * 0.5, 0), "smoke", Color(0.2, 0.12, 0.3), 16, 3.0, 1.4, 0.9 * scale_f)
	Game.fx.burst(position + Vector3(0, height_f * 0.5, 0), "spark", Color(0.7, 0.4, 1.0), 22, 6.0, 0.9, 0.18)
	Game.fx.floating_text(position + Vector3(0, height_f + 0.8, 0), "+%d coins" % coins, Color(1.0, 0.86, 0.4), 34)
	Game.audio.play_sfx("sfx_enemy_die", -2.0 if kind != "hollow_warden" else 2.0, 0.85 if kind != "hollow_warden" else 0.6)
	Game.notify("kill", kind, 1)
	if Game.main != null:
		Game.main.on_enemy_killed(self)
	if glow_light != null:
		glow_light.visible = false


func _strike() -> void:
	var p := _player()
	if p == null:
		return
	var dmg := float(def["dmg"]) * (1.15 if Game.sky_is_night() else 1.0)
	if phase >= 2 and kind == "hollow_warden":
		dmg *= 1.2
	if is_ranged:
		var origin := position + Vector3(0, height_f * 0.62, 0) + _forward() * 0.6
		var target := p.position + Vector3(0, 1.1, 0)
		var dir := (target - origin).normalized()
		Game.main.spawn_bolt(origin, dir, dmg, false, true)
		Game.audio.play_sfx("sfx_bolt", -8.0, 0.8)
		return
	var d := Vector3(p.position.x - position.x, 0, p.position.z - position.z)
	var dist := d.length()
	var reach := float(def["atk_range"]) + 0.9
	if dist <= reach and absf(p.position.y - position.y) < 3.0:
		p.hurt(dmg, position)
	if splash > 0.0:
		Game.fx.shockwave(position, splash, Color(0.65, 0.42, 1.0) if kind != "hollow_warden" else Color(1.0, 0.5, 0.18))
		Game.fx.burst(position + Vector3(0, 0.3, 0), "smoke", Color(0.35, 0.3, 0.38), 12, splash * 1.2, 1.1, 0.8)
		Game.audio.play_sfx("sfx_slam" if kind != "hollow_warden" else "sfx_explode", -1.0)
		if dist > reach and dist <= splash and absf(p.position.y - position.y) < 3.0:
			p.hurt(dmg * 0.8, position)
		if Game.player != null and dist < splash + 2.0:
			p.add_shake(0.5)
	else:
		Game.audio.play_sfx("sfx_wolf_bite" if kind == "wolf" else "sfx_hit_heavy", -5.0, 1.0)


# ---------------------------------------------------------------- AI
func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	if not alive:
		dead_t += dt
		body.position.y = lerpf(body.position.y, -1.2 * scale_f, clampf(dt * 2.2, 0.0, 1.0))
		body.rotation.z = lerpf(body.rotation.z, 1.2, clampf(dt * 1.8, 0.0, 1.0))
		if dead_t > 1.4:
			queue_free()
		return
	# spawn fade-in
	if spawn_t > 0.0:
		spawn_t = maxf(0.0, spawn_t - dt)
		var k := 1.0 - spawn_t / 0.75
		body.scale = Vector3.ONE * scale_f * maxf(k, 0.05)
		if spawn_t > 0.0:
			return
	body.scale = Vector3.ONE * scale_f
	if glow_light != null:
		glow_light.visible = true

	var p := _player()
	if p == null:
		return
	attack_cd = maxf(0.0, attack_cd - dt)
	stagger_t = maxf(0.0, stagger_t - dt)
	hit_flash = maxf(0.0, hit_flash - dt * 5.0)
	state_t += dt
	anim_phase += dt * 6.0

	# hit flash on all materials
	for m in mats:
		if m is StandardMaterial3D and m != core_mat:
			m.emission_energy_multiplier = lerpf(m.emission_energy_multiplier, 0.45 + hit_flash * 3.0, clampf(dt * 14.0, 0.0, 1.0))

	var to_p := p.position - position
	var dy := to_p.y
	to_p.y = 0.0
	var dist := to_p.length()
	var dir := to_p.normalized() if dist > 0.01 else Vector3.ZERO
	var is_boss := kind == "hollow_warden"

	# aggro trigger
	if not aggro and p.alive and p.state != Player.State.CLIMB:
		var aggro_r := float(def["aggro"]) * (1.2 if Game.sky_is_night() else 1.0)
		if dist < aggro_r and absf(dy) < 9.0:
			_set_aggro()
	# boss phases
	if is_boss and alive:
		if phase == 1 and hp < max_hp * 0.66:
			phase = 2
			Game.audio.play_sfx("sfx_boss_roar", 2.0, 1.1)
			Game.banner.emit("The Warden's Fury", "Phase II")
			Game.fx.shockwave(position, 9.0, Color(1.0, 0.5, 0.2))
			p.add_shake(0.7)
		elif phase == 2 and hp < max_hp * 0.33:
			phase = 3
			Game.audio.play_sfx("sfx_boss_roar", 2.0, 0.8)
			Game.banner.emit("Ember Storm", "Final Phase")
			Game.fx.shockwave(position, 11.0, Color(1.0, 0.35, 0.15))
			p.add_shake(0.8)

	match state:
		"stagger":
			if state_t > stagger_t:
				state = "chase"
				state_t = 0.0
			_wander_move(dt, 0.0)
		"idle":
			if aggro:
				state = "chase"
			else:
				_wander(dt)
		"chase":
			if not p.alive:
				aggro = false
				state = "idle"
				return
			if dist > 48.0 and not is_boss and beacon_id == "":
				aggro = false
				state = "idle"
				return
			var sp := float(def["speed"]) * (1.15 if Game.sky_is_night() else 1.0) * (1.0 + 0.18 * (phase - 1) if is_boss else 1.0)
			# ranged behaviour: keep distance
			if is_ranged:
				if dist < 7.5 and dist > 0.1:
					_move_dir(-dir, sp * 0.8, dt)
				elif dist > float(def["atk_range"]) * 0.92:
					_move_dir(dir, sp, dt)
				else:
					_move_dir(Vector3.ZERO, 0.0, dt)
				if dist <= float(def["atk_range"]) and attack_cd <= 0.0 and absf(dy) < 8.0:
					state = "windup"
					state_t = 0.0
					Game.audio.play_sfx("sfx_growl", -9.0, 1.4)
					return
			else:
				if dist <= float(def["atk_range"]) * 0.9 and attack_cd <= 0.0 and absf(dy) < 3.5:
					state = "windup"
					state_t = 0.0
					return
				if dist > float(def["atk_range"]) * 0.72:
					_move_dir(dir, sp, dt)
				else:
					_move_dir(Vector3.ZERO, 0.0, dt)
				# face player
				facing = lerp_angle(facing, atan2(-dir.x, -dir.z), clampf(dt * 9.0, 0.0, 1.0))
			# boss summons
			if is_boss:
				summon_cd -= dt
				if summon_cd <= 0.0 and phase >= 2:
					summon_cd = 11.0 if phase == 2 else 8.0
					Game.main.spawn_adds(position, 2 if phase == 2 else 3)
					Game.audio.play_sfx("sfx_boss_roar", -2.0, 1.25)
		"windup":
			if is_ranged:
				facing = lerp_angle(facing, atan2(-dir.x, -dir.z), clampf(dt * 6.0, 0.0, 1.0))
				_move_dir(Vector3.ZERO, 0.0, dt)
			else:
				# slight tracking during windup then commit
				if state_t < float(def["windup"]) * 0.6:
					facing = lerp_angle(facing, atan2(-dir.x, -dir.z), clampf(dt * 5.0, 0.0, 1.0))
					_move_dir(dir, float(def["speed"]) * 0.35, dt)
				else:
					_move_dir(Vector3.ZERO, 0.0, dt)
			# telegraph
			if state_t >= float(def["windup"]):
				_strike()
				state = "recover"
				state_t = 0.0
				attack_cd = float(def["cooldown"]) * (0.75 if phase >= 3 else 1.0)
		"recover":
			_move_dir(Vector3.ZERO, 0.0, dt)
			if state_t >= 0.38:
				state = "chase"
				state_t = 0.0

	# gravity / ground (wraiths float)
	var gh: float = Game.world.height(position.x, position.z)
	var target_y := gh
	if kind == "wraith" or is_ranged:
		target_y = maxf(gh, World.WATER) + 1.3 + sin(Time.get_ticks_msec() * 0.002 + home.x) * 0.18
	position.y = lerpf(position.y, target_y, clampf(dt * 8.0, 0.0, 1.0))
	rotation.y = facing
	_animate(dt, dist)


func _wander(dt: float) -> void:
	wander_t -= dt
	if wander_t <= 0.0 or position.distance_to(wander_target) < 0.8:
		wander_t = randf_range(3.0, 7.0)
		var a := randf_range(0.0, TAU)
		var r := randf_range(1.0, 6.0)
		var tx := home.x + cos(a) * r
		var tz := home.z + sin(a) * r
		if Game.world.dist_to_river(tx, tz) > 6.0:
			wander_target = Vector3(tx, home.y, tz)
	if position.distance_to(wander_target) > 0.8:
		var d := wander_target - position
		d.y = 0
		_move_dir(d.normalized(), 1.1, dt)
		facing = lerp_angle(facing, atan2(-d.x, -d.z), clampf(dt * 4.0, 0.0, 1.0))


func _wander_move(_dt: float, _sp: float) -> void:
	pass


func _move_dir(dir: Vector3, speed: float, dt: float) -> void:
	var target := dir * speed
	vel.x = move_toward(vel.x, target.x, 24.0 * dt)
	vel.z = move_toward(vel.z, target.z, 24.0 * dt)
	var nx := position.x + vel.x * dt
	var nz := position.z + vel.z * dt
	# avoid deep water for land creatures
	var h: float = Game.world.height(nx, nz)
	if h < World.WATER - 1.0:
		# blocked by deep water; slide sideways
		nx = position.x + (-vel.z) * dt * 0.5
		nz = position.z + (vel.x) * dt * 0.5
		if Game.world.height(nx, nz) < World.WATER - 1.0:
			return
	var p2: Vector2 = Game.world.resolve_colliders(Vector2(nx, nz), 0.5 * scale_f)
	position.x = p2.x
	position.z = p2.y


func _animate(_dt: float, dist: float) -> void:
	if body == null or rig == null:
		return
	var t := anim_phase
	var moving := Vector2(vel.x, vel.z).length() > 0.4
	var sw := 0.0
	if moving:
		sw = clampf(Vector2(vel.x, vel.z).length() / 6.0, 0.2, 1.2)
	if state == "idle" or state == "stagger":
		sw = 0.0
	# base locomotion
	var pose: Dictionary
	if is_quad:
		pose = rig.loco_quadruped(sw, t)
	else:
		pose = rig.loco_humanoid(sw, t)
	# state overrides
	if state == "windup":
		var k := clampf(state_t / maxf(float(def["windup"]), 0.01), 0.0, 1.0)
		var wind := {}
		if is_quad:
			wind = {"neck": Vector3(0.35 * k, 0, 0), "head": Vector3(-0.25 * k, 0, 0), "_root": Vector3(0, 0.05 * k, 0)}
		else:
			wind = {"spine": Vector3(0.1, 0.6 * k, 0), "chest": Vector3(0.05, 0.2 * k, 0), "upperarm_r": Vector3(0.6 * k, 0.0, -1.2 * k), "forearm_r": Vector3(0.4 * k, 0, 0), "upperarm_l": Vector3(0.3 * k, 0, 0.3 * k), "forearm_l": Vector3(0.5 * k, 0, 0)}
		for kk in wind:
			pose[kk] = (pose.get(kk, Vector3.ZERO) as Vector3).lerp(wind[kk], k)
	elif state == "recover":
		var kr := clampf(state_t / 0.38, 0.0, 1.0)
		var rec := {}
		if is_quad:
			rec = {"neck": Vector3(-0.1 * kr, 0, 0), "head": Vector3(0.1 * kr, 0, 0)}
		else:
			rec = {"spine": Vector3(0.05, -0.3 * (1.0 - kr), 0), "upperarm_r": Vector3(0.2, 0, -0.2 * (1.0 - kr)), "forearm_r": Vector3(0.1, 0, 0)}
		for kk in rec:
			pose[kk] = (pose.get(kk, Vector3.ZERO) as Vector3).lerp(rec[kk], 1.0 - kr)
	elif state == "stagger":
		var ks := clampf(stagger_t, 0.0, 1.0)
		if is_quad:
			pose["neck"] = Vector3(-0.2 * ks, 0, 0)
		else:
			pose["spine"] = Vector3(0.15 * ks, 0, 0)
			pose["head"] = Vector3(0.2 * ks, 0, 0)
	elif not alive:
		# death pose
		if is_quad:
			pose = {"neck": Vector3(-0.6, 0, 0), "head": Vector3(-0.4, 0, 0), "upper_fl": Vector3(0.6, 0, 0), "upper_fr": Vector3(0.6, 0, 0), "upper_hl": Vector3(0.6, 0, 0), "upper_hr": Vector3(0.6, 0, 0), "lower_fl": Vector3(-1.0, 0, 0), "lower_fr": Vector3(-1.0, 0, 0), "lower_hl": Vector3(-1.0, 0, 0), "lower_hr": Vector3(-1.0, 0, 0), "tail1": Vector3(0.3, 0, 0), "tail2": Vector3(0.2, 0, 0), "_root": Vector3(0, -0.5, 0)}
		else:
			pose = {"spine": Vector3(1.2, 0, 0), "chest": Vector3(0.6, 0, 0), "head": Vector3(0.4, 0.2, 0), "upperarm_l": Vector3(0.5, 0, 0.9), "upperarm_r": Vector3(0.3, 0, -0.8), "forearm_l": Vector3(0.3, 0, 0), "forearm_r": Vector3(0.25, 0, 0), "thigh_l": Vector3(0.3, 0, 0.1), "thigh_r": Vector3(0.2, 0, -0.1), "shin_l": Vector3(-0.6, 0, 0), "shin_r": Vector3(-0.5, 0, 0), "_root": Vector3(0, -0.6, 0)}
	# floating wraith bob
	if kind == "wraith":
		body.position.y = sin(t * 0.8) * 0.12
	else:
		body.position.y = absf(sin(t * (2.0 if is_quad else 1.4))) * 0.06 * (1.0 if moving else 0.2)
	# apply pose
	rig.apply(pose)
	# glow pulse
	if core_mat != null:
		core_mat.emission_energy_multiplier = (4.0 if kind == "hollow_warden" else 3.4) + (4.0 if state == "windup" else 0.0) + sin(t * 1.5) * 0.6
	if glow_light != null and glow_light.visible:
		glow_light.light_energy = (0.8 if kind != "sentinel" and kind != "hollow_warden" else 1.4) + (1.2 if state == "windup" else 0.0) + sin(t * 1.7) * 0.12