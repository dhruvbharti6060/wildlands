class_name Wildlife
extends Node3D
## Wildlife: deer and rabbit with skinned rigs.

var kind := ""
var hp := 10.0
var dead := false
var dead_t := 0.0
var world: World
var rig: CharRig
var body: Node3D
var vel := Vector3.ZERO
var facing := 0.0
var anim_phase := 0.0
var spawn_t := 0.0


func _ready() -> void:
	world = Game.world
	_build()


func _build() -> void:
	var cfg: Dictionary = CharModels.quad_cfg(kind)
	var built: CharRig = CharModels.build_quadruped(cfg)
	if built != null and built.skel != null:
		rig = built
	else:
		push_error("Wildlife %s: skinned rig failed, using simple body" % kind)
		rig = null
	if rig != null:
		rig.name = "Body"
		add_child(rig)
		body = rig
	else:
		body = Node3D.new()
		body.name = "Body"
		add_child(body)
		var m := Kit.mat(Color(0.5, 0.4, 0.3), 0.7)
		Kit.add_box(body, Vector3(0.6, 0.8, 1.0), Vector3(0, 0.4, 0), m)


func _process(delta: float) -> void:
	if dead:
		dead_t += delta
		if dead_t > 2.0:
			queue_free()
		return
	anim_phase += delta * 2.0
	if rig != null:
		var P := rig.loco_quadruped(clampf(vel.length() / 3.0, 0.0, 1.0), anim_phase)
		rig.apply(P)
	rotation.y = facing


func _spawn_deer(pos: Vector3) -> void:
	# called from main spawner loop
	pass


func _spawn_rabbit(pos: Vector3) -> void:
	pass
