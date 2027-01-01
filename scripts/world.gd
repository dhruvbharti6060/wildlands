class_name World
extends Node3D
## Procedural valley: heightmap sampling, terrain mesh, water, grass, trees, rocks.

const N := 1024
const HALF := 480.0
const WORLD := 960.0
const WATER := 6.0
const HMAX := 95.0
const CELL := 8.0
const GRASS_MAX := 14000

var heights: PackedByteArray
var lake_center := Vector2(128.0, 216.0)
var lake_radius := 92.0
var terrain: MeshInstance3D
var terrain_mat: ShaderMaterial
var water_mat: ShaderMaterial
var grass_mm: MultiMesh
var grass_quality_counts := [2500, 6500, GRASS_MAX]
var clutter_mms: Array = []
var clutter_quality_counts := [[300, 620, 1100], [260, 560, 1000]]
var colliders: Dictionary = {}
var platforms: Array = []
var rng := RandomNumberGenerator.new()
var tree_spots: Array = []  # Vector3 (for fireflies / spawn checks)


func _ready() -> void:
	rng.seed = 987654321
	load_heights()
	_build_terrain()
	_build_water()
	_build_grass()
	_build_trees()
	_build_rocks()
	_build_bushes()
	_build_clutter()


func load_heights() -> void:
	var f := FileAccess.open("res://assets/heightmap.bin", FileAccess.READ)
	if f != null:
		heights = f.get_buffer(f.get_length())
	if heights.size() < N * N:
		var tex = load("res://assets/heightmap.png")
		var img: Image = tex.get_image()
		img.convert(Image.FORMAT_L8)
		heights = img.get_data()
	if heights.size() < N * N:
		push_error("World: heightmap not loaded (%d bytes)" % heights.size())
		heights.resize(N * N)


func height(x: float, z: float) -> float:
	var u := clampf((x + HALF) / WORLD, 0.0, 1.0) * float(N - 1)
	var v := clampf((z + HALF) / WORLD, 0.0, 1.0) * float(N - 1)
	var x0 := int(u)
	var z0 := int(v)
	var x1 := mini(x0 + 1, N - 1)
	var z1 := mini(z0 + 1, N - 1)
	var fx := u - float(x0)
	var fz := v - float(z0)
	var h00 := float(heights[z0 * N + x0])
	var h10 := float(heights[z0 * N + x1])
	var h01 := float(heights[z1 * N + x0])
	var h11 := float(heights[z1 * N + x1])
	var h := (h00 * (1.0 - fx) + h10 * fx) * (1.0 - fz) + (h01 * (1.0 - fx) + h11 * fx) * fz
	return h / 255.0 * HMAX


func normal_at(x: float, z: float) -> Vector3:
	var e := 1.2
	var hl := height(x - e, z)
	var hr := height(x + e, z)
	var hd := height(x, z - e)
	var hu := height(x, z + e)
	return Vector3(hl - hr, 2.0 * e, hd - hu).normalized()


func slope_at(x: float, z: float) -> float:
	return 1.0 - normal_at(x, z).y


func is_water(x: float, z: float) -> bool:
	return height(x, z) < WATER - 0.08


func water_depth(x: float, z: float) -> float:
	return maxf(0.0, WATER - height(x, z))


func river_x(z: float) -> float:
	return 34.0 + 20.0 * sin(z * 0.028 + 0.4) + 9.0 * sin(z * 0.061 + 1.3)


func dist_to_river(x: float, z: float) -> float:
	if z < -476.0 or z > 200.0:
		return 999.0
	return absf(x - river_x(z))


func ground_pos(x: float, z: float, lift := 0.0) -> Vector3:
	return Vector3(x, height(x, z) + lift, z)


func clamp_to_world(p: Vector3, margin := 460.0) -> Vector3:
	var r := Vector2(p.x, p.z).length()
	if r > margin:
		var s := margin / r
		p.x *= s
		p.z *= s
	return p


# walkable platforms (bridges, towers): [center Vector2, half Vector2, top float, yaw float]
func add_platform(center: Vector2, half: Vector2, top: float, yaw := 0.0) -> void:
	platforms.append([center, half, top, yaw])


