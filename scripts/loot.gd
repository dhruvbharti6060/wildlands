class_name Loot
extends Node3D

var coins := 0
var essence := 0
var pickup_radius := 1.6
var alive := true
var bob_t := 0.0

func _ready() -> void:
	var m := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.22
	sm.height = 0.44
	m.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.85, 0.3)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.7, 0.2)
	mat.emission_energy_multiplier = 2.4
	mat.metallic = 0.6
	mat.roughness = 0.3
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.position.y = 0.45
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.8, 0.3)
	light.light_energy = 0.8
	light.omni_range = 3.0
	light.position = Vector3(0, 0.6, 0)
	add_child(light)

func _process(delta: float) -> void:
	if not alive:
		return
	bob_t += delta
	var m := get_child(0) as MeshInstance3D
	if m != null:
		m.position.y = 0.45 + sin(bob_t * 4.0) * 0.12
		m.rotation.y += delta * 2.0
	var p: Player = Game.player as Player
	if p == null or not p.alive:
		return
	if global_position.distance_to(p.global_position) <= pickup_radius:
		Game.add_coins(coins)
		Game.add_essence(essence)
		Game.fx.floating_text(global_position + Vector3(0, 1.6, 0), "+%d coins" % coins, Color(1.0, 0.86, 0.4), 30)
		alive = false
		queue_free()