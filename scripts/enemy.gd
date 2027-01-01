extends CharacterBody3D
class_name Enemy

enum Kind { GLOOMLING, WOLF, WRAITH, SENTINEL }
var kind: Kind = Kind.GLOOMLING
var hp: float = 20.0
var max_hp: float = 20.0
var speed: float = 2.4
var damage: float = 6.0
var state: String = "idle"
var target: Node3D = null
var anim_t: float = 0.0
var rig: CharRig = null
var simple: Node3D = null  # fallback simple model
var aggro_range := 14.0
var attack_range := 1.4
var attack_cooldown := 0.0
var dead := false
var drop_coin := 5
var drop_xp := 1
var wander_dir := Vector3.ZERO
var wander_timer := 0.0
var knockback := Vector3.ZERO
var health_bar: ProgressBar = null
var _rig_ok := true

func _ready() -> void:
	add_to_group("enemy")
	_build()

func _build() -> void:
	match kind:
		Kind.GLOOMLING:
			max_hp = 18.0; speed = 2.6; damage = 5.0; drop_coin = 4; drop_xp = 1
			_build_gloomling_rig()
		Kind.WOLF:
			max_hp = 32.0; speed = 3.4; damage = 9.0; drop_coin = 8; drop_xp = 2
			_build_wolf_rig()
		Kind.WRAITH:
			max_hp = 44.0; speed = 2.2; damage = 14.0; drop_coin = 12; drop_xp = 3
			_build_wraith_rig()
		Kind.SENTINEL:
			max_hp = 70.0; speed = 1.6; damage = 18.0; drop_coin = 20; drop_xp = 5
			_build_sentinel_rig()
	hp = max_hp
	_build_health_bar()

func _build_gloomling_rig() -> void:
	var r := CharRig.new()
	var ok := _try_rig(r, _gloomling_bones, _gloomling_build)
	if ok:
		rig = r
	else:
		push_error("Enemy: gloomling rig failed, falling back to simple model")
		_rig_ok = false
		_build_gloomling_simple()

func _build_wolf_rig() -> void:
	var r := CharRig.new()
	var ok := _try_rig(r, _wolf_bones, _wolf_build)
	if ok:
		rig = r
	else:
		push_error("Enemy: wolf rig failed, falling back to simple model")
		_rig_ok = false
		_build_wolf_simple()

func _build_wraith_rig() -> void:
	var r := CharRig.new()
	var ok := _try_rig(r, _wraith_bones, _wraith_build)
	if ok:
		rig = r
	else:
		push_error("Enemy: wraith rig failed, falling back to simple model")
		_rig_ok = false
		_build_wraith_simple()

func _build_sentinel_rig() -> void:
	var r := CharRig.new()
	var ok := _try_rig(r, _sentinel_bones, _sentinel_build)
	if ok:
		rig = r
	else:
		push_error("Enemy: sentinel rig failed, falling back to simple model")
		_rig_ok = false
		_build_sentinel_simple()

func _try_rig(r: CharRig, bones: Array, builder: Callable) -> bool:
	# Wrap rig construction so a single failure cannot kill the game.
	var ok := true
	var err := ""
	if r == null:
		return false
	# Add bones first.
	CharRig._add_bones(r, bones)
	if r.skel == null or r.bone.is_empty():
		return false
	# Build mesh surfaces.
	var sb := CharRig.SkinBuilder.new()
	builder.call(r, sb)
	# Validate: at least one surface committed.
	# commit() adds MeshInstance3D children; if none, treat as failure.
	sb.commit(r, {})
	# Re-apply materials by re-running commit with matmap? commit already added meshes.
	# Actually commit needs matmap; rerun would duplicate. Instead we commit here with matmap.
	# The above commit(r,{}) added meshes without materials; remove them and redo properly.
	for c in r.get_children():
		if c is MeshInstance3D:
			r.remove_child(c)
			c.queue_free()
	# Now commit with materials.
	var matmap := _materials_for_kind()
	sb.commit(r, matmap)
	# Validate at least one mesh instance.
	var mesh_count := 0
	for c in r.get_children():
		if c is MeshInstance3D:
			mesh_count += 1
	if mesh_count == 0:
		return false
	add_child(r)
	rig = r
	return true

