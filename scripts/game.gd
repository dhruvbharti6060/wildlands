extends Node
## Wildlands: Ember Valley - global game state, quests, shop, save/load.
## Autoloaded as "Game". Holds no scene nodes of its own except references.

signal changed
signal toast(text: String, kind: String)
signal quest_done(title: String, subtitle: String)
signal banner(text: String, subtitle: String)
signal main_finished
signal settings_changed

const VERSION := "1.2.2"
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
var