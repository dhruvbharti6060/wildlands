class_name Player
extends Node3D
## Third-person ranger: custom kinematic controller, animation rig, melee/ember combat.

signal died
signal stats_changed

enum State {NORMAL, ATTACK, ROLL, CLIMB, DEAD}

const RUN_SPEED := 6.1
const SPRINT_SPEED := 9.8
const SWIM_SPEED := 3.1
const GRAVITY := 22.0
const JUMP_V := 7.7
const ROLL_TIME := 0.42
const ATTACK_TIME := 0.40
const ROLL_COST := 20.0
const JUMP_COST := 5.0

# --- stats ---
var hp := 100.0
var stamina := 100.0
var focus := 100.0
var alive := true
var invuln := 0.0
var god_mode := false
var hurt_flash := 0.0
var stamina_delay := 0.0

# --- movement ---
var vel := Vector3.ZERO
var facing := 0.0
var grounded := true
var swimming := false
var wading := false
var move_input := Vector2.ZERO
var sprint_held := false
var sprinting := false
var speed_cur := 0.0
var anim_phase := 0.0
var step_timer := 0.0

# --- camera ---
var cam: Camera3D
var cam_yaw := 0.35
var cam_pitch := 0.30
var cam_dist := 6.8
var cam_pos_smooth := Vector3.ZERO
var cam_target_smooth := Vector3.ZERO
var cam_initialized := false
var cam_override := false
var shake := 0.0
var look_idle := 0.0

# --- actions ---
var state: State = State.NORMAL
var state_t := 0.0
var combo := 0
var combo_window := 0.0
var attack_hit_done := false
var attack_cd := 0.0
var roll_cd := 0.0
var bolt_cd := 0.0
var nova_cd := 0.0
var roll_dir := Vector3.ZERO
var cast_t := 0.0
var climb_points: Array = []
var climb_dur := 1.0
var climb_t := 0.0
var dead_t := 0.0
var interact_lock := false

# --- rig ---
var body: Node3D
var torso: Node3D
var head: Node3D
var arm_l: Node3D
var arm_r: Node3D
var elbow_l: Node3D
var elbow_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var knee_l: Node3D
var knee_r: Node3D
var cloak: Node3D
var lantern: OmniLight3D
var lantern_orb: MeshInstance3D
var sword: Node3D
var trail: MeshInstance3D
var trail_mat: ShaderMaterial
var lantern_on := false
var world: World


func _ready() -> void:
	world = Game.world
	_build_rig()
	Kit.add_blob_shadow(self, 2.1, 0.5)
	cam = Camera3D.new()
	cam.name = "PlayerCamera"
	cam.fov = 62.0
	cam.near = 0.15
	cam.far = 520.0
	get_parent().add_child(cam)
	cam.current = true
	refresh_stats(true)
	Game.changed.connect(_on_game_changed)


func _on_game_changed() -> void:
	pass


func refresh_stats(full: bool) -> void:
	var mh := Game.max_hp()
	if full or hp > mh or hp <= 0.0:
		hp = mh
	hp = minf(hp, mh)
	var ms := Game.max_stamina()
	stamina = ms if full else minf(stamina, ms)
	var mf := Game.max_focus()
	focus = mf if full else minf(focus, mf)
	if alive and hp > 0.0:
		state = State.NORMAL
	stats_changed.emit()