func _materials_for_kind() -> Dictionary:
	var m := {}
	var leather := StandardMaterial3D.new(); leather.albedo_color = Color(0.18, 0.12, 0.10)
	var cloth := StandardMaterial3D.new(); cloth.albedo_color = Color(0.30, 0.24, 0.20)
	var skin := StandardMaterial3D.new(); skin.albedo_color = Color(0.55, 0.38, 0.28)
	var metal := StandardMaterial3D.new(); metal.albedo_color = Color(0.55, 0.52, 0.48); metal.metallic = 0.8
	var bone_mat := StandardMaterial3D.new(); bone_mat.albedo_color = Color(0.85, 0.80, 0.70)
	m["leather"] = leather; m["cloth"] = cloth; m["skin"] = skin; m["metal"] = metal; m["bone"] = bone_mat
	return m

# ---------------- fallback simple models (v1.1.1 style) ----------------
func _build_gloomling_simple() -> void:
	simple = Node3D.new(); add_child(simple)
	var m := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.4; sm.height = 0.8; m.mesh = sm
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.25, 0.55, 0.25); m.material_override = mat
	simple.add_child(m); m.position.y = 0.4

func _build_wolf_simple() -> void:
	simple = Node3D.new(); add_child(simple)
	var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(1.2, 0.7, 0.5); m.mesh = bm
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.35, 0.30, 0.25); m.material_override = mat
	simple.add_child(m); m.position.y = 0.4

func _build_wraith_simple() -> void:
	simple = Node3D.new(); add_child(simple)
	var m := MeshInstance3D.new(); var cm := CapsuleMesh.new(); cm.radius = 0.35; cm.height = 1.6; m.mesh = cm
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.45, 0.30, 0.65); m.material_override = mat
	simple.add_child(m); m.position.y = 0.8

func _build_sentinel_simple() -> void:
	simple = Node3D.new(); add_child(simple)
	var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(1.0, 1.6, 0.6); m.mesh = bm
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.55, 0.50, 0.45); m.material_override = mat
	simple.add_child(m); m.position.y = 0.8

# ---------------- bone defs ----------------
var _gloomling_bones := [
	["hips", "", Vector3(0, 0.6, 0)],
	["spine", "hips", Vector3(0, 0.85, 0)],
	["chest", "spine", Vector3(0, 1.15, 0)],
	["neck", "chest", Vector3(0, 1.32, 0)],
	["head", "neck", Vector3(0, 1.42, 0)],
	["thigh_l", "hips", Vector3(-0.15, 0.55, 0)], ["shin_l", "thigh_l", Vector3(-0.15, 0.25, 0)], ["foot_l", "shin_l", Vector3(-0.15, 0.05, 0.06)],
	["thigh_r", "hips", Vector3(0.15, 0.55, 0)], ["shin_r", "thigh_r", Vector3(0.15, 0.25, 0)], ["foot_r", "shin_r", Vector3(0.15, 0.05, 0.06)],
	["upperarm_l", "chest", Vector3(-0.30, 1.10, 0)], ["forearm_l", "upperarm_l", Vector3(-0.55, 1.05, 0)], ["hand_l", "forearm_l", Vector3(-0.72, 1.02, 0)],
	["upperarm_r", "chest", Vector3(0.30, 1.10, 0)], ["forearm_r", "upperarm_r", Vector3(0.55, 1.05, 0)], ["hand_r", "forearm_r", Vector3(0.72, 1.02, 0)],
	["cape", "chest", Vector3(0, 1.05, -0.18)],
]

var _wolf_bones := [
	["hips", "", Vector3(0, 0.55, 0)],
	["spine", "hips", Vector3(0, 0.65, 0)], ["chest", "spine", Vector3(0, 0.75, 0)],
	["neck", "chest", Vector3(0, 0.85, 0.35)], ["head", "neck", Vector3(0, 0.95, 0.60)],
	["upper_fl", "chest", Vector3(-0.25, 0.55, 0.45)], ["lower_fl", "upper_fl", Vector3(-0.25, 0.25, 0.45)],
	["upper_fr", "chest", Vector3(0.25, 0.55, 0.45)], ["lower_fr", "upper_fr", Vector3(0.25, 0.25, 0.45)],
	["upper_hl", "hips", Vector3(-0.25, 0.55, -0.45)], ["lower_hl", "upper_hl", Vector3(-0.25, 0.25, -0.45)],
	["upper_hr", "hips", Vector3(0.25, 0.55, -0.45)], ["lower_hr", "upper_hr", Vector3(0.25, 0.25, -0.45)],
	["tail1", "hips", Vector3(0, 0.62, -0.55)], ["tail2", "tail1", Vector3(0, 0.62, -0.85)],
]

