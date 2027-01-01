class_name CharRig
extends Node3D
## Skinned, bone-driven character rigs. Meshes are built in code with bone
## weights (skins), driven by a Skeleton3D. Locomotion poses blend idle, walk
## and run. Clothing, leather, skin and metal each have their own material.

var skel: Skeleton3D
var mats: Dictionary = {}
var bone: Dictionary = {}
var rest: Dictionary = {}
var root_bone := "hips"
var kind := ""
var _prev: Array = []


# ------------------------------------------------------------------ skinning
class SkinBuilder:
	var st: Dictionary = {}

	func tool(mat: String) -> SurfaceTool:
		if not st.has(mat):
			var s := SurfaceTool.new()
			s.begin(Mesh.PRIMITIVE_TRIANGLES)
			st[mat] = s
		return st[mat]

	func _w(ba: int, bb: int, wb: float) -> Array:
		if bb == ba or wb <= 0.001:
			return [[ba, 1.0]]
		return [[ba, 1.0 - wb], [bb, wb]]

	func vert(s: SurfaceTool, p: Vector3, n: Vector3, uv: Vector2, w: Array) -> void:
		s.set_normal(n)
		s.set_uv(uv)
		var b := PackedInt32Array([0, 0, 0, 0])
		var wt := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
		for i in mini(w.size(), 4):
			b[i] = int(w[i][0])
			wt[i] = float(w[i][1])
		s.set_bones(b)
		s.set_weights(wt)
		s.add_vertex(p)

	func tri(s: SurfaceTool, a: Dictionary, b: Dictionary, c: Dictionary) -> void:
		var gn: Vector3 = (b["p"] - a["p"]).cross(c["p"] - a["p"])
		if gn.length() < 1e-12:
			return
		gn = gn.normalized()
		var sn: Vector3 = a["n"] + b["n"] + c["n"]
		if gn.dot(sn) < 0.0:
			vert(s, a["p"], a["n"], a["uv"], a["w"])
			vert(s, c["p"], c["n"], c["uv"], c["w"])
			vert(s, b["p"], b["n"], b["uv"], b["w"])
		else:
			vert(s, a["p"], a["n"], a["uv"], a["w"])
			vert(s, b["p"], b["n"], b["uv"], b["w"])
			vert(s, c["p"], c["n"], c["uv"], c["w"])

	func tube(mat: String, a: Vector3, b: Vector3, ra: float, rb: float, ba: int, bb: int, blend := 0.3, sides := 10, squeeze := 1.0, caps := true) -> void:
		var axis := b - a
		var h := axis.length()
		if h < 0.0001:
			return
		var dir := axis / h
		var ref := Vector3.RIGHT if absf(dir.x) < 0.85 else Vector3.BACK
		var e1 := dir.cross(ref).normalized()
		var e2 := dir.cross(e1).normalized()
		var s := tool(mat)
		var ts := [0.0, 0.4, 0.75, 1.0]
		var rings: Array = []
		for t in ts:
			var c := a + axis * float(t)
			var r := lerpf(ra, rb, float(t))
			var wb := 0.0
			if bb != ba and blend > 0.0:
				wb = 0.45 * clampf((float(t) - (1.0 - blend)) / blend, 0.0, 1.0)
			var w := _w(ba, bb, wb)
			var ring: Array = []
			for j in sides:
				var ang := TAU * float(j) / sides
				var d := e1 * (cos(ang) * squeeze) + e2 * sin(ang)
				var dn := d
				if dn.length() < 1e-9:
					dn = Vector3.UP
				else:
					dn = dn.normalized()
				ring.append({"p": c + d * r, "n": dn, "uv": Vector2(float(j) / sides, float(t)), "w": w})
			rings.append(ring)
		for ti in rings.size() - 1:
			var r0: Array = rings[ti]
			var r1: Array = rings[ti + 1]
			for j in sides:
				var j2 := (j + 1) % sides
				tri(s, r0[j], r0[j2], r1[j2])
				tri(s, r0[j], r1[j2], r1[j])
		if caps:
			var w0 := _w(ba, bb, 0.0)
			var w1 := _w(ba, bb, 0.45 if bb != ba else 0.0)
			var c0 := {"p": a, "n": -dir, "uv": Vector2(0.5, 0.0), "w": w0}
			var c1 := {"p": b, "n": dir, "uv": Vector2(0.5, 1.0), "w": w1}
			var r_top: Array = rings[rings.size() - 1]
			for j in sides:
				var j2 := (j + 1) % sides
				tri(s, c0, rings[0][j], rings[0][j2])
				tri(s, c1, r_top[j], r_top[j2])

	func ball(mat: String, c: Vector3, r: Vector3, b: int, segs := 12, rings := 8, b2 := -1, wb2 := 0.0) -> void:
		var s := tool(mat)
		var grid: Array = []
		for i in rings + 1:
			var ph := -PI * 0.5 + PI * float(i) / rings
			var row: Array = []
			var wb := wb2 * clampf((sin(ph) + 1.0) * 0.5, 0.0, 1.0)
			var w := _w(b, b2 if b2 >= 0 else b, wb)
			for j in segs:
				var th := TAU * float(j) / segs
				var d := Vector3(cos(ph) * cos(th), sin(ph), cos(ph) * sin(th))
				var p := c + Vector3(d.x * r.x, d.y * r.y, d.z * r.z)
				var n := Vector3(d.x / maxf(r.x, 0.001), d.y / maxf(r.y, 0.001), d.z / maxf(r.z, 0.001)).normalized()
				row.append({"p": p, "n": n, "uv": Vector2(float(j) / segs, float(i) / rings), "w": w})
			grid.append(row)
		for i in rings:
			for j in segs:
				var j2 := (j + 1) % segs
				var a: Dictionary = grid[i][j]
				var bq: Dictionary = grid[i][j2]
				var cq: Dictionary = grid[i + 1][j2]
				var dq: Dictionary = grid[i + 1][j]
				if i > 0:
					tri(s, a, bq, cq)
				if i < rings - 1:
					tri(s, a, cq, dq)

	func box(mat: String, c: Vector3, size: Vector3, b: int, rot := Vector3.ZERO) -> void:
		var s := tool(mat)
		var bs := Basis.from_euler(rot)
		var half := size * 0.5
		var w := [[b, 1.0]]
		var pts: Array = []
		for ix in [-1.0, 1.0]:
			for iy in [-1.0, 1.0]:
				for iz in [-1.0, 1.0]:
					pts.append(c + bs * Vector3(ix * half.x, iy * half.y, iz * half.z))
		# index = (ix+1)/2 * 4 + (iy+1)/2 * 2 + (iz+1)/2
		var faces := [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]
		for f in faces:
			var p0: Vector3 = pts[f[0]]
			var p1: Vector3 = pts[f[1]]
			var p2: Vector3 = pts[f[2]]
			var p3: Vector3 = pts[f[3]]
			var n := (p1 - p0).cross(p3 - p0).normalized()
			var mid := (p0 + p1 + p2 + p3) * 0.25
			if n.dot(mid - c) < 0.0:
				n = -n
			var va := {"p": p0, "n": n, "uv": Vector2(0, 0), "w": w}
			var vb := {"p": p1, "n": n, "uv": Vector2(1, 0), "w": w}
			var vc := {"p": p2, "n": n, "uv": Vector2(1, 1), "w": w}
			var vd := {"p": p3, "n": n, "uv": Vector2(0, 1), "w": w}
			tri(s, va, vb, vc)
			tri(s, va, vc, vd)

	func commit(rig: CharRig, matmap: Dictionary) -> void:
		if rig == null or rig.skel == null:
			push_error("CharRig.SkinBuilder.commit: rig or skeleton is null")
			return
		for key in st.keys():
			var s: SurfaceTool = st[key]
			var mesh: ArrayMesh = s.commit()
			if mesh == null or mesh.get_surface_count() == 0:
				continue
			if not matmap.has(key):
				push_error("CharRig.SkinBuilder.commit: missing material for surface %s" % str(key))
				continue
			var mi := MeshInstance3D.new()
			mi.name = "Mesh_" + str(key)
			mi.mesh = mesh
			mi.material_override = matmap[key]
			# Skinned meshes must not cast shadows: Godot 4.4 mobile/forward+
			# crashes on Android when a Skeleton3D mesh is in the shadow pass
			# (godotengine/godot #90459). Keep receiving shadows only.
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			rig.add_child(mi)
			mi.skeleton = mi.get_path_to(rig.skel)


