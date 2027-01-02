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
var move_target: Vector3 = Vector3.ZERO
var has_move_target := false
var move_marker: MeshInstance3D = null
var feedback_cd := 0.0
var target_stuck_t := 0.0
var auto_attack := false
var auto_target: Enemy = null
var target_marker: MeshInstance3D = null
var auto_attack_range := 4.0
var sprint_held := false
var sprinting := false
var speed_cur := 0.0
var anim_phase := 0.0
var step_timer := 0.0

# --- camera ---
var cam: Camera3D
var cam_yaw := 0.35
var cam_pitch := 0.55
var cam_dist := 6.0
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
var rig: CharRig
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
	auto_attack = bool(Game.settings.get("auto_attack", true))
	_build_move_marker()
	Game.settings_changed.connect(apply_runtime_settings)
	Game.changed.connect(_on_game_changed)


func _on_game_changed() -> void:
	pass


func apply_runtime_settings() -> void:
	var want := bool(Game.settings.get("auto_attack", true))
	if want != auto_attack:
		set_auto_attack(want)


func _build_move_marker() -> void:
	# Ground ring that shows where a tap-to-move tap will take you.
	move_marker = MeshInstance3D.new()
	move_marker.name = "MoveMarker"
	var tm := TorusMesh.new()
	tm.inner_radius = 0.42
	tm.outer_radius = 0.56
	tm.rings = 20
	tm.ring_segments = 6
	move_marker.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.82, 0.42, 0.9)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.72, 0.3)
	mat.emission_energy_multiplier = 2.2
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	move_marker.material_override = mat
	move_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	move_marker.visible = false
	if get_parent() != null:
		get_parent().add_child(move_marker)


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
	rig = CharModels.build_humanoid(CharModels.player_cfg())
	rig.name = "Body"
	add_child(rig)
	body = rig
	# belt lantern on the chest joint
	var lb := rig.attach("chest", Vector3(-0.30, -0.245, 0.035))
	lantern_orb = Kit.add_sphere(lb, 0.055, Vector3.ZERO, Kit.mat(Color(1.0, 0.8, 0.45), 0.3, 0.0, Color(1.0, 0.68, 0.32), 2.2), Vector3.ONE, 10, 6)
	lantern_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lantern = OmniLight3D.new()
	lantern.position = Vector3(0, 0.04, 0)
	lantern.light_color = Color(1.0, 0.70, 0.40)
	lantern.light_energy = 0.0
	lantern.omni_range = 10.0
	lantern.omni_attenuation = 1.3
	lantern.shadow_enabled = false
	lb.add_child(lantern)

	# sword in the right hand
	var m_grip := Kit.mat(Color(0.31, 0.20, 0.12), 0.8)
	var m_gold := Kit.mat(Color(0.78, 0.60, 0.28), 0.38, 0.75)
	var m_blade := Kit.mat(Color(0.78, 0.80, 0.86), 0.22, 0.9, Color(1.0, 0.55, 0.2), 0.45)
	var hb := rig.attach("hand_r", Vector3(0.0, -0.035, -0.005))
	sword = Node3D.new()
	sword.name = "Sword"
	hb.add_child(sword)
	Kit.add_cyl(sword, 0.022, 0.022, 0.24, Vector3(0, 0, 0.02), m_grip, Vector3(90, 0, 0), 8)
	Kit.add_box(sword, Vector3(0.25, 0.055, 0.06), Vector3(0, 0, -0.12), m_gold)
	Kit.add_box(sword, Vector3(0.062, 0.030, 1.0), Vector3(0, 0, -0.66), m_blade)
	Kit.add_box(sword, Vector3(0.034, 0.030, 0.18), Vector3(0, 0, -1.20), m_blade)
	Kit.add_box(sword, Vector3(0.10, 0.045, 0.05), Vector3(0, 0, 0.16), m_gold)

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
	if move_input.length() > 0.1:
		has_move_target = false


func add_cam_look(dx: float, dy: float) -> void:
	var sens: float = 0.0052 * float(Game.settings["sens"])
	cam_yaw -= dx * sens
	cam_pitch = clampf(cam_pitch + dy * sens, 0.05, 1.15)
	look_idle = 0.0