# ------------------------------------------------------------------ rig
func _build_rig() -> void:
	var m_skin := Kit.mat(Color(0.82, 0.60, 0.45), 0.75)
	var m_tunic := Kit.mat(Color(0.20, 0.31, 0.22), 0.88)
	var m_leather := Kit.mat(Color(0.31, 0.20, 0.12), 0.80)
	var m_dark := Kit.mat(Color(0.13, 0.12, 0.11), 0.85)
	var m_cloak := Kit.mat(Color(0.16, 0.24, 0.20), 0.95)
	var m_steel := Kit.mat(Color(0.64, 0.67, 0.72), 0.32, 0.85)
	var m_gold := Kit.mat(Color(0.78, 0.60, 0.28), 0.38, 0.75)
	var m_blade := Kit.mat(Color(0.78, 0.80, 0.86), 0.22, 0.9, Color(1.0, 0.55, 0.2), 0.45)
	var m_cloth := Kit.mat(Color(0.55, 0.14, 0.11), 0.9)

	body = Node3D.new()
	body.name = "Body"
	add_child(body)

	# legs
	leg_l = Node3D.new(); leg_l.position = Vector3(0.165, 0.94, 0); body.add_child(leg_l)
	Kit.add_capsule(leg_l, 0.105, 0.54, Vector3(0, -0.26, 0), m_leather)
	knee_l = Node3D.new(); knee_l.position = Vector3(0, -0.5, 0); leg_l.add_child(knee_l)
	Kit.add_capsule(knee_l, 0.085, 0.5, Vector3(0, -0.24, 0), m_tunic)
	Kit.add_box(knee_l, Vector3(0.2, 0.15, 0.34), Vector3(0, -0.47, -0.045), m_dark)
	Kit.add_box(knee_l, Vector3(0.21, 0.06, 0.36), Vector3(0, -0.54, -0.045), m_dark)
	leg_r = Node3D.new(); leg_r.position = Vector3(-0.165, 0.94, 0); body.add_child(leg_r)
	Kit.add_capsule(leg_r, 0.105, 0.54, Vector3(0, -0.26, 0), m_leather)
	knee_r = Node3D.new(); knee_r.position = Vector3(0, -0.5, 0); leg_r.add_child(knee_r)
	Kit.add_capsule(knee_r, 0.085, 0.5, Vector3(0, -0.24, 0), m_tunic)
	Kit.add_box(knee_r, Vector3(0.2, 0.15, 0.34), Vector3(0, -0.47, -0.045), m_dark)
	Kit.add_box(knee_r, Vector3(0.21, 0.06, 0.36), Vector3(0, -0.54, -0.045), m_dark)

	# torso
	torso = Node3D.new(); torso.position = Vector3(0, 0.98, 0); body.add_child(torso)
	var chest := Kit.add_capsule(torso, 0.25, 0.64, Vector3(0, 0.3, 0), m_tunic)
	chest.scale = Vector3(1.12, 1.0, 0.84)
	Kit.add_box(torso, Vector3(0.4, 0.32, 0.1), Vector3(0, 0.36, -0.19), m_steel)
	Kit.add_box(torso, Vector3(0.44, 0.07, 0.12), Vector3(0, 0.52, -0.17), m_gold)
	Kit.add_cyl(torso, 0.27, 0.27, 0.1, Vector3(0, 0.06, 0), m_leather, Vector3.ZERO, 12)
	Kit.add_box(torso, Vector3(0.11, 0.1, 0.05), Vector3(0, 0.06, -0.26), m_gold)
	Kit.add_sphere(torso, 0.135, Vector3(0.32, 0.5, 0), m_leather, Vector3(1.0, 0.85, 1.0))
	Kit.add_sphere(torso, 0.135, Vector3(-0.32, 0.5, 0), m_leather, Vector3(1.0, 0.85, 1.0))
	# backpack + bedroll
	Kit.add_box(torso, Vector3(0.36, 0.42, 0.2), Vector3(0, 0.32, 0.27), m_leather)
	Kit.add_box(torso, Vector3(0.3, 0.12, 0.06), Vector3(0, 0.42, 0.38), m_dark)
	Kit.add_cyl(torso, 0.075, 0.075, 0.46, Vector3(0, 0.6, 0.28), m_cloth, Vector3(0, 0, 90), 10)
	# belt lantern
	lantern_orb = Kit.add_sphere(torso, 0.07, Vector3(-0.3, 0.06, 0.02), Kit.mat(Color(1.0, 0.8, 0.45), 0.3, 0.0, Color(1.0, 0.68, 0.32), 2.2), Vector3.ONE, 10, 6)
	lantern = OmniLight3D.new()
	lantern.position = Vector3(-0.3, 0.1, 0.02)
	lantern.light_color = Color(1.0, 0.70, 0.40)
	lantern.light_energy = 0.0
	lantern.omni_range = 10.0
	lantern.omni_attenuation = 1.3
	lantern.shadow_enabled = false
	torso.add_child(lantern)

	# head
	head = Node3D.new(); head.position = Vector3(0, 0.62, 0); torso.add_child(head)
	Kit.add_cyl(head, 0.065, 0.075, 0.1, Vector3(0, 0.0, 0), m_skin, Vector3.ZERO, 8)
	Kit.add_sphere(head, 0.17, Vector3(0, 0.17, -0.01), m_skin, Vector3(0.92, 1.02, 0.95))
	# hood
	var hood := Kit.add_sphere(head, 0.2, Vector3(0, 0.2, 0.045), m_tunic, Vector3(0.98, 1.02, 0.95), 14, 8)
	hood.name = "Hood"
	Kit.add_sphere(head, 0.195, Vector3(0, 0.235, 0.09), m_cloak, Vector3(1.05, 0.72, 0.95), 12, 6)
	# hair fringe / scarf
	Kit.add_cyl(head, 0.14, 0.16, 0.09, Vector3(0, 0.015, 0), m_cloth, Vector3.ZERO, 10)
	Kit.add_box(head, Vector3(0.08, 0.03, 0.03), Vector3(0.06, 0.175, -0.165), m_dark)
	Kit.add_box(head, Vector3(0.08, 0.03, 0.03), Vector3(-0.06, 0.175, -0.165), m_dark)

	# arms
	arm_l = Node3D.new(); arm_l.position = Vector3(0.34, 0.5, 0); torso.add_child(arm_l)
	Kit.add_capsule(arm_l, 0.078, 0.42, Vector3(0, -0.2, 0), m_tunic)
	elbow_l = Node3D.new(); elbow_l.position = Vector3(0, -0.4, 0); arm_l.add_child(elbow_l)
	Kit.add_capsule(elbow_l, 0.068, 0.4, Vector3(0, -0.19, 0), m_leather)
	Kit.add_sphere(elbow_l, 0.072, Vector3(0, -0.4, 0), m_dark)
	arm_r = Node3D.new(); arm_r.position = Vector3(-0.34, 0.5, 0); torso.add_child(arm_r)
	Kit.add_capsule(arm_r, 0.078, 0.42, Vector3(0, -0.2, 0), m_tunic)
	elbow_r = Node3D.new(); elbow_r.position = Vector3(0, -0.4, 0); arm_r.add_child(elbow_r)
	Kit.add_capsule(elbow_r, 0.068, 0.4, Vector3(0, -0.19, 0), m_leather)
	Kit.add_sphere(elbow_r, 0.072, Vector3(0, -0.4, 0), m_dark)

	# sword in right hand
	sword = Node3D.new()
	sword.position = Vector3(0, -0.42, 0)
	elbow_r.add_child(sword)
	Kit.add_cyl(sword, 0.022, 0.022, 0.22, Vector3(0, 0, 0), m_leather, Vector3(90, 0, 0), 8)
	Kit.add_box(sword, Vector3(0.24, 0.055, 0.055), Vector3(0, 0, -0.1), m_gold)
	Kit.add_box(sword, Vector3(0.055, 0.028, 1.0), Vector3(0, 0, -0.64), m_blade)
	Kit.add_box(sword, Vector3(0.03, 0.028, 0.16), Vector3(0, 0, -1.17), m_blade)

	# cloak
	cloak = Node3D.new(); cloak.position = Vector3(0, 0.56, 0.2); torso.add_child(cloak)
	var c1 := Kit.add_box(cloak, Vector3(0.56, 0.62, 0.035), Vector3(0, -0.28, 0.06), m_cloak)
	c1.rotation_degrees.x = -6.0
	var c2 := Kit.add_box(cloak, Vector3(0.6, 0.5, 0.035), Vector3(0, -0.82, 0.115), m_cloak)
	c2.rotation_degrees.x = -10.0
	c2.name = "CloakLower"

	# sword trail
	trail_mat = ShaderMaterial.new()
	trail_mat.shader = load("res://shaders/trail.gdshader")
	trail_mat.set_shader_parameter("opacity", 0.0)
	trail = MeshInstance3D.new()
	trail.mesh = _trail_mesh()
	trail.material_override = trail_mat
	trail.position = Vector3(0, 1.25, 0)
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trail.visible = false
	add_child(trail)


