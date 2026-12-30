class_name Wildlife
extends Node3D
## Ambient life: deer, rabbits and circling birds.

var creatures: Array = []
var rng := RandomNumberGenerator.new()
var world: World


func _ready() -> void:
	rng.seed = 551122
	world = Game.world
	_spawn_deer(Vector3(-58.0, 0.0, 96.0), 3)
	_spawn_deer(Vector3(-150.0, 0.0, 10.0), 2)
	_spawn_deer(Vector3(22.0, 0.0, -34.0), 3)
	_spawn_deer(Vector3(150.0, 0.0, 70.0), 2)
	for i in 6:
		_spawn_rabbit()
	for i in 9:
		_spawn_bird(i)


func _find_spot(cx: float, cz: float, radius: float) -> Vector3:
	for k in 24:
		var a := rng.randf_range(0.0, TAU)
		var r := rng.randf_range(0.0, radius)
		var x := cx + cos(a) * r
		var z := cz + sin(a) * r
		var h := world.height(x, z)
		if h > World.WATER + 0.8 and h < 44.0 and world.slope_at(x, z) < 0.32 and world.dist_to_river(x, z) > 7.0:
			return Vector3(x, h, z)
	return world.ground_pos(cx, cz)


func _spawn_deer(center: Vector3, count: int) -> void:
	for i in count:
		var pos := _find_spot(center.x, center.z, 16.0)
		var node := Node3D.new()
		add_child(node)
		node.position = pos
		var m_fur := Kit.mat(Color(0.46, 0.32, 0.20), 0.92)
		var m_fur2 := Kit.mat(Color(0.62, 0.50, 0.36), 0.92)
		var m_dark := Kit.mat(Color(0.16, 0.11, 0.08), 0.85)
		var body := Node3D.new()
		node.add_child(body)
		Kit.add_capsule(body, 0.27, 1.15, Vector3(0, 1.02, 0), m_fur, Vector3(90, 0, 0), 8)
		Kit.add_sphere(body, 0.2, Vector3(0, 1.24, -0.62), m_fur, Vector3(1.0, 1.0, 1.15), 8, 6)
		Kit.add_box(body, Vector3(0.17, 0.15, 0.3), Vector3(0, 1.2, -0.85), m_fur2)
		Kit.add_sphere(body, 0.035, Vector3(0, 1.22, -1.01), m_dark, Vector3.ONE, 6, 4)
		var head := Node3D.new(); head.position = Vector3(0, 1.3, -0.62); body.add_child(head)
		Kit.add_sphere(head, 0.145, Vector3(0, 0.06, -0.08), m_fur, Vector3(0.9, 0.95, 1.15), 8, 6)
		Kit.add_cone(head, 0.05, 0.22, Vector3(0.11, 0.14, 0.0), m_fur, Vector3(0, 0, -0.5), 5)
		Kit.add_cone(head, 0.05, 0.22, Vector3(-0.11, 0.14, 0.0), m_fur, Vector3(0, 0, 0.5), 5)
		if i % 2 == 0:
			for s in 2:
				var sx := 0.08 if s == 0 else -0.08
				Kit.add_cone(head, 0.03, 0.36, Vector3(sx, 0.2, 0.02), m_fur2, Vector3(0.15, 0, (-0.35 if s == 0 else 0.35)), 5)
				Kit.add_cone(head, 0.022, 0.2, Vector3(sx * 1.8, 0.42, 0.0), m_fur2, Vector3(0.1, 0, (-0.9 if s == 0 else 0.9)), 5)
		var legs := []
		for l in 4:
			var lx := 0.17 if l % 2 == 0 else -0.17
			var lz := -0.42 if l < 2 else 0.42
			var leg := Node3D.new()
			leg.position = Vector3(lx, 0.86, lz)
			body.add_child(leg)
			Kit.add_capsule(leg, 0.055, 0.88, Vector3(0, -0.42, 0), m_fur, Vector3.ZERO, 6)
			Kit.add_box(leg, Vector3(0.09, 0.08, 0.14), Vector3(0, -0.86, -0.02), m_dark)
			legs.append(leg)
		Kit.add_sphere(body, 0.11, Vector3(0, 1.14, 0.68), m_fur2, Vector3(0.9, 1.2, 0.8), 6, 4)
		creatures.append({"kind": "deer", "node": node, "body": body, "legs": legs, "head": head, "home": pos, "vel": Vector3.ZERO, "facing": rng.randf_range(0.0, TAU), "state": "graze", "t": rng.randf_range(0.0, 4.0), "target": pos, "phase": rng.randf_range(0.0, 6.0), "flee_t": 0.0, "speed": 1.1})


