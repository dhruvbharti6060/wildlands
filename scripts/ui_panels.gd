extends "res://scripts/ui_core.gd"
func _build_modal() -> void:
	modal = Control.new()
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(modal)
	modal_bg = ColorRect.new()
	modal_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_bg.color = Color(0.01, 0.02, 0.04, 0.66)
	modal_bg.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			pass)
	modal.add_child(modal_bg)
	modal_panel = _panel(Color(0.035, 0.05, 0.075, 0.96), Color(1.0, 0.8, 0.5, 0.35), 20)
	modal_panel.anchor_left = 0.5
	modal_panel.anchor_top = 0.5
	modal_panel.anchor_right = 0.5
	modal_panel.anchor_bottom = 0.5
	modal.add_child(modal_panel)
	modal.visible = false


func _open_modal(kind: String, w: float, h: float) -> void:
	_reset_touches()
	modal_kind = kind
	modal.visible = true
	modal_panel.offset_left = -w * 0.5
	modal_panel.offset_right = w * 0.5
	modal_panel.offset_top = -h * 0.5
	modal_panel.offset_bottom = h * 0.5
	for c in modal_panel.get_children():
		c.queue_free()
	modal_box = VBoxContainer.new()
	modal_box.add_theme_constant_override("separation", 10)
	modal_panel.add_child(modal_box)
	get_tree().paused = true
	if player != null:
		player.set_move(Vector2.ZERO)


func close_modal() -> void:
	if modal_kind == "":
		return
	modal_kind = ""
	modal.visible = false
	get_tree().paused = false
	settings_widgets.clear()
	_reset_touches()
	if title_shown:
		# A modal opened from the title (settings, credits, a secret) gives the title back.
		title_screen.visible = true


func confirm_action(title: String, text: String, on_yes: Callable, yes_label := "Confirm") -> void:
	var from_title := title_shown
	if not from_title:
		_open_modal("confirm", 640, 330)
	else:
		_open_modal("confirm_title", 640, 330)
	modal_box.add_child(_label(title, 28, Color(1.0, 0.78, 0.45)))
	var body := _label(text, 20, Color(0.93, 0.9, 0.86))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(580, 70)
	modal_box.add_child(body)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 12)
	modal_box.add_child(row)
	row.add_child(_button("Cancel", func(): close_modal(), 21, Vector2(170, 52)))
	row.add_child(_button(yes_label, func():
		close_modal()
		if on_yes.is_valid():
			on_yes.call(), 21, Vector2(200, 52), true))


func _modal_header(title: String, sub := "") -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	modal_box.add_child(hb)
	var t := _label(title, 32, Color(1.0, 0.9, 0.68))
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(t)
	if sub != "":
		var s := _label(sub, 17, Color(0.86, 0.84, 0.78))
		hb.add_child(s)
	hb.add_child(_button("Close", func(): close_modal(), 18, Vector2(110, 44)))


func _scroll_body(min_h := 300.0) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, min_h)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	modal_box.add_child(sc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	return v


# -------------------------------------------------------------- dialogue
func show_dialogue(speaker: String, text: String, on_close: Callable = Callable(), extra_label := "", extra_action: Callable = Callable()) -> void:
	if title_shown:
		# opened from title (settings / credits)
		_open_lore_modal(speaker, text)
		return
	_open_modal("dialogue", 860, 380)
	var sp := _label(speaker, 28, Color(1.0, 0.78, 0.42))
	modal_box.add_child(sp)
	var body := _label(text, 22, Color(0.95, 0.93, 0.88))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(800, 110)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	modal_box.add_child(body)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 12)
	modal_box.add_child(row)
	if extra_label != "":
		row.add_child(_button(extra_label, func():
			close_modal()
			if extra_action.is_valid():
				extra_action.call(), 22, Vector2(240, 54), true))
	row.add_child(_button("Continue", func():
		close_modal()
		if on_close.is_valid():
			on_close.call(), 22, Vector2(200, 54), true))


func show_lore(title: String, text: String) -> void:
	if title_shown:
		_open_lore_modal(title, text)
		return
	_open_modal("dialogue", 820, 360)
	modal_box.add_child(_label(title, 28, Color(1.0, 0.78, 0.42)))
	var body := _label(text, 21, Color(0.95, 0.93, 0.88))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(760, 120)
	modal_box.add_child(body)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	modal_box.add_child(row)
	row.add_child(_button("Close", func(): close_modal(), 22, Vector2(180, 52), true))


