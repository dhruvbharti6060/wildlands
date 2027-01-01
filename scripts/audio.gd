class_name AudioMgr
extends Node
## Music, ambience and pooled sound effects. All audio is synthesized offline (tools/gen_assets.py).

const DIR := "res://assets/audio/"
const LOOPING := ["music_title", "music_day", "music_night", "music_battle", "music_boss", "amb_wind", "amb_rain", "amb_fire", "amb_water", "amb_night"]

var music: AudioStreamPlayer
var music_b: AudioStreamPlayer
var amb: Dictionary = {}
var pool: Array = []
var _pool_i := 0
var current_music := ""
var _cache: Dictionary = {}
var _music_tween: Tween
var _amb_target: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	music = AudioStreamPlayer.new()
	music.name = "MusicA"
	add_child(music)
	music_b = AudioStreamPlayer.new()
	music_b.name = "MusicB"
	add_child(music_b)
	for nm in ["wind", "rain", "night", "water", "fire"]:
		var p := AudioStreamPlayer.new()
		p.name = "Amb_" + nm
		p.volume_db = -80.0
		add_child(p)
		amb[nm] = p
	for i in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	Game.settings_changed.connect(apply_volumes)
	apply_volumes()


func stream(name: String) -> AudioStream:
	if _cache.has(name):
		return _cache[name]
	var path := DIR + name + ".wav"
	var s = load(path)
	if s == null:
		push_warning("Audio missing: " + path)
		return null
	if s is AudioStreamWAV and name in LOOPING:
		var w: AudioStreamWAV = s
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * float(w.mix_rate))
	_cache[name] = s
	return s


func apply_volumes() -> void:
	var mv: float = float(Game.settings["music"])
	var sv: float = float(Game.settings["sfx"])
	if music.playing:
		music.volume_db = linear_to_db(maxf(mv, 0.0001) * 0.75)
	if music_b.playing:
		music_b.volume_db = linear_to_db(maxf(mv, 0.0001) * 0.75)


func play_sfx(name: String, vol_db := 0.0, pitch := 1.0) -> void:
	var s := stream(name)
	if s == null:
		return
	var p: AudioStreamPlayer = pool[_pool_i]
	_pool_i = (_pool_i + 1) % pool.size()
	p.stream = s
	p.volume_db = vol_db + linear_to_db(maxf(float(Game.settings["sfx"]), 0.0001))
	p.pitch_scale = pitch
	p.play()


func play_music(name: String, fade := 1.2) -> void:
	if name == current_music:
		return
	current_music = name
	var s := stream(name)
	var mv: float = float(Game.settings["music"])
	# swap players for a short crossfade
	var old := music
	music = music_b
	music_b = old
	var tw := create_tween()
	tw.set_parallel(true)
	if music_b.playing:
		tw.tween_property(music_b, "volume_db", -60.0, fade)
		tw.tween_callback(music_b.stop).set_delay(fade)
	if s != null:
		music.stream = s
		music.volume_db = -50.0
		music.play()
		tw.tween_property(music, "volume_db", linear_to_db(maxf(mv, 0.0001) * 0.75), fade)


func set_ambience(kind: String, level: float, fade := 1.5) -> void:
	if not amb.has(kind):
		return
	var p: AudioStreamPlayer = amb[kind]
	var target_db := -80.0
	if level > 0.001:
		var s := stream("amb_" + kind)
		if p.stream != s and s != null:
			p.stream = s
		if not p.playing and s != null:
			p.play()
		target_db = linear_to_db(level * float(Game.settings["sfx"]) * 0.8)
	else:
		if not p.playing:
			return
	if _amb_target.get(kind, -999.0) == target_db:
		return
	_amb_target[kind] = target_db
	var tw := create_tween()
	tw.tween_property(p, "volume_db", target_db, fade)
	if level <= 0.001:
		tw.tween_callback(p.stop)


func _exit_tree() -> void:
	stop_all()

func stop_all() -> void:
	stop_all_music()
	for p in amb.values():
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	for p in pool:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	if is_instance_valid(music):
		music.stop()
		music.stream = null
	if is_instance_valid(music_b):
		music_b.stop()
		music_b.stream = null
	_cache.clear()
	_amb_target.clear()

func stop_all_music() -> void:
	music.stop()
	music_b.stop()
	current_music = ""
