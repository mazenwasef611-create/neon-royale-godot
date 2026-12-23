extends CanvasLayer
class_name HudController
## واجهة لعب مستقبلية (Sci-Fi HUD) مرتّبة خصيصًا لشاشات هواتف Android حتى لا تتداخل مع أزرار اللمس.

signal restart_requested

var _health_bar: ProgressBar
var _shield_bar: ProgressBar
var _alive_label: Label
var _kills_label: Label
var _storm_label: Label
var _materials_label: Label
var _ammo_label: Label
var _prompt_label: Label
var _consumables_label: Label
var _crosshair: Label
var _storm_warning: ColorRect
var _end_panel: Panel
var _end_title: Label
var _end_sub: Label


func _ready() -> void:
	_build_ui()


func _build_ui() -> void:
	# وميض تحذيري خفيف عند الخروج من دائرة العاصفة
	_storm_warning = ColorRect.new()
	_storm_warning.set_anchors_preset(Control.PRESET_FULL_RECT)
	_storm_warning.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_storm_warning.color = Color(0.86, 0.08, 0.9, 0.16)
	_storm_warning.visible = false
	add_child(_storm_warning)

	# مؤشر التصويب في المنتصف
	_crosshair = Label.new()
	_crosshair.text = "+"
	_crosshair.add_theme_font_size_override("font_size", 28)
	_crosshair.add_theme_color_override("font_color", Color(0.0, 0.98, 1.0))
	_crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_crosshair.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.offset_left = -24
	_crosshair.offset_right = 24
	_crosshair.offset_top = -24
	_crosshair.offset_bottom = 24
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_crosshair)

	# أعلى اليسار: معلومات العاصفة + الدرع + الصحة + أدوات العلاج
	var top_left := VBoxContainer.new()
	top_left.position = Vector2(18, 14)
	top_left.custom_minimum_size = Vector2(230, 120)
	top_left.add_theme_constant_override("separation", 4)
	top_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_left)

	_storm_label = _make_label("STORM P1: 16s", Color(0.9, 0.52, 1.0), 17)
	_shield_bar = _make_bar(Color(0.08, 0.72, 1.0), 16)
	_health_bar = _make_bar(Color(0.18, 0.98, 0.5), 18)
	_consumables_label = _make_label("MED: 1  |  SHD: 1", Color(0.85, 0.95, 1.0), 14)
	top_left.add_child(_storm_label)
	top_left.add_child(_shield_bar)
	top_left.add_child(_health_bar)
	top_left.add_child(_consumables_label)

	# أعلى اليمين: عدد الأحياء والقتلات والموارد والذخيرة
	var top_right := VBoxContainer.new()
	top_right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top_right.offset_left = -230
	top_right.offset_right = -18
	top_right.offset_top = 14
	top_right.offset_bottom = 135
	top_right.add_theme_constant_override("separation", 2)
	top_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_right)

	_alive_label = _make_label("ALIVE: --", Color(0.0, 0.96, 1.0), 18)
	_alive_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_kills_label = _make_label("KILLS: 0", Color(1.0, 0.25, 0.68), 16)
	_kills_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_materials_label = _make_label("NANO: 180", Color(1.0, 0.85, 0.25), 16)
	_materials_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ammo_label = _make_label("30 / 30", Color(0.0, 0.98, 1.0), 22)
	_ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top_right.add_child(_alive_label)
	top_right.add_child(_kills_label)
	top_right.add_child(_materials_label)
	top_right.add_child(_ammo_label)

	# نص التفاعل أعلى زر USE
	_prompt_label = _make_label("", Color(1.0, 0.92, 0.4), 17)
	_prompt_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_label.offset_left = -180
	_prompt_label.offset_right = 180
	_prompt_label.offset_top = -256
	_prompt_label.offset_bottom = -226
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_prompt_label)

	# شاشة النهاية (فوز أو هزيمة)
	_end_panel = Panel.new()
	_end_panel.set_anchors_preset(Control.PRESET_CENTER)
	_end_panel.offset_left = -210
	_end_panel.offset_right = 210
	_end_panel.offset_top = -120
	_end_panel.offset_bottom = 120
	_end_panel.visible = false
	add_child(_end_panel)

	var evbox := VBoxContainer.new()
	evbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	evbox.alignment = BoxContainer.ALIGNMENT_CENTER
	evbox.add_theme_constant_override("separation", 12)
	_end_panel.add_child(evbox)

	_end_title = _make_label("VICTORY ROYALE", Color(0.0, 1.0, 0.85), 32)
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_sub = _make_label("Kills: 0", Color(0.92, 0.94, 1.0), 20)
	_end_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var btn := Button.new()
	btn.text = "PLAY AGAIN"
	btn.custom_minimum_size = Vector2(180, 50)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.pressed.connect(func(): restart_requested.emit())

	evbox.add_child(_end_title)
	evbox.add_child(_end_sub)
	evbox.add_child(btn)


func _make_label(txt: String, col: Color, size: int) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.88))
	l.add_theme_constant_override("outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _make_bar(fill_color: Color, height: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = 100.0
	bar.custom_minimum_size = Vector2(215, height)
	bar.show_percentage = true
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.1, 0.18, 0.85)
	bar.add_theme_stylebox_override("background", bg)

	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	bar.add_theme_stylebox_override("fill", fill)
	return bar


func update_health(cur: float, max_val: float) -> void:
	_health_bar.max_value = max_val
	_health_bar.value = cur


func update_shield(cur: float, max_val: float) -> void:
	_shield_bar.max_value = max_val
	_shield_bar.value = cur


func update_stats(alive: int, kills: int) -> void:
	_alive_label.text = "ALIVE: %d" % alive
	_kills_label.text = "KILLS: %d" % kills


func update_materials(amount: int) -> void:
	_materials_label.text = "NANO: %d" % amount


func update_ammo(cur: int, mag: int, reloading: bool) -> void:
	_ammo_label.text = "RELOAD..." if reloading else ("%d / %d" % [cur, mag])


func update_build_mode(active: bool, _piece_type: String) -> void:
	_crosshair.text = "[ ]" if active else "+"


func update_storm(phase: int, shrinking: bool, time_left: float, outside: bool) -> void:
	var label_state := "SHRINK" if shrinking else "WAIT"
	_storm_label.text = "STORM P%d (%s): %ds" % [phase, label_state, int(ceil(time_left))]
	_storm_warning.visible = outside


func update_prompt(text: String) -> void:
	_prompt_label.text = text


func update_consumables(meds: int, shields: int) -> void:
	_consumables_label.text = "MED: %d  |  SHD: %d" % [meds, shields]


func flash_hit(is_kill: bool) -> void:
	_crosshair.add_theme_color_override("font_color", Color(1.0, 0.15, 0.45) if is_kill else Color(1.0, 0.92, 0.2))
	var tw := create_tween()
	tw.tween_interval(0.14)
	tw.tween_callback(func(): _crosshair.add_theme_color_override("font_color", Color(0.0, 0.98, 1.0)))


func show_end_screen(victory: bool, kills: int) -> void:
	_end_panel.visible = true
	if victory:
		_end_title.text = "VICTORY ROYALE!"
		_end_title.add_theme_color_override("font_color", Color(0.0, 1.0, 0.85))
	else:
		_end_title.text = "ELIMINATED"
		_end_title.add_theme_color_override("font_color", Color(1.0, 0.2, 0.45))
	_end_sub.text = "Eliminations: %d" % kills
	if not OS.has_feature("mobile") and not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