# ------------------------------------------------------------------ skeleton
static func _add_bones(rig: CharRig, defs: Array) -> void:
	var skel := Skeleton3D.new()
	skel.name = "Skeleton3D"
	rig.add_child(skel)
	rig.skel = skel
	for d in defs:
		var idx := skel.add_bone(str(d[0]))
		rig.bone[str(d[0])] = idx
		rig.rest[str(d[0])] = d[2]
	for d in defs:
		var idx: int = rig.bone[str(d[0])]
		if str(d[1]) != "":
			skel.set_bone_parent(idx, int(rig.bone[str(d[1])]))
		skel.set_bone_rest(idx, Transform3D(Basis(), d[2]))
	skel.reset_bone_poses()


func attach(bone_name: String, offset := Vector3.ZERO) -> BoneAttachment3D:
	var a := BoneAttachment3D.new()
	a.bone_name = bone_name
	skel.add_child(a)
	a.position = offset
	return a


# ------------------------------------------------------------------ posing
func apply(pose: Dictionary) -> void:
	for k in _prev:
		if k == "_root":
			skel.set_bone_pose_position(int(bone[root_bone]), rest[root_bone])
		elif bone.has(k):
			skel.set_bone_pose_rotation(int(bone[k]), Quaternion.IDENTITY)
	_prev = pose.keys()
	for k in pose:
		var v: Vector3 = pose[k]
		if k == "_root":
			skel.set_bone_pose_position(int(bone[root_bone]), rest[root_bone] + v)
		elif bone.has(k):
			skel.set_bone_pose_rotation(int(bone[k]), Quaternion.from_euler(v))


