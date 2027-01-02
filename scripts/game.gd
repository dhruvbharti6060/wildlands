extends Node
## Wildlands: Ember Valley - global game state, quests, shop, save/load.
## Autoloaded as "Game". Holds no scene nodes of its own except references.

signal changed
signal toast(text: String, kind: String)
signal quest_done(title: String, subtitle: String)
signal banner(text: String, subtitle: String)
signal main_finished
signal settings_changed

const VERSION := "1.3.0"
const SAVE_PATH := "user://wildlands_save.json"

const BEACONS := {
	"whisper": {"name": "Whisperwood Beacon", "step": 2, "region": "Whisperwood Glade"},
	"riven": {"name": "Riven Bridge Beacon", "step": 3, "region": "Riven Bridge"},
	"ruins": {"name": "Ashen Ruins Beacon", "step": 4, "region": "Ashen Ruins"},
	"frost": {"name": "Frostpeak Beacon", "step": 5, "region": "Frostpeak"},
	"shrine": {"name": "Sunken Shrine Beacon", "step": 6, "region": "Sunken Shrine"},
}
const BEACON_ORDER := ["whisper", "riven", "ruins", "frost", "shrine"]

const MAIN := [
	{"text": "Speak with Wayfinder Brann by the campfire", "type": "talk", "target": "brann", "need": 1, "coins": 20, "star": 0},
	{"text": "Strike the training dummy 3 times", "type": "hit", "target": "dummy", "need": 3, "coins": 15, "star": 0},
	{"text": "Light the Whisperwood Beacon (north-west)", "type": "light", "target": "whisper", "need": 1, "coins": 60, "star": 2},
	{"text": "Light the Riven Bridge Beacon (west riverbank)", "type": "light", "target": "riven", "need": 1, "coins": 70, "star": 2},
	{"text": "Light the Ashen Ruins Beacon (south-west)", "type": "light", "target": "ruins", "need": 1, "coins": 90, "star": 3},
	{"text": "Climb Frostpeak and light its Beacon (far north-west)", "type": "light", "target": "frost", "need": 1, "coins": 100, "star": 3},
	{"text": "Cross Mirror Lake and light the Sunken Shrine Beacon", "type": "light", "target": "shrine", "need": 1, "coins": 120, "star": 4},
	{"text": "Enter the Ember Caldera and defeat the Hollow Warden", "type": "kill", "target": "hollow_warden", "need": 1, "coins": 300, "star": 10},
]

const SIDES := {
	"wolves": {"title": "Wolves at the Fold", "desc": "Gloom Wolves prowl the riverbank and the eastern hollow. Thin the pack.", "type": "kill", "target": "wolf", "need": 6, "unlock_step": 3, "coins": 80, "star": 3},
	"crystals": {"title": "Lights in the Dark", "desc": "Aether Crystals hum across the valley. Gather six of them.", "type": "crystal", "target": "", "need": 6, "unlock_step": 3, "coins": 100, "star": 2},
	"tower": {"title": "The Old Watchtower", "desc": "Vines climb the ruined watchtower north-west of the camp. Reach its top and open the cache.", "type": "chest", "target": "watchtower_top", "need": 1, "unlock_step": 4, "coins": 70, "star": 2},
	"sigils": {"title": "Lost Offerings", "desc": "Three Warden Sigils are hidden: the watchtower cache, the Frostpeak chest and the Crystal Hollow chest.", "type": "sigil", "target": "", "need": 3, "unlock_step": 5, "coins": 150, "star": 4},
}
const SIDE_ORDER := ["wolves", "crystals", "tower", "sigils"]

const UPGRADES := {
	"vit": {"name": "Vitality", "desc": "+20 max health", "max": 5, "coins": 40, "step": 35, "star": 1, "essence": 0},
	"end": {"name": "Endurance", "desc": "+15 max stamina", "max": 5, "coins": 35, "step": 30, "star": 1, "essence": 0},
	"spi": {"name": "Spirit", "desc": "+15 max focus", "max": 5, "coins": 35, "step": 30, "star": 0, "essence": 0},
	"might": {"name": "Might", "desc": "+4 sword damage", "max": 5, "coins": 45, "step": 40, "star": 0, "essence": 1},
	"tonic": {"name": "Tonic Pouch", "desc": "+1 Ember Tonic capacity", "max": 2, "coins": 60, "step": 55, "star": 2, "essence": 0},
}
const UPGRADE_ORDER := ["vit", "end", "spi", "might", "tonic"]