var _wraith_bones := [
	["hips", "", Vector3(0, 0.7, 0)],
	["spine", "hips", Vector3(0, 1.0, 0)], ["chest", "spine", Vector3(0, 1.35, 0)],
	["neck", "chest", Vector3(0, 1.55, 0)], ["head", "neck", Vector3(0, 1.70, 0)],
	["thigh_l", "hips", Vector3(-0.22, 0.6, 0)], ["shin_l", "thigh_l", Vector3(-0.22, 0.3, 0)], ["foot_l", "shin_l", Vector3(-0.22, 0.05, 0.05)],
	["thigh_r", "hips", Vector3(0.22, 0.6, 0)], ["shin_r", "thigh_r", Vector3(0.22, 0.3, 0)], ["foot_r", "shin_r", Vector3(0.22, 0.05, 0.05)],
	["upperarm_l", "chest", Vector3(-0.40, 1.30, 0)], ["forearm_l", "upperarm_l", Vector3(-0.62, 1.25, 0)], ["hand_l", "forearm_l", Vector3(-0.80, 1.20, 0)],
	["upperarm_r", "chest", Vector3(0.40, 1.30, 0)], ["forearm_r", "upperarm_r", Vector3(0.62, 1.25, 0)], ["hand_r", "forearm_r", Vector3(0.80, 1.20, 0)],
	["cape", "chest", Vector3(0, 1.25, -0.25)],
]

var _sentinel_bones := [
	["hips", "", Vector3(0, 0.8, 0)],
	["spine", "hips", Vector3(0, 1.1, 0)], ["chest", "spine", Vector3(0, 1.5, 0)],
	["neck", "chest", Vector3(0, 1.75, 0)], ["head", "neck", Vector3(0, 1.95, 0)],
	["thigh_l", "hips", Vector3(-0.28, 0.7, 0)], ["shin_l", "thigh_l", Vector3(-0.28, 0.35, 0)], ["foot_l", "shin_l", Vector3(-0.28, 0.05, 0.08)],
	["thigh_r", "hips", Vector3(0.28, 0.7, 0)], ["shin_r", "thigh_r", Vector3(0.28, 0.35, 0)], ["foot_r", "shin_r", Vector3(0.28, 0.05, 0.08)],
	["upperarm_l", "chest", Vector3(-0.45, 1.45, 0)], ["forearm_l", "upperarm_l", Vector3(-0.70, 1.40, 0)], ["hand_l", "forearm_l", Vector3(-0.90, 1.35, 0)],
	["upperarm_r", "chest", Vector3(0.45, 1.45, 0)], ["forearm_r", "upperarm_r", Vector3(0.70, 1.40, 0)], ["hand_r", "forearm_r", Vector3(0.90, 1.35, 0)],
]

# ---------------- builders ----------------
func _gloomling_build(r: CharRig, sb: CharRig.SkinBuilder) -> void:
	var b := r.bone
	# body
	sb.tube("skin", Vector3(0, 0.55, 0), Vector3(0, 1.0, 0), 0.22, 0.20, b["hips"], b["spine"], 0.5)
	sb.ball("skin", Vector3(0, 1.25, 0), Vector3(0.26, 0.28, 0.26), b["head"], 12, 8)
	# legs
	sb.tube("skin", Vector3(-0.15, 0.55, 0), Vector3(-0.15, 0.25, 0), 0.10, 0.09, b["thigh_l"], b["shin_l"], 0.6)
	sb.tube("skin", Vector3(-0.15, 0.25, 0), Vector3(-0.15, 0.05, 0.06), 0.09, 0.06, b["shin_l"], b["foot_l"], 0.5)
	sb.tube("skin", Vector3(0.15, 0.55, 0), Vector3(0.15, 0.25, 0), 0.10, 0.09, b["thigh_r"], b["shin_r"], 0.6)
	sb.tube("skin", Vector3(0.15, 0.25, 0), Vector3(0.15, 0.05, 0.06), 0.09, 0.06, b["shin_r"], b["foot_r"], 0.5)
	# arms
	sb.tube("skin", Vector3(-0.30, 1.10, 0), Vector3(-0.55, 1.05, 0), 0.07, 0.06, b["upperarm_l"], b["forearm_l"], 0.6)
	sb.tube("skin", Vector3(-0.55, 1.05, 0), Vector3(-0.72, 1.02, 0), 0.06, 0.05, b["forearm_l"], b["hand_l"], 0.5)
	sb.tube("skin", Vector3(0.30, 1.10, 0), Vector3(0.55, 1.05, 0), 0.07, 0.06, b["upperarm_r"], b["forearm_r"], 0.6)
	sb.tube("skin", Vector3(0.55, 1.05, 0), Vector3(0.72, 1.02, 0), 0.06, 0.05, b["forearm_r"], b["hand_r"], 0.5)
	# cape
	sb.box("cloth", Vector3(0, 1.0, -0.22), Vector3(0.45, 0.55, 0.06), b["cape"], Vector3(0.15, 0, 0))

