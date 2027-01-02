class_name UICore
extends CanvasLayer
## HUD, custom touch controls (multi-touch), title screen and all menus.


class ActionButton extends Control:
	var text := ""
	var sub := ""
	var base_col := Color(0.10, 0.12, 0.16, 0.72)
	var ring_col := Color(1.0, 0.80, 0.48, 0.88)
	var pressed := false
	var enabled := true
	var font_size := 24
	var sub_size := 13
	var cooldown := 0.0
	var highlight := 0.0

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5 - 3.0
		var a := base_col.a + (0.25 if pressed else 0.0)
		draw_circle(c, r, Color(base_col.r, base_col.g, base_col.b, a))
		if highlight > 0.01:
			draw_circle(c, r + 3.0, Color(ring_col.r, ring_col.g, ring_col.b, 0.25 * highlight))
		var rc := ring_col if enabled else Color(ring_col.r, ring_col.g, ring_col.b, 0.30)
		draw_arc(c, r, 0.0, TAU, 44, rc, 3.5, true)
		if cooldown > 0.01:
			draw_arc(c, r - 6.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(cooldown, 0.0, 1.0), 36, Color(1, 1, 1, 0.35), 5.0, true)
		var f := get_theme_default_font()
		var col := Color(1, 1, 1, 1.0 if enabled else 0.42)
		if sub != "":
			draw_string(f, Vector2(0, c.y + 1), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, col)
			draw_string(f, Vector2(0, c.y + 1 + sub_size + 4), sub, HORIZONTAL_ALIGNMENT_CENTER, size.x, sub_size, Color(col.r, col.g, col.b, 0.72))
		else:
			draw_string(f, Vector2(0, c.y + font_size * 0.34), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, col)


class Joystick extends Control:
	var vec := Vector2.ZERO
	var active := false
	var knob := Vector2.ZERO

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5 - 6.0
		draw_circle(c, r, Color(0.06, 0.08, 0.11, 0.42))
		draw_arc(c, r, 0.0, TAU, 48, Color(1, 0.86, 0.6, 0.35), 2.5, true)
		draw_arc(c, r * 0.55, 0.0, TAU, 36, Color(1, 0.86, 0.6, 0.16), 1.5, true)
		draw_circle(c + knob * r * 0.62, r * 0.36, Color(1.0, 0.84, 0.56, 0.55 if active else 0.34))
		draw_arc(c + knob * r * 0.62, r * 0.36, 0.0, TAU, 32, Color(1, 0.92, 0.75, 0.8), 2.5, true)


class Compass extends Control:
	var ui: UI
	func _draw() -> void:
		if ui == null:
			return
		var w := size.x
		var h := size.y
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.03, 0.05, 0.08, 0.55)
		sb.set_corner_radius_all(14)
		sb.border_color = Color(1.0, 0.82, 0.55, 0.22)
		sb.set_border_width_all(1)
		draw_style_box(sb, Rect2(0, 0, w, h))
		var f := get_theme_default_font()
		var bearing: float = -ui.player_bearing()
		var px_per_rad := (w * 0.5) / 1.45
		var cy := h * 0.5
		var cx := w * 0.5
		# cardinal directions
		var names := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
		for i in 8:
			var ang := TAU * float(i) / 8.0
			var diff := wrapf(ang - bearing, -PI, PI)
			if absf(diff) > 1.45:
				continue
			var x := cx + diff * px_per_rad
			var fade := clampf(1.0 - absf(diff) / 1.45, 0.0, 1.0)
			var big := i % 2 == 0
			var col := Color(1.0, 0.88, 0.62, fade * (0.95 if big else 0.5))
			if big:
				draw_string(f, Vector2(x - 20, cy + 7), names[i], HORIZONTAL_ALIGNMENT_CENTER, 40, 20 if i != 0 else 22, col, TextServer.JUSTIFICATION_NONE, TextServer.DIRECTION_AUTO, TextServer.ORIENTATION_HORIZONTAL)
			else:
				draw_circle(Vector2(x, cy + 3), 2.0, Color(col.r, col.g, col.b, fade * 0.5))
		# center notch
		draw_line(Vector2(cx, h - 10), Vector2(cx, h - 2), Color(1.0, 0.9, 0.7, 0.9), 2.0)
		# markers
		for m in ui.compass_markers:
			var b: float = m["bearing"]
			var diff2 := wrapf(b - bearing, -PI, PI)
			if absf(diff2) > 1.42:
				continue
			var x2 := cx + diff2 * px_per_rad
			var col2: Color = m["color"]
			var fade2 := clampf(1.0 - absf(diff2) / 1.42, 0.0, 1.0)
			var y := 16.0 if not m.get("pulse", false) else 13.0 + sin(Time.get_ticks_msec() * 0.006) * 2.0
			draw_colored_polygon(PackedVector2Array([Vector2(x2, y - 7), Vector2(x2 + 7, y + 4), Vector2(x2, y + 1), Vector2(x2 - 7, y + 4)]), Color(col2.r, col2.g, col2.b, fade2))