func surface_height(x: float, z: float, feet_y: float) -> float:
	var h := height(x, z)
	for pl in platforms:
		var c: Vector2 = pl[0]
		var half: Vector2 = pl[1]
		var top: float = pl[2]
		var yaw: float = pl[3]
		if top <= h or feet_y < top - 0.7:
			continue
		var dx := x - c.x
		var dz := z - c.y
		var lx := dx * cos(yaw) - dz * sin(yaw)
		var lz := dx * sin(yaw) + dz * cos(yaw)
		if absf(lx) <= half.x and absf(lz) <= half.y:
			h = top
	return h


# ------------------------------------------------------------- colliders
func add_collider(pos: Vector2, radius: float, top_y := 1.0e9) -> void:
	var key := Vector2i(int(floor(pos.x / CELL)), int(floor(pos.y / CELL)))
	if not colliders.has(key):
		colliders[key] = []
	colliders[key].append([pos, radius, top_y])


func resolve_colliders(pos: Vector2, radius: float, feet_y := -1.0e9) -> Vector2:
	var cx := int(floor(pos.x / CELL))
	var cz := int(floor(pos.y / CELL))
	var p := pos
	for ix in range(cx - 1, cx + 2):
		for iz in range(cz - 1, cz + 2):
			var key := Vector2i(ix, iz)
			if not colliders.has(key):
				continue
			for c in colliders[key]:
				var cp: Vector2 = c[0]
				var cr: float = c[1]
				var ctop: float = c[2]
				if feet_y > ctop - 0.3:
					continue
				var d := p - cp
				var dist := d.length()
				var min_d := cr + radius
				if dist < min_d and dist > 0.0001:
					p = cp + d / dist * min_d
	return p


# --------------------------------------------------------------- terrain
func _build_terrain() -> void:
	var seg := 192
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var step := WORLD / float(seg)
	verts.resize((seg + 1) * (seg + 1))
	normals.resize((seg + 1) * (seg + 1))
	uvs.resize((seg + 1) * (seg + 1))
	for j in seg + 1:
		for i in seg + 1:
			var x := -HALF + float(i) * step
			var z := -HALF + float(j) * step
			var h := height(x, z)
			var vi := i + j * (seg + 1)
			verts[vi] = Vector3(x, h, z)
			normals[vi] = normal_at(x, z)
			uvs[vi] = Vector2(x * 0.1, z * 0.1)
	for j in seg:
		for i in seg:
			var a := i + j * (seg + 1)
			var b := a + 1
			var c := a + seg + 1
			var d := c + 1
			idx.append(a); idx.append(b); idx.append(c)
			idx.append(b); idx.append(d); idx.append(c)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	terrain = MeshInstance3D.new()
	terrain.mesh = mesh
	terrain.name = "Terrain"
	terrain_mat = ShaderMaterial.new()
	terrain_mat.shader = load("res://shaders/terrain.gdshader")
	var base := "res://assets/textures/"
	terrain_mat.set_shader_parameter("grass_alb", load(base + "grass_albedo.png"))
	terrain_mat.set_shader_parameter("grass_nrm", load(base + "grass_normal.png"))
	terrain_mat.set_shader_parameter("rock_alb", load(base + "rock_albedo.png"))
	terrain_mat.set_shader_parameter("rock_nrm", load(base + "rock_normal.png"))
	terrain_mat.set_shader_parameter("sand_alb", load(base + "sand_albedo.png"))
	terrain_mat.set_shader_parameter("sand_nrm", load(base + "sand_normal.png"))
	terrain_mat.set_shader_parameter("snow_alb", load(base + "snow_albedo.png"))
	terrain_mat.set_shader_parameter("detail_nrm", load(base + "detail_normal.png"))
	terrain_mat.set_shader_parameter("detail_rough", load(base + "detail_rough.png"))
	terrain.material_override = terrain_mat
	terrain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	terrain.extra_cull_margin = 2.0
	add_child(terrain)