# Hidden corners of the valley. Nothing in the HUD points at them; curious
# Wayfinders find them by wandering, tapping and listening.
const SECRET_INFO := {
	"rune_camp": {"name": "Hearth Whisper", "hint": "A rune stone sleeps in the grass west of Camp Aurora."},
	"rune_whisper": {"name": "Root Song", "hint": "A rune stone waits at the north edge of Whisperwood Glade."},
	"rune_ruins": {"name": "Warden's Echo", "hint": "Look south of the Ashen Ruins for a lone standing stone."},
	"rune_frost": {"name": "Frostbound Oath", "hint": "High on Frostpeak, off the beaten slope."},
	"rune_lake": {"name": "Lake's Memory", "hint": "On the green south shore of Mirror Lake."},
	"rune_hollow": {"name": "Crystal Chorus", "hint": "Among the outer spires of Crystal Hollow."},
	"rune_caldera": {"name": "Ember Pact", "hint": "Just outside the Ember Caldera's ring of standing stones."},
	"stew": {"name": "Brann's Secret Recipe", "hint": "Something smells good at camp."},
	"dummy_patient": {"name": "The Patient Dummy", "hint": "The training dummy has taken plenty of blows. Maybe forty is the magic number."},
	"konami": {"name": "The Old Code", "hint": "An old code echoes from a bygone age: up, up, down, down, left, right, left, right, B, A."},
	"title_tap": {"name": "The Valley Remembers", "hint": "Tap the WILDLANDS title seven times."},
}
const SECRET_ORDER := ["rune_camp", "rune_whisper", "rune_ruins", "rune_frost", "rune_lake", "rune_hollow", "rune_caldera", "stew", "dummy_patient", "konami", "title_tap"]
const RUNE_STONES := [
	{"id": "rune_camp", "pos": [-41.5, 131.0], "title": "Hearth Whisper", "text": "The stone is warm, as if it sat by the fire. Carved words glow faintly: 'Rest is not a detour, Wayfinder. It is the road.'"},
	{"id": "rune_whisper", "pos": [-136.0, 24.0], "title": "Root Song", "text": "Beneath your palm the stone hums a low note. The pines answer with a slow creak, like an old song remembered."},
	{"id": "rune_ruins", "pos": [-128.0, 103.0], "title": "Warden's Echo", "text": "An echo of a voice that has long since gone: 'We lit the first flame not to rule, but so that others could find their way home.'"},
	{"id": "rune_frost", "pos": [-170.0, -108.0], "title": "Frostbound Oath", "text": "Ice films the rune, yet the letters burn clear: 'What the cold preserves, the dawn remembers.'"},
	{"id": "rune_lake", "pos": [50.0, 126.0], "title": "Lake's Memory", "text": "Ripples gather on the stone though no water touches it. For a breath you see the shrine whole, above the waves."},
	{"id": "rune_hollow", "pos": [176.0, 34.0], "title": "Crystal Chorus", "text": "The rune stone sings back at the spires, one clear bell of a note. For a moment, every crystal hums in tune."},
	{"id": "rune_caldera", "pos": [150.0, -84.0], "title": "Ember Pact", "text": "The rune is scorched black. One line survives: 'The Gloom is only fire that forgot it was warm.'"},
]
const REGION_FLAVOR := {
	"Camp Aurora": "Camp Aurora. The last hearth before the wild.",
	"Whisperwood Glade": "Whisperwood Glade. The old pines lean in to listen.",
	"Riven Bridge": "Riven Bridge. Three hundred years, and still it holds.",
	"Ashen Ruins": "Ashen Ruins. The first flame once burned here.",
	"Frostpeak": "Frostpeak. Snow keeps the valley's coldest promise.",
	"Sunken Shrine": "Sunken Shrine. The lake took the shrine, not its fire.",
	"Ember Caldera": "Ember Caldera. The Gloom's heart beats under the stones.",
	"Old Watchtower": "Old Watchtower. Ivy holds what stone forgets.",
	"Crystal Hollow": "Crystal Hollow. Listen: the crystals hum at dusk.",
	"Mirror Lake": "Mirror Lake. The sky sleeps on the water.",
}