static func mix3(a: Dictionary, b: Dictionary, c: Dictionary, wa: float, wb: float, wc: float) -> Dictionary:
	var out := {}
	var keys := {}
	for d in [a, b, c]:
		for k in d:
			keys[k] = true
	for k in keys:
		var va: Vector3 = a.get(k, Vector3.ZERO)
		var vb: Vector3 = b.get(k, Vector3.ZERO)
		var vc: Vector3 = c.get(k, Vector3.ZERO)
		out[k] = va * wa + vb * wb + vc * wc
	return out


static func add_pose(p: Dictionary, k: String, v: Vector3, w := 1.0) -> void:
	var cur: Vector3 = p.get(k, Vector3.ZERO)
	p[k] = cur * (1.0 - w) + v * w


# ---------------------------------------------------------- humanoid poses
func loco_humanoid(sw: float, t: float) -> Dictionary:
	var wi := clampf(1.0 - sw / 0.30, 0.0, 1.0)
	var wr := clampf((sw - 0.55) / 0.70, 0.0, 1.0)
	var ww := maxf(0.0, 1.0 - wi - wr)
	var tot := wi + ww + wr
	if tot <= 0.0:
		wi = 1.0
		tot = 1.0
	return mix3(_h_idle(t), _h_walk(t), _h_run(t), wi / tot, ww / tot, wr / tot)


func _h_idle(t: float) -> Dictionary:
	var br := sin(t * 1.4)
	var look := sin(t * 0.45)
	return {
		"thigh_l": Vector3(0, 0, 0.02), "thigh_r": Vector3(0, 0, -0.02),
		"shin_l": Vector3(-0.04, 0, 0), "shin_r": Vector3(-0.04, 0, 0),
		"foot_l": Vector3(0, 0, 0), "foot_r": Vector3(0, 0, 0),
		"upperarm_l": Vector3(0.05 + br * 0.02, 0, 0.11 + br * 0.015),
		"upperarm_r": Vector3(0.05 + br * 0.02, 0, -0.11 - br * 0.015),
		"forearm_l": Vector3(0.18, 0, 0), "forearm_r": Vector3(0.24, 0, 0),
		"hand_l": Vector3(0.05, 0, 0), "hand_r": Vector3(0.05, 0, 0),
		"spine": Vector3(0.03 + br * 0.015, 0, 0),
		"chest": Vector3(0.02 + br * 0.02, sin(t * 0.6) * 0.05, 0),
		"head": Vector3(-0.02, look * 0.14, 0),
		"cape": Vector3(0.06 + br * 0.02, 0, 0),
		"_root": Vector3(0, br * 0.006, 0),
	}


