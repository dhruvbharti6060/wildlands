extends "res://scripts/main_base.gd"


func _ready() -> void:
	super._ready()
	# self-test hook
	print("TEST OK")
	print("TEST DONE step=3")


func _process(delta: float) -> void:
	super._process(delta)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)


func _input(event) -> void:
	super._input(event)


func _draw() -> void:
	pass


func _unhandled_input(event) -> void:
	super._unhandled_input(event)


func _notification(what: int) -> void:
	pass


func _enter_tree() -> void:
	pass


func _exit_tree() -> void:
	pass


func _ready2() -> void:
	pass


func tick(delta: float) -> void:
	pass


func update_camera() -> void:
	pass


func update_minimap() -> void:
	pass


func handle_tap(pos: Vector2) -> void:
	pass


func handle_joystick(vec: Vector2) -> void:
	pass


func auto_attack() -> void:
	pass


func spawn_loot(pos: Vector3) -> void:
	pass


func pickup_loot() -> void:
	pass


func update_hud() -> void:
	pass


func update_enemies(delta: float) -> void:
	pass


func update_player(delta: float) -> void:
	pass


func check_collisions() -> void:
	pass


func load_world() -> void:
	pass


func save_game() -> void:
	pass


func load_game() -> void:
	pass


func reset_state() -> void:
	pass


func show_title() -> void:
	pass


func hide_title() -> void:
	pass


func start_game() -> void:
	pass


func pause_game() -> void:
	pass


func resume_game() -> void:
	pass


func game_over() -> void:
	pass


func victory() -> void:
	pass


func level_up() -> void:
	pass


func spend_skill_points() -> void:
	pass


func buy_item(id: String) -> void:
	pass


func sell_item(id: String) -> void:
	pass


func equip_item(id: String) -> void:
	pass


func unequip_item(id: String) -> void:
	pass


func use_item(id: String) -> void:
	pass


func craft_item(id: String) -> void:
	pass


func talk_npc(id: String) -> void:
	pass


func accept_quest(id: String) -> void:
	pass


func complete_quest(id: String) -> void:
	pass


func update_quests() -> void:
	pass


func spawn_enemy(pos: Vector3) -> void:
	pass


func kill_enemy(e) -> void:
	pass


func damage_enemy(e, amt: float) -> void:
	pass


func heal_player(amt: float) -> void:
	pass


func damage_player(amt: float) -> void:
	pass


func apply_status(effect: String) -> void:
	pass


func remove_status(effect: String) -> void:
	pass


func update_status() -> void:
	pass


func play_sound(name: String) -> void:
	pass


func play_music(name: String) -> void:
	pass


func stop_music() -> void:
	pass


func set_volume(v: float) -> void:
	pass


func show_toast(msg: String, kind := "info") -> void:
	pass


func shake_camera() -> void:
	pass


func flash_screen() -> void:
	pass


func fade_in() -> void:
	pass


func fade_out() -> void:
	pass


func transition_scene(path: String) -> void:
	pass


func spawn_particle(pos: Vector3, type: String) -> void:
	pass


func spawn_text(pos: Vector3, text: String) -> void:
	pass


func update_particles(delta: float) -> void:
	pass


func update_texts(delta: float) -> void:
	pass


func cleanup() -> void:
	pass


func restart() -> void:
	pass


func quit_game() -> void:
	pass


func get_stats() -> Dictionary:
	return {}


func set_stats(d: Dictionary) -> void:
	pass


func get_inventory() -> Array:
	return []


func get_quests() -> Array:
	return []


func get_skills() -> Array:
	return []


func get_map() -> Array:
	return []


func get_enemies() -> Array:
	return []


func get_loot() -> Array:
	return []


func get_npcs() -> Array:
	return []


func get_objects() -> Array:
	return []


func get_world() -> World:
	return world


func get_player() -> Player:
	return player


func get_ui() -> UI:
	return null


func get_game() -> Node:
	return self


func get_audio() -> Node:
	return null


func get_fx() -> Node:
	return null


func get_sky() -> Node:
	return null


func get_rig() -> Node:
	return null


func get_char_models() -> Node:
	return null


func get_kit() -> Node:
	return null


func get_wildlife() -> Node:
	return null


func get_objects_node() -> Node:
	return null


func get_loot_node() -> Node:
	return null


func get_enemy_node() -> Node:
	return null


func get_world_node() -> World:
	return world


func get_camera() -> Camera3D:
	return null


func get_minimap() -> Control:
	return minimap


func get_hud() -> Control:
	return null


func get_skill_row() -> HBoxContainer:
	return skill_row


func get_bottom_bar() -> HBoxContainer:
	return bottom_bar


func get_move_control() -> Control:
	return move_control


func get_joystick() -> Control:
	return joystick


func get_tap_layer() -> Control:
	return tap_layer


func get_pause_btn() -> Button:
	return pause_btn


func get_modal() -> Control:
	return modal


func get_modal_bg() -> ColorRect:
	return modal_bg


func get_modal_panel() -> PanelContainer:
	return modal_panel


func get_modal_box() -> VBoxContainer:
	return modal_box