func _trail_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 14
	var a0 := -1.35
	var a1 := 1.05
	var r_in := 0.9
	var r_out := 2.25
	for i in segs:
		var t0 := float(i) / segs
		var t1 := float(i + 1) / segs
		var ang0 := lerpf(a0, a1, t0)
		var ang1 := lerpf(a0, a1, t1)
		# forward is -Z, sweep from right (+X) to left (-X)
		var d0 := Vector3(-sin(ang0), 0, -cos(ang0))
		var d1 := Vector3(-sin(ang1), 0, -cos(ang1))
		var p0i := d0 * r_in
		var p0o := d0 * r_out
		var p1i := d1 * r_in
		var p1o := d1 * r_out
		var n := Vector3.UP
		var c := Color(1, 1, 1, 1)
		Kit._v(st, p0i, n, Vector2(t0, 0.0), c)
		Kit._v(st, p0o, n, Vector2(t0, 1.0), c)
		Kit._v(st, p1o, n, Vector2(t1, 1.0), c)
		Kit._v(st, p0i, n, Vector2(t0, 0.0), c)
		Kit._v(st, p1o, n, Vector2(t1, 1.0), c)
		Kit._v(st, p1i, n, Vector2(t1, 0.0), c)
	return st.commit()


# ----------------------------------------------------------------- input
func set_move(v: Vector2) -> void:
	move_input = v.limit_length(1.0)


func add_cam_look(dx: float, dy: float) -> void:
	var sens: float = 0.0052 * float(Game.settings["sens"])
	cam_yaw -= dx * sens
	cam_pitch = clampf(cam_pitch + dy * sens, 0.05, 1.15)
	look_idle = 0.0


func set_sprint(b: bool) -> void:
	sprint_held = b


func press_jump() -> void:
	if state != State.NORMAL or not alive:
		return
	if swimming:
		return
	if grounded and stamina >= JUMP_COST:
		vel.y = JUMP_V
		grounded = false
		stamina -= JUMP_COST
		stamina_delay = 0.5
		Game.audio.play_sfx("sfx_jump", -4.0)


