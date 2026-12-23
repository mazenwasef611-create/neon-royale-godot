extends Node
class_name WeaponSystem
## نظام القتال والمخزون (3 خانات أسلحة) مع تصويب ثنائي الشعاع مناسب لمنظور الشخص الثالث.

signal inventory_changed(slots: Array, active_index: int)
signal ammo_changed(current: int, mag_size: int, reloading: bool)
signal hit_confirmed(is_kill: bool)

const MAX_SLOTS := 3

var owner_body: CharacterBody3D
var camera: Camera3D
var muzzle_origin: Node3D
var world_root: Node3D

var slots: Array[WeaponData] = []
var active_index: int = 0
var _fire_cooldown: float = 0.0
var _reload_timer: float = 0.0
var _is_reloading: bool = false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	slots.resize(MAX_SLOTS)
	slots[0] = WeaponData.create_preset("rifle", "Common")
	slots[1] = WeaponData.create_preset("shotgun", "Uncommon")
	slots[2] = null
	call_deferred("_emit_all")


func _emit_all() -> void:
	inventory_changed.emit(slots, active_index)
	_emit_ammo()


func _process(delta: float) -> void:
	if _fire_cooldown > 0.0:
		_fire_cooldown = maxf(0.0, _fire_cooldown - delta)

	if _is_reloading:
		_reload_timer -= delta
		if _reload_timer <= 0.0:
			_finish_reload()


func get_active_weapon() -> WeaponData:
	if active_index < 0 or active_index >= slots.size():
		return null
	return slots[active_index]


func select_slot(index: int) -> void:
	if index < 0 or index >= MAX_SLOTS:
		return
	if slots[index] == null:
		return
	if active_index == index:
		return
	active_index = index
	_is_reloading = false
	_reload_timer = 0.0
	inventory_changed.emit(slots, active_index)
	_emit_ammo()


func equip_weapon(new_weapon: WeaponData) -> void:
	# ضع السلاح في أول خانة فارغة، أو استبدل الخانة النشطة إن كانت ممتلئة
	for i in range(MAX_SLOTS):
		if slots[i] == null:
			slots[i] = new_weapon
			active_index = i
			_is_reloading = false
			inventory_changed.emit(slots, active_index)
			_emit_ammo()
			return
	slots[active_index] = new_weapon
	_is_reloading = false
	inventory_changed.emit(slots, active_index)
	_emit_ammo()


func start_reload() -> void:
	var w := get_active_weapon()
	if w == null or _is_reloading or w.current_ammo >= w.mag_size:
		return
	_is_reloading = true
	_reload_timer = w.reload_time
	_emit_ammo()


func _finish_reload() -> void:
	_is_reloading = false
	var w := get_active_weapon()
	if w != null:
		w.current_ammo = w.mag_size
	_emit_ammo()


func try_fire() -> bool:
	var w := get_active_weapon()
	if w == null or _is_reloading or _fire_cooldown > 0.0:
		return false
	if w.current_ammo <= 0:
		start_reload()
		return false
	if camera == null or owner_body == null:
		return false

	w.current_ammo -= 1
	_fire_cooldown = w.fire_rate
	_emit_ammo()

	# 1) شعاع من منتصف الكاميرا لمعرفة نقطة الهدف الحقيقية في العالم
	var viewport_size := camera.get_viewport().get_visible_rect().size
	var center := viewport_size * 0.5
	var cam_from := camera.project_ray_origin(center)
	var cam_dir := camera.project_ray_normal(center)
	var space := owner_body.get_world_3d().direct_space_state

	var cam_query := PhysicsRayQueryParameters3D.create(cam_from, cam_from + cam_dir * w.max_range)
	cam_query.exclude = [owner_body.get_rid()]
	var cam_hit := space.intersect_ray(cam_query)
	var target_point: Vector3 = cam_hit.position if not cam_hit.is_empty() else (cam_from + cam_dir * w.max_range)

	# 2) طلقات من فوهة السلاح باتجاه نقطة الهدف مع نسبة انتشار (Spread)
	var muzzle_pos: Vector3 = muzzle_origin.global_position if is_instance_valid(muzzle_origin) else (owner_body.global_position + Vector3(0, 1.4, 0))
	var base_dir: Vector3 = (target_point - muzzle_pos).normalized()

	for _i in range(w.pellets):
		var spread_rad := deg_to_rad(w.spread_deg)
		var dir := base_dir
		dir += camera.global_transform.basis.x * _rng.randf_range(-spread_rad, spread_rad)
		dir += camera.global_transform.basis.y * _rng.randf_range(-spread_rad, spread_rad)
		dir = dir.normalized()

		var ray_end := muzzle_pos + dir * w.max_range
		var shot_query := PhysicsRayQueryParameters3D.create(muzzle_pos, ray_end)
		shot_query.exclude = [owner_body.get_rid()]
		var shot_hit := space.intersect_ray(shot_query)

		var end_point := ray_end
		if not shot_hit.is_empty():
			end_point = shot_hit.position
			_apply_hit(shot_hit.collider, w.damage, end_point)

		spawn_tracer(world_root, muzzle_pos, end_point, w.accent_color, 0.055 if w.weapon_type != "sniper" else 0.14)

	if w.current_ammo <= 0:
		start_reload()
	return true


func _apply_hit(collider: Object, damage: float, hit_pos: Vector3) -> void:
	if collider == null:
		return
	if collider.has_method("apply_bullet_damage"):
		var killed: bool = collider.apply_bullet_damage(damage, owner_body)
		hit_confirmed.emit(killed)
	elif collider.has_method("take_damage"):
		collider.take_damage(damage, owner_body)
		hit_confirmed.emit(false)

	spawn_impact_spark(world_root, hit_pos, get_active_weapon().accent_color if get_active_weapon() else Color.CYAN)


func _emit_ammo() -> void:
	var w := get_active_weapon()
	if w == null:
		ammo_changed.emit(0, 0, false)
	else:
		ammo_changed.emit(w.current_ammo, w.mag_size, _is_reloading)


static func spawn_tracer(parent: Node3D, from_pos: Vector3, to_pos: Vector3, color: Color, lifetime: float = 0.06) -> void:
	if parent == null:
		return
	var dist := from_pos.distance_to(to_pos)
	if dist < 0.05:
		return

	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.05, 0.05, dist)
	mesh_inst.mesh = box

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 3.5
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh_inst.material_override = mat

	parent.add_child(mesh_inst)
	var mid := (from_pos + to_pos) * 0.5
	mesh_inst.global_position = mid
	var dir := (to_pos - from_pos).normalized()
	var up := Vector3.FORWARD if absf(dir.dot(Vector3.UP)) > 0.98 else Vector3.UP
	mesh_inst.look_at(to_pos, up)

	var tween := mesh_inst.create_tween()
	tween.tween_property(mat, "albedo_color:a", 0.0, lifetime)
	tween.tween_callback(mesh_inst.queue_free)


static func spawn_impact_spark(parent: Node3D, pos: Vector3, color: Color) -> void:
	if parent == null:
		return
	var spark := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.16
	sphere.height = 0.32
	spark.mesh = sphere

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spark.material_override = mat

	parent.add_child(spark)
	spark.global_position = pos

	var tween := spark.create_tween()
	tween.set_parallel(true)
	tween.tween_property(spark, "scale", Vector3.ONE * 2.2, 0.12)
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.12)
	tween.chain().tween_callback(spark.queue_free)
