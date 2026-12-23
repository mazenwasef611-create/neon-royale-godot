extends Node3D
## نقطة تشغيل اللعبة الرئيسية: تجمع المدينة النيون، العاصفة، اللاعب، البوتات، الصناديق، الواجهة، وأزرار اللمس.

const BOT_COUNT := 9

var _world_root: Node3D
var _storm: StormManager
var _player: PlayerController
var _hud: HudController
var _touch: TouchControls
var _kills: int = 0
var _match_over: bool = false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_world_root = Node3D.new()
	_world_root.name = "WorldRoot"
	add_child(_world_root)

	# 1) توليد المدينة المستقبلية النيون والحصول على نقاط صناديق الغنائم
	var city := NeonCityGenerator.new()
	var chest_spots: Array[Vector3] = city.generate(_world_root)

	# 2) إضافة نظام العاصفة
	_storm = StormManager.new()
	_storm.name = "StormManager"
	add_child(_storm)

	# 3) إنشاء الواجهة (HUD) وأزرار التحكم باللمس (Android)
	_hud = HudController.new()
	_hud.name = "HUD"
	add_child(_hud)
	_hud.restart_requested.connect(_restart_match)

	_touch = TouchControls.new()
	_touch.name = "TouchControls"
	add_child(_touch)

	# 4) إنشاء اللاعب وربط الإشارات بالواجهة والتحكم باللمس
	_player = PlayerController.new()
	_player.name = "Player"
	add_child(_player)
	_player.global_position = Vector3(0.0, 1.2, 16.0)
	_player.setup(_world_root)

	_player.health_comp.health_changed.connect(_hud.update_health)
	_player.health_comp.shield_changed.connect(_hud.update_shield)
	_player.health_comp.died.connect(_on_player_died)
	_player.weapon_system.inventory_changed.connect(_touch.update_slots)
	_player.weapon_system.ammo_changed.connect(_hud.update_ammo)
	_player.weapon_system.hit_confirmed.connect(_hud.flash_hit)
	_player.building_system.build_mode_changed.connect(_on_build_mode_changed)
	_player.building_system.materials_changed.connect(_hud.update_materials)
	_player.interaction_prompt_changed.connect(_on_interaction_prompt)
	_player.medkits_changed.connect(func(m): _hud.update_consumables(m, _player.shield_cells))
	_player.shields_changed.connect(func(s): _hud.update_consumables(_player.medkits, s))

	_touch.fire_state_changed.connect(func(down): _player.touch_firing = down)
	_touch.ads_toggled.connect(func(active): _player.touch_ads = active)
	_touch.jump_pressed.connect(_player.queue_touch_jump)
	_touch.build_toggle_pressed.connect(_player.building_system.toggle_mode)
	_touch.build_piece_selected.connect(_player.building_system.set_piece_type)
	_touch.rotate_pressed.connect(_player.building_system.rotate_piece)
	_touch.reload_pressed.connect(_player.weapon_system.start_reload)
	_touch.interact_pressed.connect(_player.trigger_interact)
	_touch.heal_pressed.connect(_player.trigger_heal)
	_touch.slot_selected.connect(_player.select_weapon_slot)
	_touch.look_delta.connect(_player.add_touch_look)

	# مزامنة القيم الابتدائية للواجهة بعد ربط الإشارات
	_hud.update_health(_player.health_comp.health, _player.health_comp.max_health)
	_hud.update_shield(_player.health_comp.shield, _player.health_comp.max_shield)
	_hud.update_materials(_player.building_system.materials)
	_hud.update_consumables(_player.medkits, _player.shield_cells)

	_storm.storm_updated.connect(_on_storm_updated)

	# 5) توزيع صناديق الغنائم
	for spot in chest_spots:
		var chest := LootChest.new()
		_world_root.add_child(chest)
		chest.global_position = spot
		chest.setup(_world_root)

	# 6) توزيع أعداء الذكاء الاصطناعي في الشوارع المفتوحة بعيدًا عن الأبراج والمنصات
	var bot_spawns := [
		Vector3(0.0, 1.2, -22.0),
		Vector3(0.0, 1.2, -40.0),
		Vector3(22.0, 1.2, 0.0),
		Vector3(-22.0, 1.2, 0.0),
		Vector3(38.0, 1.2, 0.0),
		Vector3(-38.0, 1.2, 0.0),
		Vector3(0.0, 1.2, 36.0),
		Vector3(5.0, 1.2, -52.0),
		Vector3(-5.0, 1.2, 50.0),
	]
	for i in range(min(BOT_COUNT, bot_spawns.size())):
		var bot := BotController.new()
		add_child(bot)
		bot.global_position = bot_spawns[i]
		bot.setup(_world_root, _storm, "BOT-%02d" % (i + 1))
		bot.eliminated.connect(_on_bot_eliminated)

	_update_alive_count()


func _process(_delta: float) -> void:
	if is_instance_valid(_player) and is_instance_valid(_touch):
		_player.touch_move_vec = _touch.move_vector


func _on_build_mode_changed(active: bool, piece_type: String) -> void:
	_hud.update_build_mode(active, piece_type)
	_touch.update_build_state(active, piece_type)


func _on_interaction_prompt(text: String) -> void:
	_hud.update_prompt(text)
	_touch.update_interact_prompt(text)


func _on_storm_updated(phase: int, shrinking: bool, time_left: float, _radius: float) -> void:
	if not is_instance_valid(_player):
		return
	var outside := _storm.is_outside_current_zone(_player.global_position)
	_hud.update_storm(phase, shrinking, time_left, outside)


func _on_bot_eliminated(bot: BotController, attacker: Node) -> void:
	if attacker == _player:
		_kills += 1

	# إسقاط موارد بناء عند القضاء على بوت
	var drop := PickupItem.new()
	_world_root.add_child(drop)
	drop.global_position = bot.global_position + Vector3(0.0, 0.75, 0.0)
	drop.setup("materials", null, 35)

	call_deferred("_check_match_end")


func _on_player_died(_attacker: Node) -> void:
	if _match_over:
		return
	_match_over = true
	_player.controls_enabled = false
	_touch.set_controls_visible(false)
	_hud.show_end_screen(false, _kills)


func _check_match_end() -> void:
	var alive := _update_alive_count()
	if _match_over:
		return
	if alive <= 1 and is_instance_valid(_player) and not _player.health_comp.is_dead:
		_match_over = true
		_player.controls_enabled = false
		_touch.set_controls_visible(false)
		_hud.show_end_screen(true, _kills)


func _update_alive_count() -> int:
	var alive := 0
	for node in get_tree().get_nodes_in_group("fighters"):
		if is_instance_valid(node) and node.get("health_comp") != null and not node.health_comp.is_dead:
			alive += 1
	_hud.update_stats(alive, _kills)
	return alive


func _restart_match() -> void:
	get_tree().reload_current_scene()