func press_roll() -> void:
	if state != State.NORMAL or not alive or roll_cd > 0.0 or stamina < ROLL_COST:
		return
	var wish := _wish_dir()
	roll_dir = wish if wish.length() > 0.1 else _forward()
	state = State.ROLL
	state_t = 0.0
	roll_cd = 0.7
	stamina -= ROLL_COST
	stamina_delay = 0.5
	invuln = maxf(invuln, 0.38)
	Game.audio.play_sfx("sfx_roll", -5.0)


func press_attack() -> void:
	if not alive or state == State.ROLL or state == State.CLIMB or attack_cd > 0.0:
		return
	if swimming:
		return
	if state == State.ATTACK and state_t < ATTACK_TIME * 0.55:
		return
	if combo_window > 0.0:
		combo = (combo + 1) % 3
	else:
		combo = 0
	state = State.ATTACK
	state_t = 0.0
	attack_hit_done = false
	attack_cd = ATTACK_TIME * 0.92
	combo_window = 0.0
	# soft aim: face nearest enemy in front, else wish direction
	var aim := _wish_dir()
	if aim.length() < 0.1:
		aim = _forward()
	var tgt = Game.main.find_target(position + Vector3(0, 1.0, 0), aim, 9.0, 1.25)
	if tgt != null:
		var d: Vector3 = tgt.position - position
		aim = Vector3(d.x, 0, d.z).normalized()
	if aim.length() > 0.1:
		facing = atan2(-aim.x, -aim.z)
	Game.audio.play_sfx("sfx_swing%d" % (combo % 2 + 1), -3.0, 0.95 + 0.1 * combo)


func press_bolt() -> void:
	if not alive or state == State.ROLL or state == State.CLIMB or bolt_cd > 0.0:
		return
	if focus < 15.0:
		Game.toast.emit("Not enough focus", "warn")
		return
	focus -= 15.0
	bolt_cd = 0.45
	cast_t = 0.32
	var dir := _aim_dir()
	var origin := position + Vector3(0, 1.35, 0) + dir * 0.9 + _right() * 0.25
	if absf(dir.y) > 0.6:
		dir.y *= 0.55
		dir = dir.normalized()
	Game.audio.play_sfx("sfx_bolt", -3.0)
	Game.main.spawn_bolt(origin, dir, Game.attack_power() * 1.75 + 6.0, true)


func press_nova() -> void:
	if not alive or state == State.ROLL or state == State.CLIMB or nova_cd > 0.0:
		return
	if focus < 35.0:
		Game.toast.emit("Not enough focus", "warn")
		return
	focus -= 35.0
	nova_cd = 1.6
	cast_t = 0.4
	state_t = 0.0
	Game.audio.play_sfx("sfx_nova", -1.0)
	Game.fx.explosion(position + Vector3(0, 0.3, 0), 6.0, Color(1.0, 0.52, 0.2))
	Game.fx.shockwave(position, 6.0, Color(1.0, 0.7, 0.35))
	Game.main.player_nova(position, 6.2, Game.attack_power() * 2.1 + 8.0)
	add_shake(0.5)


func press_heal() -> void:
	if not alive or state == State.ROLL or state == State.CLIMB:
		return
	if Game.tonic_count <= 0:
		Game.toast.emit("No Ember Tonics left. Refill at a campfire.", "warn")
		return
	if hp >= Game.max_hp() - 0.5:
		return
	Game.tonic_count -= 1
	hp = minf(Game.max_hp(), hp + Game.max_hp() * 0.55)
	cast_t = 0.4
	Game.audio.play_sfx("sfx_heal", -2.0)
	Game.fx.burst(position + Vector3(0, 1.0, 0), "spark", Color(0.55, 1.0, 0.55), 18, 3.0, 0.8, 0.16)
	Game.fx.floating_text(position + Vector3(0, 2.2, 0), "+%d" % int(Game.max_hp() * 0.55), Color(0.6, 1.0, 0.65), 40)
	Game.changed.emit()


func start_climb(points: Array, duration: float) -> void:
	if state == State.CLIMB or not alive:
		return
	climb_points = points
	climb_dur = duration
	climb_t = 0.0
	state = State.CLIMB
	state_t = 0.0
	vel = Vector3.ZERO
	Game.audio.play_sfx("sfx_roll", -6.0, 0.7)


func add_shake(v: float) -> void:
	shake = minf(shake + v, 1.0)


func hurt(amount: float, from_pos: Vector3) -> void:
	if not alive or invuln > 0.0 or god_mode or state == State.CLIMB:
		return
	if state == State.ROLL:
		return
	hp -= amount
	invuln = 0.75
	hurt_flash = 1.0
	add_shake(0.45)
	var d := position - from_pos
	d.y = 0
	if d.length() > 0.01:
		vel += d.normalized() * 5.0
	Game.audio.play_sfx("sfx_player_hurt", -1.0)
	Game.fx.floating_text(position + Vector3(0, 2.1, 0), "-%d" % int(amount), Color(1.0, 0.35, 0.3), 42)
	Game.fx.burst(position + Vector3(0, 1.2, 0), "spark", Color(1.0, 0.3, 0.25), 10, 4.0, 0.4, 0.13)
	Game.changed.emit()
	if hp <= 0.0:
		die()