class MinimapOverlay extends Control:
	var ui: UI
	func _draw() -> void:
		if ui == null:
			return
		var s := size.x
		var p: Player = Game.player as Player
		if p == null:
			return
		# beacons
		for id in Game.BEACONS:
			var pos := Game.poi_pos(id)
			var mp := Vector2((pos.x + 480.0) / 960.0 * s, (pos.y + 480.0) / 960.0 * s)
			var c := Color(1.0, 0.62, 0.22) if Game.beacons.get(id, false) else Color(0.62, 0.42, 0.95, 0.9)
			draw_circle(mp, 4.0, c)
			draw_arc(mp, 5.5, 0.0, TAU, 16, Color(0, 0, 0, 0.6), 1.5, true)
		# camp
		var cp := Game.poi_pos("camp")
		var cmp := Vector2((cp.x + 480.0) / 960.0 * s, (cp.y + 480.0) / 960.0 * s)
		draw_circle(cmp, 3.5, Color(0.45, 0.9, 1.0))
		# quest target
		if ui.quest_target_pos != Vector2(99999, 99999):
			var qp := Vector2((ui.quest_target_pos.x + 480.0) / 960.0 * s, (ui.quest_target_pos.y + 480.0) / 960.0 * s)
			var pr := 6.0 + sin(Time.get_ticks_msec() * 0.006) * 2.0
			draw_arc(qp, pr, 0.0, TAU, 18, Color(1.0, 0.9, 0.55, 0.95), 2.0, true)
		# nearby enemies (only those close enough to matter)
		if Game.main != null:
			for e in Game.main.enemies:
				if not is_instance_valid(e) or not (e as Enemy).alive:
					continue
				var ep := e as Enemy
				var ndx := ep.position.x - p.position.x
				var ndz := ep.position.z - p.position.z
				if sqrt(ndx * ndx + ndz * ndz) > 65.0:
					continue
				var emp := Vector2((ep.position.x + 480.0) / 960.0 * s, (ep.position.z + 480.0) / 960.0 * s)
				if ep.aggro:
					draw_circle(emp, 3.2, Color(1.0, 0.28, 0.36, 0.96))
					draw_arc(emp, 4.6 + sin(Time.get_ticks_msec() * 0.008) * 1.1, 0.0, TAU, 14, Color(1.0, 0.35, 0.4, 0.45), 1.4, true)
				else:
					draw_circle(emp, 2.4, Color(1.0, 0.44, 0.48, 0.78))
		# north marker
		var fnt := get_theme_default_font()
		draw_string(fnt, Vector2(s * 0.5 - 12, 15), "N", HORIZONTAL_ALIGNMENT_CENTER, 24, 12, Color(1.0, 0.92, 0.72, 0.85))
		# player arrow
		var pp := Vector2((p.position.x + 480.0) / 960.0 * s, (p.position.z + 480.0) / 960.0 * s)
		var fwd := Vector3(-sin(p.facing), 0, -cos(p.facing))
		var dir2 := Vector2(fwd.x, fwd.z) * 7.0
		var side := Vector2(-dir2.y, dir2.x) * 0.55
		draw_colored_polygon(PackedVector2Array([pp + dir2, pp - dir2 * 0.55 + side, pp - dir2 * 0.2, pp - dir2 * 0.55 - side]), Color(1, 1, 1, 0.95))
		draw_arc(pp, 9.0, 0.0, TAU, 20, Color(1, 0.85, 0.5, 0.5), 1.5, true)


var player: Player
var root: Control
var hud: Control
var title_screen: Control
var pause_menu: Control
var modal: Control
var modal_kind := ""
var modal_bg: ColorRect
var modal_panel: PanelContainer
var modal_box: VBoxContainer

