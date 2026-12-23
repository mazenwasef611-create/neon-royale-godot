extends CanvasLayer
class_name TouchControls
## أزرار تحكم باللمس متعددة الأصابع مخصصة لهواتف Android:
## عصا حركة افتراضية (يسار)، منطقة سحب للكاميرا (يمين)، وأزرار قتال وبناء كاملة.

signal fire_state_changed(is_down: bool)
signal ads_toggled(active: bool)
signal jump_pressed
signal build_toggle_pressed
signal build_piece_selected(piece_type: String)
signal rotate_pressed
signal reload_pressed
signal interact_pressed
signal heal_pressed
signal slot_selected(index: int)
signal look_delta(delta: Vector2)

const JOYSTICK_RADIUS := 78.0
const KNOB_RADIUS := 30.0
const DEADZONE := 0.12

var move_vector: Vector2 = Vector2.ZERO
var is_firing: bool = false
var is_ads: bool = false

var _root: Control
var _joy_base: Control
var _joy_knob: Control
var _joy_center: Vector2 = Vector2.ZERO
var _joy_finger: int = -1
var _look_finger: int = -1
var _last_look_pos: Vector2 = Vector2.ZERO

var _fire_btn: Button
var _ads_btn: Button
var _jump_btn: Button
var _build_btn: Button
var _reload_btn: Button
var _interact_btn: Button
var _heal_btn: Button
var _build_bar: HBoxContainer
var _wall_btn: Button
var _ramp_btn: Button
var _floor_btn: Button
var _rotate_btn: Button
var _slot_btns: Array[Button] = []
var _touch_buttons: Array[Control] = []


