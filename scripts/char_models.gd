class_name CharModels
extends RefCounted
## Model definitions for the rigid characters: explorer (player), wraith,
## stone sentinel / boss, and four quadrupeds (wolf, gloomling, deer, rabbit).
## Every model is built from rigid tubes, ellipsoids and boxes (no skinning).

# ----------------------------------------------------------------- configs
static func player_cfg() -> Dictionary:
	return {
		"kind": "player", "bulk": 1.0,
		"skin": Color(0.80, 0.59, 0.45), "cloth": Color(0.20, 0.30, 0.22),
		"leather": Color(0.33, 0.21, 0.12), "metal": Color(0.62, 0.65, 0.70),
		"cloak": Color(0.17, 0.25, 0.21), "hair": Color(0.20, 0.14, 0.09),
		"accent": Color(0.55, 0.15, 0.11),
		"pack": true, "cape": true, "robe": false, "hood": false,
		"core": false, "antlers": false, "stone": false,
	}


static func humanoid_cfg(kind: String) -> Dictionary:
	if kind == "wraith":
		return {
			"kind": "wraith", "bulk": 0.96,
			"skin": Color(0.03, 0.025, 0.05), "cloth": Color(0.07, 0.055, 0.12),
			"leather": Color(0.05, 0.04, 0.09), "metal": Color(0.25, 0.22, 0.32),
			"cloak": Color(0.055, 0.045, 0.10), "hair": Color(0.04, 0.03, 0.07),
			"accent": Color(0.10, 0.08, 0.16), "glow": Color(0.45, 0.9, 1.0),
			"pack": false, "cape": false, "robe": true, "hood": true,
			"core": true, "antlers": false, "stone": false,
		}
	var boss := kind == "hollow_warden"
	return {
		"kind": kind, "bulk": 1.3 if boss else 1.18,
		"skin": Color(0.36, 0.35, 0.38), "cloth": Color(0.44, 0.43, 0.46),
		"leather": Color(0.16, 0.15, 0.17), "metal": Color(0.50, 0.50, 0.55),
		"cloak": Color(0.09, 0.08, 0.12), "hair": Color(0.12, 0.11, 0.13),
		"accent": Color(0.22, 0.21, 0.24),
		"glow": Color(1.0, 0.55, 0.15) if boss else Color(0.55, 0.9, 1.0),
		"pack": false, "cape": boss, "robe": false, "hood": false,
		"core": true, "antlers": boss, "stone": true,
	}