# HUD widgets
var hp_bar: ProgressBar
var st_bar: ProgressBar
var fo_bar: ProgressBar
var lbl_hp: Label
var lbl_coins: Label
var lbl_star: Label
var lbl_ess: Label
var lbl_tonic: Label
var lbl_crystal: Label
var lbl_clock: Label
var lbl_region: Label
var lbl_quest: RichTextLabel
var lbl_sides: RichTextLabel
var compass: Compass
var minimap_tex: TextureRect
var minimap_overlay: MinimapOverlay
var joystick: Joystick
var btn_attack: ActionButton
var btn_jump: ActionButton
var btn_roll: ActionButton
var btn_sprint: ActionButton
var btn_bolt: ActionButton
var btn_nova: ActionButton
var btn_heal: ActionButton
var btn_interact: ActionButton
var btn_pause: Button
var btn_zoom_in: Button
var btn_zoom_out: Button
var title_logo: Label
var pause_tip: Label
var _hint_label: Label
var lbl_prompt: Label
var toast_box: VBoxContainer
var banner_root: Control
var banner_title: Label
var banner_sub: Label
var boss_root: Control
var boss_fill: ColorRect
var boss_name: Label
var vignette: ColorRect
var death_panel: PanelContainer
var ending_panel: PanelContainer
var hint_panel: Panel

var compass_markers: Array = []
var quest_target_pos := Vector2(99999, 99999)
var region_label_t := 0.0
var current_region := ""
var _banner_tween: Tween
var _hint_t := 0.0

# touch state
var touch_roles: Dictionary = {}  # touch id -> role name
var touch_start: Dictionary = {}
var touch_moved: Dictionary = {}
var joy_touch := -1
var joy_center := Vector2.ZERO
var look_touch := -1
var last_look := Vector2.ZERO
var mouse_look := false
var title_shown := false
var kb_attack := false
var settings_widgets: Dictionary = {}

const PAUSE_TIPS := [
	"Tip: tap the ground to walk there. The gold ring marks your destination.",
	"Tip: a lit beacon heals you and becomes a checkpoint you can travel to from any campfire.",
	"Tip: Gloom grows stronger at night. Rest at the campfire to pass the time.",
	"Tip: roll through a heavy blow to dodge it. Rolling costs stamina, not health.",
	"Tip: the third slash of a combo hits hardest and staggers enemies.",
	"Tip: Aether Crystals raise your max stamina by 8 each, even after you stop hunting them.",
	"Tip: the valley hides secrets. The camp signpost knows where to start looking.",
	"Tip: tap an enemy and your Wayfinder will walk up and auto-attack. Turn auto-attack off in Settings if you prefer full control.",
]

const BTN_SPECS := {
	"attack": {"text": "STRIKE", "sub": "J", "size": Vector2(132, 132), "ring": Color(1.0, 0.62, 0.35, 0.95)},
	"jump": {"text": "JUMP", "sub": "Space", "size": Vector2(92, 92), "ring": Color(0.62, 0.86, 1.0, 0.9)},
	"roll": {"text": "ROLL", "sub": "C", "size": Vector2(92, 92), "ring": Color(0.75, 0.9, 0.7, 0.9)},
	"sprint": {"text": "RUN", "sub": "Shift", "size": Vector2(92, 92), "ring": Color(1.0, 0.9, 0.55, 0.9)},
	"bolt": {"text": "BOLT", "sub": "Q · 15", "size": Vector2(92, 92), "ring": Color(1.0, 0.55, 0.3, 0.92)},
	"nova": {"text": "NOVA", "sub": "R · 35", "size": Vector2(92, 92), "ring": Color(1.0, 0.42, 0.28, 0.92)},
	"heal": {"text": "TONIC", "sub": "F", "size": Vector2(82, 82), "ring": Color(0.55, 0.95, 0.6, 0.9)},
	"interact": {"text": "USE", "sub": "E", "size": Vector2(104, 104), "ring": Color(1.0, 0.86, 0.5, 0.95)},
}


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	player = Game.player as Player
	Game.toast.connect(toast)
	Game.quest_done.connect(quest_complete)
	Game.banner.connect(show_banner)
	Game.changed.connect(_on_changed)
	Game.settings_changed.connect(_apply_controls_ui)
	_build_hud()
	_build_vignette()
	_build_pause()
	_build_title()
	_build_modal()
	_build_death()
	_build_ending()
	_apply_controls_ui()
	hud.visible = false
	title_screen.visible = false
	pause_menu.visible = false
	death_panel.visible = false
	ending_panel.visible = false


# ----------------------------------------------------------- style helpers
func _sb(bg := Color(0.035, 0.05, 0.075, 0.80), border := Color(1.0, 0.80, 0.50, 0.28), radius := 14, bw := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	return s


func _panel(bg := Color(0.035, 0.05, 0.075, 0.80), border := Color(1.0, 0.80, 0.50, 0.28), radius := 14) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _sb(bg, border, radius))
	return p


func _label(text: String, size := 20, color := Color(0.96, 0.93, 0.86)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.65))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l