func _open_lore_modal(title: String, text: String) -> void:
	title_screen.visible = false
	_open_modal("title_lore", 820, 380)
	modal_box.add_child(_label(title, 28, Color(1.0, 0.78, 0.42)))
	var body := _label(text, 21, Color(0.95, 0.93, 0.88))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(760, 150)
	modal_box.add_child(body)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	modal_box.add_child(row)
	row.add_child(_button("Back", func():
		close_modal()
		if title_shown:
			title_screen.visible = true, 22, Vector2(180, 52), true))


# ------------------------------------------------------------------ shop
func open_shop() -> void:
	_open_modal("shop", 900, 640)
	_modal_header("Brann's Trade Post", "Coins %d · Starstone %d · Essence %d" % [Game.coins, Game.starstone, Game.essence])
	var body := _scroll_body(380)
	for id in Game.UPGRADE_ORDER:
		var u: Dictionary = Game.UPGRADES[id]
		var lv: int = Game.upgrades[id]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		body.add_child(row)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 0)
		row.add_child(info)
		info.add_child(_label("%s  ·  Rank %d/%d" % [u["name"], lv, u["max"]], 22, Color(0.98, 0.92, 0.8)))
		info.add_child(_label(u["desc"], 16, Color(0.8, 0.82, 0.86)))
		if lv >= int(u["max"]):
			row.add_child(_label("MAXED", 20, Color(0.6, 1.0, 0.65)))
		else:
			var c := Game.upgrade_cost(id, lv)
			var cost_txt := "%d coins" % c["coins"]
			if c["star"] > 0:
				cost_txt += "  %d star" % c["star"]
			if c["essence"] > 0:
				cost_txt += "  %d ess" % c["essence"]
			var b := _button(cost_txt, func():
				if Game.buy_upgrade(id):
					Game.audio.play_sfx("sfx_levelup", -2.0)
					toast("%s upgraded to rank %d" % [u["name"], Game.upgrades[id]], "reward")
					open_shop()
				else:
					toast("Not enough resources", "warn"), 18, Vector2(250, 50), Game.can_buy_upgrade(id))
			b.disabled = not Game.can_buy_upgrade(id)
			row.add_child(b)
	# consumables
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 12)
	body.add_child(row2)
	var b_ton := _button("Refill Ember Tonics (20 coins)", func():
		if Game.buy_tonics():
			Game.audio.play_sfx("sfx_coin", -2.0)
			toast("Tonics refilled", "reward")
			open_shop()
		else:
			toast("Tonics full or not enough coins", "warn"), 18, Vector2(360, 52), false)
	b_ton.disabled = not (Game.coins >= 20 and Game.tonic_count < Game.tonic_max())
	row2.add_child(b_ton)
	var b_st := _button("Buy Starstone (45 coins)", func():
		if Game.buy_starstone():
			Game.audio.play_sfx("sfx_coin", -2.0)
			open_shop()
		else:
			toast("Not enough coins", "warn"), 18, Vector2(320, 52), false)
	b_st.disabled = Game.coins < 45
	row2.add_child(b_st)
	modal_box.add_child(_label("Starstone comes from chests and quests. Gloom Essence drops from defeated Gloom.", 15, Color(0.78, 0.8, 0.84)))


# ------------------------------------------------------------------ quests
func open_quests() -> void:
	_open_modal("quests", 880, 640)
	_modal_header("Quest Log", "Day %d" % Game.day)
	var body := _scroll_body(420)
	body.add_child(_label("MAIN STORY  ·  The Ember Covenant", 22, Color(1.0, 0.74, 0.38)))
	var mo := Game.main_objective()
	body.add_child(_wrap("%s%s" % [mo["text"], ("  (%d/%d)" % [mo["have"], mo["need"]]) if int(mo["need"]) > 1 else ""], 19))
	body.add_child(_label("Beacons lit: %d / 5   ·   Aether Crystals: %d / %d   ·   Warden Sigils: %d / 3" % [Game.beacons_lit(), Game.crystals.size(), Game.crystals_total(), int(Game.flags.get("sigils", 0))], 16, Color(0.82, 0.85, 0.9)))
	body.add_child(_label("SIDE QUESTS", 22, Color(1.0, 0.74, 0.38)))
	for id in Game.SIDE_ORDER:
		var s: Dictionary = SIDES_safe(id)
		var st: int = Game.side[id]
		var so := Game.side_objective(id)
		var title := "%s — %s" % [s["title"], ["Locked (advance the main story)", "Active  (%d/%d)" % [so["have"], so["need"]], "Complete"][st]]
		body.add_child(_label(title, 19, Color(0.95, 0.92, 0.84) if st > 0 else Color(0.6, 0.62, 0.66)))
		body.add_child(_wrap(s["desc"], 16, Color(0.8, 0.82, 0.86)))
	body.add_child(_label("VALLEY SECRETS  %d / %d" % [Game.secrets_found(), Game.secrets_total()], 22, Color(0.84, 0.72, 1.0)))
	body.add_child(_label("Rune stones touched  %d / 7" % Game.rune_stones_found(), 18, Color(0.9, 0.88, 0.94) if Game.rune_stones_found() > 0 else Color(0.72, 0.72, 0.78)))
	for sid in ["stew", "dummy_patient", "konami", "title_tap"]:
		var sinfo: Dictionary = Game.SECRET_INFO[sid]
		if Game.has_secret(sid):
			body.add_child(_label("Found: %s" % str(sinfo["name"]), 17, Color(0.86, 0.78, 1.0)))
		else:
			body.add_child(_wrap("??? - %s" % str(sinfo["hint"]), 16, Color(0.76, 0.74, 0.82)))
	if Game.rune_stones_found() < 7:
		body.add_child(_wrap("Rumours: a rune stone hides near each landmark. The camp signpost names the first two.", 15, Color(0.72, 0.72, 0.78)))
	body.add_child(_label("TRAVEL NOTES", 22, Color(1.0, 0.74, 0.38)))
	body.add_child(_wrap("Camp Aurora is the hub: rest, refill tonics, trade with Brann and travel to lit beacons. Each lit beacon heals you and becomes a checkpoint. Gloom grows stronger at night. Aether Crystals raise your max stamina by 8 each.", 16, Color(0.8, 0.82, 0.86)))


