class_name UI
extends "res://scripts/ui_panels.gd"

# ------------------------------------------------------------ death / end
func _build_death() -> void:
	death_panel = _panel(Color(0.08, 0.03, 0.04, 0.92), Color(1.0, 0.45, 0.35, 0.5), 20)
	death_panel.anchor_left = 0.5
	death_panel.anchor_top = 0.5
	death_panel.anchor_right = 0.5
	death_panel.anchor_bottom = 0.5
	death_panel.offset_left = -300
	death_panel.offset_right = 300
	death_panel.offset_top = -140
	death_panel.offset_bottom = 140
	root.add_child(death_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	death_panel.add_child(v)
	var t := _label("THE GLOOM TOOK YOU", 36, Color(1.0, 0.55, 0.45))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var s := _label("Your gear and progress are safe. The last campfire still burns. Rise again, Wayfinder.", 19, Color(0.92, 0.88, 0.84))
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(s)
	var b := _button("Rise Again", func(): Game.main.respawn_player(), 24, Vector2(300, 60), true)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)


func show_death() -> void:
	death_panel.visible = true


func hide_death() -> void:
	death_panel.visible = false


func _build_ending() -> void:
	ending_panel = _panel(Color(0.035, 0.05, 0.075, 0.95), Color(1.0, 0.8, 0.5, 0.45), 22)
	ending_panel.anchor_left = 0.5
	ending_panel.anchor_top = 0.5
	ending_panel.anchor_right = 0.5
	ending_panel.anchor_bottom = 0.5
	ending_panel.offset_left = -360
	ending_panel.offset_right = 360
	ending_panel.offset_top = -270
	ending_panel.offset_bottom = 270
	root.add_child(ending_panel)


func show_ending() -> void:
	for c in ending_panel.get_children():
		c.queue_free()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	ending_panel.add_child(v)
	var t := _label("DAWN RETURNS", 46, Color(1.0, 0.88, 0.6))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var sub := _label("Five beacons burn. The Hollow Warden is dust, and the Ember Covenant is fulfilled.", 20, Color(0.93, 0.9, 0.84))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(sub)
	var mins := int(Game.play_seconds) / 60
	var secs := int(Game.play_seconds) % 60
	var deaths := int(Game.stats.get("deaths", 0))
	var rank := "Wayfinder"
	if deaths == 0:
		rank = "Unbroken Dawnbringer"
	elif deaths <= 2:
		rank = "Valley's Champion"
	var stat_text := "Time  %d:%02d\nDays in the valley  %d\nGloom defeated  %d\nChests opened  %d\nAether Crystals  %d/%d\nSecrets found  %d/%d\nDeaths  %d\nTitle  %s" % [mins, secs, Game.day, int(Game.stats.get("kills", 0)), int(Game.stats.get("chests", 0)), Game.crystals.size(), Game.crystals_total(), Game.secrets_found(), Game.secrets_total(), deaths, rank]
	var st := _label(stat_text, 19, Color(0.94, 0.92, 0.86))
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(st)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	row.add_child(_button("Keep Exploring", func():
		ending_panel.visible = false
		get_tree().paused = false, 22, Vector2(240, 56), true))
	row.add_child(_button("Return to Title", func():
		ending_panel.visible = false
		get_tree().paused = false
		Game.main.quit_to_title(), 22, Vector2(240, 56)))
	ending_panel.visible = true
	get_tree().paused = true