func _ready() -> void:
	layer = 10
	_build_ui()


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# عصا الحركة الافتراضية (أسفل اليسار)
	_joy_base = Control.new()
	_joy_base.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joy_base.offset_left = 44
	_joy_base.offset_right = 44 + JOYSTICK_RADIUS * 2.0
	_joy_base.offset_top = -196 - JOYSTICK_RADIUS
	_joy_base.offset_bottom = -196 + JOYSTICK_RADIUS
	_joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_joy_base)

	var base_panel := Panel.new()
	base_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	base_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base_panel.add_theme_stylebox_override("panel", _circle_style(Color(0.05, 0.1, 0.22, 0.42), Color(0.0, 0.94, 1.0, 0.55), 3, int(JOYSTICK_RADIUS)))
	_joy_base.add_child(base_panel)

	_joy_knob = Control.new()
	_joy_knob.size = Vector2(KNOB_RADIUS * 2.0, KNOB_RADIUS * 2.0)
	_joy_knob.position = Vector2(JOYSTICK_RADIUS - KNOB_RADIUS, JOYSTICK_RADIUS - KNOB_RADIUS)
	_joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_base.add_child(_joy_knob)

	var knob_panel := Panel.new()
	knob_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	knob_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	knob_panel.add_theme_stylebox_override("panel", _circle_style(Color(0.0, 0.92, 1.0, 0.58), Color(1.0, 1.0, 1.0, 0.75), 2, int(KNOB_RADIUS)))
	_joy_knob.add_child(knob_panel)

	# زر الإطلاق / وضع البناء (كبير - أسفل اليمين)
	_fire_btn = _make_action_button("FIRE", Color(1.0, 0.18, 0.48, 0.72), Color(1.0, 0.55, 0.72, 0.9), 22, 54)
	_fire_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_fire_btn.offset_left = -168
	_fire_btn.offset_right = -52
	_fire_btn.offset_top = -228
	_fire_btn.offset_bottom = -112
	_fire_btn.button_down.connect(func():
		is_firing = true
		fire_state_changed.emit(true)
	)
	_fire_btn.button_up.connect(func():
		is_firing = false
		fire_state_changed.emit(false)
	)
	_register_button(_fire_btn)

	# زر القفز
	_jump_btn = _make_action_button("JUMP", Color(0.08, 0.76, 1.0, 0.55), Color(0.0, 0.96, 1.0, 0.9), 15, 38)
	_jump_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_jump_btn.offset_left = -98
	_jump_btn.offset_right = -20
	_jump_btn.offset_top = -322
	_jump_btn.offset_bottom = -244
	_jump_btn.pressed.connect(func(): jump_pressed.emit())
	_register_button(_jump_btn)

	# زر تقريب التصويب (ADS)
	_ads_btn = _make_action_button("AIM", Color(0.45, 0.25, 0.95, 0.55), Color(0.76, 0.52, 1.0, 0.9), 15, 36)
	_ads_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_ads_btn.offset_left = -260
	_ads_btn.offset_right = -184
	_ads_btn.offset_top = -246
	_ads_btn.offset_bottom = -170
	_ads_btn.pressed.connect(func():
		is_ads = not is_ads
		_ads_btn.modulate = Color(1.2, 1.2, 1.2) if is_ads else Color.WHITE
		ads_toggled.emit(is_ads)
	)
	_register_button(_ads_btn)

	# زر التلقيم
	_reload_btn = _make_action_button("RLD", Color(0.14, 0.22, 0.36, 0.65), Color(0.0, 0.92, 1.0, 0.75), 14, 30)
	_reload_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_reload_btn.offset_left = -260
	_reload_btn.offset_right = -196
	_reload_btn.offset_top = -152
	_reload_btn.offset_bottom = -88
	_reload_btn.pressed.connect(func(): reload_pressed.emit())
	_register_button(_reload_btn)

	# زر البناء (Q)
	_build_btn = _make_action_button("BUILD", Color(0.05, 0.55, 0.72, 0.65), Color(0.0, 0.98, 1.0, 0.9), 14, 18)
	_build_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_build_btn.offset_left = -186
	_build_btn.offset_right = -94
	_build_btn.offset_top = -342
	_build_btn.offset_bottom = -286
	_build_btn.pressed.connect(func(): build_toggle_pressed.emit())
	_register_button(_build_btn)

	# شريط اختيار قطع البناء (يظهر عند تفعيل وضع البناء)
	_build_bar = HBoxContainer.new()
	_build_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_build_bar.offset_left = -190
	_build_bar.offset_right = 190
	_build_bar.offset_top = -158
	_build_bar.offset_bottom = -104
	_build_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_build_bar.add_theme_constant_override("separation", 8)
	_build_bar.visible = false
	_root.add_child(_build_bar)

	_wall_btn = _make_bar_btn("WALL", func(): build_piece_selected.emit("wall"))
	_ramp_btn = _make_bar_btn("RAMP", func(): build_piece_selected.emit("ramp"))
	_floor_btn = _make_bar_btn("FLOOR", func(): build_piece_selected.emit("floor"))
	_rotate_btn = _make_bar_btn("ROT", func(): rotate_pressed.emit())
	_build_bar.add_child(_wall_btn)
	_build_bar.add_child(_ramp_btn)
	_build_bar.add_child(_floor_btn)
	_build_bar.add_child(_rotate_btn)

	# زر التفاعل (يظهر عند الاقتراب من صندوق غنائم أو عنصر)
	_interact_btn = _make_action_button("USE", Color(1.0, 0.72, 0.1, 0.85), Color(1.0, 0.96, 0.65, 1.0), 16, 18)
	_interact_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_interact_btn.offset_left = -64
	_interact_btn.offset_right = 64
	_interact_btn.offset_top = -224
	_interact_btn.offset_bottom = -170
	_interact_btn.visible = false
	_interact_btn.pressed.connect(func(): interact_pressed.emit())
	_register_button(_interact_btn)

	# زر العلاج/الدرع
	_heal_btn = _make_action_button("HEAL", Color(0.14, 0.75, 0.42, 0.68), Color(0.38, 1.0, 0.64, 0.9), 14, 18)
	_heal_btn.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_heal_btn.offset_left = 228
	_heal_btn.offset_right = 312
	_heal_btn.offset_top = -220
	_heal_btn.offset_bottom = -164
	_heal_btn.pressed.connect(func(): heal_pressed.emit())
	_register_button(_heal_btn)

	# أزرار خانات الأسلحة (قابلة للمس في أسفل المنتصف)
	var slots_box := HBoxContainer.new()
	slots_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	slots_box.offset_left = -180
	slots_box.offset_right = 180
	slots_box.offset_top = -78
	slots_box.offset_bottom = -22
	slots_box.alignment = BoxContainer.ALIGNMENT_CENTER
	slots_box.add_theme_constant_override("separation", 10)
	_root.add_child(slots_box)

	for i in range(3):
		var sb := Button.new()
		sb.text = "[%d] --" % (i + 1)
		sb.custom_minimum_size = Vector2(108, 48)
		sb.focus_mode = Control.FOCUS_NONE
		sb.add_theme_font_size_override("font_size", 14)
		sb.add_theme_stylebox_override("normal", _circle_style(Color(0.08, 0.12, 0.24, 0.72), Color(0.0, 0.92, 1.0, 0.55), 2, 12))
		var idx := i
		sb.pressed.connect(func(): slot_selected.emit(idx))
		slots_box.add_child(sb)
		_slot_btns.append(sb)
		_touch_buttons.append(sb)