func _build_water() -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Water"
	var pm := PlaneMesh.new()
	pm.size = Vector2(WORLD + 40.0, WORLD + 40.0)
	pm.subdivide_width = 1
	pm.subdivide_depth = 1
	mi.mesh = pm
	mi.position = Vector3(0, WATER, 0)
	water_mat = ShaderMaterial.new()
	water_mat.shader = load("res://shaders/water.gdshader")
	water_mat.set_shader_parameter("water_nrm", load("res://assets/textures/water_normal.png"))
	water_mat.set_shader_parameter("shore_mask", load("res://assets/shore_mask.png"))
	water_mat.set_shader_parameter("world_half", HALF)
	mi.material_override = water_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 4.0
	add_child(mi)


# ----------------------------------------------------------------- grass
func _grass_tuft_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := 0.95
	var h := 0.72
	var up := Vector3.UP
	for k in 3:
		var a := PI * float(k) / 3.0
		var dir := Vector3(cos(a), 0, sin(a)) * (w * 0.5)
		var p0 := -dir
		var p1 := dir
		var t0 := Vector3(-dir.x, h, -dir.z)
		var t1 := Vector3(dir.x, h, dir.z)
		var c := Color(1, 1, 1, 1)
		Kit._v(st, p0, up, Vector2(0, 1), c)
		Kit._v(st, p1, up, Vector2(1, 1), c)
		Kit._v(st, t1, up, Vector2(1, 0), c)
		Kit._v(st, p0, up, Vector2(0, 1), c)
		Kit._v(st, t1, up, Vector2(1, 0), c)
		Kit._v(st, t0, up, Vector2(0, 0), c)
	return Kit.commit(st)


func _build_grass() -> void:
	var fnoise := FastNoiseLite.new()
	fnoise.seed = 4242
	fnoise.frequency = 0.02
	var xforms: Array = []
	var customs: Array = []
	var tries := 0
	while xforms.size() < GRASS_MAX and tries < GRASS_MAX * 14:
		tries += 1
		var x := rng.randf_range(-HALF + 16.0, HALF - 16.0)
		var z := rng.randf_range(-HALF + 16.0, HALF - 16.0)
		var h := height(x, z)
		if h < WATER + 0.55 or h > 46.0:
			continue
		if slope_at(x, z) > 0.30:
			continue
		var dens := fnoise.get_noise_2d(x, z) * 0.5 + 0.5
		if rng.randf() > 0.35 + dens * 0.75:
			continue
		# keep pads mostly clear
		var skip := false
		for id in ["camp", "ruins", "caldera", "frost", "shrine", "hollow"]:
			var p: Vector2 = Game.poi_pos(id)
			var pr: float = float(Game.pois[id]["r"]) if Game.pois.has(id) else 10.0
			if Vector2(x, z).distance_to(p) < pr * 0.68:
				skip = true
				break
		if skip:
			continue
		var s := rng.randf_range(0.75, 1.45)
		var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s, s * rng.randf_range(0.8, 1.3), s))
		xforms.append(Transform3D(b, Vector3(x, h - 0.03, z)))
		customs.append(Color(rng.randf(), rng.randf(), 0.0, 1.0))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _grass_tuft_mesh()
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		mm.set_instance_custom_data(i, customs[i])
	grass_mm = mm
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Grass"
	mmi.multimesh = mm
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/grass.gdshader")
	sm.set_shader_parameter("blade_tex", load("res://assets/textures/grass_blade.png"))
	mmi.material_override = sm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 82.0
	mmi.visibility_range_end_margin = 10.0
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(mmi)


func set_quality(q: int) -> void:
	if grass_mm != null:
		grass_mm.visible_instance_count = grass_quality_counts[clampi(q, 0, 2)]
	for i in clutter_mms.size():
		var mmi = clutter_mms[i]
		if mmi != null and mmi.multimesh != null and i < clutter_quality_counts.size():
			mmi.multimesh.visible_instance_count = clutter_quality_counts[i][clampi(q, 0, 2)]


# ----------------------------------------------------------------- trees
func _crown_mat(tint_a: Color, tint_b: Color, snow_line := 44.0) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/foliage.gdshader")
	sm.set_shader_parameter("albedo_tex", load("res://assets/textures/leaf_albedo.png"))
	sm.set_shader_parameter("tint_a", tint_a)
	sm.set_shader_parameter("tint_b", tint_b)
	sm.set_shader_parameter("snow_line", snow_line)
	return sm


