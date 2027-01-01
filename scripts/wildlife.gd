class_name Wildlife
extends Node3D

var kind := "deer"
var body: Node3D
var rig: CharRig
var anim_phase := 0.0
var vel := Vector3.ZERO
var home := Vector3.ZERO

func setup(p_kind: String, pos: Vector3) -> void:
	kind = p_kind
	position = pos
	home = pos

func _ready() -> void:
	_build()

func _build() -> void:
	body = Node3D.new()
	body.name = "Body"
	add_child(body)
	if kind == "deer" or kind == "rabbit":
		rig = CharModels.build_quadruped(CharModels.quad_cfg(kind))
	else:
		rig = CharModels.build_quadruped(CharModels.quad_cfg("wolf"))
	if rig == null:
		push_error("Wildlife: %s rig failed, falling back to simple model" % kind)
		_build_simple()
		return
	rig.name = "Rig"
	body.add_child(rig)

func _build_simple() -> void:
	var m := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.25
	cm.height = 1.2
	m.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.6, 0.45, 0.3)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(m)
	m.position.y = 0.6

func _process(delta: float) -> void:
	anim_phase += delta
	if body == null or rig == null:
		return
	var pose := rig.loco_quadruped(0.0, anim_phase)
	rig.apply(pose)