func die() -> void:
	hp = 0.0
	alive = false
	state = State.DEAD
	dead_t = 0.0
	Game.stats["deaths"] = int(Game.stats.get("deaths", 0)) + 1
	Game.audio.play_sfx("sfx_enemy_die", 0.0, 0.7)
	died.emit()
	Game.changed.emit()


func respawn(pos: Vector3) -> void:
	position = pos
	vel = Vector3.ZERO
	alive = true
	state = State.NORMAL
	state_t = 0.0
	invuln = 2.0
	combo_window = 0.0
	Game.tonic_count = maxi(Game.tonic_count, 2)
	refresh_stats(true)
	cam_initialized = false
	Game.changed.emit()


# ---------------------------------------------------------------- helpers
func _forward() -> Vector3:
	return Vector3(-sin(facing), 0, -cos(facing))


func _wish_dir() -> Vector3:
	var f := Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
	var r := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
	var w := r * move_input.x + f * move_input.y
	if w.length() > 1.0:
		w = w.normalized()
	return w


func _right() -> Vector3:
	return Vector3(cos(facing), 0, -sin(facing))


func _aim_dir() -> Vector3:
	# camera forward flattened + slight auto aim
	var f := Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
	var tgt = Game.main.find_target(position + Vector3(0, 1.2, 0), f, 22.0, 0.5)
	if tgt != null:
		var d: Vector3 = (tgt.position + Vector3(0, 1.0, 0)) - (position + Vector3(0, 1.35, 0) + f * 0.9)
		if d.length() > 0.5:
			return d.normalized()
	return f


# ---------------------------------------------------------------- process
func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_tick_timers(dt)
	if state == State.CLIMB:
		_process_climb(dt)
	else:
		_process_movement(dt)
	_update_camera(dt)
	_animate(dt)
	Game.audio.set_ambience("water", 0.0)
	_water_sounds(dt)


func _tick_timers(dt: float) -> void:
	invuln = maxf(0.0, invuln - dt)
	hurt_flash = maxf(0.0, hurt_flash - dt * 2.5)
	attack_cd = maxf(0.0, attack_cd - dt)
	roll_cd = maxf(0.0, roll_cd - dt)
	bolt_cd = maxf(0.0, bolt_cd - dt)
	nova_cd = maxf(0.0, nova_cd - dt)
	cast_t = maxf(0.0, cast_t - dt)
	combo_window = maxf(0.0, combo_window - dt)
	shake = maxf(0.0, shake - dt * 2.8)
	state_t += dt
	# stamina / focus regen
	if alive:
		stamina_delay = maxf(0.0, stamina_delay - dt)
		if not sprinting and stamina_delay <= 0.0:
			stamina = minf(Game.max_stamina(), stamina + 21.0 * dt)
		if not swimming or true:
			focus = minf(Game.max_focus(), focus + 5.5 * dt)
	# state exits
	if state == State.ATTACK and state_t >= ATTACK_TIME:
		state = State.NORMAL
		state_t = 0.0
		combo_window = 0.7
	elif state == State.ROLL and state_t >= ROLL_TIME:
		state = State.NORMAL
		state_t = 0.0
	elif state == State.DEAD:
		dead_t += dt


func _process_climb(dt: float) -> void:
	climb_t += dt / climb_dur
	var k := clampf(climb_t, 0.0, 1.0)
	var n := climb_points.size() - 1
	if n <= 0:
		state = State.NORMAL
		return
	var fk := k * float(n)
	var i := mini(int(fk), n - 1)
	var p: Vector3 = (climb_points[i] as Vector3).lerp(climb_points[i + 1], fk - float(i))
	position = p
	# face the wall (toward the next point)
	var nxt: Vector3 = climb_points[mini(i + 1, n)]
	var d := nxt - position
	d.y = 0
	if d.length() > 0.2:
		facing = atan2(-d.x, -d.z)
	if k >= 1.0:
		state = State.NORMAL
		state_t = 0.0
		grounded = true
		vel = Vector3.ZERO
		Game.main.on_climb_finished()