func _h_walk(t: float) -> Dictionary:
	var s := sin(t)
	var c := cos(t)
	return {
		"thigh_l": Vector3(s * 0.42, 0, 0.02), "thigh_r": Vector3(-s * 0.42, 0, -0.02),
		"shin_l": Vector3(-maxf(0.0, -sin(t + 0.7)) * 0.62 - 0.06, 0, 0),
		"shin_r": Vector3(-maxf(0.0, -sin(t + PI + 0.7)) * 0.62 - 0.06, 0, 0),
		"foot_l": Vector3(0.10 * s, 0, 0), "foot_r": Vector3(-0.10 * s, 0, 0),
		"upperarm_l": Vector3(-s * 0.36 + 0.05, 0, 0.09),
		"upperarm_r": Vector3(s * 0.36 + 0.05, 0, -0.09),
		"forearm_l": Vector3(0.32 + 0.18 * maxf(0.0, -s), 0, 0),
		"forearm_r": Vector3(0.34 + 0.18 * maxf(0.0, s), 0, 0),
		"hand_l": Vector3(0.05, 0, 0), "hand_r": Vector3(0.05, 0, 0),
		"spine": Vector3(0.06, s * 0.06, 0),
		"chest": Vector3(0.02, -s * 0.10, 0),
		"head": Vector3(-0.03, s * 0.04, 0),
		"cape": Vector3(0.16 + absf(s) * 0.05, 0, 0),
		"_root": Vector3(0, absf(c) * 0.025 - 0.012, 0),
	}


func _h_run(t: float) -> Dictionary:
	var s := sin(t)
	var c := cos(t)
	return {
		"thigh_l": Vector3(s * 0.78 + 0.16, 0, 0.02), "thigh_r": Vector3(-s * 0.78 + 0.16, 0, -0.02),
		"shin_l": Vector3(-maxf(0.0, -sin(t + 0.65)) * 1.20 - 0.20, 0, 0),
		"shin_r": Vector3(-maxf(0.0, -sin(t + PI + 0.65)) * 1.20 - 0.20, 0, 0),
		"foot_l": Vector3(0.22 * s, 0, 0), "foot_r": Vector3(-0.22 * s, 0, 0),
		"upperarm_l": Vector3(-s * 0.70 + 0.10, 0, 0.13),
		"upperarm_r": Vector3(s * 0.70 + 0.10, 0, -0.13),
		"forearm_l": Vector3(0.95 + 0.25 * maxf(0.0, -s), 0, 0),
		"forearm_r": Vector3(0.95 + 0.25 * maxf(0.0, s), 0, 0),
		"hand_l": Vector3(0.05, 0, 0), "hand_r": Vector3(0.05, 0, 0),
		"spine": Vector3(0.18, s * 0.10, 0),
		"chest": Vector3(0.06, -s * 0.16, 0),
		"head": Vector3(-0.12, 0, 0),
		"cape": Vector3(0.42 + absf(s) * 0.08, 0, 0),
		"_root": Vector3(0, absf(s) * 0.055 - 0.035, 0),
	}


# --------------------------------------------------------- quadruped poses
func loco_quadruped(sw: float, t: float) -> Dictionary:
	var wi := clampf(1.0 - sw / 0.28, 0.0, 1.0)
	var wr := clampf((sw - 0.55) / 0.70, 0.0, 1.0)
	var ww := maxf(0.0, 1.0 - wi - wr)
	var tot := wi + ww + wr
	if tot <= 0.0:
		wi = 1.0
		tot = 1.0
	return mix3(_q_idle(t), _q_walk(t), _q_run(t), wi / tot, ww / tot, wr / tot)