static func quad_cfg(kind: String) -> Dictionary:
	match kind:
		"gloomling":
			return {
				"kind": "gloomling", "fur": Color(0.055, 0.045, 0.10), "belly": Color(0.10, 0.085, 0.16),
				"dark": Color(0.03, 0.025, 0.05), "glow": Color(0.85, 0.45, 1.0),
				"body_y": 0.50, "body_half": 0.30, "body_r": 0.27,
				"hip_y": 0.44, "knee_y": 0.23, "leg_x": 0.20, "leg_r": 0.065,
				"front_z": -0.20, "hind_z": 0.22, "bend_h": 0.04,
				"neck": Vector3(0, 0.62, -0.30), "neck_r": 0.11,
				"head": Vector3(0, 0.78, -0.46), "head_r": 0.25, "snout": 0.10, "snout_r": 0.11,
				"ear_h": 0.10, "ear_out": 0.06, "spikes": true,
				"tail": [Vector3(0, 0.58, 0.30), Vector3(0, 0.56, 0.48), Vector3(0, 0.44, 0.60)],
				"tail_r": [0.06, 0.045, 0.02],
			}
		"deer":
			return {
				"kind": "deer", "fur": Color(0.46, 0.32, 0.20), "belly": Color(0.72, 0.63, 0.50),
				"dark": Color(0.14, 0.10, 0.07), "horn": Color(0.62, 0.55, 0.42),
				"body_y": 1.02, "body_half": 0.42, "body_r": 0.23,
				"hip_y": 0.96, "knee_y": 0.52, "leg_x": 0.155, "leg_r": 0.050,
				"front_z": -0.30, "hind_z": 0.36, "bend_h": 0.07,
				"neck": Vector3(0, 1.22, -0.44), "neck_r": 0.095,
				"head": Vector3(0, 1.58, -0.56), "head_r": 0.13, "snout": 0.17, "snout_r": 0.07,
				"ear_h": 0.20, "ear_out": 0.17, "ear_back": 0.02, "ear_r": 0.055,
				"tail": [Vector3(0, 1.10, 0.42), Vector3(0, 1.06, 0.52), Vector3(0, 0.98, 0.56)],
				"tail_r": [0.055, 0.045, 0.02],
			}
		"rabbit":
			return {
				"kind": "rabbit", "fur": Color(0.55, 0.50, 0.44), "belly": Color(0.90, 0.88, 0.84),
				"dark": Color(0.25, 0.22, 0.20),
				"body_y": 0.21, "body_half": 0.17, "body_r": 0.145,
				"hip_y": 0.17, "knee_y": 0.095, "leg_x": 0.095, "leg_r": 0.038,
				"front_z": -0.11, "hind_z": 0.14, "bend_h": 0.04,
				"neck": Vector3(0, 0.30, -0.16), "neck_r": 0.06,
				"head": Vector3(0, 0.39, -0.22), "head_r": 0.085, "snout": 0.07, "snout_r": 0.04,
				"ear_h": 0.25, "ear_out": -0.01, "ear_back": 0.07, "ear_r": 0.036,
				"tail": [Vector3(0, 0.24, 0.18), Vector3(0, 0.27, 0.24), Vector3(0, 0.25, 0.27)],
				"tail_r": [0.045, 0.05, 0.02],
			}
		_:
			return {
				"kind": "wolf", "fur": Color(0.09, 0.075, 0.13), "belly": Color(0.14, 0.11, 0.18),
				"dark": Color(0.04, 0.035, 0.06), "glow": Color(0.72, 0.35, 1.0),
				"body_y": 0.88, "body_half": 0.46, "body_r": 0.25,
				"hip_y": 0.82, "knee_y": 0.43, "leg_x": 0.17, "leg_r": 0.075,
				"front_z": -0.34, "hind_z": 0.38, "bend_h": 0.05,
				"neck": Vector3(0, 1.00, -0.46), "neck_r": 0.125,
				"head": Vector3(0, 1.10, -0.68), "head_r": 0.185, "snout": 0.24, "snout_r": 0.095,
				"ear_h": 0.15, "ear_out": 0.05, "spikes": true,
				"tail": [Vector3(0, 0.94, 0.44), Vector3(0, 0.92, 0.70), Vector3(0, 0.80, 0.92)],
				"tail_r": [0.085, 0.075, 0.03],
			}