func set_sprint(b: bool) -> void:
	sprint_held = b


func set_move_target(pos: Vector3) -> void:
	move_target = pos
	has_move_target = true


func set_move_target_from_screen(screen_pos: Vector2) -> void:
	if cam == null:
		return
	var origin := cam.project_ray_origin(screen_pos)
	var dir := cam.project_ray_normal(screen_pos)
	for i in 60:
		var t := float(i) * 0.5
		var p := origin + dir * t
		if p.y <= world.height(p.x, p.z) + 0.2:
			set_move_target(Vector3(p.x, world.height(p.x, p.z), p.z))
			return


func set_auto_attack(b: bool) -> void:
	auto_attack = b
	if not b:
		auto_target = null
		if target_marker != null and is_instance_valid(target_marker):
			target_marker.queue_free()
		target_marker = null


func _say_once(text: String) -> void:
	if feedback_cd > 0.0:
		return
	feedback_cd = 0.8
	Game.toast.emit(text, "warn")


func press_jump() -> void:
	if state != State.NORMAL or not alive:
		return
	if swimming:
		return
	if grounded and stamina < JUMP_COST:
		_say_once("Not enough stamina to jump.")
		return
	if grounded and stamina >= JUMP_COST:
		vel.y = JUMP_V
		grounded = false
		stamina -= JUMP_COST
		stamina_delay = 0.5
		Game.audio.play_sfx("sfx_jump", -4.0)


func press_roll() -> void:
	if state != State.NORMAL or not alive or roll_cd > 0.0:
		return
	if stamina < ROLL_COST:
		_say_once("Not enough stamina to roll.")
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
		_say_once("Health is already full.")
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
	has_move_target = false
	auto_target = null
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
	has_move_target = false
	target_stuck_t = 0.0
	auto_target = null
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
func _nearest_enemy(r: float) -> Enemy:
	var best: Enemy = null
	var best_d := r
	if Game.main == null:
		return null
	for e in Game.main.enemies:
		if not is_instance_valid(e) or not e.alive:
			continue
		var d := (e as Enemy).position.distance_to(position)
		if d < best_d:
			best_d = d
			best = e as Enemy
	return best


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
	# tap-to-move destination ring
	if move_marker != null:
		var show_marker := has_move_target and alive and state != State.CLIMB and move_input.length() < 0.1
		move_marker.visible = show_marker
		if show_marker:
			move_marker.global_position = move_target + Vector3(0, 0.14, 0)
			move_marker.rotation.y += dt * 1.8
			var ms := 1.0 + 0.10 * sin(Time.get_ticks_msec() * 0.006)
			move_marker.scale = Vector3(ms, 1.0, ms)
	# auto attack
	if auto_attack and alive and state != State.CLIMB:
		if auto_target == null or not is_instance_valid(auto_target) or not auto_target.alive:
			auto_target = _nearest_enemy(auto_attack_range)
			if target_marker != null:
				target_marker.queue_free()
				target_marker = null
		if auto_target != null and is_instance_valid(auto_target) and auto_target.alive:
			if target_marker == null:
				target_marker = MeshInstance3D.new()
				var tm := TorusMesh.new()
				tm.inner_radius = 0.35
				tm.outer_radius = 0.55
				target_marker.mesh = tm
				var mat := StandardMaterial3D.new()
				mat.albedo_color = Color(1.0, 0.3, 0.3, 0.8)
				mat.emission_enabled = true
				mat.emission = Color(1.0, 0.2, 0.2)
				mat.emission_energy_multiplier = 2.0
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				target_marker.material_override = mat
				auto_target.add_child(target_marker)
				target_marker.position = Vector3(0, 0.1, 0)
		if auto_target != null and is_instance_valid(auto_target) and auto_target.alive:
			var d := auto_target.position - position
			d.y = 0.0
			if d.length() <= auto_attack_range:
				facing = lerp_angle(facing, atan2(-d.x, -d.z), clampf(dt * 18.0, 0.0, 1.0))
				if attack_cd <= 0.0 and state != State.ROLL and state != State.CLIMB:
					press_attack()
			else:
				auto_target = null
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
	feedback_cd = maxf(0.0, feedback_cd - dt)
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
	if has_move_target and move_input.length() < 0.1:
		var to_t := move_target - position
		to_t.y = 0.0
		if to_t.length() < 0.6:
			has_move_target = false
			target_stuck_t = 0.0
		else:
			wish = to_t.normalized()
			# If a wall, rock or steep bank blocks the path, stop pushing after a moment.
			if state == State.NORMAL and not swimming and speed_cur < 0.8 and state_t > 0.3:
				target_stuck_t += dt
				if target_stuck_t > 0.6:
					has_move_target = false
					target_stuck_t = 0.0
			else:
				target_stuck_t = 0.0
	else:
		target_stuck_t = 0.0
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
		facing = lerp_angle(facing, target_face, clampf(dt * 18.0, 0.0, 1.0))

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
	np = world.clamp_to_world(np, 461.0)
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
	# Diablo-style: camera stays fixed behind the player; no auto-rotate.
	var target := position + Vector3(0, 1.62, 0)
	if not cam_initialized:
		cam_target_smooth = target
		cam_pos_smooth = target + Vector3(sin(cam_yaw) * cos(cam_pitch), sin(cam_pitch), cos(cam_yaw) * cos(cam_pitch)) * cam_dist
		cam_initialized = true
	cam_target_smooth = cam_target_smooth.lerp(target, clampf(dt * 12.0, 0.0, 1.0))
	var combat_zoom := 1.5 if (state == State.ATTACK or auto_target != null) else 0.0
	var off := Vector3(sin(cam_yaw) * cos(cam_pitch), sin(cam_pitch), cos(cam_yaw) * cos(cam_pitch)) * (cam_dist + combat_zoom)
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
func _smooth(k: float) -> float:
	return k * k * (3.0 - 2.0 * k)