# ---------------------------------------------------------------- toasts
func toast(text: String, kind := "info") -> void:
	if toast_box == null:
		return
	var col := Color(1.0, 0.92, 0.75)
	var icon := "*"
	match kind:
		"reward":
			col = Color(1.0, 0.85, 0.42)
			icon = "+"
		"quest":
			col = Color(0.62, 0.9, 1.0)
			icon = "!"
		"warn":
			col = Color(1.0, 0.6, 0.45)
			icon = "!"
		"secret":
			col = Color(0.9, 0.78, 1.0)
			icon = "?"
	var p := _panel(Color(0.03, 0.045, 0.07, 0.72), Color(col.r, col.g, col.b, 0.35), 10)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var l := _label("%s  %s" % [icon, text], 18, col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	toast_box.add_child(p)
	while toast_box.get_child_count() > 4:
		var old := toast_box.get_child(0)
		if old.has_meta("toast_tween"):
			var ot = old.get_meta("toast_tween")
			if ot != null and (ot is Tween) and ot.is_valid():
				ot.kill()
		toast_box.remove_child(old)
		old.queue_free()
	p.modulate.a = 0.0
	var tw := create_tween()
	p.set_meta("toast_tween", tw)
	tw.tween_property(p, "modulate:a", 1.0, 0.18)
	tw.tween_interval(3.2)
	tw.tween_property(p, "modulate:a", 0.0, 0.6)
	tw.tween_callback(p.queue_free)


func quest_complete(title: String, subtitle: String) -> void:
	Game.audio.play_sfx("sfx_quest", -2.0)
	show_banner(title, subtitle, Color(1.0, 0.86, 0.5))


func show_banner(title: String, subtitle := "", color := Color(1.0, 0.9, 0.66)) -> void:
	if banner_root == null:
		return
	banner_title.text = title
	banner_title.add_theme_color_override("font_color", color)
	banner_sub.text = subtitle
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	banner_root.modulate.a = 0.0
	_banner_tween = create_tween()
	_banner_tween.tween_property(banner_root, "modulate:a", 1.0, 0.35)
	_banner_tween.tween_interval(2.6)
	_banner_tween.tween_property(banner_root, "modulate:a", 0.0, 0.7)


func set_boss_bar(frac: float, visible_now: bool, name_text := "THE HOLLOW WARDEN") -> void:
	if boss_root == null:
		return
	boss_root.visible = visible_now
	if visible_now:
		boss_name.text = name_text
		boss_fill.size.x = maxf(2.0, 596.0 * clampf(frac, 0.0, 1.0))


func set_prompt(text: String, can_use := true) -> void:
	if lbl_prompt == null:
		return
	lbl_prompt.text = text
	btn_interact.visible = text != "" and can_use
	btn_interact.enabled = text != "" and can_use


# ------------------------------------------------------------- processing
func player_bearing() -> float:
	if player == null:
		return 0.0
	return -player.cam_yaw


func _on_changed() -> void:
	pass


func _process(delta: float) -> void:
	if not hud.visible:
		return
	var p: Player = player
	if p == null:
		return
	# bars
	hp_bar.max_value = Game.max_hp()
	hp_bar.value = p.hp
	st_bar.max_value = Game.max_stamina()
	st_bar.value = p.stamina
	fo_bar.max_value = Game.max_focus()
	fo_bar.value = p.focus
	lbl_hp.text = "%d" % int(ceil(p.hp))
	lbl_coins.text = "Coins %d" % Game.coins
	lbl_star.text = "Star %d" % Game.starstone
	lbl_ess.text = "Essence %d" % Game.essence
	lbl_tonic.text = "Tonic %d/%d" % [Game.tonic_count, Game.tonic_max()]
	lbl_crystal.text = "Crystal %d/%d" % [Game.crystals.size(), Game.crystals_total()]
	# clock
	var hours := fposmod(Game.main.sky.time_of_day * 24.0, 24.0)
	var hh := int(hours)
	var mm := int((hours - hh) * 60.0)
	var wn: String = SkyEnv.WEATHER[Game.main.sky.weather]["label"]
	lbl_clock.text = "Day %d  ·  %02d:%02d  ·  %s" % [Game.main.sky.day, hh, mm, wn]
	# buttons enable state
	btn_bolt.enabled = p.focus >= 15.0
	btn_nova.enabled = p.focus >= 35.0
	btn_heal.enabled = Game.tonic_count > 0
	btn_heal.sub = "F · %d" % Game.tonic_count
	btn_bolt.cooldown = clampf(p.bolt_cd / 0.45, 0.0, 1.0)
	btn_nova.cooldown = clampf(p.nova_cd / 1.6, 0.0, 1.0)
	btn_attack.cooldown = clampf(p.attack_cd / 0.4, 0.0, 1.0)
	btn_roll.cooldown = clampf(p.roll_cd / 0.7, 0.0, 1.0)
	# vignette: hurt + low hp
	var vig := clampf(p.hurt_flash, 0.0, 1.0) * 0.42
	if p.hp < Game.max_hp() * 0.3 and p.alive:
		vig = maxf(vig, 0.16 + 0.08 * sin(Time.get_ticks_msec() * 0.005))
	vignette.color.a = lerpf(vignette.color.a, vig, clampf(delta * 8.0, 0.0, 1.0))
	# region label
	var reg: String = Game.region_name(p.position.x, p.position.z)
	if reg != current_region:
		current_region = reg
		region_label_t = 3.0
		lbl_region.text = reg
		if Game.REGION_FLAVOR.has(reg) and not Game.flags.get("region_" + reg, false):
			Game.flags["region_" + reg] = true
			toast(Game.REGION_FLAVOR[reg], "info")
	if region_label_t > 0.0:
		region_label_t -= delta
		lbl_region.modulate.a = clampf(region_label_t, 0.0, 1.0)
	# hint panel fades after a while
	_hint_t += delta
	if _hint_t > 22.0:
		hint_panel.visible = false
	# quest tracker refresh (throttle)
	if int(Time.get_ticks_msec() / 300) != _last_tracker_tick:
		_last_tracker_tick = int(Time.get_ticks_msec() / 300)
		_update_tracker()
	# input vector to player
	if title_shown or modal_kind != "" or pause_menu.visible or not p.alive:
		p.set_move(Vector2.ZERO)
		p.set_sprint(false)
		joystick.vec = Vector2.ZERO
	else:
		var kb := Vector2.ZERO
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			kb.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			kb.x += 1.0
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			kb.y += 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			kb.y -= 1.0
		var mv := kb + joystick.vec
		p.set_move(mv.limit_length(1.0))
		var sp: bool = Input.is_key_pressed(KEY_SHIFT) or btn_sprint.pressed
		p.set_sprint(sp)
	# redraw dynamic controls
	compass.queue_redraw()
	minimap_overlay.queue_redraw()
	joystick.queue_redraw()
	for b in [btn_attack, btn_jump, btn_roll, btn_sprint, btn_bolt, btn_nova, btn_heal, btn_interact]:
		b.queue_redraw()


var _last_tracker_tick := -1


func _update_tracker() -> void:
	var mo := Game.main_objective()
	var prog := ""
	if int(mo["need"]) > 1:
		prog = "  [%d/%d]" % [mo["have"], mo["need"]]
	var txt := "[color=#ffb85c][b]MAIN STORY[/b][/color]\n" + str(mo["text"]) + prog
	lbl_quest.text = txt
	var st := ""
	for id in Game.SIDE_ORDER:
		if Game.side[id] == 1:
			var s: Dictionary = Game.SIDES[id]
			var so := Game.side_objective(id)
			st += "[color=#7fd1ff]- %s[/color]  %d/%d\n" % [s["title"], so["have"], so["need"]]
	lbl_sides.text = st
	# compass markers + quest target
	compass_markers.clear()
	var p: Player = player
	if p == null:
		return
	var here := Vector2(p.position.x, p.position.z)
	quest_target_pos = Vector2(99999, 99999)
	var target_key := ""
	match mo["type"]:
		"talk", "hit":
			target_key = "camp"
		"light":
			target_key = str(mo["target"])
		"kill":
			target_key = "caldera"
	if target_key != "":
		var tp := Game.poi_pos(target_key)
		quest_target_pos = tp
		var d := tp - here
		compass_markers.append({"bearing": atan2(d.x, -d.y), "color": Color(1.0, 0.88, 0.45), "pulse": true})
	for id in Game.BEACONS:
		var bp := Game.poi_pos(id)
		var is_lit: bool = Game.beacons.get(id, false)
		if is_lit and id == target_key:
			continue
		var dd := bp - here
		compass_markers.append({"bearing": atan2(dd.x, -dd.y), "color": Color(1.0, 0.62, 0.25) if is_lit else Color(0.62, 0.45, 0.9), "pulse": false})
	var cp := Game.poi_pos("camp") - here
	compass_markers.append({"bearing": atan2(cp.x, -cp.y), "color": Color(0.45, 0.85, 1.0), "pulse": false})


# --------------------------------------------------------- touch / input
func _viewport_size() -> Vector2:
	return get_viewport().get_visible_rect().size


func _hit_ui_button(pos: Vector2) -> bool:
	for b in [btn_pause, btn_zoom_in, btn_zoom_out]:
		if b != null and b.visible and b.get_global_rect().has_point(pos):
			return true
	return false


func _hit_button(pos: Vector2) -> ActionButton:
	for b in [btn_interact, btn_attack, btn_jump, btn_roll, btn_bolt, btn_nova, btn_heal, btn_sprint]:
		if b.visible and b.get_global_rect().has_point(pos):
			return b
	return null


func _press_button(b: ActionButton, down: bool) -> void:
	var p: Player = player
	b.pressed = down
	if not down:
		if b == btn_sprint and p != null:
			pass
		return
	if p == null or not p.alive:
		return
	if not b.enabled and b != btn_attack and b != btn_jump and b != btn_roll:
		return
	if b == btn_attack:
		p.press_attack()
	elif b == btn_jump:
		p.press_jump()
	elif b == btn_roll:
		p.press_roll()
	elif b == btn_sprint:
		pass
	elif b == btn_bolt:
		p.press_bolt()
	elif b == btn_nova:
		p.press_nova()
	elif b == btn_heal:
		p.press_heal()
	elif b == btn_interact:
		Game.main.interact_pressed()


func _input(event: InputEvent) -> void:
	if title_shown:
		if event is InputEventScreenTouch and event.pressed:
			_title_tap(event.position)
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not event.echo:
			_title_tap(event.position)
		return
	if modal_kind != "" or pause_menu.visible:
		return
	if not hud.visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed and _hit_ui_button(event.position):
			return
		if not event.pressed and not touch_roles.has(event.index):
			return
		_handle_touch(event.index, event.pressed, event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		_handle_drag(event.index, event.position, event.relative)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and not event.echo:
			if event.pressed:
				_handle_touch(1000, true, event.position)
			else:
				_handle_touch(1000, false, event.position)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			mouse_look = event.pressed
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed and player != null:
			player.cam_dist = clampf(player.cam_dist - 0.5, 3.6, 11.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed and player != null:
			player.cam_dist = clampf(player.cam_dist + 0.5, 3.6, 11.0)
	elif event is InputEventMouseMotion:
		if mouse_look and player != null and player.alive:
			player.add_cam_look(event.relative.x * 0.85, -event.relative.y * 0.85)


func _handle_touch(index: int, pressed: bool, pos: Vector2) -> void:
	if pressed:
		if _hit_ui_button(pos):
			return
		var b := _hit_button(pos)
		if b != null:
			touch_roles[index] = "btn"
			_press_button(b, true)
			touch_roles["btn_" + str(index)] = b
			return
		# joystick area: bottom-left 45% x, bottom 62% y, only in joystick mode
		if str(Game.settings.get("move_mode", "tap")) == "joystick":
			var vs := _viewport_size()
			if pos.x < vs.x * 0.45 and pos.y > vs.y * 0.42:
				touch_roles[index] = "joy"
				joy_touch = index
				joy_center = joystick.get_global_rect().get_center()
				joystick.active = true
				_update_joy(pos)
				return
		# world touch: hold it to drag the camera, or release without moving to tap-move
		touch_roles[index] = "world"
		touch_start[index] = pos
		touch_moved[index] = false
	else:
		var role: String = touch_roles.get(index, "")
		if role == "btn":
			var b: ActionButton = touch_roles.get("btn_" + str(index))
			if b != null:
				b.pressed = false
			touch_roles.erase("btn_" + str(index))
		elif role == "joy":
			joy_touch = -1
			joystick.active = false
			joystick.vec = Vector2.ZERO
			joystick.knob = Vector2.ZERO
			joystick.queue_redraw()
		elif role == "world":
			var was_moved: bool = bool(touch_moved.get(index, false))
			if not was_moved and str(Game.settings.get("move_mode", "tap")) == "tap" and player != null and player.alive:
				player.set_move_target_from_screen(pos)
		elif role == "look":
			if look_touch == index:
				look_touch = -1
		touch_roles.erase(index)
		touch_start.erase(index)
		touch_moved.erase(index)


func _handle_drag(index: int, pos: Vector2, rel: Vector2) -> void:
	var role: String = touch_roles.get(index, "")
	if role == "joy":
		_update_joy(pos)
		return
	if role == "world":
		var start: Vector2 = touch_start.get(index, pos)
		if start.distance_to(pos) > 14.0:
			role = "look"
			touch_roles[index] = "look"
			touch_moved[index] = true
			look_touch = index
		else:
			return
	if role == "look" and player != null and player.alive:
		player.add_cam_look(rel.x * 0.9, -rel.y * 0.9)


func _update_joy(pos: Vector2) -> void:
	var r := minf(joystick.size.x, joystick.size.y) * 0.5 - 6.0
	var d := (pos - joy_center) / r
	joystick.knob = d.limit_length(1.0)
	# screen Y is down, but movement Y is forward, so flip it (Diablo-style)
	joystick.vec = Vector2(joystick.knob.x, -joystick.knob.y)
	joystick.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.keycode if event.keycode != 0 else event.physical_keycode
		if _konami_feed(k):
			return
		if modal_kind != "":
			if k == KEY_ESCAPE:
				close_modal()
			return
		if pause_menu.visible:
			if k == KEY_ESCAPE:
				hide_pause()
			return
		if title_shown:
			if k == KEY_ENTER or k == KEY_KP_ENTER:
				if Game.has_save:
					Game.main.continue_game()
				else:
					_request_new_journey()
			return
		var p: Player = player
		if p == null or not p.alive:
			if k == KEY_ESCAPE and death_panel.visible:
				Game.main.respawn_player()
			return
		match k:
			KEY_J, KEY_ENTER:
				p.press_attack()
			KEY_SPACE:
				p.press_jump()
			KEY_C, KEY_CTRL:
				p.press_roll()
			KEY_Q:
				p.press_bolt()
			KEY_R:
				p.press_nova()
			KEY_E:
				Game.main.interact_pressed()
			KEY_F, KEY_1:
				p.press_heal()
			KEY_ESCAPE, KEY_P:
				show_pause()
			KEY_TAB, KEY_M:
				open_map()
			KEY_K:
				open_quests()
		get_viewport().set_input_as_handled()


# ------------------------------------------------------- secrets / title
const KONAMI_SEQ := [KEY_UP, KEY_UP, KEY_DOWN, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_LEFT, KEY_RIGHT, KEY_B, KEY_A]
var _konami_idx := 0
var _title_taps := 0


func _konami_feed(k: int) -> bool:
	var u := k
	if u >= 97 and u <= 122:
		u -= 32
	if u == KONAMI_SEQ[_konami_idx]:
		_konami_idx += 1
		if _konami_idx >= KONAMI_SEQ.size():
			_konami_idx = 0
			_trigger_konami()
			return true
	else:
		_konami_idx = 1 if u == KONAMI_SEQ[0] else 0
	return false


func _trigger_konami() -> void:
	if not Game.find_secret("konami", 3, 1):
		return
	Game.audio.play_sfx("sfx_levelup", -2.0)
	if title_shown:
		show_lore("The Old Code", "Up, up, down, down, left, right, left, right, B, A. The valley remembers the classics. (Secret found: The Old Code)")
	else:
		show_banner("THE OLD CODE", "Even the Gloom respects a classic", Color(0.82, 0.74, 1.0))
		if player != null and player.alive:
			Game.fx.burst(player.position + Vector3(0, 1.2, 0), "spark", Color(1.0, 0.85, 0.5), 30, 4.0, 1.0, 0.18)


func _title_tap(pos: Vector2) -> void:
	if title_logo == null or not title_screen.visible:
		return
	var r := Rect2(title_logo.global_position, title_logo.size)
	if not r.grow(40.0).has_point(pos):
		_title_taps = 0
		return
	_title_taps += 1
	if _title_taps >= 7:
		_title_taps = 0
		if Game.find_secret("title_tap", 0, 0):
			Game.audio.play_sfx("sfx_levelup", -2.0)
			show_lore("The Valley Remembers", "Seven taps on the old name, and something stirs. 'About time someone knocked,' a voice seems to say. You feel seen. (Secret found: The Valley Remembers)")


func _request_new_journey() -> void:
	if Game.has_save:
		confirm_action("New Journey", "Start a new journey? This erases your saved progress.", func(): Game.main.new_game(), "Start New")
	else:
		Game.main.new_game()