func _button(text: String, cb: Callable, size := 22, min_size := Vector2(260, 58), accent := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", size)
	b.focus_mode = Control.FOCUS_NONE
	var bg := Color(0.16, 0.12, 0.07, 0.92) if accent else Color(0.09, 0.11, 0.15, 0.9)
	var border := Color(1.0, 0.75, 0.4, 0.7) if accent else Color(1.0, 0.82, 0.55, 0.3)
	b.add_theme_stylebox_override("normal", _sb(bg, border, 12))
	b.add_theme_stylebox_override("hover", _sb(Color(0.18, 0.15, 0.10, 0.95), Color(1.0, 0.8, 0.45, 0.75), 12))
	b.add_theme_stylebox_override("pressed", _sb(Color(0.3, 0.2, 0.1, 0.95), Color(1.0, 0.85, 0.5, 0.9), 12))
	b.add_theme_stylebox_override("disabled", _sb(Color(0.08, 0.09, 0.11, 0.7), Color(0.6, 0.6, 0.6, 0.2), 12))
	b.add_theme_color_override("font_color", Color(0.98, 0.93, 0.84))
	b.add_theme_color_override("font_hover_color", Color(1, 0.96, 0.88))
	b.add_theme_color_override("font_disabled_color", Color(0.6, 0.6, 0.6, 0.6))
	b.pressed.connect(func():
		Game.audio.play_sfx("sfx_ui_click", -8.0)
		cb.call())
	return b


func _progress_bar(fill: Color, bg := Color(0.02, 0.03, 0.05, 0.7)) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(230, 16)
	var s1 := StyleBoxFlat.new()
	s1.bg_color = bg
	s1.set_corner_radius_all(7)
	s1.border_color = Color(1, 1, 1, 0.14)
	s1.set_border_width_all(1)
	var s2 := StyleBoxFlat.new()
	s2.bg_color = fill
	s2.set_corner_radius_all(7)
	pb.add_theme_stylebox_override("background", s1)
	pb.add_theme_stylebox_override("fill", s2)
	return pb


# ------------------------------------------------------------------ HUD
func _build_hud() -> void:
	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)

	# --- top-left status
	var status := _panel()
	status.position = Vector2(18, 16)
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(status)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 5)
	status.add_child(sv)
	var row_hp := HBoxContainer.new()
	row_hp.add_theme_constant_override("separation", 8)
	sv.add_child(row_hp)
	hp_bar = _progress_bar(Color(0.86, 0.24, 0.26))
	hp_bar.custom_minimum_size = Vector2(250, 18)
	row_hp.add_child(hp_bar)
	lbl_hp = _label("100", 16)
	row_hp.add_child(lbl_hp)
	st_bar = _progress_bar(Color(0.95, 0.80, 0.30))
	st_bar.custom_minimum_size = Vector2(200, 11)
	sv.add_child(st_bar)
	fo_bar = _progress_bar(Color(0.55, 0.42, 0.95))
	fo_bar.custom_minimum_size = Vector2(200, 11)
	sv.add_child(fo_bar)
	var row_res := HBoxContainer.new()
	row_res.add_theme_constant_override("separation", 11)
	sv.add_child(row_res)
	lbl_coins = _label("0", 15, Color(1.0, 0.86, 0.42))
	row_res.add_child(lbl_coins)
	lbl_star = _label("0", 15, Color(0.72, 0.88, 1.0))
	row_res.add_child(lbl_star)
	lbl_ess = _label("0", 15, Color(0.82, 0.62, 1.0))
	row_res.add_child(lbl_ess)
	lbl_tonic = _label("0", 15, Color(0.6, 1.0, 0.65))
	row_res.add_child(lbl_tonic)
	lbl_crystal = _label("0/12", 15, Color(0.55, 0.9, 1.0))
	row_res.add_child(lbl_crystal)

	# --- compass
	compass = Compass.new()
	compass.ui = self
	compass.anchor_left = 0.5
	compass.anchor_right = 0.5
	compass.offset_left = -230
	compass.offset_right = 230
	compass.offset_top = 14
	compass.offset_bottom = 58
	compass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(compass)

	# --- quest tracker under compass
	var qt := _panel(Color(0.03, 0.045, 0.07, 0.62), Color(1.0, 0.82, 0.55, 0.18), 12)
	qt.anchor_left = 0.5
	qt.anchor_right = 0.5
	qt.offset_left = -230
	qt.offset_right = 230
	qt.offset_top = 66
	qt.offset_bottom = 170
	qt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(qt)
	var qv := VBoxContainer.new()
	qv.add_theme_constant_override("separation", 2)
	qv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	qt.add_child(qv)
	lbl_quest = RichTextLabel.new()
	lbl_quest.bbcode_enabled = true
	lbl_quest.fit_content = true
	lbl_quest.scroll_active = false
	lbl_quest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_quest.add_theme_font_size_override("normal_font_size", 17)
	lbl_quest.add_theme_font_size_override("bold_font_size", 17)
	lbl_quest.add_theme_color_override("default_color", Color(0.96, 0.93, 0.86))
	lbl_quest.custom_minimum_size = Vector2(430, 40)
	qv.add_child(lbl_quest)
	lbl_sides = RichTextLabel.new()
	lbl_sides.bbcode_enabled = true
	lbl_sides.fit_content = true
	lbl_sides.scroll_active = false
	lbl_sides.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_sides.add_theme_font_size_override("normal_font_size", 14)
	lbl_sides.add_theme_font_size_override("bold_font_size", 14)
	lbl_sides.add_theme_color_override("default_color", Color(0.82, 0.86, 0.92))
	lbl_sides.custom_minimum_size = Vector2(430, 20)
	qv.add_child(lbl_sides)

	# --- minimap (top-right)
	var mm_frame := _panel(Color(0.03, 0.045, 0.07, 0.72), Color(1.0, 0.82, 0.55, 0.35), 14)
	mm_frame.anchor_left = 1.0
	mm_frame.anchor_right = 1.0
	mm_frame.offset_left = -196
	mm_frame.offset_right = -16
	mm_frame.offset_top = 62
	mm_frame.offset_bottom = 262
	mm_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(mm_frame)
	var mm_ctrl := Control.new()
	mm_ctrl.custom_minimum_size = Vector2(152, 152)
	mm_ctrl.clip_contents = true
	mm_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mm_frame.add_child(mm_ctrl)
	minimap_tex = TextureRect.new()
	minimap_tex.texture = load("res://assets/minimap.png")
	minimap_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	minimap_tex.stretch_mode = TextureRect.STRETCH_SCALE
	minimap_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	minimap_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mm_ctrl.add_child(minimap_tex)
	minimap_overlay = MinimapOverlay.new()
	minimap_overlay.ui = self
	minimap_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	minimap_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mm_ctrl.add_child(minimap_overlay)

	# clock + region (below minimap)
	var clk := _panel(Color(0.03, 0.045, 0.07, 0.66), Color(1.0, 0.82, 0.55, 0.2), 12)
	clk.anchor_left = 1.0
	clk.anchor_right = 1.0
	clk.offset_left = -196
	clk.offset_right = -16
	clk.offset_top = 212
	clk.offset_bottom = 262
	clk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(clk)
	lbl_clock = _label("Day 1  ·  08:30  ·  Clear", 15)
	lbl_clock.anchor_left = 1.0
	lbl_clock.anchor_right = 1.0
	lbl_clock.offset_left = -186
	lbl_clock.offset_right = -20
	lbl_clock.offset_top = 224
	lbl_clock.offset_bottom = 250
	lbl_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(lbl_clock)

	# --- pause button (top-right corner)
	btn_pause = _button("II", func(): show_pause(), 20, Vector2(52, 44))
	btn_pause.anchor_left = 1.0
	btn_pause.anchor_right = 1.0
	btn_pause.offset_left = -70
	btn_pause.offset_right = -18
	btn_pause.offset_top = 12
	btn_pause.offset_bottom = 54
	hud.add_child(btn_pause)

	# --- camera zoom buttons (for touch screens without a mouse wheel)
	btn_zoom_out = _button("-", func(): _zoom_camera(1.0), 22, Vector2(44, 44))
	btn_zoom_out.anchor_left = 1.0
	btn_zoom_out.anchor_right = 1.0
	btn_zoom_out.offset_left = -126
	btn_zoom_out.offset_right = -74
	btn_zoom_out.offset_top = 12
	btn_zoom_out.offset_bottom = 54
	hud.add_child(btn_zoom_out)
	btn_zoom_in = _button("+", func(): _zoom_camera(-1.0), 22, Vector2(44, 44))
	btn_zoom_in.anchor_left = 1.0
	btn_zoom_in.anchor_right = 1.0
	btn_zoom_in.offset_left = -182
	btn_zoom_in.offset_right = -130
	btn_zoom_in.offset_top = 12
	btn_zoom_in.offset_bottom = 54
	hud.add_child(btn_zoom_in)

	# --- joystick bottom-left (only shown in joystick move mode)
	joystick = Joystick.new()
	joystick.anchor_left = 0.0
	joystick.anchor_top = 1.0
	joystick.offset_left = 28
	joystick.offset_top = -212
	joystick.offset_right = 208
	joystick.offset_bottom = -32
	joystick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick.visible = false
	hud.add_child(joystick)

	# --- action buttons bottom-right (anchored to bottom-right corner)
	btn_attack = _make_action("attack", Vector2(-168, -172), Vector2(-36, -40))
	btn_jump = _make_action("jump", Vector2(-392, -150), Vector2(-300, -58))
	btn_roll = _make_action("roll", Vector2(-282, -248), Vector2(-190, -156))
	btn_sprint = _make_action("sprint", Vector2(-180, -292), Vector2(-88, -200))
	btn_bolt = _make_action("bolt", Vector2(-300, -120), Vector2(-208, -28))
	btn_nova = _make_action("nova", Vector2(-400, -244), Vector2(-308, -152))
	btn_heal = _make_action("heal", Vector2(-486, -118), Vector2(-404, -36))
	btn_interact = _make_action("interact", Vector2(-620, -150), Vector2(-516, -46))
	btn_interact.visible = false
	btn_interact.ring_col = Color(1.0, 0.86, 0.45, 0.95)

	# --- prompt label bottom center
	lbl_prompt = _label("", 22, Color(1.0, 0.93, 0.75))
	lbl_prompt.anchor_left = 0.5
	lbl_prompt.anchor_right = 0.5
	lbl_prompt.anchor_top = 1.0
	lbl_prompt.anchor_bottom = 1.0
	lbl_prompt.offset_left = -230
	lbl_prompt.offset_right = 230
	lbl_prompt.offset_top = -84
	lbl_prompt.offset_bottom = -44
	lbl_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_prompt.add_theme_constant_override("outline_size", 8)
	lbl_prompt.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	hud.add_child(lbl_prompt)

	# --- region name label
	lbl_region = _label("", 30, Color(1.0, 0.92, 0.74))
	lbl_region.anchor_left = 0.5
	lbl_region.anchor_right = 0.5
	lbl_region.offset_left = -300
	lbl_region.offset_right = 300
	lbl_region.offset_top = 186
	lbl_region.offset_bottom = 230
	lbl_region.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_region.add_theme_constant_override("outline_size", 10)
	lbl_region.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	lbl_region.modulate.a = 0.0
	hud.add_child(lbl_region)

	# --- toasts (top-center, below tracker)
	toast_box = VBoxContainer.new()
	toast_box.anchor_left = 0.5
	toast_box.anchor_right = 0.5
	toast_box.offset_left = -250
	toast_box.offset_right = 250
	toast_box.offset_top = 178
	toast_box.offset_bottom = 330
	toast_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	toast_box.add_theme_constant_override("separation", 4)
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(toast_box)

	# --- banner
	banner_root = Control.new()
	banner_root.anchor_left = 0.5
	banner_root.anchor_right = 0.5
	banner_root.anchor_top = 0.5
	banner_root.anchor_bottom = 0.5
	banner_root.offset_left = -420
	banner_root.offset_right = 420
	banner_root.offset_top = -120
	banner_root.offset_bottom = 20
	banner_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_root.modulate.a = 0.0
	hud.add_child(banner_root)
	banner_title = _label("", 46, Color(1.0, 0.90, 0.66))
	banner_title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	banner_title.offset_top = 10
	banner_title.offset_bottom = 74
	banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_title.add_theme_constant_override("outline_size", 12)
	banner_title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	banner_root.add_child(banner_title)
	banner_sub = _label("", 24, Color(0.9, 0.88, 0.82))
	banner_sub.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	banner_sub.offset_top = 74
	banner_sub.offset_bottom = 110
	banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_sub.add_theme_constant_override("outline_size", 8)
	banner_sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	banner_root.add_child(banner_sub)

	# --- boss bar
	boss_root = Control.new()
	boss_root.anchor_left = 0.5
	boss_root.anchor_right = 0.5
	boss_root.offset_left = -300
	boss_root.offset_right = 300
	boss_root.offset_top = 614
	boss_root.offset_bottom = 664
	boss_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_root.visible = false
	hud.add_child(boss_root)
	boss_name = _label("THE HOLLOW WARDEN", 20, Color(1.0, 0.82, 0.6))
	boss_name.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_name.offset_bottom = 28
	boss_root.add_child(boss_name)
	var boss_bg := ColorRect.new()
	boss_bg.color = Color(0.03, 0.03, 0.05, 0.78)
	boss_bg.position = Vector2(0, 30)
	boss_bg.size = Vector2(600, 18)
	boss_root.add_child(boss_bg)
	boss_fill = ColorRect.new()
	boss_fill.color = Color(1.0, 0.52, 0.2)
	boss_fill.position = Vector2(2, 32)
	boss_fill.size = Vector2(596, 14)
	boss_root.add_child(boss_fill)

	# --- hint panel (desktop controls) shown at start
	hint_panel = Panel.new()
	hint_panel.add_theme_stylebox_override("panel", _sb(Color(0.03, 0.045, 0.07, 0.62), Color(1, 0.82, 0.55, 0.2), 12))
	hint_panel.anchor_top = 1.0
	hint_panel.anchor_bottom = 1.0
	hint_panel.offset_left = 18
	hint_panel.offset_right = 430
	hint_panel.offset_top = -64
	hint_panel.offset_bottom = -16
	hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hl := _label("", 12, Color(0.88, 0.86, 0.8))
	_hint_label = hl
	hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hl.offset_left = 12
	hl.offset_right = -12
	hl.offset_top = 8
	hl.offset_bottom = -8
	hint_panel.add_child(hl)
	hud.add_child(hint_panel)


