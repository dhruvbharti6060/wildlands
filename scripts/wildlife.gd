extends Node3D
class_name Wildlife

var deer_list: Array = []
var rabbit_list: Array = []

func _ready() -> void:
	pass

func spawn_all() -> void:
	for i in 3:
		_spawn_deer(Vector3(randf_range(-20, 20), 0, randf_range(-20, 20)))
	for i in 5:
		_spawn_rabbit(Vector3(randf_range(-20, 20), 0, randf_range(-20, 20)))

func _spawn_deer(pos: Vector3) -> void:
	var body := CharacterBody3D.new()
	body.position = pos
	add_child(body)
	var r := CharRig.new()
	var ok := _try_deer(r)
	if not ok:
		push_error("Wildlife: deer rig failed, skipping")
		body.queue_free()
		return
	body.add_child(r)
	var rig: CharRig = r
	rig.kind = "deer"
	deer_list.append(body)

func _try_deer(r: CharRig) -> bool:
	if r == null:
		return false
	var bones := [
		["hips", "", Vector3(0, 0.7, 0)],
		["spine", "hips", Vector3(0, 0.85, 0)], ["chest", "spine", Vector3(0, 1.0, 0)],
		["neck", "chest", Vector3(0, 1.15, 0.15)], ["head", "neck", Vector3(0, 1.25, 0.35)],
		["upper_fl", "chest", Vector3(-0.20, 0.65, 0.30)], ["lower_fl", "upper_fl", Vector3(-0.20, 0.30, 0.30)],
		["upper_fr", "chest", Vector3(0.20, 0.65, 0.30)], ["lower_fr", "upper_fr", Vector3(0.20, 0.30, 0.30)],
		["upper_hl", "hips", Vector3(-0.20, 0.65, -0.30)], ["lower_hl", "upper_hl", Vector3(-0.20, 0.30, -0.30)],
		["upper_hr", "hips", Vector3(0.20, 0.65, -0.30)], ["lower_hr", "upper_hr", Vector3(0.20, 0.30, -0.30)],
		["tail1", "hips", Vector3(0, 0.75, -0.45)], ["tail2", "tail1", Vector3(0, 0.75, -0.70)],
	]
	CharRig._add_bones(r, bones)
	if r.skel == null or r.bone.is_empty():
		return false
	var sb := CharRig.SkinBuilder.new()
	var b := r.bone
	sb.tube("skin", Vector3(0, 0.7, 0), Vector3(0, 1.0, 0), 0.22, 0.20, b["hips"], b["chest"], 0.6)
	sb.ball("skin", Vector3(0, 1.25, 0.35), Vector3(0.18, 0.18, 0.22), b["head"], 10, 7)
	for side in [-1.0, 1.0]:
		var hx := 0.20 * side
		var upper := "upper_fl" if side < 0 else "upper_fr"
		var lower := "lower_fl" if side < 0 else "lower_fr"
		sb.tube("skin", Vector3(hx, 0.65, 0.30), Vector3(hx, 0.30, 0.30), 0.08, 0.07, b[upper], b[lower], 0.6)
		var upperh := "upper_hl" if side < 0 else "upper_hr"
		var lowerh := "lower_hl" if side < 0 else "lower_hr"
		sb.tube("skin", Vector3(hx, 0.65, -0.30), Vector3(hx, 0.30, -0.30), 0.08, 0.07, b[upperh], b[lowerh], 0.6)
	sb.tube("skin", Vector3(0, 0.75, -0.45), Vector3(0, 0.75, -0.70), 0.06, 0.03, b["tail1"], b["tail2"], 0.6)
	var skin := StandardMaterial3D.new(); skin.albedo_color = Color(0.62, 0.45, 0.28)
	sb.commit(r, {"skin": skin})
	var mesh_count := 0
	for c in r.get_children():
		if c is MeshInstance3D:
			mesh_count += 1
	if mesh_count == 0:
		return false
	return true

func _spawn_rabbit(pos: Vector3) -> void:
	var body := CharacterBody3D.new()
	body.position = pos
	add_child(body)
	var r := CharRig.new()
	var ok := _try_rabbit(r)
	if not ok:
		push_error("Wildlife: rabbit rig failed, skipping")
		body.queue_free()
		return
	body.add_child(r)
	var rig: CharRig = r
	rig.kind = "rabbit"
	rabbit_list.append(body)

func _try_rabbit(r: CharRig) -> bool:
	if r == null:
		return false
	var bones := [
		["hips", "", Vector3(0, 0.35, 0)],
		["spine", "hips", Vector3(0, 0.45, 0)], ["chest", "spine", Vector3(0, 0.55, 0)],
		["neck", "chest", Vector3(0, 0.62, 0.10)], ["head", "neck", Vector3(0, 0.70, 0.20)],
		["upper_fl", "chest", Vector3(-0.12, 0.30, 0.15)], ["lower_fl", "upper_fl", Vector3(-0.12, 0.12, 0.15)],
		["upper_fr", "chest", Vector3(0.12, 0.30, 0.15)], ["lower_fr", "upper_fr", Vector3(0.12, 0.12, 0.15)],
		["upper_hl", "hips", Vector3(-0.12, 0.30, -0.15)], ["lower_hl", "upper_hl", Vector3(-0.12, 0.12, -0.15)],
		["upper_hr", "hips", Vector3(0.12, 0.30, -0.15)], ["lower_hr", "upper_hr", Vector3(0.12, 0.12, -0.15)],
		["tail1", "hips", Vector3(0, 0.40, -0.22)],
	]
	CharRig._add_bones(r, bones)
	if r.skel == null or r.bone.is_empty():
		return false
	var sb := CharRig.SkinBuilder.new()
	var b := r.bone
	sb.ball("skin", Vector3(0, 0.35, 0), Vector3(0.16, 0.18, 0.20), b["hips"], 10, 7)
	sb.ball("skin", Vector3(0, 0.70, 0.20), Vector3(0.12, 0.12, 0.14), b["head"], 10, 7)
	for side in [-1.0, 1.0]:
		var hx := 0.12 * side
		var upper := "upper_fl" if side < 0 else "upper_fr"
		var lower := "lower_fl" if side < 0 else "lower_fr"
		sb.tube("skin", Vector3(hx, 0.30, 0.15), Vector3(hx, 0.12, 0.15), 0.06, 0.05, b[upper], b[lower], 0.6)
		var upperh := "upper_hl" if side < 0 else "upper_hr"
		var lowerh := "lower_hl" if side < 0 else "lower_hr"
		sb.tube("skin", Vector3(hx, 0.30, -0.15), Vector3(hx, 0.12, -0.15), 0.06, 0.05, b[upperh], b[lowerh], 0.6)
	var skin := StandardMaterial3D.new(); skin.albedo_color = Color(0.75, 0.62, 0.45)
	sb.commit(r, {"skin": skin})
	var mesh_count := 0
	for c in r.get_children():
		if c is MeshInstance3D:
			mesh_count += 1
	if mesh_count == 0:
		return false
	return true

func _process(delta: float) -> void:
	# simple idle animation placeholder
	pass