func _make_bar_btn(label: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(82, 48)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_stylebox_override("normal", _circle_style(Color(0.04, 0.18, 0.28, 0.78), Color(0.0, 0.96, 1.0, 0.8), 2, 12))
	b.pressed.connect(callback)
	_touch_buttons.append(b)
	return b


func _make_action_button(label: String, bg: Color, border: Color, font_size: int, radius: int) -> Button:
	var b := Button.new()
	b.text = label
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color.WHITE)
	var normal := _circle_style(bg, border, 3, radius)
	var pressed_style := _circle_style(bg.lightened(0.22), Color.WHITE, 3, radius)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("pressed", pressed_style)
	return b


func _register_button(b: Button) -> void:
	_root.add_child(b)
	_touch_buttons.append(b)


func _circle_style(bg: Color, border: Color, border_w: int, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	return s


func _is_point_on_button(pos: Vector2) -> bool:
	for b in _touch_buttons:
		if is_instance_valid(b) and b.is_visible_in_tree() and b.get_global_rect().has_point(pos):
			return true
	return false


func _input(event: InputEvent) -> void:
	if not visible:
		return

	var vp_width := _root.get_viewport_rect().size.x

	if event is InputEventScreenTouch:
		var t: InputEventScreenTouch = event
		if t.pressed:
			if _is_point_on_button(t.position):
				return
			# النصف الأيسر: عصا الحركة
			if t.position.x < vp_width * 0.42 and _joy_finger == -1:
				_joy_finger = t.index
				_joy_center = _joy_base.get_global_rect().get_center()
				_update_joystick(t.position)
			# النصف الأيمن: توجيه الكاميرا
			elif t.position.x >= vp_width * 0.42 and _look_finger == -1:
				_look_finger = t.index
				_last_look_pos = t.position
		else:
			if t.index == _joy_finger:
				_joy_finger = -1
				move_vector = Vector2.ZERO
				_joy_knob.position = Vector2(JOYSTICK_RADIUS - KNOB_RADIUS, JOYSTICK_RADIUS - KNOB_RADIUS)
			elif t.index == _look_finger:
				_look_finger = -1

	elif event is InputEventScreenDrag:
		var d: InputEventScreenDrag = event
		if d.index == _joy_finger:
			_update_joystick(d.position)
		elif d.index == _look_finger:
			var delta_pos := d.position - _last_look_pos
			_last_look_pos = d.position
			look_delta.emit(delta_pos)


func _update_joystick(touch_pos: Vector2) -> void:
	var offset := touch_pos - _joy_center
	if offset.length() > JOYSTICK_RADIUS:
		offset = offset.normalized() * JOYSTICK_RADIUS
	_joy_knob.position = Vector2(JOYSTICK_RADIUS - KNOB_RADIUS, JOYSTICK_RADIUS - KNOB_RADIUS) + offset
	var norm := offset / JOYSTICK_RADIUS
	move_vector = Vector2.ZERO if norm.length() < DEADZONE else norm


func update_build_state(active: bool, piece_type: String) -> void:
	_build_bar.visible = active
	_fire_btn.text = "PLACE" if active else "FIRE"
	_build_btn.text = "GUN" if active else "BUILD"
	_wall_btn.modulate = Color(0.2, 1.0, 1.0) if piece_type == "wall" else Color.WHITE
	_ramp_btn.modulate = Color(0.2, 1.0, 1.0) if piece_type == "ramp" else Color.WHITE
	_floor_btn.modulate = Color(0.2, 1.0, 1.0) if piece_type == "floor" else Color.WHITE


func update_interact_prompt(text: String) -> void:
	_interact_btn.visible = text != ""


func update_slots(slots: Array, active_idx: int) -> void:
	for i in range(min(_slot_btns.size(), slots.size())):
		var w: WeaponData = slots[i]
		var short_name := w.weapon_name.split(" ")[0] if w != null else "--"
		_slot_btns[i].text = "[%d] %s" % [i + 1, short_name]
		var border_col := w.accent_color if (w != null and i == active_idx) else Color(0.4, 0.55, 0.72, 0.55)
		var bg_col := Color(0.08, 0.24, 0.36, 0.88) if i == active_idx else Color(0.06, 0.1, 0.2, 0.65)
		_slot_btns[i].add_theme_stylebox_override("normal", _circle_style(bg_col, border_col, 3 if i == active_idx else 2, 12))


func set_controls_visible(active: bool) -> void:
	visible = active
	if not active:
		is_firing = false
		move_vector = Vector2.ZERO
		_joy_finger = -1
		_look_finger = -1