const ENEMY_DEFS := {
	"gloomling": {"name": "Gloomling", "hp": 34.0, "dmg": 8.0, "speed": 4.6, "atk_range": 2.1, "aggro": 15.0, "windup": 0.35, "cooldown": 1.5, "coins": 6, "essence": 1, "scale": 0.8, "ranged": false, "splash": 0.0},
	"wolf": {"name": "Gloom Wolf", "hp": 58.0, "dmg": 12.0, "speed": 6.5, "atk_range": 2.4, "aggro": 20.0, "windup": 0.38, "cooldown": 1.3, "coins": 9, "essence": 1, "scale": 1.0, "ranged": false, "splash": 0.0},
	"wraith": {"name": "Gloom Wraith", "hp": 46.0, "dmg": 10.0, "speed": 3.7, "atk_range": 13.0, "aggro": 22.0, "windup": 0.7, "cooldown": 2.2, "coins": 11, "essence": 2, "scale": 1.0, "ranged": true, "splash": 0.0},
	"sentinel": {"name": "Stone Sentinel", "hp": 150.0, "dmg": 20.0, "speed": 3.0, "atk_range": 2.9, "aggro": 17.0, "windup": 0.8, "cooldown": 2.0, "coins": 22, "essence": 3, "scale": 1.35, "ranged": false, "splash": 3.8},
	"hollow_warden": {"name": "The Hollow Warden", "hp": 950.0, "dmg": 26.0, "speed": 3.5, "atk_range": 4.4, "aggro": 45.0, "windup": 0.7, "cooldown": 1.6, "coins": 250, "essence": 15, "scale": 2.4, "ranged": false, "splash": 6.5},
}

# runtime references set by main.gd
var main: Node = null
var world: Node = null
var player: Node = null
var ui: Node = null
var audio: Node = null
var fx: Node = null

# persistent state
var coins := 0
var starstone := 0
var essence := 0
var upgrades := {"vit": 0, "end": 0, "spi": 0, "might": 0, "tonic": 0}
var tonic_count := 3
var crystals: Array = []
var chests: Dictionary = {}
var beacons: Dictionary = {}
var flags: Dictionary = {"dummy_hits": 0, "sigils": 0, "boss_dead": false, "ending": false, "tower_top": false}
var main_step := 0
var main_have := 0
var side: Dictionary = {"wolves": 0, "crystals": 0, "tower": 0, "sigils": 0}
var day := 1
var day_time := 0.36
var checkpoint := "camp"
var play_seconds := 0.0
var stats := {"kills": 0, "deaths": 0, "chests": 0, "crystals": 0}
var settings := {"quality": 2, "music": 0.7, "sfx": 0.85, "sens": 1.0, "move_mode": "tap", "auto_attack": true}
var has_save := false
var in_title := true
var pending_secrets: Array = []

# content data
var pois: Dictionary = {}
var world_meta: Dictionary = {}
var chest_data: Array = []
var crystal_positions: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_world_meta()
	_setup_content()
	has_save = FileAccess.file_exists(SAVE_PATH)


func _load_world_meta() -> void:
	var txt := FileAccess.get_file_as_string("res://assets/world_pois.json")
	if txt.is_empty():
		txt = FileAccess.get_file_as_string("res://assets/world_pois.json")
	var data = JSON.parse_string(txt)
	if data is Dictionary:
		world_meta = data
		for p in data.get("pois", []):
			pois[p["id"]] = p