func _override(base: Dictionary, over: Dictionary, w: float) -> Dictionary:
	var out := base.duplicate()
	for k in over:
		out[k] = (out.get(k, Vector3.ZERO) as Vector3).lerp(over[k], w)
	return out


func _attack_pose(base: Dictionary, k2: float) -> Dictionary:
	var e_w := _smooth(clampf(k2 / 0.3, 0.0, 1.0))
	var e_s := _smooth(clampf((k2 - 0.3) / 0.25, 0.0, 1.0))
	var e_r := _smooth(clampf((k2 - 0.65) / 0.35, 0.0, 1.0))
	var wind := {}
	var hit := {}
	if combo == 0:
		wind = {"spine": Vector3(0.02, 0.80, 0), "chest": Vector3(0.0, 0.25, 0), "upperarm_r": Vector3(0.55, 0.0, -1.30), "forearm_r": Vector3(0.35, 0, 0), "hand_r": Vector3(0, 0, 0), "upperarm_l": Vector3(0.45, 0, 0.35), "forearm_l": Vector3(0.55, 0, 0), "thigh_l": Vector3(0.10, 0, 0.05), "thigh_r": Vector3(-0.08, 0, -0.05)}
		hit = {"spine": Vector3(0.14, -0.72, 0), "chest": Vector3(0.02, -0.25, 0), "upperarm_r": Vector3(1.25, 0.0, -0.45), "forearm_r": Vector3(0.22, 0, 0), "hand_r": Vector3(0.1, 0, 0), "upperarm_l": Vector3(-0.15, 0, 0.40), "forearm_l": Vector3(0.65, 0, 0), "thigh_l": Vector3(0.24, 0, 0.05), "thigh_r": Vector3(-0.16, 0, -0.05)}
	elif combo == 1:
		wind = {"spine": Vector3(0.02, -0.78, 0), "chest": Vector3(0.0, -0.25, 0), "upperarm_r": Vector3(1.15, 0.0, 0.55), "forearm_r": Vector3(0.45, 0, 0), "hand_r": Vector3(0, 0, 0), "upperarm_l": Vector3(-0.2, 0, 0.55), "forearm_l": Vector3(0.5, 0, 0), "thigh_l": Vector3(-0.08, 0, 0.05), "thigh_r": Vector3(0.10, 0, -0.05)}
		hit = {"spine": Vector3(0.12, 0.76, 0), "chest": Vector3(0.02, 0.22, 0), "upperarm_r": Vector3(1.05, 0.0, -1.25), "forearm_r": Vector3(0.25, 0, 0), "hand_r": Vector3(0.1, 0, 0), "upperarm_l": Vector3(0.25, 0, 0.45), "forearm_l": Vector3(0.7, 0, 0), "thigh_l": Vector3(0.18, 0, 0.05), "thigh_r": Vector3(-0.12, 0, -0.05)}
	else:
		wind = {"spine": Vector3(-0.22, 0.20, 0), "chest": Vector3(-0.18, 0.10, 0), "upperarm_r": Vector3(2.95, 0.0, -0.25), "forearm_r": Vector3(0.95, 0, 0), "hand_r": Vector3(0.15, 0, 0), "upperarm_l": Vector3(1.25, 0, 0.35), "forearm_l": Vector3(0.65, 0, 0), "thigh_l": Vector3(-0.10, 0, 0.05), "thigh_r": Vector3(0.30, 0, -0.05), "shin_r": Vector3(-0.35, 0, 0), "_root": Vector3(0, 0.04, 0)}
		hit = {"spine": Vector3(0.46, -0.22, 0), "chest": Vector3(0.16, -0.08, 0), "upperarm_r": Vector3(0.85, 0.0, -0.15), "forearm_r": Vector3(0.12, 0, 0), "hand_r": Vector3(0.1, 0, 0), "upperarm_l": Vector3(0.15, 0, 0.45), "forearm_l": Vector3(0.85, 0, 0), "thigh_l": Vector3(0.42, 0, 0.05), "thigh_r": Vector3(0.05, 0, -0.05), "shin_l": Vector3(-0.45, 0, 0), "shin_r": Vector3(-0.40, 0, 0), "_root": Vector3(0, -0.06, 0)}
	var p := _override(base, wind, e_w * (1.0 - e_s))
	p = _override(p, hit, e_s)
	p = _override(p, base, e_r)
	return p