func _tree_meshes(kind: String) -> Dictionary:
	var trunk := SurfaceTool.new()
	trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaf := SurfaceTool.new()
	leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var col := Color(1, 1, 1, 1)
	match kind:
		"pine_a":
			Kit.st_cyl(trunk, Vector3.ZERO, 0.16, 0.34, 4.0, 6, col)
			var ys := [1.9, 4.3, 6.6, 8.7]
			var rs := [2.5, 2.0, 1.5, 1.0]
			var hs := [3.4, 3.1, 2.8, 2.6]
			for i in 4:
				var bend := 0.25 + 0.25 * float(i)
				Kit.st_cone(leaf, Vector3(0, ys[i], 0), rs[i], hs[i], 8, bend, bend + 0.3, col, float(i) * 0.4)
			Kit.st_cone(leaf, Vector3(0, 10.2, 0), 0.75, 2.2, 7, 0.95, 1.15, col, 0.2)
		"pine_b":
			Kit.st_cyl(trunk, Vector3.ZERO, 0.13, 0.30, 5.0, 6, col)
			var ys2 := [2.6, 5.4, 8.2, 10.8]
			var rs2 := [1.9, 1.55, 1.15, 0.8]
			var hs2 := [3.6, 3.4, 3.1, 2.8]
			for i in 4:
				var bend2 := 0.2 + 0.25 * float(i)
				Kit.st_cone(leaf, Vector3(0, ys2[i], 0), rs2[i], hs2[i], 8, bend2, bend2 + 0.3, col, float(i) * 0.7)
			Kit.st_cone(leaf, Vector3(0, 12.6, 0), 0.6, 2.4, 7, 0.95, 1.15, col, 0.5)
		"broad_a", "broad_b":
			var th := 3.0 if kind == "broad_a" else 3.6
			Kit.st_cyl(trunk, Vector3.ZERO, 0.2, 0.38, th + 0.6, 6, col)
			Kit.st_blob(leaf, Vector3(0, th + 1.5, 0), 2.15, 0.65, col, Vector3(1.15, 0.85, 1.15), 5, 9, 0.08, 1.0)
			Kit.st_blob(leaf, Vector3(1.5, th + 0.9, 0.5), 1.45, 0.8, col, Vector3(1.0, 0.8, 1.0), 4, 8, 0.1, 2.0)
			Kit.st_blob(leaf, Vector3(-1.3, th + 1.0, -0.6), 1.5, 0.8, col, Vector3(1.0, 0.8, 1.0), 4, 8, 0.1, 3.0)
			Kit.st_blob(leaf, Vector3(0.2, th + 2.7, -0.3), 1.5, 1.0, col, Vector3(1.0, 0.82, 1.0), 4, 8, 0.08, 4.0)
			Kit.st_blob(leaf, Vector3(-0.6, th + 0.6, 1.4), 1.25, 0.85, col, Vector3(1.0, 0.8, 1.0), 4, 8, 0.1, 5.0)
		"dead":
			Kit.st_cyl(trunk, Vector3.ZERO, 0.08, 0.3, 4.6, 6, col)
			Kit.st_cone(trunk, Vector3(0.5, 3.1, 0.1), 0.2, 1.8, 5, 0, 0, col, 0.0)
			Kit.st_cone(trunk, Vector3(-0.45, 2.5, -0.2), 0.18, 1.6, 5, 0, 0, col, 0.0)
			Kit.st_cone(trunk, Vector3(0.05, 4.1, 0.35), 0.16, 1.5, 5, 0, 0, col, 0.0)
	var out := {"trunk": Kit.commit(trunk)}
	if kind != "dead":
		out["leaf"] = Kit.commit(leaf)
	return out


