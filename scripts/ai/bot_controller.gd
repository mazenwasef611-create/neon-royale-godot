extends CharacterBody3D
class_name BotController
## عدو ذكاء اصطناعي بآلة حالات: تجوال، هروب من العاصفة، قتال، وبناء جدار دفاعي عند تلقّي ضرر.

signal eliminated(bot: BotController, attacker: Node)

enum State { ROAM, STORM_ESCAPE, COMBAT }

const MOVE_SPEED := 5.4
const GRAVITY := 19.6
const SIGHT_RANGE := 46.0
const FIRE_RANGE := 40.0

var bot_name: String = "CYBER-BOT"
var world_root: Node3D
var storm_manager: Node
var health_comp: HealthComponent

var _state: State = State.ROAM
var _target_enemy: Node3D = null
var _roam_point: Vector3 = Vector3.ZERO
var _roam_timer: float = 0.0
var _fire_cooldown: float = 0.0
var _strafe_dir: float = 1.0
var _strafe_timer: float = 0.0
var _build_cooldown: float = 0.0
var _rig: CharacterRig
var _muzzle: Marker3D
var _hp_bar_fill: MeshInstance3D
var _rng := RandomNumberGenerator.new()


func setup(p_world_root: Node3D, p_storm_manager: Node, p_name: String) -> void:
	_rng.randomize()
	world_root = p_world_root
	storm_manager = p_storm_manager
	bot_name = p_name
	add_to_group("bots")
	add_to_group("fighters")
	floor_max_angle = deg_to_rad(50.0)

	_build_visuals_and_collision()

	health_comp = HealthComponent.new()
	health_comp.max_health = 85.0
	health_comp.starting_shield = 25.0
	add_child(health_comp)
	health_comp.damaged.connect(_on_damaged)
	health_comp.died.connect(_on_died)

	_pick_new_roam_point()
	_strafe_dir = -1.0 if _rng.randf() < 0.5 else 1.0


func _build_visuals_and_collision() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.85
	col.shape = cap
	col.position = Vector3(0.0, 0.92, 0.0)
	add_child(col)

	# ألوان متنوعة للبوتات (أحمر قرمزي / بنفسجي / برتقالي سايبري)
	var themes := [
		[Color(0.58, 0.1, 0.28), Color(1.0, 0.12, 0.55)],
		[Color(0.32, 0.12, 0.52), Color(0.82, 0.2, 1.0)],
		[Color(0.52, 0.22, 0.08), Color(1.0, 0.52, 0.12)],
	]
	var t: Array = themes[_rng.randi_range(0, themes.size() - 1)]

	_rig = CharacterRig.new()
	add_child(_rig)
	_rig.build_rig(true, t[0], Color(0.12, 0.09, 0.18), t[1])
	_muzzle = _rig.muzzle

	# شريط صحة عائم فوق البوت ليسهل تمييزه أثناء القتال
	var bg := MeshInstance3D.new()
	var bg_mesh := BoxMesh.new()
	bg_mesh.size = Vector3(0.95, 0.1, 0.04)
	bg.mesh = bg_mesh
	bg.position = Vector3(0.0, 2.38, 0.0)
	var bg_mat := StandardMaterial3D.new()
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg_mat.albedo_color = Color(0.08, 0.06, 0.12, 0.85)
	bg_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bg.material_override = bg_mat
	add_child(bg)

	_hp_bar_fill = MeshInstance3D.new()
	var f_mesh := BoxMesh.new()
	f_mesh.size = Vector3(0.9, 0.07, 0.05)
	_hp_bar_fill.mesh = f_mesh
	_hp_bar_fill.position = Vector3(0.0, 2.38, 0.0)
	var f_mat := StandardMaterial3D.new()
	f_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	f_mat.albedo_color = Color(1.0, 0.18, 0.48)
	f_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_hp_bar_fill.material_override = f_mat
	add_child(_hp_bar_fill)


func _physics_process(delta: float) -> void:
	if health_comp.is_dead:
		return

	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	_fire_cooldown = maxf(0.0, _fire_cooldown - delta)
	_build_cooldown = maxf(0.0, _build_cooldown - delta)
	_strafe_timer -= delta
	if _strafe_timer <= 0.0:
		_strafe_timer = _rng.randf_range(1.2, 2.8)
		_strafe_dir = -_strafe_dir

	# الأولوية القصوى: الهروب من العاصفة
	if _is_outside_storm():
		_state = State.STORM_ESCAPE
	else:
		_target_enemy = _find_visible_enemy()
		_state = State.COMBAT if _target_enemy != null else State.ROAM

	match _state:
		State.STORM_ESCAPE:
			_do_storm_escape(delta)
		State.COMBAT:
			_do_combat(delta)
		_:
			_do_roam(delta)

	move_and_slide()
	if is_instance_valid(_rig):
		_rig.animate(delta, Vector2(velocity.x, velocity.z).length(), is_on_floor(), _state == State.STORM_ESCAPE)
	# قفز تلقائي بسيط لتجاوز العوائق المنخفضة
	if is_on_floor() and is_on_wall() and Vector2(velocity.x, velocity.z).length() > 1.0:
		velocity.y = 6.8


func _is_outside_storm() -> bool:
	if storm_manager == null or not storm_manager.has_method("is_outside_next_zone"):
		return false
	return storm_manager.is_outside_next_zone(global_position)


func _do_storm_escape(delta: float) -> void:
	var center: Vector3 = storm_manager.current_center if storm_manager != null else Vector3.ZERO
	_move_toward_point(center, delta, 1.15)


