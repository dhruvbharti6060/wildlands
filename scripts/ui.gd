class_name UI
extends CanvasLayer
## Mobile-first HUD: joystick, virtual buttons, menus, shop, missions, events, settings.

const JOY_RADIUS := 72.0
const KNOB_RADIUS := 30.0

var main: Main
var player: Player
var joy_base: Control
var joy_knob: Control
var joy_active := false
var joy_touch_id := -1
var joy_center := Vector2.ZERO
var joy_dead := 0.10

var btns: Dictionary = {}
var btn_rects: Dictionary = {}
var btn_press: Dictionary = {}
var btn_touch_ids: Dictionary = {}
var cam_touch_id := -1
var cam_last := Vector2.ZERO
var pinch_last := 0.0
var two_finger := false
var two_finger_center := Vector2.ZERO
var two_finger_dist := 0.0

var panels: Dictionary = {}
var panel_stack: Array = []
var menu_open := false
var shop_open := false
var inv_open := false
var map_open := false
var settings_open := false
var mission_open := false
var event_open := false
var modal_open := false
var pause_open := false
var quest_open := false
var interact_prompt := ""
var interact_visible := false
var toast_queue: Array = []
var toast_active: Control = null
var toast_timer := 0.0
var minimap: TextureRect
var minimap_img: Image
var minimap_tex: ImageTexture
var minimap_size := Vector2i(180, 180)
var minimap_dirty := true
var minimap_timer := 0.0

var gold_label: Label
var gem_label: Label
var hp_bar: ProgressBar
var sp_bar: ProgressBar
var fp_bar: ProgressBar
var lvl_label: Label
var day_label: Label
var fps_label: Label
var fps_timer := 0.0
var fps_acc := 0.0
var fps_n := 0

var debug_visible := false
var debug_label: Label
var fps_cap := 60
var graphics_quality := 1
var gyro_enabled := false
var haptics := true
var show_fps := false
var touch_deadzone := 0.10
var invert_y := false

# --- layout ---
var root: Control
var top_bar: HBoxContainer
var bottom_bar: HBoxContainer
var left_cluster: Control
var right_cluster: Control
var screen: Control

var safe_top := 0.0
var safe_bottom := 0.0
var safe_left := 0.0
var safe_right := 0.0


func _ready() -> void:
	layer = 10
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	main = get_parent().get_node_or_null("Main")
	player = get_parent().get_node_or_null("Player")
	_apply_safe_area()
	_build_hud()
	_build_panels()
	_apply_settings()


func _apply_safe_area() -> void:
	var vp := get_viewport().get_visible_rect().size
	# simple safe area: top 34, bottom 34, sides 16 on phones
	if vp.x < vp.y:
		safe_top = 34.0
		safe_bottom = 28.0
		safe_left = 16.0
		safe_right = 16.0
	else:
		safe_top = 24.0
		safe_bottom = 20.0
		safe_left = 24.0
		safe_right = 24.0