func SIDES_safe(id: String) -> Dictionary:
	return Game.SIDES[id]


func _wrap(text: String, size := 18, color := Color(0.92, 0.9, 0.86), width := 790.0) -> Label:
	var l := _label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(width, 10)
	return l


# --------------------------------------------------------------------- map
func open_map() -> void:
	_open_modal("map", 1060, 660)
	_modal_header("World Map", "Ember Valley")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	modal_box.add_child(row)
	var map_wrap := Control.new()
	map_wrap.custom_minimum_size = Vector2(450, 450)
	map_wrap.clip_contents = true
	row.add_child(map_wrap)
	var tr := TextureRect.new()
	tr.texture = load("res://assets/minimap.png")
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_wrap.add_child(tr)
	var ov := MinimapOverlay.new()
	ov.ui = self
	ov.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_wrap.add_child(ov)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 8)
	row.add_child(info)
	info.add_child(_label("LANDMARKS", 22, Color(1.0, 0.74, 0.38)))
	var pois_list := [["camp", "Camp Aurora — hub, Brann's shop, campfire"], ["whisper", "Whisperwood Glade — first beacon"], ["riven", "Riven Bridge — river crossing & beacon"], ["ruins", "Ashen Ruins — stone sentinel & beacon"], ["frost", "Frostpeak — high snow peak & beacon"], ["shrine", "Sunken Shrine — island in Mirror Lake"], ["tower", "Old Watchtower — climb the vines for a cache"], ["hollow", "Crystal Hollow — crystal spires & chest"], ["caldera", "Ember Caldera — the Hollow Warden"]]
	for it in pois_list:
		var lit_mark := ""
		if it[0] in Game.BEACONS:
			lit_mark = "  [Lit]" if Game.beacons.get(it[0], false) else "  [Dark]"
		info.add_child(_wrap("• " + it[1] + lit_mark, 15, Color(0.9, 0.88, 0.84), 430.0))
	info.add_child(_wrap("Blue dot: camp. Orange dots: lit beacons. Purple dots: dark beacons. Ring: current objective.", 13, Color(0.76, 0.78, 0.82), 430.0))