func _do_roam(delta: float) -> void:
	_roam_timer -= delta
	if _roam_timer <= 0.0 or Vector2(global_position.x - _roam_point.x, global_position.z - _roam_point.z).length() < 3.0:
		_pick_new_roam_point()
	_move_toward_point(_roam_point, delta, 0.9)


func _do_combat(delta: float) -> void:
	if not is_instance_valid(_target_enemy):
		_target_enemy = null
		return

	var to_enemy := _target_enemy.global_position - global_position
	var flat_dist := Vector2(to_enemy.x, to_enemy.z).length()
	look_at(Vector3(_target_enemy.global_position.x, global_position.y, _target_enemy.global_position.z), Vector3.UP)

	var forward_dir := -transform.basis.z
	var right_dir := transform.basis.x
	var move_dir := right_dir * _strafe_dir * 0.85

	if flat_dist > 22.0:
		move_dir += forward_dir * 0.75
	elif flat_dist < 10.0:
		move_dir -= forward_dir * 0.55

	move_dir = move_dir.normalized()
	velocity.x = move_toward(velocity.x, move_dir.x * MOVE_SPEED, 24.0 * delta)
	velocity.z = move_toward(velocity.z, move_dir.z * MOVE_SPEED, 24.0 * delta)

	if flat_dist <= FIRE_RANGE and _fire_cooldown <= 0.0:
		_fire_at_enemy(_target_enemy)


func _move_toward_point(target: Vector3, delta: float, speed_mult: float) -> void:
	var diff := Vector3(target.x - global_position.x, 0.0, target.z - global_position.z)
	if diff.length() < 0.3:
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		return
	var dir := diff.normalized()
	look_at(Vector3(target.x, global_position.y, target.z), Vector3.UP)
	velocity.x = move_toward(velocity.x, dir.x * MOVE_SPEED * speed_mult, 22.0 * delta)
	velocity.z = move_toward(velocity.z, dir.z * MOVE_SPEED * speed_mult, 22.0 * delta)


func _pick_new_roam_point() -> void:
	_roam_timer = _rng.randf_range(4.0, 8.0)
	var radius := 45.0
	if storm_manager != null:
		radius = maxf(10.0, storm_manager.current_radius * 0.75)
	var angle := _rng.randf_range(0.0, TAU)
	var dist := _rng.randf_range(5.0, radius)
	_roam_point = Vector3(cos(angle) * dist, 0.0, sin(angle) * dist)


func _find_visible_enemy() -> Node3D:
	var best: Node3D = null
	var best_dist := SIGHT_RANGE
	var space := get_world_3d().direct_space_state
	var eye_pos := global_position + Vector3(0.0, 1.45, 0.0)

	for node in get_tree().get_nodes_in_group("fighters"):
		if node == self or not is_instance_valid(node):
			continue
		if node.get("health_comp") != null and node.health_comp.is_dead:
			continue
		var d := global_position.distance_to(node.global_position)
		if d > best_dist:
			continue

		var target_eye: Vector3 = node.global_position + Vector3(0.0, 1.35, 0.0)
		var q := PhysicsRayQueryParameters3D.create(eye_pos, target_eye)
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)
		if not hit.is_empty() and hit.collider == node:
			best_dist = d
			best = node

	return best


func _fire_at_enemy(enemy: Node3D) -> void:
	_fire_cooldown = _rng.randf_range(0.55, 0.95)
	var muzzle_pos := _muzzle.global_position
	var aim_pos := enemy.global_position + Vector3(
		_rng.randf_range(-0.9, 0.9),
		_rng.randf_range(0.8, 1.6),
		_rng.randf_range(-0.9, 0.9)
	)
	var dir := (aim_pos - muzzle_pos).normalized()
	var end_pos := muzzle_pos + dir * FIRE_RANGE

	var q := PhysicsRayQueryParameters3D.create(muzzle_pos, end_pos)
	q.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)

	if not hit.is_empty():
		end_pos = hit.position
		if hit.collider.has_method("apply_bullet_damage"):
			hit.collider.apply_bullet_damage(9.0, self)
		elif hit.collider.has_method("take_damage"):
			hit.collider.take_damage(9.0, self)

	if is_instance_valid(_rig):
		_rig.trigger_recoil()
	WeaponSystem.spawn_tracer(world_root, muzzle_pos, end_pos, Color(1.0, 0.14, 0.62), 0.07)


func _on_damaged(_amount: float, attacker: Node, bypass_shield: bool) -> void:
	if is_instance_valid(_hp_bar_fill) and health_comp != null:
		var total_ratio := clampf((health_comp.health + health_comp.shield) / (health_comp.max_health + health_comp.max_shield), 0.04, 1.0)
		_hp_bar_fill.scale.x = total_ratio
	if bypass_shield or _build_cooldown > 0.0 or attacker == null or not (attacker is Node3D):
		return
	# البوت يبني جدار طاقة دفاعي أمام مصدر الطلقات كما في فورتنايت!
	if _rng.randf() < 0.45:
		_build_cooldown = 5.5
		var to_att: Vector3 = (attacker.global_position - global_position)
		to_att.y = 0.0
		if to_att.length() > 0.5:
			var wall_pos := global_position + to_att.normalized() * 3.0
			wall_pos.y = maxf(0.0, global_position.y)
			BuildingSystem.spawn_bot_wall(world_root, wall_pos, attacker.global_position)


func _on_died(attacker: Node) -> void:
	eliminated.emit(self, attacker)
	queue_free()


func apply_bullet_damage(amount: float, attacker: Node) -> bool:
	var was_dead := health_comp.is_dead
	health_comp.take_damage(amount, attacker, false)
	return (not was_dead) and health_comp.is_dead


func apply_storm_damage(amount: float) -> void:
	health_comp.take_damage(amount, null, true)
