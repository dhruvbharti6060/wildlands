class_name CharRig
extends Node3D
## Jointed, rigid character rigs. Each body part is its own MeshInstance3D
## parented to a Node3D joint. Locomotion poses blend idle, walk and run.

var mats: Dictionary = {}
var bone: Dictionary = {}
var rest: Dictionary = {}
var root_bone := "hips"
var kind := ""
var _prev: Array = []
var glow: Node3D = null


# ------------------------------------------------------------------ joints
static func _add_bones(rig: CharRig, defs: Array) -> void:
	for d in defs:
		var j := Node3D.new()
		j.name = str(d[0])
		rig.bone[str(d[0])] = j
		rig.rest[str(d[0])] = d[2]
	for d in defs:
		var j: Node3D = rig.bone[str(d[0])]
		var parent_name := str(d[1])
		if parent_name != "":
			var parent: Node3D = rig.bone[parent_name]
			parent.add_child(j)
			j.position = (d[2] as Vector3) - (rig.rest[parent_name] as Vector3)
		else:
			rig.add_child(j)
			j.position = d[2]


func attach(bone_name: String, offset := Vector3.ZERO) -> Node3D:
	var a := Node3D.new()
	bone[bone_name].add_child(a)
	a.position = offset
	return a


# ------------------------------------------------------------------ posing
func apply(pose: Dictionary) -> void:
	for k in _prev:
		if k == "_root":
			bone[root_bone].position = rest[root_bone]
		elif bone.has(k):
			bone[k].rotation = Vector3.ZERO
	_prev = pose.keys()
	for k in pose:
		var v: Vector3 = pose[k]
		if k == "_root":
			bone[root_bone].position = rest[root_bone] + v
		elif bone.has(k):
			bone[k].rotation = v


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


# ------------------------------------------------------------------ rigid builder
class SkinBuilder:
	var rig: CharRig

	func _init(p_rig: CharRig) -> void:
		rig = p_rig

	func _node(j) -> Node3D:
		if j is Node3D:
			return j
		if j is String and rig.bone.has(j):
			return rig.bone[j]
		return rig

	func _rest(j) -> Vector3:
		if j is String and rig.rest.has(j):
			return rig.rest[j]
		if j is Node3D:
			for k in rig.bone:
				if rig.bone[k] == j:
					return rig.rest[k]
		return Vector3.ZERO

	func tube(mat: String, a: Vector3, b: Vector3, ra: float, rb: float, ba, bb, blend := 0.3, sides := 10, squeeze := 1.0, caps := true) -> void:
		var parent: Node3D = _node(ba)
		var parent_rest: Vector3 = _rest(ba)
		var axis := b - a
		var h := axis.length()
		if h < 0.0001:
			return
		var dir := axis / h
		var mid := (a + b) * 0.5
		var mi := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = ra
		mesh.bottom_radius = rb
		mesh.height = h
		mesh.radial_segments = sides
		mi.mesh = mesh
		mi.material_override = rig.mats.get(mat, null)
		mi.position = mid - parent_rest
		var basis := Basis()
		basis.y = dir
		var x := dir.cross(Vector3.UP)
		if x.length() < 0.001:
			x = dir.cross(Vector3.RIGHT)
		x = x.normalized()
		basis.x = x
		basis.z = x.cross(dir).normalized()
		mi.basis = basis
		if squeeze != 1.0:
			mi.scale = Vector3(squeeze, 1.0, squeeze)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)

	func ball(mat: String, c: Vector3, r: Vector3, b, segs := 12, rings := 8, b2 := -1, wb2 := 0.0) -> void:
		var parent: Node3D = _node(b)
		var parent_rest: Vector3 = _rest(b)
		var mi := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 1.0
		mesh.height = 2.0
		mesh.radial_segments = segs
		mesh.rings = rings
		mi.mesh = mesh
		mi.material_override = rig.mats.get(mat, null)
		mi.position = c - parent_rest
		mi.scale = r
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)

	func box(mat: String, c: Vector3, size: Vector3, b, rot := Vector3.ZERO) -> void:
		var parent: Node3D = _node(b)
		var parent_rest: Vector3 = _rest(b)
		var mi := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = size
		mi.mesh = mesh
		mi.material_override = rig.mats.get(mat, null)
		mi.position = c - parent_rest
		mi.rotation = rot
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)

	func commit(rig: CharRig, matmap: Dictionary) -> void:
		pass


# ------------------------------------------------------------------ humanoid poses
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
		"hand_l": Vector3(0.10, 0, 0), "hand_r": Vector3(0.10, 0, 0),
		"spine": Vector3(0.18, s * 0.10, 0),
		"chest": Vector3(0.06, -s * 0.16, 0),
		"head": Vector3(-0.12, 0, 0),
		"cape": Vector3(0.42 + absf(s) * 0.08, 0, 0),
		"_root": Vector3(0, absf(s) * 0.055 - 0.035, 0),
	}


# ------------------------------------------------------------------ quadruped poses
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