func _build_hud() -> void:
	# top bar
	top_bar = HBoxContainer.new()
	top_bar.position = Vector2(safe_left, safe_top)
	top_bar.size = Vector2(0, 40)
	root.add_child(top_bar)

	gold_label = _label("Gold: 0", Color(1.0, 0.85, 0.4))
	top_bar.add_child(gold_label)
	gem_label = _label("Gems: 0", Color(0.6, 0.85, 1.0))
	top_bar.add_child(gem_label)
	lvl_label = _label("Lv 1", Color(0.9, 0.9, 1.0))
	top_bar.add_child(lvl_label)
	day_label = _label("Day 1", Color(0.85, 0.85, 0.9))
	top_bar.add_child(day_label)

	# bars
	var bars := VBoxContainer.new()
	bars.position = Vector2(safe_left, safe_top + 46)
	root.add_child(bars)
	hp_bar = _bar(Color(0.85, 0.25, 0.25))
	sp_bar = _bar(Color(0.95, 0.85, 0.3))
	fp_bar = _bar(Color(0.35, 0.7, 1.0))
	bars.add_child(_labeled_bar("HP", hp_bar))
	bars.add_child(_labeled_bar("SP", sp_bar))
	bars.add_child(_labeled_bar("FP", fp_bar))

	# fps
	fps_label = _label("", Color(0.6, 0.9, 0.6))
	fps_label.position = Vector2(safe_left, safe_top + 130)
	fps_label.visible = show_fps
	root.add_child(fps_label)

	# joystick
	joy_base = Control.new()
	joy_base.size = Vector2(JOY_RADIUS * 2, JOY_RADIUS * 2)
	joy_base.position = Vector2(safe_left + 8, 0)
	joy_base.z_index = 5
	root.add_child(joy_base)
	var jb := TextureRect.new()
	jb.size = joy_base.size
	jb.modulate = Color(1, 1, 1, 0.22)
	# draw circle via stylebox
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.1, 0.15, 0.55)
	sb.corner_radius_top_left = JOY_RADIUS
	sb.corner_radius_top_right = JOY_RADIUS
	sb.corner_radius_bottom_left = JOY_RADIUS
	sb.corner_radius_bottom_right = JOY_RADIUS
	jb.add_theme_stylebox_override("normal", sb)
	joy_base.add_child(jb)
	joy_knob = Control.new()
	joy_knob.size = Vector2(KNOB_RADIUS * 2, KNOB_RADIUS * 2)
	joy_knob.position = Vector2(JOY_RADIUS - KNOB_RADIUS, JOY_RADIUS - KNOB_RADIUS)
	joy_base.add_child(joy_knob)
	var kb := StyleBoxFlat.new()
	kb.bg_color = Color(0.9, 0.6, 0.25, 0.75)
	kb.corner_radius_top_left = KNOB_RADIUS
	kb.corner_radius_top_right = KNOB_RADIUS
	kb.corner_radius_bottom_left = KNOB_RADIUS
	kb.corner_radius_bottom_right = KNOB_RADIUS
	var kr := TextureRect.new()
	kr.size = joy_knob.size
	kr.add_theme_stylebox_override("normal", kb)
	joy_knob.add_child(kr)

	# right cluster buttons
	right_cluster = Control.new()
	root.add_child(right_cluster)
	_layout_buttons()

	# bottom bar quick buttons
	bottom_bar = HBoxContainer.new()
	root.add_child(bottom_bar)
	var b_items := [
		{"id": "menu", "label": "Menu", "color": Color(0.7, 0.7, 0.75)},
		{"id": "inv", "label": "Inv", "color": Color(0.7, 0.7, 0.75)},
		{"id": "map", "label": "Map", "color": Color(0.7, 0.7, 0.75)},
		{"id": "shop", "label": "Shop", "color": Color(0.9, 0.75, 0.3)},
		{"id": "quest", "label": "Quest", "color": Color(0.7, 0.85, 0.4)},
	]
	for it in b_items:
		var btn := _make_button(it["id"], it["label"], it["color"], Vector2(74, 40))
		bottom_bar.add_child(btn)


func _layout_buttons() -> void:
	var vp := get_viewport().get_visible_rect().size
	var cx := vp.x - safe_right - 92
	var cy := vp.y - safe_bottom - 100
	var spacing := 74.0
	var ids := ["attack", "jump", "roll", "bolt", "nova", "heal"]
	var labels := ["ATK", "JMP", "ROLL", "BOLT", "NOVA", "HEAL"]
	var colors := [Color(0.95, 0.4, 0.35), Color(0.4, 0.7, 1.0), Color(0.95, 0.85, 0.3), Color(0.6, 0.45, 1.0), Color(1.0, 0.5, 0.2), Color(0.45, 0.95, 0.5)]
	var positions := [
		Vector2(cx, cy),
		Vector2(cx - spacing, cy + 30),
		Vector2(cx - spacing * 0.5, cy - spacing * 0.9),
		Vector2(cx - spacing * 1.6, cy - 10),
		Vector2(cx - spacing * 1.9, cy - spacing * 1.0),
		Vector2(cx - spacing * 0.2, cy + spacing * 0.9),
	]
	for i in ids.size():
		if not btns.has(ids[i]):
			var b := _make_button(ids[i], labels[i], colors[i], Vector2(62, 62))
			btns[ids[i]] = b
			root.add_child(b)
		btns[ids[i]].position = positions[i]
		btn_rects[ids[i]] = Rect2(positions[i], Vector2(62, 62))
	joy_base.position = Vector2(safe_left + 8, vp.y - safe_bottom - JOY_RADIUS * 2 - 16)
	bottom_bar.position = Vector2(safe_left + 16, vp.y - safe_bottom - 46)