func _process_movement(dt: float) -> void:
	if state == State.DEAD:
		vel.x = 0.0
		vel.z = 0.0
		if not grounded:
			vel.y -= GRAVITY * dt
			position.y += vel.y * dt
			var gh := world.height(position.x, position.z)
			if position.y <= gh:
				position.y = gh
				vel.y = 0.0
				grounded = true
		return

	var h_here := world.surface_height(position.x, position.z, position.y)
	var depth := maxf(0.0, World.WATER - h_here)
	swimming = h_here < World.WATER - 0.95
	wading = depth > 0.25 and not swimming

	var wish := _wish_dir()
	var speed_target := RUN_SPEED
	sprinting = false
	if state == State.ROLL:
		wish = roll_dir
		speed_target = 12.8
		# steer roll slightly
		if _wish_dir().length() > 0.2 and state_t < ROLL_TIME * 0.5:
			roll_dir = _wish_dir()
			wish = roll_dir
	elif state == State.ATTACK:
		speed_target = 1.6
	else:
		if swimming:
			speed_target = SWIM_SPEED
		elif wading:
			speed_target = RUN_SPEED * 0.74
		if sprint_held and not swimming and move_input.length() > 0.25 and stamina > 1.0:
			sprinting = true
			speed_target = SPRINT_SPEED * (0.82 if wading else 1.0)
			stamina -= 12.5 * dt
			stamina_delay = 0.55
			if stamina <= 0.0:
				stamina = 0.0
				sprinting = false

	# horizontal velocity with acceleration
	var target_v := wish * speed_target
	var accel := 42.0 if grounded else 16.0
	if swimming:
		accel = 14.0
	if state == State.ROLL:
		accel = 90.0
	vel.x = move_toward(vel.x, target_v.x, accel * dt)
	vel.z = move_toward(vel.z, target_v.z, accel * dt)

	# facing
	if (state != State.ATTACK) and wish.length() > 0.12 and state != State.ROLL:
		var target_face := atan2(-wish.x, -wish.z)
		facing = lerp_angle(facing, target_face, clampf(dt * 11.0, 0.0, 1.0))

	# vertical
	var gh := world.surface_height(position.x, position.z, position.y)
	var ground_y := gh
	if swimming:
		ground_y = World.WATER - 0.86
		grounded = false
		vel.y = 0.0
		var bob := sin(Time.get_ticks_msec() * 0.002) * 0.04
		position.y = lerpf(position.y, ground_y + bob, clampf(dt * 6.0, 0.0, 1.0))
	else:
		vel.y -= GRAVITY * dt
		position.y += vel.y * dt
		if position.y <= ground_y:
			if not grounded and vel.y < -6.0:
				Game.audio.play_sfx("sfx_land", -3.0, 0.9)
				Game.fx.burst(position + Vector3(0, 0.1, 0), "smoke", Color(0.5, 0.45, 0.38), 6, 1.2, 0.6, 0.5)
			position.y = ground_y
			vel.y = 0.0
			grounded = true
		else:
			grounded = false

	# horizontal move
	var nx := position.x + vel.x * dt
	var nz := position.z + vel.z * dt
	var p2 := world.resolve_colliders(Vector2(nx, nz), 0.42, position.y)
	var np := Vector3(p2.x, position.y, p2.y)
	np = world.clamp_to_world(np, 221.0)
	position.x = np.x
	position.z = np.z
	var moved := Vector2(vel.x, vel.z).length() * dt
	speed_cur = Vector2(vel.x, vel.z).length()

	# footsteps
	if grounded and speed_cur > 1.2 and state != State.ROLL:
		step_timer -= dt * (speed_cur / RUN_SPEED)
		if step_timer <= 0.0:
			step_timer = 0.36
			Game.audio.play_sfx("sfx_step%d" % (randi() % 3 + 1), -9.0 if not sprinting else -6.0, randf_range(0.9, 1.1))

	# attack hit frame
	if state == State.ATTACK and not attack_hit_done and state_t >= 0.14:
		attack_hit_done = true
		_do_melee_hit()

	# trail fade
	if trail != null:
		var op := 0.0
		if state == State.ATTACK and state_t > 0.1 and state_t < 0.3:
			op = 0.85 * sin(clampf((state_t - 0.1) / 0.2, 0.0, 1.0) * PI)
		trail_mat.set_shader_parameter("opacity", op)
		trail.visible = op > 0.01
		trail.rotation.y = (0.6 if combo == 0 else (-0.6 if combo == 1 else 0.0))


func _do_melee_hit() -> void:
	var mult: float = [1.0, 1.05, 1.45][combo]
	var dmg := Game.attack_power() * mult
	var hits: int = Game.main.player_melee(position, _forward(), 3.1, 1.45, dmg, combo == 2)
	if hits > 0:
		add_shake(0.22 if combo < 2 else 0.4)
	else:
		Game.fx.slash(position + _forward() * 1.6 + Vector3(0, 1.1, 0))


func _water_sounds(_dt: float) -> void:
	pass


