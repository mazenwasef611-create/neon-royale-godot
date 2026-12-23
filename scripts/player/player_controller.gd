extends CharacterBody3D
class_name PlayerController
## شخصية اللاعب من منظور الشخص الثالث (Over-the-Shoulder) مع حركة، إطلاق نار، بناء، وتفاعل مع الغنائم.

signal interaction_prompt_changed(text: String)
signal medkits_changed(count: int)
signal shields_changed(count: int)

const WALK_SPEED := 7.2
const SPRINT_SPEED := 11.2
const JUMP_VELOCITY := 7.2
const GRAVITY := 19.6
const MOUSE_SENS := 0.0028
const TOUCH_LOOK_SENS := 0.0055

var world_root: Node3D
var health_comp: HealthComponent
var weapon_system: WeaponSystem
var building_system: BuildingSystem

var medkits: int = 1
var shield_cells: int = 1
var controls_enabled: bool = true

# حالات التحكم باللمس (Android)
var touch_move_vec: Vector2 = Vector2.ZERO
var touch_firing: bool = false
var touch_ads: bool = false
var _touch_jump_queued: bool = false

var _camera_pivot: Node3D
var _spring_arm: SpringArm3D
var _camera: Camera3D
var _visual_root: Node3D
var _muzzle: Marker3D
var _pitch: float = -0.18
var _yaw: float = 0.0
var _nearby_interactable: Node = null


func setup(p_world_root: Node3D) -> void:
	world_root = p_world_root
	add_to_group("player")
	add_to_group("fighters")
	floor_max_angle = deg_to_rad(50.0)

	_build_visuals_and_collision()
	_build_camera_rig()

	health_comp = HealthComponent.new()
	health_comp.name = "HealthComponent"
	health_comp.starting_shield = 50.0
	add_child(health_comp)

	weapon_system = WeaponSystem.new()
	weapon_system.name = "WeaponSystem"
	weapon_system.owner_body = self
	weapon_system.camera = _camera
	weapon_system.muzzle_origin = _muzzle
	weapon_system.world_root = world_root
	add_child(weapon_system)

	building_system = BuildingSystem.new()
	building_system.name = "BuildingSystem"
	building_system.owner_body = self
	building_system.camera = _camera
	building_system.world_root = world_root
	add_child(building_system)

	if not OS.has_feature("mobile") and not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	call_deferred("_emit_consumables")


func add_touch_look(delta: Vector2) -> void:
	if not controls_enabled:
		return
	_yaw -= delta.x * TOUCH_LOOK_SENS
	_pitch = clampf(_pitch - delta.y * TOUCH_LOOK_SENS, deg_to_rad(-62.0), deg_to_rad(52.0))
	rotation.y = _yaw
	_camera_pivot.rotation.x = _pitch


func queue_touch_jump() -> void:
	_touch_jump_queued = true


func trigger_interact() -> void:
	_try_interact()


func trigger_heal() -> void:
	_use_consumable()


func select_weapon_slot(index: int) -> void:
	if building_system.is_active:
		building_system.toggle_mode()
	weapon_system.select_slot(index)


func _emit_consumables() -> void:
	medkits_changed.emit(medkits)
	shields_changed.emit(shield_cells)


func _build_visuals_and_collision() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.8
	col.shape = cap
	col.position = Vector3(0.0, 0.9, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	# جسم سايبراني للاعب مع تفاصيل نيون سيان
	var body_mesh := MeshInstance3D.new()
	var body_cap := CapsuleMesh.new()
	body_cap.radius = 0.36
	body_cap.height = 1.65
	body_mesh.mesh = body_cap
	body_mesh.position = Vector3(0.0, 0.88, 0.0)
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.1, 0.16, 0.28)
	body_mat.metallic = 0.65
	body_mat.roughness = 0.3
	body_mesh.material_override = body_mat
	_visual_root.add_child(body_mesh)

	# قناع/عينان نيون توضح اتجاه النظر
	var visor := MeshInstance3D.new()
	var visor_box := BoxMesh.new()
	visor_box.size = Vector3(0.46, 0.16, 0.26)
	visor.mesh = visor_box
	visor.position = Vector3(0.0, 1.46, -0.26)
	var visor_mat := StandardMaterial3D.new()
	visor_mat.albedo_color = Color(0.0, 0.96, 1.0)
	visor_mat.emission_enabled = true
	visor_mat.emission = Color(0.0, 0.96, 1.0)
	visor_mat.emission_energy_multiplier = 2.6
	visor.material_override = visor_mat
	_visual_root.add_child(visor)

	# مجسم السلاح باليد اليمنى
	var gun := MeshInstance3D.new()
	var gun_box := BoxMesh.new()
	gun_box.size = Vector3(0.14, 0.18, 0.82)
	gun.mesh = gun_box
	gun.position = Vector3(0.36, 1.18, -0.45)
	var gun_mat := StandardMaterial3D.new()
	gun_mat.albedo_color = Color(0.15, 0.2, 0.32)
	gun_mat.emission_enabled = true
	gun_mat.emission = Color(0.0, 0.9, 1.0)
	gun_mat.emission_energy_multiplier = 0.8
	gun.material_override = gun_mat
	_visual_root.add_child(gun)

	_muzzle = Marker3D.new()
	_muzzle.position = Vector3(0.36, 1.2, -0.92)
	_visual_root.add_child(_muzzle)


