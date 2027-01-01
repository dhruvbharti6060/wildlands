extends "res://scripts/ui_core.gd"


func _ready() -> void:
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	# background color rect
	bg = ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.03, 0.05, 0.0)
	root.add_child(bg)
	# top-left stats
	stats_bar = VBoxContainer.new()
	stats_bar.offset_left = 12
	stats_bar.offset_top = 12
	stats_bar.custom_minimum_size = Vector2(220, 0)
	root.add_child(stats_bar)
	hp_bar = _bar("HP", Color(0.85, 0.25, 0.22))
	stats_bar.add_child(hp_bar)
	stamina_bar = _bar("ST", Color(0.25, 0.75, 0.40))
	stats_bar.add_child(stamina_bar)
	focus_bar = _bar("FO", Color(0.45, 0.65, 1.0))
	stats_bar.add_child(focus_bar)
	# minimap top right
	minimap = Control.new()
	minimap.custom_minimum_size = Vector2(170, 170)
	minimap.anchor_left = 1.0
	minimap.anchor_right = 1.0
	minimap.anchor_top = 0.0
	minimap.anchor_bottom = 0.0
	minimap.offset_left = -200
	minimap.offset_top = 12
	minimap.offset_right = -30
	minimap.offset_bottom = 182
	root.add_child(minimap)
	minimap_draw = MinimapDraw.new()
	minimap_draw.ui = self
	minimap_draw.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	minimap.add_child(minimap_draw)
	# objective label under minimap
	obj_label = _label("", 16, Color(1, 0.85, 0.5))
	obj_label.anchor_left = 1.0
	obj_label.anchor_right = 1.0
	obj_label.anchor_top = 0.0
	obj_label.anchor_bottom = 0.0
	obj_label.offset_left = -460
	obj_label.offset_top = 186
	obj_label.offset_right = -30
	root.add_child(obj_label)
	# toast container top center
	toast_box = VBoxContainer.new()
	toast_box.anchor_left = 0.5
	toast_box.anchor_right = 0.5
	toast_box.anchor_top = 0.0
	toast_box.anchor_bottom = 0.0
	toast_box.offset_left = -260
	toast_box.offset_top = 18
	toast_box.offset_right = 260
	toast_box.offset_bottom = 120
	toast_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	root.add_child(toast_box)
	# title screen (full rect overlay)
	title_screen = Control.new()
	title_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(title_screen)
	title_bg = ColorRect.new()
	title_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_bg.color = Color(0.02, 0.03, 0.06, 1.0)
	title_screen.add_child(title_bg)
	var title_v := VBoxContainer.new()
	title_v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_v.alignment = BoxContainer.ALIGNMENT_CENTER
	title_screen.add_child(title_v)
	var title_lbl := _label("WILDLANDS", 88, Color(1.0, 0.78, 0.42))
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_v.add_child(title_lbl)
	var sub_lbl := _label("Ember Valley  ·  v1.3.0", 24, Color(0.8, 0.84, 0.9))
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_v.add_child(sub_lbl)
	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 18)
	title_v.add_child(btn_row)
	btn_row.add_child(_button("Begin Journey", func():
		title_shown = false
		title_screen.visible = false
		Game.main.start_game(), 26, Vector2(260, 64), true))
	btn_row.add_child(_button("Settings", func():
		title_shown = true
		open_settings(), 22, Vector2(160, 56)))
	btn_row.add_child(_button("Credits", func():
		title_shown = true
		show_dialogue("Credits", "Wildlands — a hand-crafted 3D adventure.\n\nArt, code and design: Dhruv Bharti.\nAudio: CC0 samples.\nBuilt with Godot 4.3.", Callable(), "", Callable()), 22, Vector2(160, 56)))
	# HUD bottom
	bottom_bar = HBoxContainer.new()
	bottom_bar.anchor_left = 0.5
	bottom_bar.anchor_right = 0.5
	bottom_bar.anchor_top = 1.0
	bottom_bar.anchor_bottom = 1.0
	bottom_bar.offset_left = -460
	bottom_bar.offset_top = -118
	bottom_bar.offset_right = 460
	bottom_bar.offset_bottom = -18
	bottom_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom_bar.add_theme_constant_override("separation", 14)
	root.add_child(bottom_bar)
	# skill buttons bottom-right
	skill_row = HBoxContainer.new()
	skill_row.anchor_left = 1.0
	skill_row.anchor_right = 1.0
	skill_row.anchor_top = 1.0
	skill_row.anchor_bottom = 1.0
	skill_row.offset_left = -420
	skill_row.offset_top = -118
	skill_row.offset_right = -20
	skill_row.offset_bottom = -18
	skill_row.alignment = BoxContainer.ALIGNMENT_END
	skill_row.add_theme_constant_override("separation", 10)
	root.add_child(skill_row)
	for sk in [["Attack", Color(0.95, 0.4, 0.35), func(): player.press_attack()], ["Roll", Color(0.35, 0.75, 0.95), func(): player.press_roll()], ["Bolt", Color(0.6, 0.5, 1.0), func(): player.press_bolt()], ["Nova", Color(1.0, 0.6, 0.25), func(): player.press_nova()], ["Heal", Color(0.45, 1.0, 0.55), func(): player.press_heal()]]:
		var b := _button(sk[0], sk[2], 16, Vector2(86, 72))
		b.modulate = sk[1]
		skill_row.add_child(b)
	# move control (joystick or tap)
	move_control = Control.new()
	move_control.custom_minimum_size = Vector2(180, 180)
	move_control.anchor_left = 0.0
	move_control.anchor_top = 1.0
	move_control.anchor_bottom = 1.0
	move_control.offset_left = 18
	move_control.offset_top = -200
	move_control.offset_right = 198
	move_control.offset_bottom = -20
	root.add_child(move_control)
	joystick = _joystick()
	move_control.add_child(joystick)
	# tap-to-move layer (full screen, transparent)
	tap_layer = Control.new()
	tap_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tap_layer.mouse_filter = Control.MOUSE_FILTER_PASS
	root.add_child(tap_layer)
	# pause button
	pause_btn = _button("II", func(): toggle_pause(), 20, Vector2(52, 44))
	pause_btn.anchor_left = 1.0
	pause_btn.anchor_right = 1.0
	pause_btn.anchor_top = 0.0
	pause_btn.anchor_bottom = 0.0
	pause_btn.offset_left = -86
	pause_btn.offset_top = 12
	pause_btn.offset_right = -30
	root.add_child(pause_btn)
	# modal overlay
	_build_modal()
	# connect game signals
	Game.toast.connect(_on_toast)
	Game.changed.connect(_refresh_stats)
	# load world reference
	if Game.main != null:
		player = Game.main.player
		world = Game.main.world