func _apply_controls_ui() -> void:
	if joystick != null:
		var joy_mode := str(Game.settings.get("move_mode", "tap")) == "joystick"
		joystick.visible = joy_mode and hud != null and hud.visible
		# keep the hint clear of the joystick when it is shown
		if hint_panel != null:
			hint_panel.offset_top = -270.0 if joy_mode else -64.0
			hint_panel.offset_bottom = -222.0 if joy_mode else -16.0
		if not joy_mode:
			joystick.active = false
			joystick.vec = Vector2.ZERO
			joystick.knob = Vector2.ZERO
			joy_touch = -1
	if _hint_label != null:
		if str(Game.settings.get("move_mode", "tap")) == "tap":
			_hint_label.text = "Tap the ground to move · Tap an enemy to walk up and auto-attack · Drag to look around · Right-side buttons: strike, jump, roll, skills, tonic · USE to interact"
		else:
			_hint_label.text = "Left stick moves · Drag to look around · RUN to sprint · STRIKE, BOLT, NOVA, TONIC · USE to interact · Desktop: WASD, right-drag look, Space jump, C roll, Shift run"


func _zoom_camera(step: float) -> void:
	if player == null or title_shown:
		return
	player.cam_dist = clampf(player.cam_dist + step, 3.6, 11.0)