func _animate(dt: float) -> void:
	if rig == null:
		return
	var sw := clampf(speed_cur / RUN_SPEED, 0.0, 1.6)
	if grounded and speed_cur > 0.4:
		anim_phase += dt * (6.2 + 3.6 * sw) * (0.55 + 0.45 * sw)
	else:
		anim_phase += dt * 1.2
	var P := rig.loco_humanoid(sw if (grounded or swimming) else 0.0, anim_phase)
	var body_y := 0.0
	var body_rx := 0.0

	if state == State.DEAD:
		body_rx = -1.45
		body_y = -0.62
		P = {"upperarm_l": Vector3(0.5, 0, 0.95), "upperarm_r": Vector3(0.35, 0, -0.85), "forearm_l": Vector3(0.3, 0, 0), "forearm_r": Vector3(0.25, 0, 0), "thigh_l": Vector3(0.1, 0, 0.10), "thigh_r": Vector3(-0.05, 0, -0.08), "shin_l": Vector3(-0.15, 0, 0), "shin_r": Vector3(-0.05, 0, 0), "head": Vector3(0.25, 0.3, 0)}
	elif state == State.CLIMB:
		var cp := Time.get_ticks_msec() * 0.008
		P = {"upperarm_l": Vector3(2.55 + sin(cp) * 0.45, 0, 0.18), "upperarm_r": Vector3(2.55 - sin(cp) * 0.45, 0, -0.18), "forearm_l": Vector3(0.75, 0, 0), "forearm_r": Vector3(0.75, 0, 0), "thigh_l": Vector3(0.75 + sin(cp) * 0.40, 0, 0.05), "thigh_r": Vector3(0.75 - sin(cp) * 0.40, 0, -0.05), "shin_l": Vector3(-0.95, 0, 0), "shin_r": Vector3(-0.95, 0, 0), "spine": Vector3(0.12, sin(cp) * 0.08, 0), "head": Vector3(-0.25, 0, 0)}
	elif swimming:
		var swp := anim_phase * 2.2
		P = {"upperarm_l": Vector3(1.55 + sin(swp) * 0.85, 0, 0.40), "upperarm_r": Vector3(1.55 - sin(swp) * 0.85, 0, -0.40), "forearm_l": Vector3(0.35, 0, 0), "forearm_r": Vector3(0.35, 0, 0), "thigh_l": Vector3(0.25 + sin(swp * 0.9) * 0.22, 0, 0.05), "thigh_r": Vector3(0.25 - sin(swp * 0.9) * 0.22, 0, -0.05), "shin_l": Vector3(-0.30, 0, 0), "shin_r": Vector3(-0.30, 0, 0), "spine": Vector3(-0.10, 0, 0), "head": Vector3(-0.45, 0, 0)}
		body_rx = 0.85
		body_y = 0.15
	elif state == State.ROLL:
		var k := clampf(state_t / ROLL_TIME, 0.0, 1.0)
		body_rx = k * TAU
		body_y = 0.42 - 0.10 * sin(k * PI)
		P = {"thigh_l": Vector3(1.5, 0, 0.06), "thigh_r": Vector3(1.5, 0, -0.06), "shin_l": Vector3(-2.0, 0, 0), "shin_r": Vector3(-2.0, 0, 0), "upperarm_l": Vector3(1.25, 0, 0.30), "upperarm_r": Vector3(1.25, 0, -0.30), "forearm_l": Vector3(1.4, 0, 0), "forearm_r": Vector3(1.4, 0, 0), "spine": Vector3(0.55, 0, 0), "chest": Vector3(0.35, 0, 0), "head": Vector3(0.45, 0, 0)}
	elif state == State.ATTACK:
		P = _attack_pose(P, clampf(state_t / ATTACK_TIME, 0.0, 1.0))
	elif not grounded and not swimming:
		var fall := clampf(-vel.y * 0.035, 0.0, 1.0)
		P = _override(P, {"thigh_l": Vector3(0.60, 0, 0.06), "thigh_r": Vector3(0.12, 0, -0.06), "shin_l": Vector3(-1.0, 0, 0), "shin_r": Vector3(-0.5, 0, 0), "upperarm_l": Vector3(-0.45, 0, 0.50 + fall * 0.35), "upperarm_r": Vector3(-0.40, 0, -0.50 - fall * 0.35), "forearm_l": Vector3(0.55, 0, 0), "forearm_r": Vector3(0.6, 0, 0), "spine": Vector3(0.10 - fall * 0.15, 0, 0), "head": Vector3(-0.12, 0, 0)}, 0.92)
	else:
		# low stamina slump
		if stamina < 12.0:
			CharRig.add_pose(P, "spine", Vector3(0.17, 0, 0), 0.5)
			CharRig.add_pose(P, "upperarm_r", Vector3(0.2, 0, -0.16), 0.5)
			CharRig.add_pose(P, "head", Vector3(0.12, 0, 0), 0.5)

	# casting pose overrides right arm when not attacking
	if cast_t > 0.0 and state != State.ATTACK and state != State.CLIMB and alive:
		var lift := sin(clampf(1.0 - cast_t / 0.45, 0.0, 1.0) * PI)
		CharRig.add_pose(P, "upperarm_r", Vector3(2.15, 0, -0.20), lift)
		CharRig.add_pose(P, "forearm_r", Vector3(0.15, 0, 0), lift)
		CharRig.add_pose(P, "hand_r", Vector3(0.25, 0, 0), lift)

	# cloak sway is part of the cape bone pose
	CharRig.add_pose(P, "cape", Vector3(0.10 + sw * 0.28 + sin(anim_phase * 1.3) * 0.04 * sw, 0, 0))
	rig.apply(P)
	body.position.y = body_y
	body.rotation.x = body_rx
	model_facing()
	# lantern
	var want_lantern := Game.sky_is_night() if Game.main != null else false
	if want_lantern != lantern_on:
		lantern_on = want_lantern
	var target_e := 1.25 if lantern_on else 0.0
	lantern.light_energy = lerpf(lantern.light_energy, target_e, clampf(dt * 3.0, 0.0, 1.0))
	lantern_orb.visible = lantern_on
	body.visible = not (invuln > 0.0 and state != State.ROLL and alive and fmod(Time.get_ticks_msec() * 0.012, 2.0) < 0.45 and hurt_flash > 0.0)


func model_facing() -> void:
	rotation.y = facing