func _setup_content() -> void:
	crystal_positions = [
		[-40.0, 116.0], [-4.0, 154.0], [-134.0, 8.0], [-152.0, 52.0], [-88.0, 62.0], [-66.0, -54.0],
		[-168.0, -92.0], [-128.0, -64.0], [8.0, 6.0], [112.0, 28.0], [174.0, 66.0], [134.0, -64.0],
	]
	chest_data = [
		{"id": "camp_cache", "pos": Vector2(-17.0, 126.0), "coins": 25, "star": 1, "essence": 0, "sigil": false, "name": "Wayfarer's Chest"},
		{"id": "whisper_chest", "pos": Vector2(-130.0, 46.0), "coins": 30, "star": 2, "essence": 1, "sigil": false, "name": "Mossy Chest"},
		{"id": "riven_chest", "pos": Vector2(12.0, 54.0), "coins": 35, "star": 2, "essence": 1, "sigil": false, "name": "River Chest"},
		{"id": "ruins_chest1", "pos": Vector2(-98.0, 68.0), "coins": 40, "star": 2, "essence": 2, "sigil": false, "name": "Ruined Chest"},
		{"id": "ruins_chest2", "pos": Vector2(-126.0, 100.0), "coins": 45, "star": 3, "essence": 2, "sigil": false, "name": "Warden's Chest"},
		{"id": "watchtower_top", "pos": Vector2(-72.0, -28.0), "coins": 50, "star": 3, "essence": 2, "sigil": true, "name": "Watchtower Cache"},
		{"id": "frost_chest", "pos": Vector2(-158.0, -132.0), "coins": 60, "star": 4, "essence": 2, "sigil": true, "name": "Frostbound Chest"},
		{"id": "hollow_chest", "pos": Vector2(158.0, 38.0), "coins": 60, "star": 4, "essence": 2, "sigil": true, "name": "Crystal Chest"},
		{"id": "shrine_chest", "pos": Vector2(56.0, 100.0), "coins": 70, "star": 4, "essence": 3, "sigil": false, "name": "Sunken Chest"},
		{"id": "caldera_chest", "pos": Vector2(142.0, -94.0), "coins": 90, "star": 5, "essence": 4, "sigil": false, "name": "Ember Chest"},
	]


# ------------------------------------------------------------ derived stats
func max_hp() -> float:
	return 100.0 + 20.0 * upgrades["vit"]


func max_stamina() -> float:
	return 100.0 + 15.0 * upgrades["end"] + 8.0 * crystals.size()


func max_focus() -> float:
	return 100.0 + 15.0 * upgrades["spi"]


func attack_power() -> float:
	return 14.0 + 4.0 * upgrades["might"] + (6.0 if flags.get("sigil_charm", false) else 0.0)


func tonic_max() -> int:
	return 3 + upgrades["tonic"]


func crystals_total() -> int:
	return crystal_positions.size()


func beacons_lit() -> int:
	var n := 0
	for k in beacons:
		if beacons[k]:
			n += 1
	return n


func sky_is_night() -> bool:
	if main != null and main.get("sky") != null:
		return main.sky.is_night()
	return false


func secrets_total() -> int:
	return SECRET_ORDER.size()


func has_secret(id: String) -> bool:
	if not SECRET_INFO.has(id):
		return false
	return bool(flags.get("secret_" + id, false)) or pending_secrets.has(id)


func secrets_found() -> int:
	var n := 0
	for id in SECRET_ORDER:
		if has_secret(id):
			n += 1
	return n


func rune_stones_found() -> int:
	var n := 0
	for rs in RUNE_STONES:
		if has_secret(str(rs["id"])):
			n += 1
	return n


func find_secret(id: String, reward_coins := 0, reward_star := 0) -> bool:
	if not SECRET_INFO.has(id) or has_secret(id):
		return false
	var info: Dictionary = SECRET_INFO[id]
	if in_title:
		# Remember it and apply it when the journey starts, so a title-screen
		# secret can never overwrite or create save data by itself.
		pending_secrets.append(id)
	else:
		flags["secret_" + id] = true
		if reward_coins > 0:
			coins += reward_coins
		if reward_star > 0:
			starstone += reward_star
		save_game()
	toast.emit("Secret found: %s  (%d/%d)" % [info["name"], secrets_found(), secrets_total()], "secret")
	changed.emit()
	return true


func apply_pending_secrets() -> void:
	if pending_secrets.is_empty():
		return
	for id in pending_secrets:
		if SECRET_INFO.has(id):
			flags["secret_" + id] = true
	pending_secrets.clear()


func poi_pos(id: String) -> Vector2:
	if pois.has(id):
		return Vector2(pois[id]["x"], pois[id]["z"])
	return Vector2.ZERO


func poi_pos_vec3(id: String) -> Vector3:
	var p := poi_pos(id)
	var y := 10.0
	if world != null:
		y = world.height(p.x, p.y)
	return Vector3(p.x, y, p.y)


func region_name(x: float, z: float) -> String:
	var best := ""
	var bd := 1e9
	for id in pois:
		var p: Dictionary = pois[id]
		var d := Vector2(x - p["x"], z - p["z"]).length() - float(p["r"])
		if d < bd:
			bd = d
			best = p["name"]
	if bd < 34.0:
		return best
	return "The Wild Valley"