func _reset_touches() -> void:
	touch_roles.clear()
	touch_start.clear()
	touch_moved.clear()
	joy_touch = -1
	look_touch = -1
	mouse_look = false
	if joystick != null:
		joystick.active = false
		joystick.vec = Vector2.ZERO
		joystick.knob = Vector2.ZERO
		joystick.queue_redraw()
	for b in [btn_attack, btn_jump, btn_roll, btn_sprint, btn_bolt, btn_nova, btn_heal, btn_interact]:
		if b != null:
			b.pressed = false
			b.queue_redraw()


func _make_action(key: String, tl: Vector2, br: Vector2) -> ActionButton:
	var spec: Dictionary = BTN_SPECS[key]
	var b := ActionButton.new()
	b.text = spec["text"]
	b.sub = spec["sub"]
	b.ring_col = spec["ring"]
	b.anchor_left = 1.0
	b.anchor_top = 1.0
	b.anchor_right = 1.0
	b.anchor_bottom = 1.0
	b.offset_left = tl.x
	b.offset_top = tl.y
	b.offset_right = br.x
	b.offset_bottom = br.y
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.name = key
	hud.add_child(b)
	return b


func _build_vignette() -> void:
	vignette = ColorRect.new()
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.color = Color(0.55, 0.05, 0.04, 0.0)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(vignette)