func _process(delta: float) -> void:
	if player == null and Game.main != null:
		player = Game.main.player
		world = Game.main.world
	if player == null:
		return
	# minimap update
	if minimap_draw != null:
		minimap_draw.queue_redraw()
	# tap-to-move handling
	if Game.settings.get("move_mode", "tap") == "tap":
		joystick.visible = false
		move_control.visible = false
	else:
		joystick.visible = true
		move_control.visible = true
	# objective text
	var mo := Game.main_objective() if Game.main != null else {"text": ""}
	obj_label.text = str(mo.get("text", ""))
	# update stats bars
	_refresh_stats()
	# auto-attack toggle handled by player


func _input(event: InputEvent) -> void:
	if title_shown:
		return
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		if event.pressed:
			# tap-to-move: if move mode tap and not on UI, set target
			if Game.settings.get("move_mode", "tap") == "tap":
				if _is_ui_at(event.position):
					return
				if player != null:
					player.set_move_target_from_screen(event.position)
	if event is InputEventJoypadMotion:
		pass


func _is_ui_at(pos: Vector2) -> bool:
	# simple: bottom bar / skill row / minimap / stats
	if pos.y > get_viewport().get_visible_rect().size.y - 130:
		return true
	if pos.x > get_viewport().get_visible_rect().size.x - 210 and pos.y < 200:
		return true
	if pos.x < 240 and pos.y < 130:
		return true
	return false


func _refresh_stats() -> void:
	if player == null:
		return
	_set_bar(hp_bar, player.hp, Game.max_hp(), "HP")
	_set_bar(stamina_bar, player.stamina, Game.max_stamina(), "ST")
	_set_bar(focus_bar, player.focus, Game.max_focus(), "FO")