func _build_camera_rig() -> void:
	_camera_pivot = Node3D.new()
	_camera_pivot.position = Vector3(0.75, 1.72, 0.0) # منظور الكتف الأيمن
	add_child(_camera_pivot)

	_spring_arm = SpringArm3D.new()
	_spring_arm.spring_length = 4.6
	_spring_arm.margin = 0.25
	_camera_pivot.add_child(_spring_arm)

	_camera = Camera3D.new()
	_camera.fov = 74.0
	_camera.current = true
	_spring_arm.add_child(_camera)


func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled:
		return

	var is_mobile := OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()

	if event.is_action_pressed("ui_escape") and not is_mobile:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not is_mobile:
		_yaw -= event.relative.x * MOUSE_SENS
		_pitch = clampf(_pitch - event.relative.y * MOUSE_SENS, deg_to_rad(-62.0), deg_to_rad(52.0))
		rotation.y = _yaw
		_camera_pivot.rotation.x = _pitch

	if event.is_action_pressed("toggle_build"):
		building_system.toggle_mode()
	elif event.is_action_pressed("select_wall"):
		building_system.set_piece_type("wall")
	elif event.is_action_pressed("select_ramp"):
		building_system.set_piece_type("ramp")
	elif event.is_action_pressed("select_floor"):
		building_system.set_piece_type("floor")
	elif event.is_action_pressed("rotate_build") and building_system.is_active:
		building_system.rotate_piece()
	elif event.is_action_pressed("reload") and not building_system.is_active:
		weapon_system.start_reload()
	elif event.is_action_pressed("slot_1"):
		select_weapon_slot(0)
	elif event.is_action_pressed("slot_2"):
		select_weapon_slot(1)
	elif event.is_action_pressed("slot_3"):
		select_weapon_slot(2)
	elif event.is_action_pressed("interact"):
		_try_interact()
	elif event.is_action_pressed("use_heal"):
		_use_consumable()


func _physics_process(delta: float) -> void:
	if not controls_enabled or health_comp.is_dead:
		return

	# الجاذبية والقفز (كيبورد أو زر اللمس)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif Input.is_action_just_pressed("jump") or _touch_jump_queued:
		velocity.y = JUMP_VELOCITY
	_touch_jump_queued = false

	# دمج مدخلات الكيبورد وعصا التحكم باللمس
	var key_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var input_dir := touch_move_vec if touch_move_vec.length() > 0.05 else key_dir
	var dir := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	var is_sprinting := (Input.is_action_pressed("sprint") and input_dir.y < 0.0) or (touch_move_vec.length() > 0.86 and touch_move_vec.y < -0.45)
	var speed := SPRINT_SPEED if is_sprinting else WALK_SPEED

	if dir.length() > 0.01:
		velocity.x = move_toward(velocity.x, dir.x * speed, 48.0 * delta)
		velocity.z = move_toward(velocity.z, dir.z * speed, 48.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 42.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 42.0 * delta)

	move_and_slide()

	# تقريب التصويب (ADS)
	var ads := (Input.is_action_pressed("ads") or touch_ads) and not building_system.is_active
	var target_fov := 50.0 if ads else (80.0 if is_sprinting else 74.0)
	var target_arm := 2.9 if ads else 4.6
	_camera.fov = lerpf(_camera.fov, target_fov, 12.0 * delta)
	_spring_arm.spring_length = lerpf(_spring_arm.spring_length, target_arm, 12.0 * delta)

	# إطلاق النار أو وضع قطعة البناء (يدعم اللمس والماوس)
	var want_fire := touch_firing or (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_action_pressed("shoot"))
	if want_fire:
		if building_system.is_active:
			building_system.try_place()
		else:
			weapon_system.try_fire()

	_scan_interactables()


func _scan_interactables() -> void:
	var best: Node = null
	var best_dist := 3.6
	for node in get_tree().get_nodes_in_group("interactables"):
		if not is_instance_valid(node):
			continue
		if node.has_method("can_interact") and not node.can_interact():
			continue
		var d := global_position.distance_to(node.global_position)
		if d < best_dist:
			best_dist = d
			best = node

	_nearby_interactable = best
	if best != null and best.has_method("get_prompt"):
		interaction_prompt_changed.emit(best.get_prompt())
	else:
		interaction_prompt_changed.emit("")


func _try_interact() -> void:
	if is_instance_valid(_nearby_interactable) and _nearby_interactable.has_method("interact"):
		_nearby_interactable.interact(self)


func _use_consumable() -> void:
	if health_comp.health < health_comp.max_health and medkits > 0:
		medkits -= 1
		health_comp.heal(50.0)
		medkits_changed.emit(medkits)
	elif health_comp.shield < health_comp.max_shield and shield_cells > 0:
		shield_cells -= 1
		health_comp.add_shield(50.0)
		shields_changed.emit(shield_cells)


func add_medkit(amount: int = 1) -> void:
	medkits += amount
	medkits_changed.emit(medkits)


func add_shield_cell(amount: int = 1) -> void:
	shield_cells += amount
	shields_changed.emit(shield_cells)


func apply_bullet_damage(amount: float, attacker: Node) -> bool:
	var was_dead := health_comp.is_dead
	health_comp.take_damage(amount, attacker, false)
	return (not was_dead) and health_comp.is_dead


func apply_storm_damage(amount: float) -> void:
	health_comp.take_damage(amount, null, true)