# --------------------------------------------------------------- title
func _build_title() -> void:
	title_screen = Control.new()
	title_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(title_screen)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.01, 0.02, 0.04, 0.30)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_screen.add_child(shade)
	var grad := TextureRect.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([Color(0.01, 0.02, 0.04, 0.86), Color(0.01, 0.02, 0.04, 0.25), Color(0.01, 0.02, 0.04, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 64
	gt.height = 8
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0.62, 0)
	grad.texture = gt
	grad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grad.stretch_mode = TextureRect.STRETCH_SCALE
	grad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_screen.add_child(grad)
	var col := VBoxContainer.new()
	col.position = Vector2(84, 86)
	col.add_theme_constant_override("separation", 8)
	title_screen.add_child(col)
	var t1 := _label("WILDLANDS", 78, Color(1.0, 0.92, 0.76))
	t1.add_theme_constant_override("outline_size", 16)
	t1.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.02, 0.85))
	title_logo = t1
	col.add_child(t1)
	var t2 := _label("E M B E R   V A L L E Y", 30, Color(1.0, 0.66, 0.32))
	t2.add_theme_constant_override("outline_size", 8)
	t2.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	col.add_child(t2)
	var t3 := _label("Five beacons are dark. The Gloom walks again. Take up the Ember Covenant.", 19, Color(0.92, 0.9, 0.86))
	col.add_child(t3)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(10, 34)
	col.add_child(spacer)
	var b_cont := _button("Continue Journey", func(): Game.main.continue_game(), 24, Vector2(330, 62), true)
	b_cont.name = "ContinueBtn"
	col.add_child(b_cont)
	var b_new := _button("New Journey", func(): _request_new_journey(), 24, Vector2(330, 62), true)
	col.add_child(b_new)
	var b_set := _button("Settings", func(): open_settings(), 22, Vector2(330, 54))
	col.add_child(b_set)
	var b_cred := _button("Credits", func(): show_lore("Wildlands: Ember Valley", "An original 3D exploration-adventure. Built with Godot 4 (Mobile renderer) for Android. All world data, textures, music and sound are generated procedurally by our own tools (tools/gen_assets.py). Design, code, art direction and QA: Freebuff studio session for Dhruv Bharti. v%s\n\nEleven whispers hide in the valley for curious Wayfinders. Tap the title. Touch the stones. Listen to Brann." % Game.VERSION), 22, Vector2(330, 54))
	col.add_child(b_cred)
	var foot := _label("v%s  ·  Best with headphones  ·  Tap the ground to move" % Game.VERSION, 15, Color(0.75, 0.78, 0.82))
	foot.anchor_top = 1.0
	foot.anchor_bottom = 1.0
	foot.offset_left = 86
	foot.offset_top = -52
	foot.offset_right = 700
	foot.offset_bottom = -22
	title_screen.add_child(foot)