func _build_trees() -> void:
	var bark := Kit.pbr_mat("res://assets/textures/bark_albedo.png", "res://assets/textures/bark_normal.png", Color(0.85, 0.8, 0.72), 0.95, 0.6)
	var kinds := {
		"pine_a": {"count": 400, "foliage": _crown_mat(Color(0.20, 0.42, 0.24), Color(0.34, 0.52, 0.28)), "coll_r": 0.5, "min_h": 12.0, "max_h": 70.0},
		"pine_b": {"count": 300, "foliage": _crown_mat(Color(0.17, 0.36, 0.24), Color(0.28, 0.46, 0.28)), "coll_r": 0.45, "min_h": 16.0, "max_h": 70.0},
		"broad_a": {"count": 300, "foliage": _crown_mat(Color(0.24, 0.44, 0.18), Color(0.44, 0.56, 0.20)), "coll_r": 0.55, "min_h": 8.2, "max_h": 38.0},
		"broad_b": {"count": 230, "foliage": _crown_mat(Color(0.34, 0.42, 0.16), Color(0.62, 0.48, 0.16)), "coll_r": 0.55, "min_h": 8.2, "max_h": 36.0},
		"dead": {"count": 90, "foliage": null, "coll_r": 0.4, "min_h": 8.5, "max_h": 44.0},
	}
	var fnoise := FastNoiseLite.new()
	fnoise.seed = 7711
	fnoise.frequency = 0.012
	fnoise.fractal_octaves = 3
	for kind in kinds:
		var info: Dictionary = kinds[kind]
		var xforms: Array = []
		var tints: Array = []
		var tries := 0
		while xforms.size() < int(info["count"]) and tries < int(info["count"]) * 80:
			tries += 1
			var x := rng.randf_range(-460.0, 460.0)
			var z := rng.randf_range(-460.0, 460.0)
			var h := height(x, z)
			if h < float(info["min_h"]) or h > float(info["max_h"]):
				continue
			if h < WATER + 0.7 or slope_at(x, z) > 0.34:
				continue
			if dist_to_river(x, z) < 7.5:
				continue
			if Vector2(x, z).distance_to(lake_center) < lake_radius + 4.0:
				continue
			var bad := false
			for id in Game.pois:
				var p: Dictionary = Game.pois[id]
				if Vector2(x - float(p["x"]), z - float(p["z"])).length() < float(p["r"]) + 2.5:
					bad = true
					break
			if bad:
				continue
			var dens := fnoise.get_noise_2d(x, z) * 0.5 + 0.5
			# regional character: pines like the north & heights, broadleaf likes the south lowlands
			var north := clampf((-z + 60.0) / 160.0, 0.0, 1.0)
			var high := clampf((h - 12.0) / 22.0, 0.0, 1.0)
			var want := 0.30 + 0.55 * dens + 0.25 * north
			if kind == "pine_a" or kind == "pine_b":
				want += 0.25 * high
			elif kind == "broad_a":
				want += 0.25 * (1.0 - high)
			elif kind == "broad_b":
				want += 0.2 * (1.0 - north)
			elif kind == "dead":
				want = 0.25 + 0.5 * dens
			want *= 0.55 if kind == "dead" else 1.0
			if kind == "dead" and not (z < -40.0 or z > 60.0):
				continue
			if rng.randf() > want:
				continue
			var s := rng.randf_range(0.8, 1.35)
			if kind == "broad_a" or kind == "broad_b":
				s = rng.randf_range(0.85, 1.3)
			var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s, s, s))
			xforms.append(Transform3D(b, Vector3(x, h - 0.12, z)))
			tints.append(Color(rng.randf(), rng.randf(), 0.0, 1.0))
			add_collider(Vector2(x, z), float(info["coll_r"]) * s)
			tree_spots.append(Vector3(x, h, z))
		var meshes := _tree_meshes(kind)
		_add_mm(meshes["trunk"], xforms, tints, bark, float(info.get("vis", 230.0)))
		if meshes.has("leaf"):
			_add_mm(meshes["leaf"], xforms, tints, info["foliage"], float(info.get("vis", 230.0)))