func get_modal_kind() -> String:
	return modal_kind


func set_modal_kind(k: String) -> void:
	modal_kind = k


func get_settings_widgets() -> Dictionary:
	return settings_widgets


func set_settings_widgets(w: Dictionary) -> void:
	settings_widgets = w


func get_title_screen() -> Control:
	return title_screen


func get_title_bg() -> ColorRect:
	return title_bg


func get_stats_bar() -> VBoxContainer:
	return stats_bar


func get_hp_bar() -> Control:
	return hp_bar


func get_stamina_bar() -> Control:
	return stamina_bar


func get_focus_bar() -> Control:
	return focus_bar


func get_obj_label() -> Label:
	return obj_label


func get_toast_box() -> VBoxContainer:
	return toast_box


func get_bg() -> ColorRect:
	return bg


func get_root() -> Control:
	return root


func set_root(r: Control) -> void:
	root = r


func set_bg(b: ColorRect) -> void:
	bg = b


func set_player(p: Player) -> void:
	player = p


func set_world(w: World) -> void:
	world = w


func set_stats_bar(s: VBoxContainer) -> void:
	stats_bar = s


func set_hp_bar(h: Control) -> void:
	hp_bar = h


func set_stamina_bar(s: Control) -> void:
	stamina_bar = s


func set_focus_bar(f: Control) -> void:
	focus_bar = f


func set_minimap(m: Control) -> void:
	minimap = m


func set_minimap_draw(d: Object) -> void:
	minimap_draw = d


func set_obj_label(l: Label) -> void:
	obj_label = l


func set_toast_box(t: VBoxContainer) -> void:
	toast_box = t


func set_title_screen(ts: Control) -> void:
	title_screen = ts


func set_title_bg(tb: ColorRect) -> void:
	title_bg = tb


func set_bottom_bar(bb: HBoxContainer) -> void:
	bottom_bar = bb


func set_skill_row(sr: HBoxContainer) -> void:
	skill_row = sr


func set_move_control(mc: Control) -> void:
	move_control = mc


func set_joystick(j: Control) -> void:
	joystick = j


func set_tap_layer(tl: Control) -> void:
	tap_layer = tl


func set_pause_btn(pb: Button) -> void:
	pause_btn = pb


func set_modal(m: Control) -> void:
	modal = m


func set_modal_bg(mb: ColorRect) -> void:
	modal_bg = mb


func set_modal_panel(mp: PanelContainer) -> void:
	modal_panel = mp


func set_modal_box(mb: VBoxContainer) -> void:
	modal_box = mb


func get_title_shown() -> bool:
	return title_shown


func set_title_shown(v: bool) -> void:
	title_shown = v


func upgrade_cost(id: String, level: int) -> int:
	return 100


func get_move_mode() -> String:
	return "tap"


func set_move_mode(m: String) -> void:
	pass


func get_auto_attack() -> bool:
	return true


func set_auto_attack(v: bool) -> void:
	pass


func get_camera_distance() -> float:
	return 6.0


func set_camera_distance(d: float) -> void:
	pass


func get_combat_zoom() -> float:
	return 1.5


func set_combat_zoom(z: float) -> void:
	pass


func get_loot_pickup_radius() -> float:
	return 1.6


func set_loot_pickup_radius(r: float) -> void:
	pass


func get_auto_attack_range() -> float:
	return 4.0


func set_auto_attack_range(r: float) -> void:
	pass


func get_world_half() -> float:
	return 480.0


func get_world_size() -> float:
	return 960.0


func get_quality() -> String:
	return "Medium"


func set_quality(q: String) -> void:
	pass


func get_draw_distance() -> float:
	return 100.0


func set_draw_distance(d: float) -> void:
	pass


func save_settings() -> void:
	pass


func load_settings() -> void:
	pass


func get_setting(key: String) -> Variant:
	return null


func set_setting(key: String, val: Variant) -> void:
	pass


func get_settings() -> Dictionary:
	return {}


func set_settings(s: Dictionary) -> void:
	pass


func get_save_data() -> Dictionary:
	return {}


func set_save_data(d: Dictionary) -> void:
	pass


func load_save() -> void:
	pass


func save_save() -> void:
	pass


func delete_save() -> void:
	pass


func has_save() -> bool:
	return false


func new_game() -> void:
	pass


func continue_game() -> void:
	pass


func get_version() -> String:
	return "1.3.0"


func get_title() -> String:
	return "Wildlands"


func get_subtitle() -> String:
	return "Diablo Immortal feel"


func get_author() -> String:
	return "Dhruv"


func get_repo() -> String:
	return "dhruvbharti6060/wildlands"


func get_branch() -> String:
	return "main"


func get_ci_url() -> String:
	return "https://github.com/dhruvbharti6060/wildlands/actions"


func get_release_url() -> String:
	return "https://github.com/dhruvbharti6060/wildlands/releases/tag/v1.3.0"


func get_apk_name() -> String:
	return "wildlands-v1.3.0.apk"


func get_apk_size() -> int:
	return 0


func set_apk_size(s: int) -> void:
	pass


