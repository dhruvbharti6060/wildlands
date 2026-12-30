class_name Kit
extends RefCounted
## Small mesh + material construction helpers.


static var _dnrm: Texture2D = null
static var _drough: Texture2D = null


static func _load_detail() -> void:
	if _dnrm == null:
		_dnrm = load("res://assets/textures/detail_normal.png")
		_drough = load("res://assets/textures/detail_rough.png")


static func mat(color: Color, rough := 0.85, metal := 0.0, emis := Color(0, 0, 0), energy := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = clampf(rough * 1.12, 0.0, 1.0)
	m.metallic = metal
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = emis
		m.emission_energy_multiplier = energy
		m.metallic_specular = 0.7
		return m
	# micro surface detail on every solid surface: triplanar normal + roughness breakup
	_load_detail()
	if _dnrm != null:
		m.normal_enabled = true
		m.normal_texture = _dnrm
		m.normal_scale = 0.42 if metal > 0.4 else 0.62
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3(0.55, 0.55, 0.55)
	if _drough != null:
		m.roughness_texture = _drough
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	# wet and polished materials get tighter highlights
	if metal > 0.4:
		m.metallic_specular = 0.75
	return m


static func pbr_mat(alb: String, nrm := "", color := Color.WHITE, rough := 0.85, uv_scale := 1.0, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var t = load(alb)
	if t != null:
		m.albedo_texture = t
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if nrm != "":
		var nt = load(nrm)
		if nt != null:
			m.normal_enabled = true
			m.normal_texture = nt
			m.normal_scale = 1.35
	_load_detail()
	if _drough != null:
		m.roughness = clampf(rough * 1.10, 0.0, 1.0)
		m.roughness_texture = _drough
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		m.ao_enabled = true
		m.ao_texture = _drough
		m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.ao_light_affect = 0.3
	m.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


static func add_blob_shadow(parent: Node3D, size := 2.0, opacity := 0.55) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	mi.mesh = q
	mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	mi.position = Vector3(0.0, 0.07, 0.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.0, 0.0, 0.0, opacity)
	m.albedo_texture = load("res://assets/textures/blob_shadow.png")
	m.disable_receive_shadows = true
	m.render_priority = 1
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.name = "BlobShadow"
	parent.add_child(mi)
	return mi


static func add_box(parent: Node3D, size: Vector3, pos: Vector3, m: Material, rot_deg := Vector3.ZERO, nm := "Box") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.name = nm
	parent.add_child(mi)
	return mi


static func add_cyl(parent: Node3D, rt: float, rb: float, h: float, pos: Vector3, m: Material, rot_deg := Vector3.ZERO, segs := 12, rings := 1) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = rt
	mesh.bottom_radius = rb
	mesh.height = h
	mesh.radial_segments = segs
	mesh.rings = rings
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func add_cone(parent: Node3D, r: float, h: float, pos: Vector3, m: Material, rot_deg := Vector3.ZERO, segs := 12) -> MeshInstance3D:
	return add_cyl(parent, 0.01, r, h, pos, m, rot_deg, segs)


static func add_sphere(parent: Node3D, r: float, pos: Vector3, m: Material, scl := Vector3.ONE, segs := 16, rings := 10, hemi := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2.0
	mesh.radial_segments = segs
	mesh.rings = rings
	mesh.is_hemisphere = hemi
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.scale = scl
	parent.add_child(mi)
	return mi


static func add_capsule(parent: Node3D, r: float, h: float, pos: Vector3, m: Material, rot_deg := Vector3.ZERO, segs := 10) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = r
	mesh.height = h
	mesh.radial_segments = segs
	mesh.rings = 4
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func set_layers(mi: MeshInstance3D, cast_shadow := true) -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------------------------------------------------------- SurfaceTool mesh
static func _v(st: SurfaceTool, p: Vector3, n: Vector3, u: Vector2, c: Color) -> void:
	st.set_normal(n)
	st.set_uv(u)
	st.set_color(c)
	st.add_vertex(p)


static func st_blob(st: SurfaceTool, center: Vector3, radius: float, bend: float, col: Color, squash := Vector3.ONE, rings := 5, segs := 8, wobble := 0.0, seed := 0.0) -> void:
	for i in rings:
		var p0 := -PI * 0.5 + PI * float(i) / rings
		var p1 := -PI * 0.5 + PI * float(i + 1) / rings
		for j in segs:
			var t0 := TAU * float(j) / segs
			var t1 := TAU * float(j + 1) / segs
			var v := []
			for pr in [[p0, t0], [p0, t1], [p1, t1], [p1, t0]]:
				var ph: float = pr[0]
				var th: float = pr[1]
				var d := Vector3(cos(ph) * cos(th), sin(ph), cos(ph) * sin(th))
				var rr := radius * (1.0 + wobble * sin(seed + d.x * 5.3 + d.y * 7.1 + d.z * 4.7))
				v.append(Vector3(d.x * rr * squash.x, d.y * rr * squash.y, d.z * rr * squash.z))
			for idx in [[0, 1, 2], [0, 2, 3]]:
				for k in idx:
					var p: Vector3 = v[k] + center
					var nrm := (p - center).normalized()
					if nrm.length() < 0.01:
						nrm = Vector3.UP
					_v(st, p, nrm, Vector2(p.x * 0.25 + p.z * 0.1, p.y * 0.25), Color(col.r, col.g, col.b, bend))


static func st_cone(st: SurfaceTool, base: Vector3, r: float, h: float, sides: int, bend0: float, bend1: float, col: Color, rot_y := 0.0) -> void:
	var tip := base + Vector3(0, h, 0)
	for i in sides:
		var a0 := TAU * float(i) / sides + rot_y
		var a1 := TAU * float(i + 1) / sides + rot_y
		var p0 := base + Vector3(cos(a0) * r, 0, sin(a0) * r)
		var p1 := base + Vector3(cos(a1) * r, 0, sin(a1) * r)
		var n0 := Vector3(cos(a0) * h, r, sin(a0) * h).normalized()
		var n1 := Vector3(cos(a1) * h, r, sin(a1) * h).normalized()
		var nt := ((n0 + n1) * 0.5 + Vector3.UP * 0.3).normalized()
		# triangle p0 -> p1 -> tip
		_v(st, p0, n0, Vector2(0.0, 0.0), Color(col.r, col.g, col.b, bend0))
		_v(st, p1, n1, Vector2(1.0, 0.0), Color(col.r, col.g, col.b, bend0))
		_v(st, tip, nt, Vector2(0.5, 1.0), Color(col.r, col.g, col.b, bend1))
		# underside cap (so trees look solid from below)
		_v(st, base, Vector3.DOWN, Vector2(0.5, 0.5), Color(col.r * 0.6, col.g * 0.6, col.b * 0.6, bend0))
		_v(st, p1, Vector3.DOWN, Vector2(1.0, 1.0), Color(col.r * 0.6, col.g * 0.6, col.b * 0.6, bend0))
		_v(st, p0, Vector3.DOWN, Vector2(0.0, 1.0), Color(col.r * 0.6, col.g * 0.6, col.b * 0.6, bend0))


static func st_cyl(st: SurfaceTool, base: Vector3, rt: float, rb: float, h: float, sides: int, col: Color, bend0 := 0.0, bend1 := 0.0) -> void:
	for i in sides:
		var a0 := TAU * float(i) / sides
		var a1 := TAU * float(i + 1) / sides
		var top0 := base + Vector3(cos(a0) * rt, h, sin(a0) * rt)
		var top1 := base + Vector3(cos(a1) * rt, h, sin(a1) * rt)
		var bot0 := base + Vector3(cos(a0) * rb, 0, sin(a0) * rb)
		var bot1 := base + Vector3(cos(a1) * rb, 0, sin(a1) * rb)
		var n0 := Vector3(cos(a0), 0.15, sin(a0)).normalized()
		var n1 := Vector3(cos(a1), 0.15, sin(a1)).normalized()
		var u0 := float(i) / sides
		var u1 := float(i + 1) / sides
		# bot0 -> bot1 -> top1, bot0 -> top1 -> top0
		_v(st, bot0, n0, Vector2(u0, 1.0), Color(col.r, col.g, col.b, bend0))
		_v(st, bot1, n1, Vector2(u1, 1.0), Color(col.r, col.g, col.b, bend0))
		_v(st, top1, n1, Vector2(u1, 0.0), Color(col.r, col.g, col.b, bend1))
		_v(st, bot0, n0, Vector2(u0, 1.0), Color(col.r, col.g, col.b, bend0))
		_v(st, top1, n1, Vector2(u1, 0.0), Color(col.r, col.g, col.b, bend1))
		_v(st, top0, n0, Vector2(u0, 0.0), Color(col.r, col.g, col.b, bend1))


static func st_rock(st: SurfaceTool, center: Vector3, radius: float, squash: Vector3, seed: float, rings := 5, segs := 8) -> void:
	# faceted displaced blob: each triangle emitted flat (non-indexed)
	for i in rings:
		var p0 := -PI * 0.5 + PI * float(i) / rings
		var p1 := -PI * 0.5 + PI * float(i + 1) / rings
		for j in segs:
			var t0 := TAU * float(j) / segs
			var t1 := TAU * float(j + 1) / segs
			var pts := []
			for pr in [[p0, t0], [p0, t1], [p1, t1], [p1, t0]]:
				var ph: float = pr[0]
				var th: float = pr[1]
				var d := Vector3(cos(ph) * cos(th), sin(ph), cos(ph) * sin(th))
				var nz := sin(seed + d.x * 3.1 + d.y * 5.7 + d.z * 4.3) * 0.5 + sin(seed * 1.7 + d.x * 7.3 + d.z * 6.1) * 0.35
				var rr := radius * (1.0 + 0.22 * nz)
				pts.append(center + Vector3(d.x * rr * squash.x, d.y * rr * squash.y, d.z * rr * squash.z))
			for tri in [[0, 1, 2], [0, 2, 3]]:
				var a: Vector3 = pts[tri[0]]
				var b: Vector3 = pts[tri[1]]
				var c: Vector3 = pts[tri[2]]
				var n := (c - a).cross(b - a).normalized()
				if n.dot((a + b + c) / 3.0 - center) < 0.0:
					n = -n
				for p in [a, b, c]:
					_v(st, p, n, Vector2(p.x * 0.2, p.z * 0.2), Color(1, 1, 1, 1))


static func commit(st: SurfaceTool) -> ArrayMesh:
	st.index()
	st.generate_tangents()
	return st.commit()