func _wolf_build(r: CharRig, sb: CharRig.SkinBuilder) -> void:
	var b := r.bone
	sb.tube("skin", Vector3(0, 0.55, 0), Vector3(0, 0.75, 0), 0.22, 0.20, b["spine"], b["chest"], 0.5)
	sb.ball("skin", Vector3(0, 0.95, 0.60), Vector3(0.22, 0.20, 0.28), b["head"], 12, 8)
	sb.tube("skin", Vector3(0, 0.65, -0.05), Vector3(0, 0.62, -0.70), 0.10, 0.04, b["hips"], b["tail2"], 0.8)
	# legs
	for side in [-1.0, 1.0]:
		var sx := side
		var upper := "upper_fl" if side < 0 else "upper_fr"
		var lower := "lower_fl" if side < 0 else "lower_fr"
		var hx := 0.25 * side
		sb.tube("skin", Vector3(hx, 0.55, 0.45), Vector3(hx, 0.25, 0.45), 0.09, 0.08, b[upper], b[lower], 0.6)
		# hind
		var upperh := "upper_hl" if side < 0 else "upper_hr"
		var lowerh := "lower_hl" if side < 0 else "lower_hr"
		sb.tube("skin", Vector3(hx, 0.55, -0.45), Vector3(hx, 0.25, -0.45), 0.09, 0.08, b[upperh], b[lowerh], 0.6)

func _wraith_build(r: CharRig, sb: CharRig.SkinBuilder) -> void:
	var b := r.bone
	sb.tube("cloth", Vector3(0, 0.7, 0), Vector3(0, 1.35, 0), 0.28, 0.22, b["hips"], b["chest"], 0.7)
	sb.ball("skin", Vector3(0, 1.70, 0), Vector3(0.22, 0.24, 0.22), b["head"], 12, 8)
	# arms long
	sb.tube("cloth", Vector3(-0.40, 1.30, 0), Vector3(-0.80, 1.20, 0), 0.10, 0.06, b["upperarm_l"], b["hand_l"], 0.9)
	sb.tube("cloth", Vector3(0.40, 1.30, 0), Vector3(0.80, 1.20, 0), 0.10, 0.06, b["upperarm_r"], b["hand_r"], 0.9)
	# cape
	sb.box("cloth", Vector3(0, 1.25, -0.30), Vector3(0.62, 0.70, 0.08), b["cape"], Vector3(0.20, 0, 0))
	# legs ghostly
	sb.tube("cloth", Vector3(-0.22, 0.6, 0), Vector3(-0.22, 0.05, 0.05), 0.12, 0.08, b["thigh_l"], b["foot_l"], 0.9)
	sb.tube("cloth", Vector3(0.22, 0.6, 0), Vector3(0.22, 0.05, 0.05), 0.12, 0.08, b["thigh_r"], b["foot_r"], 0.9)