func _add_mm(mesh: Mesh, xforms: Array, tints: Array, material: Material, vis_range := 230.0, shadows := true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		mm.set_instance_custom_data(i, tints[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = material
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = vis_range
	mmi.visibility_range_end_margin = 12.0
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(mmi)
	return mmi


func _build_rocks() -> void:
	var rock_mat := Kit.pbr_mat("res://assets/textures/rock_albedo.png", "res://assets/textures/rock_normal.png", Color(0.82, 0.82, 0.84), 0.92, 0.45)
	var kinds := [["rock_a", 240, Vector3(1.0, 0.75, 1.0), 1.7], ["rock_b", 150, Vector3(1.35, 0.55, 1.0), 2.1], ["rock_c", 90, Vector3(0.8, 1.5, 0.8), 1.4]]
	for k in kinds:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		Kit.st_rock(st, Vector3(0, 0.3, 0), 1.0, k[2], float(k[1]) * 0.37, 5, 9)
		var mesh := Kit.commit(st)
		var xforms: Array = []
		var tints: Array = []
		var tries := 0
		while xforms.size() < int(k[1]) and tries < int(k[1]) * 60:
			tries += 1
			var x := rng.randf_range(-460.0, 460.0)
			var z := rng.randf_range(-460.0, 460.0)
			var h := height(x, z)
			if h < WATER - 0.3 or h > 74.0:
				continue
			var sl := slope_at(x, z)
			if sl < 0.06 and rng.randf() < 0.72:
				continue
			if dist_to_river(x, z) < 5.0:
				continue
			var bad := false
			for id in ["camp", "ruins", "shrine", "caldera"]:
				if Vector2(x, z).distance_to(Game.poi_pos(id)) < float(Game.pois[id]["r"]) * 0.8:
					bad = true
					break
			if bad:
				continue
			var s := rng.randf_range(0.6, 1.9) if h < 50.0 else rng.randf_range(0.8, 2.6)
			var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s, s * rng.randf_range(0.8, 1.2), s))
			xforms.append(Transform3D(b, Vector3(x, h - 0.25, z)))
			tints.append(Color(rng.randf_range(0.7, 1.1), rng.randf_range(0.7, 1.05), rng.randf_range(0.7, 1.0), 1.0))
			if s > 1.15:
				add_collider(Vector2(x, z), s * 0.95)
			if xforms.size() >= int(k[1]):
				break
		_add_mm(mesh, xforms, tints, rock_mat, 215.0, true)


func _build_bushes() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var col := Color(1, 1, 1, 1)
	Kit.st_blob(st, Vector3(0, 0.5, 0), 0.85, 0.5, col, Vector3(1.25, 0.72, 1.2), 4, 8, 0.2, 2.2)
	Kit.st_blob(st, Vector3(0.55, 0.4, 0.2), 0.6, 0.45, col, Vector3(1.1, 0.7, 1.1), 3, 7, 0.2, 5.1)
	var mat := _crown_mat(Color(0.22, 0.42, 0.2), Color(0.40, 0.52, 0.2), 42.0)
	var xforms: Array = []
	var tints: Array = []
	var tries := 0
	while xforms.size() < 420 and tries < 12000:
		tries += 1
		var x := rng.randf_range(-460.0, 460.0)
		var z := rng.randf_range(-460.0, 460.0)
		var h := height(x, z)
		if h < WATER + 0.8 or h > 45.0 or slope_at(x, z) > 0.35:
			continue
		if dist_to_river(x, z) < 6.0 or Vector2(x, z).distance_to(lake_center) < lake_radius + 3.0:
			continue
		var bad := false
		for id in ["camp", "ruins", "caldera", "shrine", "frost"]:
			if Vector2(x, z).distance_to(Game.poi_pos(id)) < float(Game.pois[id]["r"]) * 0.85:
				bad = true
				break
		if bad:
			continue
		var s := rng.randf_range(0.7, 1.5)
		var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s, s, s))
		xforms.append(Transform3D(b, Vector3(x, h - 0.1, z)))
		tints.append(Color(rng.randf(), rng.randf(), 0.0, 1.0))
	_add_mm(Kit.commit(st), xforms, tints, mat, 110.0, false)


func _flower_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := Vector3.UP
	var c := Color(1, 1, 1, 1)
	for k in 2:
		var a := PI * 0.5 * float(k)
		var dx := Vector3(cos(a), 0.0, sin(a)) * 0.30
		var base := Vector3.ZERO
		var tip := Vector3(0.0, 0.52, 0.0)
		Kit._v(st, base - dx, up, Vector2(0, 1), c)
		Kit._v(st, base + dx, up, Vector2(1, 1), c)
		Kit._v(st, tip + dx, up, Vector2(1, 0), c)
		Kit._v(st, base - dx, up, Vector2(0, 1), c)
		Kit._v(st, tip + dx, up, Vector2(1, 0), c)
		Kit._v(st, tip - dx, up, Vector2(0, 0), c)
	return st.commit()