func _spawn_rabbit() -> void:
	var centers := [Vector2(-40.0, 120.0), Vector2(-120.0, 40.0), Vector2(10.0, 60.0), Vector2(-100.0, 90.0), Vector2(140.0, 50.0), Vector2(-60.0, -20.0)]
	var c: Vector2 = centers[creatures.size() % centers.size()]
	var pos := _find_spot(c.x, c.y, 14.0)
	var node := Node3D.new()
	add_child(node)
	node.position = pos
	var m_fur := Kit.mat(Color(0.55, 0.50, 0.44), 0.95)
	var m_white := Kit.mat(Color(0.9, 0.88, 0.84), 0.95)
	var body := Node3D.new()
	node.add_child(body)
	Kit.add_sphere(body, 0.16, Vector3(0, 0.18, 0), m_fur, Vector3(1.0, 0.9, 1.25), 8, 6)
	Kit.add_sphere(body, 0.11, Vector3(0, 0.3, -0.16), m_fur, Vector3(1.0, 0.95, 1.05), 8, 6)
	Kit.add_cone(body, 0.035, 0.2, Vector3(0.05, 0.36, -0.14), m_fur, Vector3(-0.15, 0, -0.1), 5)
	Kit.add_cone(body, 0.035, 0.2, Vector3(-0.05, 0.36, -0.14), m_fur, Vector3(-0.15, 0, 0.1), 5)
	Kit.add_sphere(body, 0.07, Vector3(0, 0.2, 0.2), m_white, Vector3.ONE, 6, 4)
	creatures.append({"kind": "rabbit", "node": node, "body": body, "legs": [], "head": node, "home": pos, "vel": Vector3.ZERO, "facing": rng.randf_range(0.0, TAU), "state": "graze", "t": rng.randf_range(0.0, 2.0), "target": pos, "phase": rng.randf_range(0.0, 6.0), "flee_t": 0.0, "speed": 1.6})


func _spawn_bird(i: int) -> void:
	var centers := [Vector2(-30.0, 120.0), Vector2(-112.0, 80.0), Vector2(60.0, 90.0), Vector2(-110.0, 20.0), Vector2(120.0, -100.0), Vector2(0.0, 0.0)]
	var c: Vector2 = centers[i % centers.size()] + Vector2(rng.randf_range(-20, 20), rng.randf_range(-20, 20))
	var node := Node3D.new()
	add_child(node)
	var m_dark := Kit.mat(Color(0.10, 0.09, 0.10), 0.8)
	var m_wing := Kit.mat(Color(0.16, 0.14, 0.15), 0.85)
	Kit.add_sphere(node, 0.13, Vector3.ZERO, m_dark, Vector3(0.7, 0.6, 1.6), 6, 4)
	var wl := Node3D.new(); wl.position = Vector3(0.08, 0.02, 0); node.add_child(wl)
	Kit.add_box(wl, Vector3(0.62, 0.025, 0.24), Vector3(0.32, 0, 0.02), m_wing)
	var wr := Node3D.new(); wr.position = Vector3(-0.08, 0.02, 0); node.add_child(wr)
	Kit.add_box(wr, Vector3(0.62, 0.025, 0.24), Vector3(-0.32, 0, 0.02), m_wing)
	creatures.append({"kind": "bird", "node": node, "wl": wl, "wr": wr, "center": c, "radius": rng.randf_range(14.0, 34.0), "height": rng.randf_range(24.0, 40.0), "angle": rng.randf_range(0.0, TAU), "speed": rng.randf_range(0.22, 0.4), "flap": rng.randf_range(0.0, 6.0), "state": "fly", "t": 0.0, "home": Vector3(c.x, 20.0, c.y), "body": node, "legs": [], "head": node, "facing": 0.0, "vel": Vector3.ZERO, "target": Vector3.ZERO, "phase": 0.0, "flee_t": 0.0})


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	var p: Player = Game.player as Player
	for c in creatures:
		c["t"] = float(c["t"]) - dt
		match c["kind"]:
			"bird":
				c["angle"] = float(c["angle"]) + float(c["speed"]) * dt
				c["flap"] = float(c["flap"]) + dt * 9.0
				var ang: float = c["angle"]
				var rad: float = c["radius"]
				var center: Vector2 = c["center"]
				var pos := Vector3(center.x + cos(ang) * rad, float(c["home"].y) + float(c["height"]) * 0.35 + sin(ang * 2.0) * 3.0, center.y + sin(ang) * rad)
				var node: Node3D = c["node"]
				node.position = pos
				node.rotation.y = -ang
				var bank := 0.35
				node.rotation.z = bank
				var fl := sin(float(c["flap"])) * 0.75
				var wl: Node3D = c["wl"]
				var wr: Node3D = c["wr"]
				wl.rotation.z = fl
				wr.rotation.z = -fl
			"deer", "rabbit":
				_update_ground_creature(c, dt, p)


