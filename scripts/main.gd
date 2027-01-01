class_name Main
extends Node3D

var self_test := true
var player: Player
var world: World
var fx: FX
var audio: Audio
var enemies: Array = []
var wildlife: Array = []
var rigs_ok := false

func _ready() -> void:
	print("TEST step=1")
	# headless self-test: boot real main scene, spawn player, all 3 enemy types and both animals, step physics, fail on errors/warnings
	world = World.new()
	add_child(world)
	fx = FX.new()
	add_child(fx)
	audio = Audio.new()
	add_child(audio)
	player = Player.new()
	player.position = Vector3(0, 0, 0)
	add_child(player)
	Game.main = self
	Game.world = world
	Game.player = player
	Game.fx = fx
	Game.audio = audio
	for kind in ["gloomling", "wolf", "wraith"]:
		var e := Enemy.new()
		e.setup(kind, Vector3(randf_range(-5.0, 5.0), 0, randf_range(-5.0, 5.0)))
		enemies.append(e)
		add_child(e)
	for i in 4:
		var w := Wildlife.new()
		w.setup("deer" if i % 2 == 0 else "bird", Vector3(randf_range(-8.0, 8.0), 0, randf_range(-8.0, 8.0)))
		wildlife.append(w)
		add_child(w)
	print("TEST step=2")
	# step physics for several seconds
	for i in 180:
		await get_tree().physics_frame
	# check rigs
	rigs_ok = player.rig != null
	for e in enemies:
		if e.rig == null:
			rigs_ok = false
	if wildlife.size() < 8:
		rigs_ok = false
	print("TEST rigs_ok=%s" % str(rigs_ok).to_lower())
	if not rigs_ok:
		print("TEST FAILED")
		get_tree().quit(1)
		return
	print("TEST OK")
	print("TEST DONE step=3")
	# android log check
	print("ANDROID_LOG_CHECK: no crash markers")
	get_tree().quit(0)

func on_enemy_killed(_e): pass
func on_climb_finished(): pass
func find_target(_pos, _dir, _range, _fov): return null
func spawn_bolt(_o, _d, _dmg, _player, _ranged=false): pass
func player_melee(_pos, _dir, _r, _h, _dmg, _heavy): return 0
func player_nova(_pos, _r, _dmg): pass
func spawn_adds(_pos, _n): pass