func _q_idle(t: float) -> Dictionary:
	var br := sin(t * 1.1)
	var look := sin(t * 0.5)
	return {
		"neck": Vector3(-0.12 + br * 0.02, look * 0.12, 0),
		"head": Vector3(-0.20 + sin(t * 0.8) * 0.10, look * 0.16, 0),
		"tail1": Vector3(0.10, sin(t * 1.8) * 0.28, 0),
		"tail2": Vector3(0.08, sin(t * 1.8 + 0.7) * 0.32, 0),
		"upper_fl": Vector3(0, 0, 0.02), "upper_fr": Vector3(0, 0, -0.02),
		"upper_hl": Vector3(-0.05, 0, 0.02), "upper_hr": Vector3(-0.05, 0, -0.02),
		"lower_fl": Vector3(-0.04, 0, 0), "lower_fr": Vector3(-0.04, 0, 0),
		"lower_hl": Vector3(0.08, 0, 0), "lower_hr": Vector3(0.08, 0, 0),
		"_root": Vector3(0, br * 0.008, 0),
	}


func _q_walk(t: float) -> Dictionary:
	var amp := 0.40
	var s := sin(t)
	return {
		"upper_fl": Vector3(s * amp, 0, 0.02), "upper_hr": Vector3(s * amp, 0, 0.02),
		"upper_fr": Vector3(-s * amp, 0, -0.02), "upper_hl": Vector3(-s * amp, 0, -0.02),
		"lower_fl": Vector3(-maxf(0.0, -sin(t + 0.6)) * 0.58 - 0.08, 0, 0),
		"lower_hr": Vector3(-maxf(0.0, -sin(t + 0.6)) * 0.58 + 0.04, 0, 0),
		"lower_fr": Vector3(-maxf(0.0, sin(t + 0.6)) * 0.58 - 0.08, 0, 0),
		"lower_hl": Vector3(-maxf(0.0, sin(t + 0.6)) * 0.58 + 0.04, 0, 0),
		"neck": Vector3(0.04 + sin(t * 2.0) * 0.04, sin(t) * 0.05, 0),
		"head": Vector3(-0.06 - sin(t * 2.0) * 0.05, 0, 0),
		"tail1": Vector3(0.16, sin(t * 1.4) * 0.22, 0),
		"tail2": Vector3(0.06, sin(t * 1.4 + 0.7) * 0.26, 0),
		"_root": Vector3(0, absf(cos(t)) * 0.022 - 0.01, 0),
	}


func _q_run(t: float) -> Dictionary:
	var amp := 0.78
	var s := sin(t)
	return {
		"upper_fl": Vector3(s * amp + 0.10, 0, 0.02), "upper_hr": Vector3(s * amp - 0.10, 0, 0.02),
		"upper_fr": Vector3(-s * amp + 0.10, 0, -0.02), "upper_hl": Vector3(-s * amp - 0.10, 0, -0.02),
		"lower_fl": Vector3(-maxf(0.0, -sin(t + 0.55)) * 1.05 - 0.12, 0, 0),
		"lower_hr": Vector3(-maxf(0.0, -sin(t + 0.55)) * 1.05 + 0.08, 0, 0),
		"lower_fr": Vector3(-maxf(0.0, sin(t + 0.55)) * 1.05 - 0.12, 0, 0),
		"lower_hl": Vector3(-maxf(0.0, sin(t + 0.55)) * 1.05 + 0.08, 0, 0),
		"neck": Vector3(0.22 + sin(t * 2.0) * 0.05, 0, 0),
		"head": Vector3(-0.16, 0, 0),
		"tail1": Vector3(0.45, sin(t * 2.0) * 0.10, 0),
		"tail2": Vector3(0.20, sin(t * 2.0 + 0.6) * 0.12, 0),
		"_root": Vector3(0, absf(s) * 0.06 - 0.02, 0),
	}
