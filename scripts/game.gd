class_name Game
extends Node

static var main: Main
static var world: World
static var player: Player
static var fx: FX
static var audio: Audio
static var stats: Dictionary = {}
static var settings: Dictionary = {"sens": 1.0}
static var sky_is_night := func() -> bool: return false
static var ENEMY_DEFS: Dictionary = {
	"gloomling": {"hp": 30, "scale": 1.0, "ranged": false, "splash": 0.0, "coins": 5, "essence": 1, "speed": 4.0, "aggro": 12.0, "dmg": 6.0, "atk_range": 1.6, "windup": 0.5, "cooldown": 1.2},
	"wolf": {"hp": 45, "scale": 1.1, "ranged": false, "splash": 0.0, "coins": 8, "essence": 2, "speed": 5.5, "aggro": 14.0, "dmg": 10.0, "atk_range": 1.8, "windup": 0.45, "cooldown": 1.0},
	"wraith": {"hp": 60, "scale": 1.0, "ranged": true, "splash": 0.0, "coins": 12, "essence": 3, "speed": 3.8, "aggro": 16.0, "dmg": 12.0, "atk_range": 9.0, "windup": 0.6, "cooldown": 1.4},
}
static var version := "1.2.1"

static func add_coins(_n): pass
static func add_essence(_n): pass
static func max_hp() -> float: return 100.0
static func max_stamina() -> float: return 100.0
static func max_focus() -> float: return 100.0
static func attack_power() -> float: return 10.0
static func notify(_t, _k, _n): pass
static func toast(_m, _t): pass
static func banner(_t, _s): pass
static func changed := Signal()