func _clutter_blocked(x: float, z: float, f: float) -> bool:
	for id in ["camp", "ruins", "caldera", "frost", "shrine", "hollow"]:
		if not Game.pois.has(id):
			continue
		var p: Vector2 = Game.poi_pos(id)
		var pr: float = float(Game.pois[id]["r"]) if Game.pois.has(id) else 10.0
		if Vector2(x, z).distance_to(p) < pr * f:
			return true
	if dist_to_river(x, z) < 3.0:
		return true
	if Vector2(x, z).distance_to(lake_center) < lake_radius + 1.0:
		return true
	return false


func _build_clutter() -> void:
	var fnoise := FastNoiseLite.new()
	fnoise.seed = 5151
	fnoise.frequency = 0.025
	# --- ground pebbles
	var pst := SurfaceTool.new()
	pst.begin(Mesh.PRIMITIVE_TRIANGLES)
	Kit.st_rock(pst, Vector3(0, 0.05, 0), 0.20, Vector3(1.35, 0.55, 1.0), 3.7, 3, 6)
	var pebble_mesh := Kit.commit(pst)
	var pmat := Kit.pbr_mat("res://assets/textures/rock_albedo.png", "res://assets/textures/rock_normal.png", Color(0.86, 0.85, 0.84), 0.88, 1.2)
	var pxf: Array = []
	var ptints: Array = []
	var tries := 0
	while pxf.size() < 1100 and tries < 16000:
		tries += 1
		var x := rng.randf_range(-HALF + 8.0, HALF - 8.0)
		var z := rng.randf_range(-HALF + 8.0, HALF - 8.0)
		var h := height(x, z)
		if h < WATER - 0.2 or h > 66.0 or slope_at(x, z) > 0.42:
			continue
		if _clutter_blocked(x, z, 0.55):
			continue
		var s := rng.randf_range(0.5, 2.2)
		var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s * rng.randf_range(0.8, 1.3), s * rng.randf_range(0.6, 1.0), s))
		pxf.append(Transform3D(b, Vector3(x, h - 0.02, z)))
		ptints.append(Color(1, 1, 1, 1))
	clutter_mms.append(_add_mm(pebble_mesh, pxf, ptints, pmat, 62.0, false))
	# --- wildflowers
	var fxf: Array = []
	var ftints: Array = []
	tries = 0
	while fxf.size() < 1000 and tries < 20000:
		tries += 1
		var x := rng.randf_range(-HALF + 16.0, HALF - 16.0)
		var z := rng.randf_range(-HALF + 16.0, HALF - 16.0)
		var h := height(x, z)
		if h < WATER + 0.8 or h > 40.0 or slope_at(x, z) > 0.26:
			continue
		if _clutter_blocked(x, z, 0.6):
			continue
		var dens := fnoise.get_noise_2d(x, z) * 0.5 + 0.5
		if rng.randf() > 0.22 + dens * 0.85:
			continue
		var s := rng.randf_range(0.75, 1.5)
		var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s, s * rng.randf_range(0.85, 1.3), s))
		fxf.append(Transform3D(b, Vector3(x, h - 0.03, z)))
		ftints.append(Color(rng.randf_range(0.25, 0.75), rng.randf_range(0.3, 0.8), 0.0, 1.0))
	var fsm := ShaderMaterial.new()
	fsm.shader = load("res://shaders/grass.gdshader")
	fsm.set_shader_parameter("blade_tex", load("res://assets/textures/flower.png"))
	fsm.set_shader_parameter("tint_mix", 0.22)
	fsm.set_shader_parameter("wind_strength", 0.10)
	fsm.set_shader_parameter("density_fade_end", 70.0)
	clutter_mms.append(_add_mm(_flower_mesh(), fxf, ftints, fsm, 70.0, false))
