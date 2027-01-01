class_name UI
extends Control

var root: Control
var bg: ColorRect
var title_shown := true
var player: Player
var world: World
var stats_bar: VBoxContainer
var hp_bar: Control
var stamina_bar: Control
var focus_bar: Control
var minimap: Control
var minimap_draw: Object
var obj_label: Label
var toast_box: VBoxContainer
var title_screen: Control
var title_bg: ColorRect
var bottom_bar: HBoxContainer
var skill_row: HBoxContainer
var move_control: Control
var joystick: Control
var tap_layer: Control
var pause_btn: Button
var modal: Control
var modal_bg: ColorRect
var modal_panel: PanelContainer
var modal_box: VBoxContainer
var modal_kind := ""
var settings_widgets := {}


func _build_ui() -> void:
	# called by ui.gd _ready equivalent
	pass


func _ready() -> void:
	pass


# ------------------------------------------------------------------ helpers
func _bar(name: String, color: Color) -> Control:
	return null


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
	# connect pressed
	b.pressed.connect(func():
		if action.is_valid():
			action.call())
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


func _wrap(text: String, size := 18, color := Color(0.92, 0.9, 0.86), width := 790.0) -> Label:
	var l := _label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(width, 10)
	return l


func _refresh_stats() -> void:
	if player == null:
		return


func toggle_pause() -> void:
	get_tree().paused = not get_tree().paused


func toast(msg: String, kind := "info") -> void:
	Game.toast.emit(msg, kind)


func close_modal() -> void:
	pass


func open_shop() -> void:
	pass


func open_quests() -> void:
	pass


func open_map() -> void:
	pass


func open_settings() -> void:
	pass


func open_campfire_menu() -> void:
	pass


func show_dialogue(speaker: String, text: String, on_close: Callable = Callable(), extra_label := "", extra_action: Callable = Callable()) -> void:
	pass


func show_lore(title: String, text: String) -> void:
	pass