func _make_button(id: String, label: String, color: Color, size: Vector2) -> Button:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = size
	b.size = size
	b.modulate = color
	b.focus_mode = Control.FOCUS_NONE
	b.z_index = 5
	b.pressed.connect(func(): _on_button(id))
	return b


func _label(text: String, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.modulate = color
	l.add_theme_font_size_override("font_size", 14)
	return l


func _bar(color: Color) -> ProgressBar:
	var p := ProgressBar.new()
	p.custom_minimum_size = Vector2(150, 16)
	p.max_value = 100.0
	p.value = 100.0
	p.show_percentage = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	p.add_theme_stylebox_override("fill", sb)
	var sb2 := StyleBoxFlat.new()
	sb2.bg_color = Color(0.05, 0.05, 0.08, 0.7)
	p.add_theme_stylebox_override("background", sb2)
	return p


func _labeled_bar(name: String, bar: ProgressBar) -> HBoxContainer:
	var h := HBoxContainer.new()
	var l := Label.new()
	l.text = name
	l.custom_minimum_size = Vector2(28, 0)
	h.add_child(l)
	h.add_child(bar)
	return h


func _build_panels() -> void:
	# minimal: menu, shop, inventory, map, settings, mission, event, modal, pause, quest
	for n in ["menu", "shop", "inv", "map", "settings", "mission", "event", "modal", "pause", "quest"]:
		var p := PanelContainer.new()
		p.name = n
		p.visible = false
		p.z_index = 20
		root.add_child(p)
		panels[n] = p
		var vbox := VBoxContainer.new()
		p.add_child(vbox)
		var title := Label.new()
		title.text = n.capitalize()
		vbox.add_child(title)
		var close := Button.new()
		close.text = "Close"
		close.pressed.connect(func(): close_panel(n))
		vbox.add_child(close)


func open_panel(name: String) -> void:
	if panels.has(name):
		panels[name].visible = true
		modal_open = name == "modal"
		panel_stack.append(name)


func close_panel(name: String) -> void:
	if panels.has(name):
		panels[name].visible = false
		modal_open = false
		if name in panel_stack:
			panel_stack.erase(name)


func close_top_panel() -> void:
	if panel_stack.size() > 0:
		var n: String = panel_stack.pop_back()
		if panels.has(n):
			panels[n].visible = false
		modal_open = false


func _on_button(id: String) -> void:
	match id:
		"attack":
			if player != null:
				player.press_attack()
		"jump":
			if player != null:
				player.press_jump()
		"roll":
			if player != null:
				player.press_roll()
		"bolt":
			if player != null:
				player.press_bolt()
		"nova":
			if player != null:
				player.press_nova()
		"heal":
			if player != null:
				player.press_heal()
		"menu":
			open_panel("menu")
		"inv":
			open_panel("inv")
		"map":
			open_panel("map")
		"shop":
			open_panel("shop")
		"quest":
			open_panel("quest")


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t: InputEventScreenTouch = event
		if t.pressed:
			# joystick touch
			if joy_base.get_global_rect().has_point(t.position):
				joy_active = true
				joy_touch_id = t.index
				joy_center = joy_base.global_position + Vector2(JOY_RADIUS, JOY_RADIUS)
				_update_joystick(t.position)
				get_viewport().set_input_as_handled()
				return
			# buttons handled by Control
		else:
			if t.index == joy_touch_id:
				_reset_joystick()
				joy_touch_id = -1
				joy_active = false
	elif event is InputEventScreenDrag:
		var d: InputEventScreenDrag = event
		if d.index == joy_touch_id:
			_update_joystick(d.position)
			get_viewport().set_input_as_handled()

	# mouse fallback for editor testing
	if event is InputEventMouseButton:
		var m: InputEventMouseButton = event
		if m.button_index == MOUSE_BUTTON_LEFT:
			if m.pressed and joy_base.get_global_rect().has_point(m.position):
				joy_active = true
				joy_center = joy_base.global_position + Vector2(JOY_RADIUS, JOY_RADIUS)
				_update_joystick(m.position)
			elif not m.pressed and joy_active:
				_reset_joystick()
				joy_active = false
		# mouse wheel zoom
		if m.pressed and (m.button_index == MOUSE_BUTTON_WHEEL_UP or m.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			if player != null:
				var dlt := -0.4 if m.button_index == MOUSE_BUTTON_WHEEL_UP else 0.4
				player.cam_dist = clampf(player.cam_dist + dlt, 5.0, 14.0)

	if event is InputEventMouseMotion and joy_active:
		var mm: InputEventMouseMotion = event
		_update_joystick(mm.position)


func _update_joystick(pos: Vector2) -> void:
	var delta := pos - joy_center
	var dist := delta.length()
	if dist > JOY_RADIUS:
		delta = delta.normalized() * JOY_RADIUS
		dist = JOY_RADIUS
	var knob := delta
	joy_knob.position = Vector2(JOY_RADIUS - KNOB_RADIUS, JOY_RADIUS - KNOB_RADIUS) + knob
	var v := delta / JOY_RADIUS
	if v.length() < joy_dead:
		v = Vector2.ZERO
	else:
		v = (v - v.normalized() * joy_dead) / (1.0 - joy_dead)
		v = v.limit_length(1.0)
	# screen Y grows downward; forward in world is -Z, so drag-up must yield +Y
	player.set_move(Vector2(v.x, -v.y))


func _reset_joystick() -> void:
	joy_knob.position = Vector2(JOY_RADIUS - KNOB_RADIUS, JOY_RADIUS - KNOB_RADIUS)
	player.set_move(Vector2.ZERO)


func _process(delta: float) -> void:
	# update bars
	if player != null:
		hp_bar.value = player.hp
		sp_bar.value = player.stamina
		fp_bar.value = player.focus
		hp_bar.max_value = Game.max_hp()
		sp_bar.max_value = Game.max_stamina()
		fp_bar.max_value = Game.max_focus()
	gold_label.text = "Gold: %d" % Game.gold
	gem_label.text = "Gems: %d" % Game.gems
	lvl_label.text = "Lv %d" % Game.level
	day_label.text = "Day %d" % Game.day
	if show_fps:
		fps_timer += delta
		fps_acc += 1.0 / maxf(delta, 0.0001)
		fps_n += 1
		if fps_timer >= 0.5:
			fps_label.text = "%.0f fps" % (fps_acc / fps_n)
			fps_timer = 0.0
			fps_acc = 0.0
			fps_n = 0
	# minimap
	minimap_timer += delta
	if minimap_timer > 0.25:
		minimap_timer = 0.0
		minimap_dirty = true
	if minimap_dirty:
		_update_minimap()
		minimap_dirty = false
	# toast
	if toast_active != null:
		toast_timer -= delta
		if toast_timer <= 0.0:
			toast_active.queue_free()
			toast_active = null


func show_toast(text: String, kind: String) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.modulate = Color(1, 0.9, 0.4) if kind == "warn" else Color(1, 1, 1)
	lbl.position = Vector2(get_viewport().get_visible_rect().size.x * 0.5 - 120, safe_top + 80)
	root.add_child(lbl)
	toast_active = lbl
	toast_timer = 2.4


func _update_minimap() -> void:
	pass


func _apply_settings() -> void:
	if Game.settings.has("quality"):
		graphics_quality = int(Game.settings["quality"])
	if Game.settings.has("fps"):
		fps_cap = int(Game.settings["fps"])
	if Game.settings.has("fps_show"):
		show_fps = bool(Game.settings["fps_show"])
	if Game.settings.has("gyro"):
		gyro_enabled = bool(Game.settings["gyro"])
	if Game.settings.has("haptics"):
		haptics = bool(Game.settings["haptics"])
	if Game.settings.has("touch_deadzone"):
		touch_deadzone = float(Game.settings["touch_deadzone"])
	joy_dead = touch_deadzone
	if Game.settings.has("invert_y"):
		invert_y = bool(Game.settings["invert_y"])
	fps_label.visible = show_fps
