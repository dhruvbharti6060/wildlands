class_name Enemy
extends Node3D
## Enemy: AI, health, combat, model + animation.

signal died(e: Enemy)

var kind := ""
var hp := 40.0
var max_hp := 40.0
var speed := 3.0
var aggro := 14.0
var damage := 10.0
var state := 0
var state_t := 0.0
var player: Player
var world: World
var rig: CharRig
var body: Node3D
var hit_flash := 0.0
var dead := false
var dead_t := 0.0
var spawn_t := 0.0
var spawn_pos := Vector3.ZERO
var anim_phase := 0.0
var anim_speed := 1.0
var attack_cd := 0.0
var attack_range := 1.8
var attack_windup := 0.35
var attack_t := 0.0
var facing := 0.0
var vel := Vector3.ZERO
var grounded := true
var health_bar: Node3D
var health_fill: MeshInstance3D
var health_bg: MeshInstance3D
var health_text: Label3D


func _ready() -> void:
	world = Game.world
	player = Game.player
	_build()
	Kit.add_blob_shadow(self, 1.6, 0.4)
	_build_health_bar()


func _build_health_bar() -> void:
	health_bar = Node3D.new()
	health_bar.name = "HealthBar"
	health_bar.position = Vector3(0, 2.35, 0)
	add_child(health_bar)
	health_bg = MeshInstance3D.new()
	health_bg.mesh = QuadMesh.new()
	health_bg.mesh.size = Vector2(1.3, 0.12)
	health_bg.material_override = Kit.mat(Color(0.15, 0.12, 0.12), 0.9)
	health_bar.add_child(health_bg)
	health_fill = MeshInstance3D.new()
	health_fill.mesh = QuadMesh.new()
	health_fill.mesh.size = Vector2(1.3, 0.12)
	health_fill.material_override = Kit.mat(Color(0.85, 0.25, 0.2), 0.6)
	health_fill.position.z = 0.01
	health_bar.add_child(health_fill)
	health_text = Label3D.new()
	health_text.text = ""
	health_text.font_size = 24
	health_text.position = Vector3(0, 0.18, 0)
	health_bar.add_child(health_text)


func _build() -> void:
	var cfg: Dictionary = CharModels.enemy_cfg(kind)
	var built: CharRig = CharModels.build_enemy(cfg)
	if built != null and built.skel != null:
		rig = built
	else:
		push_error("Enemy %s: skinned rig failed, using simple body" % kind)
		rig = null
	if rig != null:
		rig.name = "Body"
		add_child(rig)
		body = rig
	else:
		body = Node3D.new()
		body.name = "Body"
		add_child(body)
		var m := Kit.mat(Color(0.6, 0.3, 0.3), 0.7)
		Kit.add_box(body, Vector3(0.8, 1.6, 0.8), Vector3(0, 0.8, 0), m)
	# health bar points at body


func _process(delta: float) -> void:
	if dead:
		dead_t += delta
		if dead_t > 1.8:
			queue_free()
		return
	if spawn_t > 0.0:
		spawn_t = maxf(0.0, spawn_t - delta)
		return
	_tick(delta)
	_animate(delta)


func _tick(delta: float) -> void:
	# simple chase AI
	if player == null or not is_instance_valid(player) or not player.alive:
		return
	var to_p := player.position - position
	var dist := to_p.length()
	if dist > aggro:
		vel = Vector3.ZERO
		return
	var dir := to_p
	dir.y = 0
	if dir.length() < 0.1:
		return
	dir = dir.normalized()
	facing = atan2(-dir.x, -dir.z)
	rotation.y = facing
	if dist > attack_range:
		vel = dir * speed
		vel.y = 0
		var nx := position.x + vel.x * delta
		var nz := position.z + vel.z * delta
		position.x = nx
		position.z = nz
		position.y = world.surface_height(position.x, position.z, position.y)
	else:
		vel = Vector3.ZERO
		attack_cd -= delta
		if attack_cd <= 0.0:
			attack_cd = 1.4
			attack_t = attack_windup
			# damage after windup handled in _animate-ish
	if attack_t > 0.0:
		attack_t -= delta
		if attack_t <= 0.0:
			# apply damage
			if (player.position - position).length() <= attack_range + 0.6:
				player.hurt(damage, position)
			attack_t = 0.0
	hit_flash = maxf(0.0, hit_flash - delta * 4.0)


func _animate(delta: float) -> void:
	anim_phase += delta * anim_speed
	if rig == null:
		return
	var sw := clampf(vel.length() / maxf(speed, 0.1), 0.0, 1.0)
	var P := rig.loco_quadruped if false else rig.loco_humanoid(sw, anim_phase) if rig.kind != "quadruped" else rig.loco_quadruped(sw, anim_phase)
	rig.apply(P)


func hurt(amount: float) -> void:
	if dead:
		return
	hp -= amount
	hit_flash = 1.0
	Game.fx.floating_text(position + Vector3(0, 2.0, 0), "-%d" % int(amount), Color(1.0, 0.4, 0.3), 36)
	if health_fill != null:
		var ratio := clampf(hp / max_hp, 0.0, 1.0)
		health_fill.scale.x = ratio
		health_fill.position.x = -(1.0 - ratio) * 0.65
	if hp <= 0.0:
		die()


func die() -> void:
	dead = true
	dead_t = 0.0
	Game.stats["kills"] = int(Game.stats.get("kills", 0)) + 1
	Game.audio.play_sfx("sfx_enemy_die", -2.0)
	died.emit(self)
	Game.changed.emit()