func _bar(name: String, color: Color) -> Control:
	var c := VBoxContainer.new()
	c.custom_minimum_size = Vector2(200, 0)
	var lbl := _label(name, 15, color)
	c.add_child(lbl)
	var pb := ProgressBar.new()
	pb.custom_minimum_size = Vector2(200, 18)
	pb.max_value = 100
	pb.value = 100
	pb.modulate = color
	pb.name = "bar_" + name
	c.add_child(pb)
	return c


func _set_bar(c: Control, v: float, m: float, name: String) -> void:
	var pb := c.get_node("bar_" + name) as ProgressBar
	if pb != null:
		pb.value = 100.0 * v / maxf(m, 1.0)


func _joystick() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(180, 180)
	var base := ColorRect.new()
	base.color = Color(0.15, 0.18, 0.22, 0.5)
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.add_child(base)
	var knob := ColorRect.new()
	knob.color = Color(0.85, 0.7, 0.4, 0.8)
	knob.custom_minimum_size = Vector2(56, 56)
	knob.position = Vector2(62, 62)
	c.add_child(knob)
	c.gui_input.connect(func(ev):
		if ev is InputEventScreenDrag:
			var center := Vector2(90, 90)
			var d := ev.position - center
			if d.length() > 60:
				d = d.normalized() * 60
			knob.position = center - Vector2(28, 28) + d
			if player != null:
				player.set_move(d / 60.0)
		elif ev is InputEventScreenTouch:
			if not ev.pressed:
				knob.position = Vector2(62, 62)
				if player != null:
					player.set_move(Vector2.ZERO))
	return c


func _label(text: String, size := 18, color := Color(0.92, 0.9, 0.86)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _button(text: String, action: Callable, size := 18, min_size := Vector2(140, 48), primary := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", size)
	if primary:
		b.modulate = Color(1.0, 0.85, 0.5)
	return b


func _panel(bg_color: Color, border: Color, radius := 16) -> PanelContainer:
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = bg_color
	st.border_color = border
	st.set_border_width_all(2)
	st.corner_radius_top_left = radius
	st.corner_radius_top_right = radius
	st.corner_radius_bottom_left = radius
	st.corner_radius_bottom_right = radius
	p.add_theme_stylebox_override("panel", st)
	return p


func _on_toast(msg: String, kind: String) -> void:
	var c := Color(0.95, 0.93, 0.88)
	if kind == "warn":
		c = Color(1.0, 0.55, 0.45)
	elif kind == "reward":
		c = Color(0.6, 1.0, 0.65)
	var l := _label(msg, 20, c)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_box.add_child(l)
	var t := get_tree().create_timer(2.4)
	t.timeout.connect(func():
		if is_instance_valid(l):
			l.queue_free())


func _notification(what: int) -> void:
	if what == NOTIFICATION_READY:
		# attach tap input
		if tap_layer != null:
			tap_layer.gui_input.connect(func(ev):
				if ev is InputEventScreenTouch and ev.pressed:
					if Game.settings.get("move_mode", "tap") == "tap":
						if not _is_ui_at(ev.position):
							if player != null:
								player.set_move_target_from_screen(ev.position)))


# ------------------------------------------------------------------ minimap overlay
class MinimapDraw:
	extends Control
	var ui: Object
	func _draw() -> void:
		var size := self.size
		var center := size * 0.5
		var scale := 0.05
		var p: Player = ui.player if ui != null else null
		if p == null:
			return
		# background circle
		draw_circle(center, size.x * 0.46, Color(0.05, 0.08, 0.12, 0.85))
		# nearby enemies
		if Game.main != null:
			for e in Game.main.enemies:
				if not is_instance_valid(e) or not e.alive:
					continue
				var d := e.position - p.position
				if d.length() > 60.0:
					continue
				var pt := center + Vector2(d.x, d.z) * scale
				draw_circle(pt, 3.0, Color(1.0, 0.3, 0.3, 0.9))
		# objective marker
		if Game.main != null:
			var mo := Game.main_objective()
			if mo.has("pos"):
				var od := mo["pos"] - p.position
				var opt := center + Vector2(od.x, od.z) * scale
				draw_circle(opt, 5.0, Color(1.0, 0.85, 0.3, 0.95))
		# hero
		draw_circle(center, 4.0, Color(0.3, 0.85, 1.0, 1.0))
		# border
		draw_arc(center, size.x * 0.46, 0, TAU, 64, Color(0.7, 0.6, 0.4, 0.9), 2.0)