# ------------------------------------------------------------- humanoid build
static func build_humanoid(cfg: Dictionary) -> CharRig:
	var rig := CharRig.new()
	rig.kind = str(cfg["kind"])
	var m := {}
	m["skin"] = Kit.mat(cfg["skin"], 0.72)
	m["cloth"] = Kit.mat(cfg["cloth"], 0.88)
	m["leather"] = Kit.mat(cfg["leather"], 0.76)
	m["metal"] = Kit.mat(cfg["metal"], 0.34, 0.82)
	m["cloak"] = Kit.mat(cfg["cloak"], 0.94)
	m["hair"] = Kit.mat(cfg["hair"], 0.82)
	m["accent"] = Kit.mat(cfg["accent"], 0.86)
	m["eye"] = Kit.mat(Color(0.05, 0.045, 0.045), 0.3)
	if cfg.has("glow"):
		m["glow"] = Kit.mat(cfg["glow"], 0.3, 0.0, cfg["glow"], 4.0)
	rig.mats = m

	var bulk: float = cfg.get("bulk", 1.0)
	var lx := 0.105 * bulk
	var ax := 0.25 * bulk
	var defs := [
		["hips", "", Vector3(0, 0.95, 0)], ["spine", "hips", Vector3(0, 1.09, 0)],
		["chest", "spine", Vector3(0, 1.26, 0)], ["neck", "chest", Vector3(0, 1.50, 0)],
		["head", "neck", Vector3(0, 1.585, -0.005)],
		["shoulder_l", "chest", Vector3(0.11 * bulk, 1.44, 0)],
		["upperarm_l", "shoulder_l", Vector3(ax, 1.43, 0)],
		["forearm_l", "upperarm_l", Vector3(ax + 0.015, 1.13, 0)],
		["hand_l", "forearm_l", Vector3(ax + 0.02, 0.85, 0)],
		["shoulder_r", "chest", Vector3(-0.11 * bulk, 1.44, 0)],
		["upperarm_r", "shoulder_r", Vector3(-ax, 1.43, 0)],
		["forearm_r", "upperarm_r", Vector3(-ax - 0.015, 1.13, 0)],
		["hand_r", "forearm_r", Vector3(-ax - 0.02, 0.85, 0)],
		["thigh_l", "hips", Vector3(lx, 0.93, 0)], ["shin_l", "thigh_l", Vector3(lx + 0.006, 0.50, 0)],
		["foot_l", "shin_l", Vector3(lx + 0.006, 0.085, 0)],
		["thigh_r", "hips", Vector3(-lx, 0.93, 0)], ["shin_r", "thigh_r", Vector3(-lx - 0.006, 0.50, 0)],
		["foot_r", "shin_r", Vector3(-lx - 0.006, 0.085, 0)],
		["cape", "chest", Vector3(0, 1.44, 0.14 * bulk)],
	]
	CharRig._add_bones(rig, defs)
	rig.root_bone = "hips"
	var sk := CharRig.SkinBuilder.new(rig)
	var b: Dictionary = rig.bone
	var hips: Node3D = b["hips"]
	var spine: Node3D = b["spine"]
	var chest: Node3D = b["chest"]
	var neck: Node3D = b["neck"]
	var head: Node3D = b["head"]
	var cape_i: Node3D = b["cape"]
	var robe: bool = cfg.get("robe", false)
	var stone: bool = cfg.get("stone", false)
	var hood: bool = cfg.get("hood", false)

	# ---- pelvis, belt, torso
	sk.tube("leather", Vector3(0, 0.86, 0), Vector3(0, 1.01, 0), 0.150 * bulk, 0.163 * bulk, hips, spine, 0.35, 12, 0.76)
	sk.tube("leather", Vector3(0, 0.955, 0), Vector3(0, 1.025, 0), 0.176 * bulk, 0.176 * bulk, hips, hips, 0.0, 12, 0.78)
	sk.box("accent", Vector3(0, 0.99, -0.132 * bulk), Vector3(0.075, 0.075, 0.035), hips)
	sk.tube("cloth", Vector3(0, 1.0, 0), Vector3(0, 1.17, 0), 0.158 * bulk, 0.176 * bulk, spine, chest, 0.45, 12, 0.74)
	sk.tube("cloth", Vector3(0, 1.15, 0), Vector3(0, 1.42, 0), 0.176 * bulk, 0.20 * bulk, chest, chest, 0.0, 12, 0.74)
	# tunic hem below the belt
	sk.tube("cloth", Vector3(0, 0.80, 0), Vector3(0, 0.965, 0), 0.176 * bulk, 0.166 * bulk, hips, hips, 0.0, 12, 0.80)
	# chest plate + strap + belt pouch
	if cfg.get("armor", true):
		sk.ball("metal", Vector3(0, 1.31, -0.118 * bulk), Vector3(0.158 * bulk, 0.15 * bulk, 0.062), chest, 12, 7)
		sk.tube("accent", Vector3(-0.17 * bulk, 1.43, -0.07), Vector3(0.15 * bulk, 1.14, -0.125), 0.024, 0.024, chest, chest, 0.0, 6, 1.0)
		sk.box("leather", Vector3(0.165 * bulk, 0.955, 0.0), Vector3(0.07, 0.10, 0.10), hips)
	# shoulder pads
	for sx in [1.0, -1.0]:
		var ua := "upperarm_l" if sx > 0 else "upperarm_r"
		sk.ball("leather" if not stone else "metal", Vector3(sx * ax, 1.455, 0), Vector3(0.098 * bulk, 0.075 * bulk, 0.098 * bulk), b[ua], 10, 6)
		if stone:
			sk.tube("metal", Vector3(sx * ax * 1.05, 1.47, 0), Vector3(sx * ax * 1.35, 1.60, 0.02), 0.065, 0.012, b[ua], b[ua], 0.0, 6)

	# ---- neck and scarf
	sk.tube("skin", Vector3(0, 1.42, 0), Vector3(0, 1.57, -0.005), 0.056 * bulk, 0.052 * bulk, neck, head, 0.3, 10)
	sk.tube("accent", Vector3(0, 1.475, 0), Vector3(0, 1.535, 0), 0.085, 0.075, neck, neck, 0.0, 12, 0.9)

	# ---- head
	var hy := 1.655
	sk.ball("skin", Vector3(0, hy, -0.008), Vector3(0.105, 0.125, 0.115), head, 14, 9)
	sk.ball("skin", Vector3(0, hy - 0.065, -0.03), Vector3(0.086, 0.068, 0.094), head, 12, 7)
	if not stone:
		sk.ball("skin", Vector3(0, hy - 0.005, -0.122), Vector3(0.021, 0.032, 0.032), head, 8, 6)
		sk.ball("skin", Vector3(0, hy + 0.035, -0.10), Vector3(0.086, 0.022, 0.035), head, 10, 5)
		for sx in [1.0, -1.0]:
			sk.ball("skin", Vector3(sx * 0.104, hy + 0.0, 0.0), Vector3(0.018, 0.036, 0.024), head, 8, 5)
			sk.ball("eye", Vector3(sx * 0.042, hy + 0.012, -0.105), Vector3(0.015, 0.013, 0.012), head, 8, 5)
			sk.ball("skin", Vector3(sx * 0.042, hy + 0.030, -0.108), Vector3(0.030, 0.010, 0.014), head, 8, 4)
	else:
		for sx in [1.0, -1.0]:
			sk.ball("glow", Vector3(sx * 0.045, hy + 0.012, -0.104), Vector3(0.024, 0.014, 0.012), head, 8, 5)
		sk.box("accent", Vector3(0, hy + 0.02, -0.085), Vector3(0.16, 0.035, 0.06), head)
	if hood:
		sk.ball("cloak", Vector3(0, hy + 0.025, 0.035), Vector3(0.148, 0.162, 0.15), head, 14, 8)
		sk.ball("eye", Vector3(0, hy + 0.0, -0.092), Vector3(0.088, 0.105, 0.062), head, 12, 7)
		for sx in [1.0, -1.0]:
			sk.ball("glow", Vector3(sx * 0.042, hy + 0.010, -0.142), Vector3(0.020, 0.013, 0.010), head, 8, 5)
	else:
		sk.ball("hair", Vector3(0, hy + 0.055, 0.022), Vector3(0.111, 0.092, 0.118), head, 14, 8)
		sk.ball("hair", Vector3(0, hy + 0.01, 0.075), Vector3(0.10, 0.105, 0.062), head, 12, 7)
		sk.ball("skin", Vector3(0, hy - 0.10, -0.085), Vector3(0.05, 0.03, 0.035), head, 8, 5)
	if cfg.get("antlers", false):
		for sx in [1.0, -1.0]:
			var a0 := Vector3(sx * 0.06, hy + 0.115, 0.01)
			var a1 := a0 + Vector3(sx * 0.14, 0.24, 0.05)
			var a2 := a1 + Vector3(sx * 0.08, 0.20, -0.04)
			sk.tube("hair", a0, a1, 0.030, 0.022, head, head, 0.0, 6)
			sk.tube("hair", a1, a2, 0.022, 0.008, head, head, 0.0, 6)
			sk.tube("hair", a1, a1 + Vector3(sx * 0.17, 0.10, 0.03), 0.016, 0.006, head, head, 0.0, 6)
	if cfg.get("core", false):
		sk.ball("glow", Vector3(0, 1.31, -0.172 * bulk), Vector3(0.075, 0.095, 0.04), chest, 10, 6)

	# ---- arms
	for sx in [1.0, -1.0]:
		var ua_n := "upperarm_l" if sx > 0 else "upperarm_r"
		var fa_n := "forearm_l" if sx > 0 else "forearm_r"
		var hd_n := "hand_l" if sx > 0 else "hand_r"
		var ua_i: Node3D = b[ua_n]
		var fa_i: Node3D = b[fa_n]
		var hd_i: Node3D = b[hd_n]
		var x0: float = sx * ax
		sk.tube("cloth", Vector3(x0 * 0.86, 1.44, 0), Vector3(x0 + sx * 0.012, 1.14, 0), 0.074 * bulk, 0.060 * bulk, ua_i, fa_i, 0.35, 10)
		sk.tube("leather", Vector3(x0 + sx * 0.015, 1.135, 0), Vector3(x0 + sx * 0.020, 0.87, 0), 0.058 * bulk, 0.044 * bulk, fa_i, hd_i, 0.25, 10)
		sk.ball("leather", Vector3(x0 + sx * 0.020, 0.815, -0.008), Vector3(0.044, 0.062, 0.038), hd_i, 10, 6)
		sk.ball("leather", Vector3(x0 + sx * 0.020 - sx * 0.036, 0.845, -0.028), Vector3(0.019, 0.030, 0.020), hd_i, 8, 5)

	# ---- legs, boots, knees
	if robe:
		sk.tube("cloak", Vector3(0, 1.05, 0), Vector3(0, 0.04, 0.01), 0.185, 0.36, hips, hips, 0.0, 14, 0.86)
		sk.tube("cloth", Vector3(0, 0.90, 0), Vector3(0, 0.58, 0), 0.19, 0.25, hips, hips, 0.0, 12, 0.86)
	else:
		for sx in [1.0, -1.0]:
			var th_n := "thigh_l" if sx > 0 else "thigh_r"
			var sh_n := "shin_l" if sx > 0 else "shin_r"
			var ft_n := "foot_l" if sx > 0 else "foot_r"
			var th_i: Node3D = b[th_n]
			var sh_i: Node3D = b[sh_n]
			var ft_i: Node3D = b[ft_n]
			var x1: float = sx * lx
			var x2: float = sx * (lx + 0.006)
			sk.tube("cloth", Vector3(x1, 0.91, 0), Vector3(x2, 0.51, 0), 0.100 * bulk, 0.076 * bulk, th_i, sh_i, 0.35, 12)
			sk.ball("leather", Vector3(x2, 0.505, -0.035), Vector3(0.074 * bulk, 0.078, 0.070), sh_i, 10, 6)
			sk.tube("leather", Vector3(x2, 0.50, 0), Vector3(x2, 0.13, 0), 0.076 * bulk, 0.060 * bulk, sh_i, ft_i, 0.22, 12)
			sk.tube("leather", Vector3(x2, 0.455, 0), Vector3(x2, 0.53, 0), 0.086 * bulk, 0.084 * bulk, sh_i, sh_i, 0.0, 12)
			sk.ball("leather", Vector3(x2, 0.055, -0.06), Vector3(0.060 * bulk, 0.053, 0.128), ft_i, 12, 6)
			sk.ball("leather", Vector3(x2, 0.062, 0.042), Vector3(0.056 * bulk, 0.058, 0.062), ft_i, 10, 5)
			sk.box("accent", Vector3(x2, 0.014, -0.055), Vector3(0.105 * bulk, 0.028, 0.27), ft_i)

	# ---- explorer gear: pack, bedroll, straps
	if cfg.get("pack", false):
		sk.box("leather", Vector3(0, 1.28, 0.215), Vector3(0.33, 0.40, 0.19), chest)
		sk.box("leather", Vector3(0, 1.44, 0.225), Vector3(0.345, 0.10, 0.20), chest)
		sk.box("accent", Vector3(0, 1.30, 0.315), Vector3(0.20, 0.07, 0.02), chest)
		sk.box("accent", Vector3(0, 1.16, 0.315), Vector3(0.20, 0.05, 0.02), chest)
		sk.tube("leather", Vector3(-0.115, 1.455, 0.02), Vector3(-0.115, 1.20, -0.148), 0.022, 0.022, chest, chest, 0.0, 6)
		sk.tube("leather", Vector3(0.115, 1.455, 0.02), Vector3(0.115, 1.20, -0.148), 0.022, 0.022, chest, chest, 0.0, 6)
		sk.tube("accent", Vector3(-0.25, 1.535, 0.215), Vector3(0.25, 1.535, 0.215), 0.072, 0.072, chest, chest, 0.0, 10)
		sk.tube("accent", Vector3(-0.255, 1.535, 0.215), Vector3(-0.24, 1.535, 0.215), 0.079, 0.079, chest, chest, 0.0, 10)

	# ---- cape
	if cfg.get("cape", false):
		var c0 := Vector3(0, 1.43, 0.125 * bulk)
		var c1 := Vector3(0, 1.02, 0.165 * bulk)
		var c2 := Vector3(0, 0.56, 0.215 * bulk)
		sk.tube("cloak", c0, c1, 0.245 * bulk, 0.275 * bulk, chest, cape_i, 0.4, 12, 0.11)
		sk.tube("cloak", c1, c2, 0.275 * bulk, 0.315 * bulk, cape_i, cape_i, 0.0, 12, 0.11)

	sk.commit(rig, m)
	return rig