func _sentinel_build(r: CharRig, sb: CharRig.SkinBuilder) -> void:
	var b := r.bone
	# heavy body
	sb.tube("metal", Vector3(0, 0.8, 0), Vector3(0, 1.5, 0), 0.34, 0.30, b["hips"], b["chest"], 0.6)
	sb.ball("metal", Vector3(0, 1.95, 0), Vector3(0.24, 0.26, 0.24), b["head"], 12, 8)
	# pauldrons
	sb.ball("metal", Vector3(-0.45, 1.55, 0), Vector3(0.18, 0.12, 0.20), b["upperarm_l"], 10, 6)
	sb.ball("metal", Vector3(0.45, 1.55, 0), Vector3(0.18, 0.12, 0.20), b["upperarm_r"], 10, 6)
	# arms
	sb.tube("metal", Vector3(-0.45, 1.45, 0), Vector3(-0.70, 1.40, 0), 0.12, 0.10, b["upperarm_l"], b["forearm_l"], 0.6)
	sb.tube("metal", Vector3(-0.70, 1.40, 0), Vector3(-0.90, 1.35, 0), 0.10, 0.08, b["forearm_l"], b["hand_l"], 0.5)
	sb.tube("metal", Vector3(0.45, 1.45, 0), Vector3(0.70, 1.40, 0), 0.12, 0.10, b["upperarm_r"], b["forearm_r"], 0.6)
	sb.tube("metal", Vector3(0.70, 1.40, 0), Vector3(0.90, 1.35, 0), 0.10, 0.08, b["forearm_r"], b["hand_r"], 0.5)
	# legs
	sb.tube("metal", Vector3(-0.28, 0.7, 0), Vector3(-0.28, 0.35, 0), 0.13, 0.12, b["thigh_l"], b["shin_l"], 0.6)
	sb.tube("metal", Vector3(-0.28, 0.35, 0), Vector3(-0.28, 0.05, 0.08), 0.12, 0.09, b["shin_l"], b["foot_l"], 0.5)
	sb.tube("metal", Vector3(0.28, 0.7, 0), Vector3(0.28, 0.35, 0), 0.13, 0.12, b["thigh_r"], b["shin_r"], 0.6)
	sb.tube("metal", Vector3(0.28, 0.35, 0), Vector3(0.28, 0.05, 0.08), 0.12, 0.09, b["shin_r"], b["foot_r"], 0.5)

# ---------------- ai / movement ----------------
func _physics_process(delta: float) -> void:
	if dead:
		return
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	anim_t += delta
	# target acquisition
	if target == null or not is_instance_valid(target):
		var players := get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			target = players[0]
	if target != null and is_instance_valid(target):
		var d := global_position.distance_to(target.global_position)
		if d < aggro_range:
			state = "chase"
		else:
			state = "wander"
	else:
		state = "wander"
	var vel := Vector3.ZERO
	match state:
		"chase":
			var dir := (target.global_position - global_position)
			dir.y = 0
			if dir.length() > 0.1:
				dir = dir.normalized()
				vel = dir * speed
				look_at(target.global_position, Vector3.UP)
			if global_position.distance_to(target.global_position) < attack_range and attack_cooldown <= 0.0:
				attack_cooldown = 1.2
				if target.has_method("take_damage"):
					target.take_damage(damage)
		"wander":
			wander_timer -= delta
			if wander_timer <= 0.0:
				wander_timer = randf_range(2.0, 4.0)
				wander_dir = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
			vel = wander_dir * speed * 0.4
			if wander_dir.length() > 0.1:
				look_at(global_position + wander_dir, Vector3.UP)
	velocity = vel + knockback
	knockback = knockback.lerp(Vector3.ZERO, delta * 6.0)
	move_and_slide()
	# animation drive
	var sw := velocity.length() / maxf(speed, 0.001)
	if rig != null and is_instance_valid(rig):
		var pose := rig.loco_humanoid(sw, anim_t * 2.0)
		if kind == Kind.WOLF:
			pose = rig.loco_quadruped(sw, anim_t * 2.0)
		rig.apply(pose)
	# health bar follow
	if health_bar != null:
		health_bar.global_position = global_position + Vector3(0, 2.0, 0)

func take_damage(amount: float) -> void:
	if dead:
		return
	hp -= amount
	if health_bar:
		health_bar.value = hp
	if hp <= 0:
		dead = true
		if is_in_group("enemy"):
			remove_from_group("enemy")
		queue_free()

func _build_health_bar() -> void:
	health_bar = ProgressBar.new()
	health_bar.max_value = max_hp
	health_bar.value = max_hp
	health_bar.size = Vector2(60, 8)
	# make it a 3D label via SubViewport not needed; keep simple billboard
	add_child(health_bar)