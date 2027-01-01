extends CharacterBody3D
class_name Player

var hp: float = 100.0
var max_hp: float = 100.0
var speed: float = 4.0
var coins: int = 0
var xp: int = 0
var level: int = 1
var inventory: Array = []
var weapon: String = "sword"
var rig: CharRig = null
var simple: Node3D = null
var lantern: Node3D = null
var sword: Node3D = null
var trail: Node3D = null
var anim_t: float = 0.0
var input_dir := Vector3.ZERO
var is_attacking := false
var attack_timer := 0.0
var attack_cooldown := 0.35
var camera: Camera3D = null
var health_bar: ProgressBar = null
var _rig_ok := true

func _ready() -> void:
	add_to_group("player")
	_build()
	_setup_camera()

func _build() -> void:
	var r := CharRig.new()
	var ok := _try_rig(r)
	if ok:
		rig = r
	else:
		push_error("Player: rig failed, falling back to simple model")
		_rig_ok = false
		_build_simple()
	_build_health_bar()

func _try_rig(r: CharRig) -> bool:
	if r == null:
		return false
	var bones := [
		["hips", "", Vector3(0, 0.85, 0)],
		["spine", "hips", Vector3(0, 1.10, 0)],
		["chest", "spine", Vector3(0, 1.40, 0)],
		["neck", "chest", Vector3(0, 1.60, 0)],
		["head", "neck", Vector3(0, 1.72, 0)],
		["thigh_l", "hips", Vector3(-0.18, 0.80, 0)], ["shin_l", "thigh_l", Vector3(-0.18, 0.40, 0)], ["foot_l", "shin_l", Vector3(-0.18, 0.05, 0.08)],
		["thigh_r", "hips", Vector3(0.18, 0.80, 0)], ["shin_r", "thigh_r", Vector3(0.18, 0.40, 0)], ["foot_r", "shin_r", Vector3(0.18, 0.05, 0.08)],
		["upperarm_l", "chest", Vector3(-0.32, 1.35, 0)], ["forearm_l", "upperarm_l", Vector3(-0.58, 1.30, 0)], ["hand_l", "forearm_l", Vector3(-0.76, 1.28, 0)],
		["upperarm_r", "chest", Vector3(0.32, 1.35, 0)], ["forearm_r", "upperarm_r", Vector3(0.58, 1.30, 0)], ["hand_r", "forearm_r", Vector3(0.76, 1.28, 0)],
		["cape", "chest", Vector3(0, 1.30, -0.20)],
	]
	CharRig._add_bones(r, bones)
	if r.skel == null or r.bone.is_empty():
		return false
	var sb := CharRig.SkinBuilder.new()
	var b := r.bone
	# body
	sb.tube("skin", Vector3(0, 0.85, 0), Vector3(0, 1.40, 0), 0.24, 0.22, b["hips"], b["chest"], 0.6)
	sb.ball("skin", Vector3(0, 1.72, 0), Vector3(0.24, 0.26, 0.24), b["head"], 12, 8)
	# legs
	sb.tube("skin", Vector3(-0.18, 0.80, 0), Vector3(-0.18, 0.40, 0), 0.11, 0.10, b["thigh_l"], b["shin_l"], 0.6)
	sb.tube("skin", Vector3(-0.18, 0.40, 0), Vector3(-0.18, 0.05, 0.08), 0.10, 0.07, b["shin_l"], b["foot_l"], 0.5)
	sb.tube("skin", Vector3(0.18, 0.80, 0), Vector3(0.18, 0.40, 0), 0.11, 0.10, b["thigh_r"], b["shin_r"], 0.6)
	sb.tube("skin", Vector3(0.18, 0.40, 0), Vector3(0.18, 0.05, 0.08), 0.10, 0.07, b["shin_r"], b["foot_r"], 0.5)
	# arms
	sb.tube("skin", Vector3(-0.32, 1.35, 0), Vector3(-0.58, 1.30, 0), 0.08, 0.07, b["upperarm_l"], b["forearm_l"], 0.6)
	sb.tube("skin", Vector3(-0.58, 1.30, 0), Vector3(-0.76, 1.28, 0), 0.07, 0.06, b["forearm_l"], b["hand_l"], 0.5)
	sb.tube("skin", Vector3(0.32, 1.35, 0), Vector3(0.58, 1.30, 0), 0.08, 0.07, b["upperarm_r"], b["forearm_r"], 0.6)
	sb.tube("skin", Vector3(0.58, 1.30, 0), Vector3(0.76, 1.28, 0), 0.07, 0.06, b["forearm_r"], b["hand_r"], 0.5)
	# cape
	sb.box("cloth", Vector3(0, 1.30, -0.25), Vector3(0.48, 0.62, 0.06), b["cape"], Vector3(0.18, 0, 0))
	# mats
	var skin := StandardMaterial3D.new(); skin.albedo_color = Color(0.78, 0.62, 0.48)
	var cloth := StandardMaterial3D.new(); cloth.albedo_color = Color(0.22, 0.32, 0.55)
	var leather := StandardMaterial3D.new(); leather.albedo_color = Color(0.30, 0.20, 0.12)
	var metal := StandardMaterial3D.new(); metal.albedo_color = Color(0.70, 0.68, 0.62); metal.metallic = 0.9
	var matmap := {"skin": skin, "cloth": cloth, "leather": leather, "metal": metal}
	sb.commit(r, matmap)
	# validate
	var mesh_count := 0
	for c in r.get_children():
		if c is MeshInstance3D:
			mesh_count += 1
	if mesh_count == 0:
		return false
	add_child(r)
	rig = r
	# attachments
	if rig != null:
		lantern = _make_lantern()
		if lantern:
			var a := rig.attach("hand_r", Vector3(0.05, 0, 0))
			a.add_child(lantern)
		sword = _make_sword()
		if sword:
			var a2 := rig.attach("hand_l", Vector3(-0.05, 0, 0))
			a2.add_child(sword)
		trail = _make_trail()
		if trail:
			rig.add_child(trail)
	return true