# ------------------------------------------------------------ quadruped build
static func build_quadruped(cfg: Dictionary) -> CharRig:
	var rig := CharRig.new()
	rig.kind = str(cfg["kind"])
	var m := {}
	m["fur"] = Kit.mat(cfg["fur"], 0.93)
	m["belly"] = Kit.mat(cfg["belly"], 0.93)
	m["dark"] = Kit.mat(cfg["dark"], 0.8)
	m["eye"] = Kit.mat(Color(0.05, 0.04, 0.04), 0.3)
	if cfg.has("glow"):
		m["glow"] = Kit.mat(cfg["glow"], 0.3, 0.0, cfg["glow"], 4.2)
	if cfg.has("horn"):
		m["horn"] = Kit.mat(cfg["horn"], 0.7)
	rig.mats = m

	var by: float = cfg["body_y"]
	var bh: float = cfg["body_half"]
	var br: float = cfg["body_r"]
	var hip_y: float = cfg["hip_y"]
	var knee_y: float = cfg["knee_y"]
	var leg_x: float = cfg["leg_x"]
	var leg_r: float = cfg["leg_r"]
	var fz: float = cfg["front_z"]
	var hz: float = cfg["hind_z"]
	var bend_h: float = cfg.get("bend_h", 0.05)
	var neck: Vector3 = cfg["neck"]
	var head: Vector3 = cfg["head"]
	var tail: Array = cfg["tail"]
	var defs := [
		["body", "", Vector3(0, by, 0)], ["neck", "body", neck], ["head", "neck", head],
		["tail1", "body", tail[0]], ["tail2", "tail1", tail[1]],
	]
	for sx in [1.0, -1.0]:
		var s := "l" if sx > 0 else "r"
		var xf: float = sx * leg_x
		var xh: float = sx * leg_x * 1.08
		defs.append(["upper_f_" + s, "body", Vector3(xf, hip_y, fz)])
		defs.append(["lower_f_" + s, "upper_f_" + s, Vector3(xf, knee_y, fz)])
		defs.append(["upper_h_" + s, "body", Vector3(xh, hip_y + 0.02, hz)])
		defs.append(["lower_h_" + s, "upper_h_" + s, Vector3(xh, knee_y, hz + bend_h)])
	CharRig._add_bones(rig, defs)
	rig.root_bone = "body"
	var b: Dictionary = rig.bone
	var body: Node3D = b["body"]
	var neck_i: Node3D = b["neck"]
	var head_i: Node3D = b["head"]
	var t1: Node3D = b["tail1"]
	var t2: Node3D = b["tail2"]
	var sk := CharRig.SkinBuilder.new(rig)

	# ---- torso
	sk.tube("fur", Vector3(0, by + 0.02, bh), Vector3(0, by, -bh), br * 0.80, br, body, body, 0.0, 14, 0.92)
	sk.ball("fur", Vector3(0, by + 0.02, bh * 0.88), Vector3(br * 0.86, br * 0.86, br * 0.80), body, 14, 8)
	sk.ball("fur", Vector3(0, by + 0.01, -bh * 0.86), Vector3(br * 1.0, br * 0.98, br * 0.86), body, 14, 8)
	sk.ball("belly", Vector3(0, by - br * 0.52, -0.02), Vector3(br * 0.78, br * 0.56, bh * 0.88), body, 12, 7)

	# ---- neck and head
	var nr: float = cfg.get("neck_r", 0.13)
	sk.tube("fur", neck, head + Vector3(0, -0.04, 0.05), nr * 1.1, nr * 0.88, neck_i, head_i, 0.45, 10)
	var hr: float = cfg.get("head_r", 0.19)
	sk.ball("fur", head, Vector3(hr, hr * 0.92, hr * 1.06), head_i, 14, 8)
	var sn: float = cfg.get("snout", 0.24)
	var sr: float = cfg.get("snout_r", hr * 0.52)
	var s0 := head + Vector3(0, -0.02, -hr * 0.5)
	var s1 := head + Vector3(0, -0.05, -hr * 0.5 - sn)
	sk.tube("fur", s0, s1, sr * 0.95, sr * 0.62, head_i, head_i, 0.0, 10)
	sk.ball("belly", head + Vector3(0, -0.035, -hr * 0.5 - sn * 0.55), Vector3(sr * 0.86, sr * 0.62, sn * 0.42), head_i, 10, 5)
	sk.ball("dark", s1 + Vector3(0, 0.02, 0.01), Vector3(sr * 0.5, sr * 0.42, sr * 0.36), head_i, 8, 5)
	var er: float = cfg.get("eye_r", hr * 0.16)
	for sx in [1.0, -1.0]:
		var ep := head + Vector3(sx * hr * 0.48, hr * 0.20, -hr * 0.78)
		if cfg.has("glow"):
			sk.ball("glow", ep, Vector3(er, er, er * 0.7), head_i, 8, 5)
		else:
			sk.ball("eye", ep, Vector3(er, er, er * 0.7), head_i, 8, 5)
		# ears
		var eh: float = cfg.get("ear_h", 0.16)
		var eout: float = cfg.get("ear_out", 0.05)
		var eback: float = cfg.get("ear_back", 0.05)
		var er0: float = cfg.get("ear_r", eh * 0.30)
		var e0 := head + Vector3(sx * hr * 0.52, hr * 0.72, 0.02)
		var e1 := e0 + Vector3(sx * eout, eh, eback)
		sk.tube("fur", e0, e1, er0, er0 * 0.28, head_i, head_i, 0.0, 8)
	if cfg.get("antlers", false):
		for sx in [1.0, -1.0]:
			var a0 := head + Vector3(sx * 0.05, hr * 0.78, 0.0)
			var a1 := a0 + Vector3(sx * 0.13, 0.24, 0.05)
			var a2 := a1 + Vector3(sx * 0.07, 0.20, -0.03)
			sk.tube("horn", a0, a1, 0.024, 0.017, head_i, head_i, 0.0, 6)
			sk.tube("horn", a1, a2, 0.017, 0.006, head_i, head_i, 0.0, 6)
			sk.tube("horn", a1 - Vector3(sx * 0.05, -0.08, 0.0), a1 + Vector3(sx * 0.11, 0.09, 0.04), 0.013, 0.005, head_i, head_i, 0.0, 6)

	# ---- tail
	var tr: Array = cfg.get("tail_r", [0.085, 0.075, 0.03])
	sk.tube("fur", tail[0], tail[1], float(tr[0]), float(tr[1]), t1, t2, 0.45, 9)
	sk.tube("fur", tail[1], tail[2], float(tr[1]), float(tr[2]), t2, t2, 0.0, 9)

	# ---- spines on the back (gloom creatures)
	if cfg.get("spikes", false):
		for i in 6:
			var t := float(i) / 5.0
			var z := lerpf(bh * 0.75, -bh * 0.85, t)
			var base := Vector3(0, by + br * 0.86 - absf(z) * 0.14, z)
			var tip := base + Vector3(0, 0.16 + 0.07 * (i % 2) + (1.0 - t) * 0.05, 0.07)
			sk.tube("glow" if cfg.has("glow") else "dark", base, tip, 0.052, 0.006, body, body, 0.0, 6)

	# ---- legs
	for sx in [1.0, -1.0]:
		var s := "l" if sx > 0 else "r"
		for front in [true, false]:
			var pz: float = fz if front else hz
			var x: float = sx * leg_x * (1.0 if front else 1.08)
			var up: Node3D = b[("upper_f_" if front else "upper_h_") + s]
			var lo: Node3D = b[("lower_f_" if front else "lower_h_") + s]
			var bend: float = 0.0 if front else bend_h
			var top_r := leg_r * (1.45 if front else 1.95)
			var bot_r := leg_r * (1.10 if front else 1.05)
			sk.tube("fur", Vector3(x, hip_y + 0.06, pz), Vector3(x, knee_y, pz + bend), top_r, bot_r, up, lo, 0.35, 9)
			sk.tube("fur", Vector3(x, knee_y, pz + bend), Vector3(x, 0.055, pz + bend + (0.0 if front else 0.06)), leg_r * 1.0, leg_r * 0.80, lo, lo, 0.0, 9)
			sk.ball("dark", Vector3(x, 0.042, pz + bend + 0.06 - 0.06 * (0.0 if front else 1.0) - 0.035), Vector3(leg_r * 1.30, 0.044, leg_r * 1.85), lo, 9, 5)

	sk.commit(rig, m)
	return rig