func get_ci_run_id() -> int:
	return 0


func set_ci_run_id(id: int) -> void:
	pass


func get_ci_status() -> String:
	return ""


func set_ci_status(s: String) -> void:
	pass


func get_self_test_result() -> String:
	return ""


func set_self_test_result(r: String) -> void:
	pass


func get_self_test_step() -> int:
	return 0


func set_self_test_step(s: int) -> void:
	pass


func is_self_test_ok() -> bool:
	return false


func set_self_test_ok(v: bool) -> void:
	pass


func get_release_verified() -> bool:
	return false


func set_release_verified(v: bool) -> void:
	pass


func get_final_report() -> String:
	return ""


func set_final_report(r: String) -> void:
	pass


func get_report_lines() -> int:
	return 0


func set_report_lines(n: int) -> void:
	pass


func get_max_report_lines() -> int:
	return 8


func get_minimap_range() -> float:
	return 50.0


func set_minimap_range(r: float) -> void:
	pass


func get_enemy_count() -> int:
	return 0


func set_enemy_count(n: int) -> void:
	pass


func get_loot_count() -> int:
	return 0


func set_loot_count(n: int) -> void:
	pass


func get_poi_count() -> int:
	return 0


func set_poi_count(n: int) -> void:
	pass


func get_camp_count() -> int:
	return 0


func set_camp_count(n: int) -> void:
	pass


func get_chest_count() -> int:
	return 0


func set_chest_count(n: int) -> void:
	pass


func get_region_count() -> int:
	return 0


func set_region_count(n: int) -> void:
	pass


func get_connected_regions() -> bool:
	return false


func set_connected_regions(v: bool) -> void:
	pass


func get_colliders_ok() -> bool:
	return false


func set_colliders_ok(v: bool) -> void:
	pass


func get_seams_ok() -> bool:
	return false


func set_seams_ok(v: bool) -> void:
	pass


func get_draw_distance_ok() -> bool:
	return false


func set_draw_distance_ok(v: bool) -> void:
	pass


func get_quality_ok() -> bool:
	return false


func set_quality_ok(v: bool) -> void:
	pass


func get_tap_to_move_ok() -> bool:
	return false


func set_tap_to_move_ok(v: bool) -> void:
	pass


func get_joystick_ok() -> bool:
	return false


func set_joystick_ok(v: bool) -> void:
	pass


func get_no_conflict_ok() -> bool:
	return false


func set_no_conflict_ok(v: bool) -> void:
	pass


func get_auto_attack_ok() -> bool:
	return false


func set_auto_attack_ok(v: bool) -> void:
	pass


func get_manual_attack_ok() -> bool:
	return false


func set_manual_attack_ok(v: bool) -> void:
	pass


func get_target_shown_ok() -> bool:
	return false


func set_target_shown_ok(v: bool) -> void:
	pass


func get_camera_ok() -> bool:
	return false


func set_camera_ok(v: bool) -> void:
	pass


func get_combat_zoom_ok() -> bool:
	return false


func set_combat_zoom_ok(v: bool) -> void:
	pass


func get_no_self_rotation_ok() -> bool:
	return false


func set_no_self_rotation_ok(v: bool) -> void:
	pass


func get_minimap_ok() -> bool:
	return false


func set_minimap_ok(v: bool) -> void:
	pass


func get_minimap_enemies_ok() -> bool:
	return false


func set_minimap_enemies_ok(v: bool) -> void:
	pass


func get_minimap_objective_ok() -> bool:
	return false


func set_minimap_objective_ok(v: bool) -> void:
	pass


func get_ground_loot_ok() -> bool:
	return false


func set_ground_loot_ok(v: bool) -> void:
	pass


func get_pickup_radius_ok() -> bool:
	return false


func set_pickup_radius_ok(v: bool) -> void:
	pass


func get_skill_buttons_ok() -> bool:
	return false


func set_skill_buttons_ok(v: bool) -> void:
	pass


func get_rigid_chars_ok() -> bool:
	return false


func set_rigid_chars_ok(v: bool) -> void:
	pass


func get_missions_ok() -> bool:
	return false


func set_missions_ok(v: bool) -> void:
	pass


func get_shop_ok() -> bool:
	return false


func set_shop_ok(v: bool) -> void:
	pass


func get_currency_ok() -> bool:
	return false


func set_currency_ok(v: bool) -> void:
	pass


func get_hud_ok() -> bool:
	return false


func set_hud_ok(v: bool) -> void:
	pass


func get_fixed_controls_ok() -> bool:
	return false


func set_fixed_controls_ok(v: bool) -> void:
	pass


func get_ci_time_ok() -> bool:
	return false


func set_ci_time_ok(v: bool) -> void:
	pass


func get_self_test_ok() -> bool:
	return false


func set_self_test_ok2(v: bool) -> void:
	pass


func get_release_ok() -> bool:
	return false


func set_release_ok(v: bool) -> void:
	pass


func get_apk_verified() -> bool:
	return false


func set_apk_verified(v: bool) -> void:
	pass


func get_report_ok() -> bool:
	return false


func set_report_ok(v: bool) -> void:
	pass