# ---------------------------------------------------------------- camera
func _update_camera(dt: float) -> void:
	if cam == null or cam_override:
		return
	look_idle += dt
	# gentle auto-align behind the player when running and not dragging
	if look_idle > 1.6 and speed_cur > 3.0 and state == State.NORMAL:
		var mv := _wish_dir()
		if mv.length() > 0.2:
			var want := atan2(-mv.x, -mv.z)
			# camera yaw that looks along mv: forward = (-sin(yaw), -cos(yaw))
			cam_yaw = lerp_angle(cam_yaw, want, clampf(dt * 0.9, 0.0, 1.0))
	var target := position + Vector3(0, 1.62, 0)
	if not cam_initialized:
		cam_target_smooth = target
		cam_pos_smooth = target + Vector3(sin(cam_yaw) * cos(cam_pitch), sin(cam_pitch), cos(cam_yaw) * cos(cam_pitch)) * cam_dist
		cam_initialized = true
	cam_target_smooth = cam_target_smooth.lerp(target, clampf(dt * 12.0, 0.0, 1.0))
	var off := Vector3(sin(cam_yaw) * cos(cam_pitch), sin(cam_pitch), cos(cam_yaw) * cos(cam_pitch)) * cam_dist
	var desired := cam_target_smooth + off
	# keep camera above terrain along the boom
	for k in 4:
		var t := float(k + 1) / 4.0
		var sp := cam_target_smooth.lerp(desired, t)
		var gh := world.height(sp.x, sp.z) + 0.75
		if sp.y < gh:
			desired.y = maxf(desired.y, gh + (desired.y - sp.y) + 0.4)
	var gh2 := world.height(desired.x, desired.z) + 0.7
	if desired.y < gh2:
		desired.y = gh2
	cam_pos_smooth = cam_pos_smooth.lerp(desired, clampf(dt * 10.0, 0.0, 1.0))
	var final_pos := cam_pos_smooth
	if shake > 0.0:
		final_pos += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.11 * shake
	cam.global_position = final_pos
	cam.look_at(cam_target_smooth + Vector3(0, 0.35, 0), Vector3.UP)


