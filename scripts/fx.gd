class_name FX
extends Node3D
## Visual effects: particle bursts, fire, fireflies, rain, floating text, shockwaves.

var _glow_tex: Texture2D
var _spark_tex: Texture2D
var _smoke_tex: Texture2D
var _flame_tex: Texture2D
var _texts: Array = []
var rain_node: GPUParticles3D
var rain_mat: ParticleProcessMaterial
var _mats: Dictionary = {}
var ambient_motes: CPUParticles3D


func _ready() -> void:
	_glow_tex = load("res://assets/textures/glow.png")
	_spark_tex = load("res://assets/textures/spark.png")
	_smoke_tex = load("res://assets/textures/smoke.png")
	_flame_tex = load("res://assets/textures/flame.png")


func _bill_mat(key: String, tex: Texture2D, additive := true, color := Color(1, 1, 1, 1)) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.albedo_texture = tex
	m.albedo_color = color
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	m.no_depth_test = false
	_mats[key] = m
	return m


func _particle_mesh(size: float, mat: Material) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = mat
	return q


func burst(pos: Vector3, kind := "spark", color := Color(1.0, 0.65, 0.3), amount := 14, speed := 5.0, lifetime := 0.55, size := 0.16) -> void:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = amount
	p.lifetime = lifetime
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.35
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -5.0, 0) if kind == "spark" else Vector3(0, 1.2, 0)
	p.damping_min = 1.5
	p.damping_max = 3.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	p.color = color
	var tex := _spark_tex
	var add := true
	var qsize := size
	if kind == "smoke":
		tex = _smoke_tex
		add = false
		qsize = size * 2.2
		p.color = Color(color.r, color.g, color.b, 0.55)
	elif kind == "flame":
		tex = _flame_tex
		p.color = color
		p.gravity = Vector3(0, 2.2, 0)
	var mat := _bill_mat("%s_%s_%s_%s" % [kind, tex.resource_path.get_file(), str(add), str(color)], tex, add, Color(1, 1, 1, 1))
	p.mesh = _particle_mesh(qsize, mat)
	add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(lifetime + 0.6).timeout.connect(p.queue_free)


func slash(pos: Vector3, color := Color(1.0, 0.8, 0.45)) -> void:
	burst(pos, "spark", color, 10, 6.0, 0.38, 0.14)


func explosion(pos: Vector3, radius := 3.5, color := Color(1.0, 0.55, 0.2)) -> void:
	burst(pos + Vector3(0, 0.4, 0), "flame", color, 26, radius * 2.6, 0.7, 0.55)
	burst(pos + Vector3(0, 0.4, 0), "smoke", Color(0.2, 0.19, 0.2), 12, radius * 1.4, 1.2, 0.9)
	burst(pos + Vector3(0, 0.3, 0), "spark", color, 22, radius * 3.0, 0.6, 0.12)
	shockwave(pos, radius, color)


func shockwave(pos: Vector3, radius: float, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.82
	tm.outer_radius = 1.0
	tm.rings = 32
	tm.ring_segments = 6
	mi.mesh = tm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(color.r, color.g, color.b, 0.85)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = pos + Vector3(0, 0.25, 0)
	mi.scale = Vector3(0.3, 0.25, 0.3)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(radius, 0.4, radius), 0.42).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(m, "albedo_color", Color(color.r, color.g, color.b, 0.0), 0.42)
	tw.chain().tween_callback(mi.queue_free)


func floating_text(pos: Vector3, text: String, color := Color(1, 0.92, 0.6), size := 42) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.0045
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = color
	l.outline_size = 10
	l.outline_modulate = Color(0.05, 0.03, 0.02, 0.9)
	l.no_depth_test = true
	l.shaded = false
	add_child(l)
	l.global_position = pos
	_texts.append({"node": l, "t": 0.0, "life": 1.0, "start": pos})