# --------------------------------------------------------------- currency
func add_coins(n: int) -> void:
	coins += n
	changed.emit()


func add_starstone(n: int) -> void:
	starstone += n
	changed.emit()


func add_essence(n: int) -> void:
	essence += n
	changed.emit()


func upgrade_cost(id: String, level: int) -> Dictionary:
	var u: Dictionary = UPGRADES[id]
	return {
		"coins": int(u["coins"]) + int(u["step"]) * level,
		"star": int(u["star"]) * (level + 1),
		"essence": int(u["essence"]) * (level + 1),
	}


func can_buy_upgrade(id: String) -> bool:
	var u: Dictionary = UPGRADES[id]
	var lv: int = upgrades[id]
	if lv >= int(u["max"]):
		return false
	var c := upgrade_cost(id, lv)
	return coins >= c["coins"] and starstone >= c["star"] and essence >= c["essence"]


func buy_upgrade(id: String) -> bool:
	if not can_buy_upgrade(id):
		return false
	var lv: int = upgrades[id]
	var c := upgrade_cost(id, lv)
	coins -= c["coins"]
	starstone -= c["star"]
	essence -= c["essence"]
	upgrades[id] = lv + 1
	if id == "tonic":
		tonic_count = tonic_max()
	if player != null and player.has_method("refresh_stats"):
		player.refresh_stats(true)
	changed.emit()
	return true


func buy_tonics() -> bool:
	if coins < 20 or tonic_count >= tonic_max():
		return false
	coins -= 20
	tonic_count = tonic_max()
	changed.emit()
	return true


func buy_starstone() -> bool:
	if coins < 45:
		return false
	coins -= 45
	starstone += 1
	changed.emit()
	return true


# ----------------------------------------------------------------- quests
func main_objective() -> Dictionary:
	if main_step >= MAIN.size():
		return {"text": "The valley is free. Explore as you wish.", "type": "done", "target": "", "need": 1, "have": 1}
	var o: Dictionary = MAIN[main_step]
	return {"text": o["text"], "type": o["type"], "target": o["target"], "need": o["need"], "have": main_have}


func side_objective(id: String) -> Dictionary:
	var s: Dictionary = SIDES[id]
	var have := 0
	match s["type"]:
		"kill":
			have = int(side.get("_have", 0))
			if id == "wolves":
				have = side["wolves"]
		"crystal":
			have = side["crystals"]
		"chest":
			have = side["tower"]
		"sigil":
			have = side["sigils"]
	return {"text": s["desc"], "have": min(have, int(s["need"])), "need": s["need"], "state": side[id]}


func notify(kind: String, target: String = "", amount: int = 1) -> void:
	# main quest
	if main_step < MAIN.size():
		var o: Dictionary = MAIN[main_step]
		if o["type"] == kind and str(o["target"]) == target:
			main_have += amount
			if main_have >= int(o["need"]):
				_complete_main_step()
	# side quests
	for id in SIDE_ORDER:
		if side[id] != 1:
			continue
		var s: Dictionary = SIDES[id]
		if s["type"] != kind:
			continue
		if str(s["target"]) != "" and str(s["target"]) != target:
			continue
		if kind == "crystal":
			side["crystals"] = crystals.size()
		elif kind == "sigil":
			side["sigils"] = int(flags.get("sigils", 0))
		elif kind == "chest":
			side["tower"] = 1
		elif id == "wolves":
			side["wolves"] = int(flags.get("wolves_killed", 0))
		_check_side(id)
	changed.emit()


func _complete_main_step() -> void:
	if main_step >= MAIN.size():
		return
	var o: Dictionary = MAIN[main_step]
	main_step += 1
	main_have = 0
	coins += int(o["coins"])
	starstone += int(o["star"])
	if player != null and player.has_method("refresh_stats"):
		player.refresh_stats(false)
	_unlock_sides()
	quest_done.emit("Quest complete", "Main story advanced")
	toast.emit("+%d coins  +%d Starstone" % [int(o["coins"]), int(o["star"])], "reward")
	changed.emit()
	save_game()
	if main_step >= MAIN.size():
		main_finished.emit()