func show_title() -> void:
	title_shown = true
	title_screen.visible = true
	hud.visible = false
	current_region = ""
	var cb := title_screen.find_child("ContinueBtn", true, false)
	if cb != null:
		cb.visible = Game.has_save


func hide_title() -> void:
	title_shown = false
	title_screen.visible = false
	hud.visible = true
	_hint_t = 0.0
	hint_panel.visible = true
	_reset_touches()
	_apply_controls_ui()


# --------------------------------------------------------------- pause
func _build_pause() -> void:
	pause_menu = Control.new()
	pause_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(pause_menu)
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.02, 0.04, 0.62)
	pause_menu.add_child(dim)
	var p := _panel(Color(0.035, 0.05, 0.075, 0.94), Color(1.0, 0.8, 0.5, 0.35), 20)
	p.anchor_left = 0.5
	p.anchor_top = 0.5
	p.anchor_right = 0.5
	p.anchor_bottom = 0.5
	p.offset_left = -190
	p.offset_right = 190
	p.offset_top = -250
	p.offset_bottom = 250
	pause_menu.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	var t := _label("PAUSED", 34, Color(1.0, 0.9, 0.68))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	v.add_child(_button("Resume", func(): hide_pause(), 23, Vector2(310, 56), true))
	v.add_child(_button("Quest Log", func(): hide_pause(); open_quests(), 22))
	v.add_child(_button("World Map", func(): hide_pause(); open_map(), 22))
	v.add_child(_button("Settings", func(): hide_pause(); open_settings(), 22))
	v.add_child(_button("Save Game", func():
		Game.main.save_game_silent()
		toast("Progress saved", "info"), 22))
	v.add_child(_button("Quit to Title", func(): hide_pause(); Game.main.quit_to_title(), 22))
	var tip := _label(PAUSE_TIPS[0], 14, Color(0.78, 0.8, 0.84))
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size = Vector2(310, 40)
	pause_tip = tip
	v.add_child(tip)


func show_pause() -> void:
	if title_shown or modal_kind != "" or not player.alive:
		return
	Game.audio.play_sfx("sfx_ui_open", -8.0)
	_reset_touches()
	pause_menu.visible = true
	get_tree().paused = true
	player.set_move(Vector2.ZERO)
	if pause_tip != null:
		pause_tip.text = PAUSE_TIPS[int(Time.get_ticks_msec() / 1000) % PAUSE_TIPS.size()]


func hide_pause() -> void:
	pause_menu.visible = false
	if modal_kind == "":
		get_tree().paused = false


# ---------------------------------------------------------------- modal


# ------------------------------------------------- runtime hooks (overridden in scripts/ui.gd)
func toast(_text: String, _kind := "info") -> void:
	pass


func quest_complete(_title: String, _subtitle: String) -> void:
	pass


func show_banner(_title: String, _subtitle := "", _color := Color(1.0, 0.9, 0.66)) -> void:
	pass


func _on_changed() -> void:
	pass


func _build_modal() -> void:
	pass


func _build_death() -> void:
	pass


func _build_ending() -> void:
	pass


func open_settings() -> void:
	pass


func show_lore(_title: String, _text: String) -> void:
	pass


func open_quests() -> void:
	pass


func open_map() -> void:
	pass


func _request_new_journey() -> void:
	Game.main.new_game()