func _build_simple() -> void:
	simple = Node3D.new(); add_child(simple)
	var m := MeshInstance3D.new(); var cm := CapsuleMesh.new(); cm.radius = 0.4; cm.height = 1.7; m.mesh = cm
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.45, 0.60, 0.85); m.material_override = mat
	simple.add_child(m); m.position.y = 0.85

func _make_lantern() -> Node3D:
	var n := Node3D.new()
	var m := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.08; m.mesh = sm
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(1.0, 0.85, 0.45); mat.emission_enabled = true; mat.emission = Color(1, 0.7, 0.3); mat.emission_energy_multiplier = 2.0
	m.material_override = mat; n.add_child(m)
	var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.8, 0.5); l.omni_range = 8.0; n.add_child(l)
	return n

func _make_sword() -> Node3D:
	var n := Node3D.new()
	var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.06, 0.9, 0.04); m.mesh = bm
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.85, 0.85, 0.90); mat.metallic = 0.9; m.material_override = mat
	n.add_child(m); m.position.y = 0.45
	return n

func _make_trail() -> Node3D:
	var n := Node3D.new()
	return n

func _setup_camera() -> void:
	camera = Camera3D.new()
	camera.position = Vector3(0, 12, 12)
	camera.look_at(Vector3.ZERO, Vector3.UP)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 14.0
	add_child(camera)
	# follow handled in _physics_process

func _physics_process(delta: float) -> void:
	input_dir = Vector3.ZERO
	var d := Vector2.ZERO
	if Input.is_action_pressed("move_forward"): d.y -= 1
	if Input.is_action_pressed("move_back"): d.y += 1
	if Input.is_action_pressed("move_left"): d.x -= 1
	if Input.is_action_pressed("move_right"): d.x += 1
	if d.length() > 0:
		d = d.normalized()
	input_dir = Vector3(d.x, 0, d.y)
	var vel := input_dir * speed
	if is_attacking:
		attack_timer -= delta
		if attack_timer <= 0:
			is_attacking = false
	velocity = vel
	move_and_slide()
	# camera follow
	if camera:
		camera.global_position = global_position + Vector3(0, 12, 12)
		camera.look_at(global_position, Vector3.UP)
	anim_t += delta
	var sw := velocity.length() / maxf(speed, 0.001)
	if rig != null and is_instance_valid(rig):
		var pose := rig.loco_humanoid(sw, anim_t * 2.0)
		rig.apply(pose)
	if lantern != null and is_instance_valid(lantern) and rig != null:
		# subtle flicker
		pass

func take_damage(amount: float) -> void:
	hp -= amount
	if health_bar:
		health_bar.value = hp
	if hp <= 0:
		get_tree().change_scene_to_file("res://scenes/main.tscn")

func _build_health_bar() -> void:
	health_bar = ProgressBar.new()
	health_bar.max_value = max_hp
	health_bar.value = max_hp
	health_bar.size = Vector2(80, 10)
	add_child(health_bar)