# ---------------------------------------------------------------- animation
func _animate(dt: float) -> void:
	if body == null:
		return
	var sw := clampf(speed_cur / RUN_SPEED, 0.0, 1.6)
	if grounded and speed_cur > 0.4:
		anim_phase += dt * (6.2 + 3.6 * sw) * (0.55 + 0.45 * sw)
	else:
		anim_phase += dt * 1.2

	var hip_l := 0.0
	var hip_r := 0.0
	var knee_lx := 0.0
	var knee_rx := 0.0
	var arm_lx := 0.12
	var arm_rx := -0.25
	var elb_l := -0.25
	var elb_r := -0.55
	var torso_rx := 0.06 * sw
	var torso_ry := 0.0
	var body_y := 0.0
	var body_rx := 0.0
	var arm_lz := 0.0
	var arm_rz := 0.0
	var head_rx := 0.0

	if state == State.DEAD:
		body_rx = -1.35
		body_y = -0.55
	elif state == State.CLIMB:
		var cp := Time.get_ticks_msec() * 0.008
		arm_lx = -2.55 + sin(cp) * 0.45
		arm_rx = -2.55 - sin(cp) * 0.45
		elb_l = -0.7
		elb_r = -0.7
		hip_l = 0.6 + sin(cp) * 0.4
		hip_r = 0.6 - sin(cp) * 0.4
		knee_lx = -0.9
		knee_rx = -0.9
		torso_rx = 0.15
	elif swimming:
		arm_lx = -1.6 + sin(anim_phase * 2.2) * 0.9
		arm_rx = -1.6 - sin(anim_phase * 2.2) * 0.9
		arm_lz = 0.4
		arm_rz = -0.4
		body_rx = 0.85
		body_y = 0.15
		hip_l = 0.25 + sin(anim_phase * 2.0) * 0.2
		hip_r = 0.25 - sin(anim_phase * 2.0) * 0.2
		knee_lx = -0.3
		knee_rx = -0.3
	elif state == State.ROLL:
		var k := clampf(state_t / ROLL_TIME, 0.0, 1.0)
		body_rx = k * TAU
		body_y = 0.55 - 0.15 * sin(k * PI)
		hip_l = 1.5
		hip_r = 1.5
		knee_lx = -2.0
		knee_rx = -2.0
		arm_lx = -1.2
		arm_rx = -1.2
		elb_l = -1.4
		elb_r = -1.4
	elif state == State.ATTACK:
		var k2 := clampf(state_t / ATTACK_TIME, 0.0, 1.0)
		var wind := clampf(k2 / 0.3, 0.0, 1.0)
		var strike := clampf((k2 - 0.3) / 0.25, 0.0, 1.0)
		var rec := clampf((k2 - 0.65) / 0.35, 0.0, 1.0)
		var e_w := wind * wind * (3.0 - 2.0 * wind)
		var e_s := strike * strike * (3.0 - 2.0 * strike)
		var e_r := rec * rec * (3.0 - 2.0 * rec)
		if combo == 0:
			# right-to-left horizontal slash
			torso_ry = lerpf(lerpf(0.0, 0.85, e_w), -0.75, e_s)
			arm_rx = lerpf(lerpf(-0.25, -1.35, e_w), -1.25, e_s)
			arm_rz = lerpf(lerpf(0.0, -1.15, e_w), -0.2, e_s) + e_r * 0.0
			elb_r = -0.35
			arm_lx = 0.5
			arm_lz = 0.3
			body_rx = 0.12 * e_s
		elif combo == 1:
			# left-to-right backhand
			torso_ry = lerpf(lerpf(0.0, -0.85, e_w), 0.8, e_s)
			arm_rx = lerpf(lerpf(-0.25, -1.35, e_w), -1.25, e_s)
			arm_rz = lerpf(lerpf(0.0, 0.85, e_w), -0.75, e_s)
			elb_r = -0.3
			arm_lx = 0.35
			arm_lz = 0.4
			body_rx = 0.1 * e_s
		else:
			# heavy overhead chop
			arm_rx = lerpf(lerpf(-0.25, -2.75, e_w), 0.75, e_s)
			arm_rz = -0.15
			elb_r = lerpf(-1.1, -0.15, e_s)
			torso_ry = lerpf(0.15, -0.25, e_s)
			torso_rx = lerpf(-0.2, 0.42, e_s) * (1.0 - e_r)
			arm_lx = -0.9 * e_w + 0.2
			arm_lz = 0.35
			body_rx = 0.16 * e_s
			hip_r = 0.35 * e_s
			knee_rx = -0.4 * e_s
	elif not grounded and not swimming:
		# jump / fall pose
		hip_l = 0.55
		hip_r = 0.1
		knee_lx = -1.0
		knee_rx = -0.5
		arm_lx = -0.5
		arm_rx = -0.55
		arm_lz = 0.55
		arm_rz = -0.55
		body_rx = clampf(-vel.y * 0.02, -0.15, 0.2)
	else:
		# run / idle cycle
		var s := sin(anim_phase)
		hip_l = s * 0.78 * sw
		hip_r = -s * 0.78 * sw
		knee_lx = -maxf(0.0, -sin(anim_phase + 0.7)) * 1.15 * sw - 0.05
		knee_rx = -maxf(0.0, -sin(anim_phase + 0.7 + PI)) * 1.15 * sw - 0.05
		arm_lx = -s * 0.62 * sw + 0.1
		arm_rx = s * 0.42 * sw - 0.3
		elb_l = -0.3 - 0.45 * sw
		elb_r = -0.6 - 0.3 * sw
		arm_lz = 0.08
		arm_rz = -0.1
		body_y = absf(sin(anim_phase)) * 0.06 * sw
		torso_ry = s * 0.12 * sw
		torso_rx = 0.16 * sw
		head_rx = -0.08 * sw
		# idle breathing
		if speed_cur < 0.4:
			body_y = sin(anim_phase * 1.4) * 0.012
			arm_rx = -0.28 + sin(anim_phase * 1.4) * 0.03
			arm_lx = 0.1 + sin(anim_phase * 1.4) * 0.03
		# low stamina: slump
		if stamina < 12.0:
			torso_rx += 0.15
			arm_rx += 0.1

	# casting pose overrides right arm when not attacking
	if cast_t > 0.0 and state != State.ATTACK and state != State.CLIMB and alive:
		var ck := 1.0 - cast_t / 0.45
		var lift := sin(clampf(ck, 0.0, 1.0) * PI)
		arm_rx = lerpf(arm_rx, -2.2, lift)
		arm_rz = lerpf(arm_rz, -0.25, lift)
		elb_r = lerpf(elb_r, -0.15, lift)

	# apply
	leg_l.rotation.x = hip_l
	leg_r.rotation.x = hip_r
	knee_l.rotation.x = knee_lx
	knee_r.rotation.x = knee_rx
	arm_l.rotation.x = arm_lx
	arm_r.rotation.x = arm_rx
	arm_l.rotation.z = arm_lz
	arm_r.rotation.z = arm_rz
	elbow_l.rotation.x = elb_l
	elbow_r.rotation.x = elb_r
	torso.rotation.x = torso_rx
	torso.rotation.y = torso_ry
	head.rotation.x = head_rx
	body.position.y = body_y
	body.rotation.x = body_rx
	model_facing()
	# cloak sway
	var sway := clampf(speed_cur / RUN_SPEED, 0.0, 1.4)
	cloak.rotation.x = 0.12 + sway * 0.38 + sin(anim_phase * 1.3) * 0.05 * sway
	# lantern
	var want_lantern := Game.sky_is_night() if Game.main != null else false
	if want_lantern != lantern_on:
		lantern_on = want_lantern
	var target_e := 1.25 if lantern_on else 0.0
	lantern.light_energy = lerpf(lantern.light_energy, target_e, clampf(dt * 3.0, 0.0, 1.0))
	lantern_orb.visible = lantern_on
	# visor/hurt tint omitted; blink while invulnerable
	body.visible = not (invuln > 0.0 and state != State.ROLL and alive and fmod(Time.get_ticks_msec() * 0.012, 2.0) < 0.45 and hurt_flash > 0.0)


func model_facing() -> void:
	rotation.y = facing