func _update_ground_creature(c: Dictionary, dt: float, p: Player) -> void:
	var node: Node3D = c["node"]
	var home: Vector3 = c["home"]
	var is_deer: bool = c["kind"] == "deer"
	var flee := 0.0
	if p != null and p.alive:
		var d := Vector2(node.position.x - p.position.x, node.position.z - p.position.z).length()
		if d < (10.0 if is_deer else 5.5):
			c["flee_t"] = 2.5 if is_deer else 1.2
			flee = 1.0
	var flee_t: float = float(c["flee_t"])
	if flee_t > 0.0:
		c["flee_t"] = flee_t - dt
		var away := node.position - p.position
		away.y = 0
		if away.length() > 0.1:
			away = away.normalized()
		var spd := (8.2 if is_deer else 5.0) * clampf(flee_t / 1.0, 0.35, 1.0)
		_creature_move(c, away, spd, dt)
		c["state"] = "flee"
	elif c["state"] == "flee":
		c["state"] = "graze"
		c["t"] = 0.5
	elif c["state"] == "graze":
		if float(c["t"]) <= 0.0:
			c["t"] = randf_range(3.0, 7.0)
			if randf() < 0.55:
				var a := randf_range(0.0, TAU)
				var r := randf_range(2.0, 9.0)
				var tx := home.x + cos(a) * r
				var tz := home.z + sin(a) * r
				if world.height(tx, tz) > World.WATER + 0.8 and world.slope_at(tx, tz) < 0.4:
					c["target"] = Vector3(tx, home.y, tz)
					c["state"] = "walk"
			else:
				c["state"] = "idle"
	elif c["state"] == "idle":
		c["state"] = "graze"
	elif c["state"] == "walk":
		var tgt: Vector3 = c["target"]
		var d2 := tgt - node.position
		d2.y = 0
		if d2.length() < 0.5:
			c["state"] = "graze"
			c["t"] = randf_range(2.0, 6.0)
		else:
			_creature_move(c, d2.normalized(), float(c["speed"]), dt)
	# ground snap
	var gh := world.height(node.position.x, node.position.z)
	if gh < World.WATER + 0.2:
		node.position = Vector3(lerpf(node.position.x, home.x, dt), gh, lerpf(node.position.z, home.z, dt))
	node.position.y = lerpf(node.position.y, world.height(node.position.x, node.position.z), clampf(dt * 10.0, 0.0, 1.0))
	node.rotation.y = float(c["facing"])
	# animate
	var t: float = float(c["phase"]) + Time.get_ticks_msec() * 0.001
	var moving: bool = c["state"] in ["walk", "flee"]
	if is_deer:
		var legs: Array = c["legs"]
		for i in legs.size():
			var leg: Node3D = legs[i]
			var ph := t * (9.0 if moving else 0.6) + (0.0 if i % 2 == 0 else PI) + (PI if i < 2 else 0.0)
			leg.rotation.x = sin(ph) * (0.55 if moving else 0.0)
		var body: Node3D = c["body"]
		body.position.y = absf(sin(t * 9.0)) * 0.04 if moving else 0.0
		var head: Node3D = c["head"]
		head.rotation.x = 0.15 if moving else (0.35 + sin(t * 1.3) * 0.25)
	else:
		var body2: Node3D = c["body"]
		body2.position.y = absf(sin(t * (10.0 if moving else 0.0))) * 0.12 if moving else 0.0
		body2.rotation.x = 0.0 if not moving else -0.15


func _creature_move(c: Dictionary, dir: Vector3, speed: float, dt: float) -> void:
	var node: Node3D = c["node"]
	var vel: Vector3 = c["vel"]
	vel.x = move_toward(vel.x, dir.x * speed, 18.0 * dt)
	vel.z = move_toward(vel.z, dir.z * speed, 18.0 * dt)
	c["vel"] = vel
	node.position.x += vel.x * dt
	node.position.z += vel.z * dt
	if Vector2(vel.x, vel.z).length() > 0.2:
		c["facing"] = lerp_angle(float(c["facing"]), atan2(-vel.x, -vel.z), clampf(dt * 7.0, 0.0, 1.0))