func make_fire(parent: Node3D, scale := 1.0) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = int(26 * scale)
	p.lifetime = 0.9
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.28 * scale
	p.direction = Vector3.UP
	p.spread = 12.0
	p.initial_velocity_min = 1.0 * scale
	p.initial_velocity_max = 2.2 * scale
	p.gravity = Vector3(0, 2.6, 0)
	p.scale_amount_min = 0.45 * scale
	p.scale_amount_max = 0.95 * scale
	p.color = Color(1.0, 0.62, 0.22, 0.95)
	p.color_ramp = _fire_ramp()
	p.mesh = _particle_mesh(0.62 * scale, _bill_mat("flame_fire", _flame_tex, true))
	parent.add_child(p)
	# small smoke plume
	var s := CPUParticles3D.new()
	s.amount = int(8 * scale)
	s.lifetime = 2.4
	s.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	s.emission_sphere_radius = 0.25 * scale
	s.direction = Vector3.UP
	s.spread = 10.0
	s.initial_velocity_min = 0.8
	s.initial_velocity_max = 1.4
	s.gravity = Vector3(0.25, 0.5, 0)
	s.scale_amount_min = 0.8 * scale
	s.scale_amount_max = 1.6 * scale
	s.color = Color(0.3, 0.3, 0.32, 0.25)
	s.mesh = _particle_mesh(0.8 * scale, _bill_mat("smoke_fire", _smoke_tex, false))
	parent.add_child(s)
	return p


func _fire_ramp() -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.colors = PackedColorArray([Color(1.0, 0.95, 0.7, 0.95), Color(1.0, 0.55, 0.15, 0.85), Color(0.4, 0.12, 0.05, 0.0)])
	return g


func make_fireflies(parent: Node3D, radius := 9.0, amount := 18) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 7.0
	p.preprocess = 4.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.15
	p.initial_velocity_max = 0.55
	p.gravity = Vector3(0, 0.04, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.1
	p.color = Color(0.72, 1.0, 0.45, 1.0)
	p.mesh = _particle_mesh(0.22, _bill_mat("firefly", _glow_tex, true))
	parent.add_child(p)
	return p


func make_motes(parent: Node3D, radius := 12.0, amount := 26, color := Color(1.0, 0.9, 0.7, 0.5)) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 9.0
	p.preprocess = 5.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.3
	p.gravity = Vector3(0, 0.015, 0)
	p.scale_amount_min = 0.25
	p.scale_amount_max = 0.6
	p.color = color
	p.mesh = _particle_mesh(0.14, _bill_mat("mote", _glow_tex, true))
	parent.add_child(p)
	return p


func setup_rain(camera: Camera3D) -> void:
	rain_node = GPUParticles3D.new()
	rain_node.amount = 700
	rain_node.lifetime = 0.85
	rain_node.preprocess = 1.0
	rain_node.emitting = false
	rain_node.visibility_aabb = AABB(Vector3(-25, -25, -25), Vector3(50, 50, 50))
	rain_node.local_coords = false
	rain_mat = ParticleProcessMaterial.new()
	rain_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	rain_mat.emission_box_extents = Vector3(16, 0.5, 16)
	rain_mat.direction = Vector3(0.18, -1.0, 0.06)
	rain_mat.spread = 2.5
	rain_mat.initial_velocity_min = 24.0
	rain_mat.initial_velocity_max = 32.0
	rain_mat.gravity = Vector3(0, -10, 0)
	rain_mat.scale_min = 0.7
	rain_mat.scale_max = 1.2
	rain_node.process_material = rain_mat
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.85)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(0.62, 0.74, 0.95, 0.34)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	q.material = m
	rain_node.draw_pass_1 = q
	camera.add_child(rain_node)
	rain_node.position = Vector3(0, 8, -5)


func set_rain(on: bool, quality := 2) -> void:
	if rain_node == null:
		return
	rain_node.emitting = on
	rain_node.amount = [260, 520, 760][clampi(quality, 0, 2)]


func _process(delta: float) -> void:
	var i := _texts.size() - 1
	while i >= 0:
		var t: Dictionary = _texts[i]
		t["t"] += delta
		var k: float = t["t"] / t["life"]
		var n: Label3D = t["node"]
		if k >= 1.0 or not is_instance_valid(n):
			if is_instance_valid(n):
				n.queue_free()
			_texts.remove_at(i)
		else:
			n.global_position = t["start"] + Vector3(0, 0.6 + k * 1.3, 0)
			n.modulate.a = 1.0 - k * k
			n.outline_modulate.a = (1.0 - k * k) * 0.9
		i -= 1