func _unlock_sides() -> void:
	for id in SIDE_ORDER:
		if side[id] == 0 and main_step >= int(SIDES[id]["unlock_step"]):
			side[id] = 1
			toast.emit("New side quest: " + str(SIDES[id]["title"]), "quest")
			changed.emit()


func _check_side(id: String) -> void:
	var s: Dictionary = SIDES[id]
	var have := 0
	match s["type"]:
		"crystal": have = side["crystals"]
		"sigil": have = side["sigils"]
		"chest": have = side["tower"]
		_: have = side["wolves"]
	if have >= int(s["need"]):
		side[id] = 2
		coins += int(s["coins"])
		starstone += int(s["star"])
		if id == "crystals":
			flags["crystal_charm"] = true
			toast.emit("Warden's Charm: +10 max stamina", "reward")
		elif id == "sigils":
			flags["sigil_charm"] = true
			toast.emit("Ember Charm: +6 sword damage", "reward")
		if player != null and player.has_method("refresh_stats"):
			player.refresh_stats(false)
		quest_done.emit("Side quest complete", str(s["title"]))
		toast.emit("+%d coins  +%d Starstone" % [int(s["coins"]), int(s["star"])], "reward")
		save_game()


# ------------------------------------------------------------- save / load
func reset_state() -> void:
	coins = 0
	starstone = 0
	essence = 0
	upgrades = {"vit": 0, "end": 0, "spi": 0, "might": 0, "tonic": 0}
	tonic_count = 3
	crystals = []
	chests = {}
	beacons = {}
	flags = {"dummy_hits": 0, "sigils": 0, "boss_dead": false, "ending": false, "tower_top": false}
	main_step = 0
	main_have = 0
	side = {"wolves": 0, "crystals": 0, "tower": 0, "sigils": 0}
	day = 1
	day_time = 0.36
	checkpoint = "camp"
	play_seconds = 0.0
	stats = {"kills": 0, "deaths": 0, "chests": 0, "crystals": 0}


func save_game() -> void:
	var data := {
		"version": VERSION, "coins": coins, "starstone": starstone, "essence": essence,
		"upgrades": upgrades, "tonic_count": tonic_count, "crystals": crystals,
		"chests": chests, "beacons": beacons, "flags": flags, "main_step": main_step,
		"main_have": main_have, "side": side, "day": day, "day_time": day_time,
		"checkpoint": checkpoint, "play_seconds": play_seconds, "stats": stats,
		"settings": settings,
	}
	var pos := Vector3.ZERO
	if player != null:
		pos = player.position
	data["player"] = [pos.x, pos.y, pos.z]
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data))
		has_save = true


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var txt := FileAccess.get_file_as_string(SAVE_PATH)
	var d = JSON.parse_string(txt)
	if not (d is Dictionary):
		return false
	reset_state()
	coins = int(d.get("coins", 0))
	starstone = int(d.get("starstone", 0))
	essence = int(d.get("essence", 0))
	var up = d.get("upgrades", {})
	if up is Dictionary:
		for k in upgrades:
			upgrades[k] = int(up.get(k, 0))
	tonic_count = int(d.get("tonic_count", 3))
	crystals = []
	for c in d.get("crystals", []):
		crystals.append(int(c))
	var ch = d.get("chests", {})
	if ch is Dictionary:
		chests = ch.duplicate()
	var bc = d.get("beacons", {})
	if bc is Dictionary:
		beacons = bc.duplicate()
	var fl = d.get("flags", {})
	if fl is Dictionary:
		for k in fl:
			flags[k] = fl[k]
	main_step = int(d.get("main_step", 0))
	main_have = int(d.get("main_have", 0))
	var sd = d.get("side", {})
	if sd is Dictionary:
		for k in side:
			side[k] = int(sd.get(k, 0))
	day = int(d.get("day", 1))
	day_time = float(d.get("day_time", 0.36))
	checkpoint = str(d.get("checkpoint", "camp"))
	play_seconds = float(d.get("play_seconds", 0.0))
	var st = d.get("stats", {})
	if st is Dictionary:
		for k in stats:
			stats[k] = int(st.get(k, 0))
	var se = d.get("settings", {})
	if se is Dictionary:
		for k in settings:
			settings[k] = se.get(k, settings[k])
	has_save = true
	return true


func delete_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	has_save = false


func set_setting(key: String, value) -> void:
	settings[key] = value
	settings_changed.emit()
	changed.emit()
