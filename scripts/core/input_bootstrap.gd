extends Node
## يضبط اختصارات لوحة المفاتيح والماوس تلقائيًا عند تشغيل اللعبة
## لضمان التوافق بين إصدارات Godot 4 دون أخطاء تسلسل في project.godot.

func _ready() -> void:
	_add_key_action("move_forward", [KEY_W, KEY_UP])
	_add_key_action("move_back", [KEY_S, KEY_DOWN])
	_add_key_action("move_left", [KEY_A, KEY_LEFT])
	_add_key_action("move_right", [KEY_D, KEY_RIGHT])
	_add_key_action("jump", [KEY_SPACE])
	_add_key_action("sprint", [KEY_SHIFT])
	_add_key_action("toggle_build", [KEY_Q, KEY_TAB])
	_add_key_action("select_wall", [KEY_Z])
	_add_key_action("select_ramp", [KEY_X])
	_add_key_action("select_floor", [KEY_C])
	_add_key_action("rotate_build", [KEY_R])
	_add_key_action("interact", [KEY_E])
	_add_key_action("reload", [KEY_R])
	_add_key_action("slot_1", [KEY_1])
	_add_key_action("slot_2", [KEY_2])
	_add_key_action("slot_3", [KEY_3])
	_add_key_action("use_heal", [KEY_F])
	_add_key_action("quick_restart", [KEY_ENTER])
	_add_key_action("ui_escape", [KEY_ESCAPE])

	_add_mouse_action("shoot", MOUSE_BUTTON_LEFT)
	_add_mouse_action("ads", MOUSE_BUTTON_RIGHT)


func _add_key_action(action_name: String, keys: Array) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for keycode in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = keycode
		ev.keycode = keycode
		InputMap.action_add_event(action_name, ev)


func _add_mouse_action(action_name: String, button: MouseButton) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action_name, ev)