# ---------------------------------------------------------------- settings
func open_settings() -> void:
	var back_to_title := title_shown
	if not back_to_title:
		_open_modal("settings", 780, 660)
	else:
		_open_modal("settings_title", 780, 660)
	_modal_header("Settings", "")
	settings_widgets.clear()
	var body := _scroll_body(470)
	body.add_theme_constant_override("separation", 12)
	# quality
	var q_row := HBoxContainer.new()
	q_row.add_theme_constant_override("separation", 10)
	body.add_child(_label("Graphics quality", 22))
	q_row.add_child(Control.new())
	var ql := HBoxContainer.new()
	ql.add_theme_constant_override("separation", 10)
	q_row.add_child(ql)
	body.add_child(q_row)
	for i in 3:
		var qn: String = ["Low", "Medium", "High"][i]
		var qb := _button(qn, func():
			Game.set_setting("quality", i)
			open_settings(), 20, Vector2(120, 50), int(Game.settings["quality"]) == i)
		ql.add_child(qb)
	body.add_child(_wrap(["Low: 72% 3D resolution, 1024 shadows, no bloom, light grass.", "Medium: 88% resolution, 2048 shadows, bloom on.", "High: full resolution, 4096 shadows, bloom on, full grass."][int(Game.settings["quality"])], 15, Color(0.8, 0.83, 0.88), 680.0))
	# move mode
	body.add_child(_label("Move control", 22))
	var mm_row := HBoxContainer.new()
	mm_row.add_theme_constant_override("separation", 10)
	body.add_child(mm_row)
	for m in ["tap", "joystick"]:
		var mb := _button(m.capitalize(), func():
			Game.set_setting("move_mode", m)
			open_settings(), 20, Vector2(120, 50), str(Game.settings["move_mode"]) == m)
		mm_row.add_child(mb)
	body.add_child(_wrap("Tap: touch the ground to walk there, drag to look around. Joystick: drag the left stick to move, drag elsewhere to look." if str(Game.settings["move_mode"]) == "tap" else "Joystick: drag the left stick to move, drag elsewhere to look around.", 15, Color(0.8, 0.83, 0.88), 680.0))
	# auto-attack
	body.add_child(_label("Auto-attack", 22))
	var aa_row := HBoxContainer.new()
	aa_row.add_theme_constant_override("separation", 10)
	body.add_child(aa_row)
	for av in [true, false]:
		var aa_label := "On" if av else "Off"
		var ab := _button(aa_label, func():
			Game.set_setting("auto_attack", av)
			open_settings(), 20, Vector2(120, 50), bool(Game.settings.get("auto_attack", true)) == av)
		aa_row.add_child(ab)
	body.add_child(_wrap("On: the Wayfinder faces and strikes the nearest enemy in range automatically. Manual attacks still work. Tap an enemy to walk up to it.", 15, Color(0.8, 0.83, 0.88), 680.0))
	# sliders
	var sliders := [["music", "Music volume", 0.0, 1.0, 0.05], ["sfx", "Sound effects volume", 0.0, 1.0, 0.05], ["sens", "Camera sensitivity", 0.4, 2.0, 0.1]]
	for sl in sliders:
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 12)
		body.add_child(r)
		var nm := _label(sl[1], 21)
		nm.custom_minimum_size = Vector2(250, 30)
		r.add_child(nm)
		var s := HSlider.new()
		s.min_value = sl[2]
		s.max_value = sl[3]
		s.step = sl[4]
		s.value = float(Game.settings[sl[0]])
		s.custom_minimum_size = Vector2(300, 34)
		s.name = "slider_" + str(sl[0])
		r.add_child(s)
		var val := _label("%.2f" % float(Game.settings[sl[0]]), 18, Color(1, 0.86, 0.55))
		val.custom_minimum_size = Vector2(60, 30)
		r.add_child(val)
		var key: String = sl[0]
		s.value_changed.connect(func(v):
			Game.set_setting(key, v)
			val.text = "%.2f" % v)
	# reset save
	body.add_child(_label("Danger zone", 20, Color(1.0, 0.6, 0.5)))
	body.add_child(_button("Delete save data", func():
		confirm_action("Delete save data", "This permanently deletes your saved journey. It cannot be undone.", func():
			Game.delete_save()
			Game.main.quit_to_title(), "Delete"), 18, Vector2(250, 48)))
	if title_shown:
		title_screen.visible = false


# -------------------------------------------------------------- campfire
func open_campfire_menu() -> void:
	_open_modal("campfire", 700, 560)
	_modal_header("Campfire", "Rest, heal and save")
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	modal_box.add_child(body)
	var p: Player = player
	body.add_child(_label("Health %d/%d  ·  Tonics %d/%d" % [int(p.hp), int(Game.max_hp()), Game.tonic_count, Game.tonic_max()], 18, Color(0.86, 0.88, 0.92)))
	body.add_child(_button("Rest and refill tonics", func():
		Game.main.campfire_rest(false)
		close_modal(), 22, Vector2(0, 54), true))
	body.add_child(_button("Rest until nightfall", func():
		Game.main.campfire_rest(true)
		close_modal(), 22, Vector2(0, 54)))
	body.add_child(_label("Travel to a lit beacon", 19, Color(1.0, 0.78, 0.45)))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	body.add_child(grid)
	for id in Game.BEACON_ORDER:
		if Game.beacons.get(id, false):
			var bid: String = id
			grid.add_child(_button(Game.BEACONS[id]["name"].replace(" Beacon", ""), func():
				close_modal()
				Game.main.campfire_travel(bid), 18, Vector2(300, 48)))
	body.add_child(_label("Unlit beacons cannot be reached by wayshrine.", 14, Color(0.75, 0.78, 0.82)))


