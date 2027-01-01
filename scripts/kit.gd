class_name Kit
extends RefCounted

static func mat(color: Color, rough := 0.7, rim := 0.0, emis := Color(0,0,0), energy := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.rim_enabled = rim > 0.0
	m.rim = rim
	m.emission_enabled = energy > 0.0
	m.emission = emis
	m.emission_energy_multiplier = energy
	return m

static func pbr_mat(_a, _n, color: Color, rough := 0.7, rim := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.rim_enabled = rim > 0.0
	m.rim = rim
	return m

static func add_blob_shadow(_n, _r, _o): pass
static func add_sphere(_p, _r, _pos, _m, _sc=Vector3.ONE, _segs=12, _rings=8): return Node3D.new()
static func add_capsule(_p, _r, _h, _pos, _m, _rot=Vector3.ZERO, _segs=8): return Node3D.new()
static func add_box(_p, _size, _pos, _m, _rot=Vector3.ZERO): return Node3D.new()
static func add_cyl(_p, _r, _h, _t, _pos, _m, _rot=Vector3.ZERO, _segs=8): return Node3D.new()
static func add_cone(_p, _r, _h, _pos, _m, _rot=Vector3.ZERO, _segs=8): return Node3D.new()
static func _v(_st, _p, _n, _uv, _c): pass
static func mat2(color: Color, rough := 0.7): return mat(color, rough)
