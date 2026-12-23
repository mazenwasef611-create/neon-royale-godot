extends Node3D
class_name CharacterRig
## نموذج شخصية ثلاثي الأبعاد بأسلوب Sci-Fi Fortnite مع درع وأكتاف وحقيبة طاقة وأطراف متحركة وأسلحة متغيرة الشكل.

var muzzle: Marker3D
var weapon_root: Node3D

var _body_pivot: Node3D
var _head_pivot: Node3D
var _left_arm: Node3D
var _right_arm: Node3D
var _left_leg: Node3D
var _right_leg: Node3D
var _thruster_flame: MeshInstance3D
var _armor_mat: StandardMaterial3D
var _trim_mat: StandardMaterial3D
var _accent_color: Color = Color(0.0, 0.96, 1.0)
var _current_weapon_type: String = ""
var _walk_phase: float = 0.0
var _recoil: float = 0.0
var _idle_time: float = 0.0


func build_rig(is_bot: bool, primary_color: Color, secondary_color: Color, accent_color: Color) -> void:
	_accent_color = accent_color

	_armor_mat = StandardMaterial3D.new()
	_armor_mat.albedo_color = primary_color
	_armor_mat.metallic = 0.58
	_armor_mat.roughness = 0.28

	var suit_mat := StandardMaterial3D.new()
	suit_mat.albedo_color = secondary_color
	suit_mat.metallic = 0.25
	suit_mat.roughness = 0.55

	_trim_mat = StandardMaterial3D.new()
	_trim_mat.albedo_color = accent_color
	_trim_mat.emission_enabled = true
	_trim_mat.emission = accent_color
	_trim_mat.emission_energy_multiplier = 2.4

	var dark_mat := StandardMaterial3D.new()
	dark_mat.albedo_color = Color(0.08, 0.1, 0.16)
	dark_mat.metallic = 0.72
	dark_mat.roughness = 0.26

	_body_pivot = Node3D.new()
	_body_pivot.position = Vector3(0.0, 0.92, 0.0)
	add_child(_body_pivot)

	# --- الجذع والدرع الصدري ---
	_add_box(_body_pivot, Vector3(0.56, 0.58, 0.34), Vector3(0.0, 0.24, 0.0), _armor_mat)
	# خصر تكتيكي
	_add_box(_body_pivot, Vector3(0.46, 0.18, 0.28), Vector3(0.0, -0.06, 0.0), suit_mat)
	# حزام مضيء
	_add_box(_body_pivot, Vector3(0.49, 0.06, 0.31), Vector3(0.0, -0.02, 0.0), _trim_mat)
	# نواة طاقة في الصدر
	_add_box(_body_pivot, Vector3(0.18, 0.18, 0.06), Vector3(0.0, 0.28, -0.18), _trim_mat)
	# أكتاف عريضة بأسلوب فورتنايت
	for side in [-1.0, 1.0]:
		_add_box(_body_pivot, Vector3(0.24, 0.2, 0.32), Vector3(0.38 * side, 0.44, 0.0), _armor_mat)
		_add_box(_body_pivot, Vector3(0.26, 0.05, 0.24), Vector3(0.4 * side, 0.54, 0.0), _trim_mat)
		if is_bot:
			# زعانف كتف عدائية للبوتات
			_add_box(_body_pivot, Vector3(0.08, 0.24, 0.14), Vector3(0.46 * side, 0.62, 0.04), _trim_mat, Vector3(0.0, 0.0, -0.25 * side))

	# --- حقيبة طاقة / نفاثة على الظهر (تبدو رائعة في منظور الشخص الثالث!) ---
	_add_box(_body_pivot, Vector3(0.38, 0.42, 0.18), Vector3(0.0, 0.28, 0.25), dark_mat)
	_add_box(_body_pivot, Vector3(0.06, 0.34, 0.05), Vector3(-0.14, 0.28, 0.35), _trim_mat)
	_add_box(_body_pivot, Vector3(0.06, 0.34, 0.05), Vector3(0.14, 0.28, 0.35), _trim_mat)
	for side in [-1.0, 1.0]:
		_add_cyl(_body_pivot, 0.075, 0.09, 0.18, Vector3(0.11 * side, 0.04, 0.26), dark_mat)

	# شعلة دافع خفيفة تظهر أثناء القفز أو الجري السريع
	_thruster_flame = _add_cyl(_body_pivot, 0.06, 0.015, 0.35, Vector3(0.0, -0.18, 0.26), _trim_mat)
	_thruster_flame.visible = false

	# --- الرأس والخوذة ---
	_head_pivot = Node3D.new()
	_head_pivot.position = Vector3(0.0, 0.66, 0.0)
	_body_pivot.add_child(_head_pivot)
	# رقبة
	_add_cyl(_head_pivot, 0.1, 0.12, 0.14, Vector3(0.0, -0.02, 0.0), suit_mat)
	# خوذة منحوتة
	var helmet := MeshInstance3D.new()
	var h_sphere := SphereMesh.new()
	h_sphere.radius = 0.23
	h_sphere.height = 0.44
	h_sphere.radial_segments = 16
	h_sphere.rings = 10
	helmet.mesh = h_sphere
	helmet.position = Vector3(0.0, 0.19, 0.0)
	helmet.scale = Vector3(0.96, 1.04, 1.08)
	helmet.material_override = _armor_mat
	_head_pivot.add_child(helmet)
	# قناع وجه داكن مع شريط عينين نيون
	_add_box(_head_pivot, Vector3(0.32, 0.16, 0.12), Vector3(0.0, 0.19, -0.19), dark_mat)
	_add_box(_head_pivot, Vector3(0.3, 0.075, 0.06), Vector3(0.0, 0.2, -0.24), _trim_mat)
	# هوائي أو عرف علوي مميز للخوذة
	_add_box(_head_pivot, Vector3(0.06, 0.16, 0.28), Vector3(0.0, 0.4, 0.02), _trim_mat)
	_add_cyl(_head_pivot, 0.018, 0.012, 0.24, Vector3(0.18, 0.4, 0.04), dark_mat)

	# --- الذراعان ---
	_left_arm = Node3D.new()
	_left_arm.position = Vector3(-0.37, 0.4, 0.0)
	_body_pivot.add_child(_left_arm)
	_add_box(_left_arm, Vector3(0.16, 0.5, 0.17), Vector3(0.0, -0.22, 0.0), suit_mat)
	_add_box(_left_arm, Vector3(0.18, 0.22, 0.19), Vector3(0.0, -0.34, 0.0), _armor_mat)
	_add_box(_left_arm, Vector3(0.13, 0.12, 0.14), Vector3(0.0, -0.5, 0.0), dark_mat)

	_right_arm = Node3D.new()
	_right_arm.position = Vector3(0.37, 0.4, 0.0)
	_body_pivot.add_child(_right_arm)
	_add_box(_right_arm, Vector3(0.16, 0.44, 0.17), Vector3(0.0, -0.18, -0.14), suit_mat, Vector3(1.15, 0.0, 0.0))
	_add_box(_right_arm, Vector3(0.18, 0.2, 0.19), Vector3(0.0, -0.18, -0.28), _armor_mat, Vector3(1.35, 0.0, 0.0))

	# --- حامل السلاح 3D ---
	weapon_root = Node3D.new()
	weapon_root.position = Vector3(0.02, -0.14, -0.46)
	_right_arm.add_child(weapon_root)

	muzzle = Marker3D.new()
	muzzle.position = Vector3(0.0, 0.04, -0.78)
	weapon_root.add_child(muzzle)
	set_weapon_visual("rifle", accent_color)

	# --- الساقان (بحركة جري كاملة) ---
	_left_leg = _create_leg(Vector3(-0.15, -0.1, 0.0), suit_mat, _armor_mat, dark_mat, _trim_mat)
	_right_leg = _create_leg(Vector3(0.15, -0.1, 0.0), suit_mat, _armor_mat, dark_mat, _trim_mat)


func _create_leg(pos: Vector3, suit_mat: Material, armor_mat: Material, dark_mat: Material, trim_mat: Material) -> Node3D:
	var hip := Node3D.new()
	hip.position = pos
	_body_pivot.add_child(hip)
	# فخذ وساق
	_add_box(hip, Vector3(0.2, 0.42, 0.22), Vector3(0.0, -0.2, 0.0), suit_mat)
	# واقي ركبة مضيء
	_add_box(hip, Vector3(0.22, 0.16, 0.24), Vector3(0.0, -0.38, -0.02), armor_mat)
	_add_box(hip, Vector3(0.14, 0.06, 0.06), Vector3(0.0, -0.38, -0.14), trim_mat)
	# قصبة وبوت ثقيل
	_add_box(hip, Vector3(0.18, 0.34, 0.2), Vector3(0.0, -0.56, 0.02), armor_mat)
	_add_box(hip, Vector3(0.21, 0.16, 0.34), Vector3(0.0, -0.75, -0.05), dark_mat)
	return hip


func set_weapon_visual(weapon_type: String, rarity_color: Color) -> void:
	if _current_weapon_type == weapon_type and weapon_root.get_child_count() > 1:
		# حدّث لون النيون فقط حسب الندرة
		for c in weapon_root.get_children():
			if c.has_meta("neon_part") and c is MeshInstance3D:
				var m := StandardMaterial3D.new()
				m.albedo_color = rarity_color
				m.emission_enabled = true
				m.emission = rarity_color
				m.emission_energy_multiplier = 2.6
				c.material_override = m
		return

	_current_weapon_type = weapon_type
	for c in weapon_root.get_children():
		if c != muzzle:
			c.queue_free()

	var gun_dark := StandardMaterial3D.new()
	gun_dark.albedo_color = Color(0.14, 0.16, 0.22)
	gun_dark.metallic = 0.78
	gun_dark.roughness = 0.24

	var gun_silver := StandardMaterial3D.new()
	gun_silver.albedo_color = Color(0.55, 0.62, 0.72)
	gun_silver.metallic = 0.7
	gun_silver.roughness = 0.3

	var neon := StandardMaterial3D.new()
	neon.albedo_color = rarity_color
	neon.emission_enabled = true
	neon.emission = rarity_color
	neon.emission_energy_multiplier = 2.8

	match weapon_type:
		"shotgun":
			# شوزن بلازما عريض وقصير
			_add_box(weapon_root, Vector3(0.16, 0.18, 0.62), Vector3(0.0, 0.0, -0.1), gun_dark)
			_add_box(weapon_root, Vector3(0.18, 0.09, 0.34), Vector3(0.0, -0.06, -0.22), gun_silver)
			var core := _add_box(weapon_root, Vector3(0.19, 0.07, 0.32), Vector3(0.0, 0.07, -0.16), neon)
			core.set_meta("neon_part", true)
			muzzle.position = Vector3(0.0, 0.02, -0.46)
		"sniper":
			# قناصة ريل طويلة مع منظار مضيء
			_add_box(weapon_root, Vector3(0.11, 0.14, 1.08), Vector3(0.0, 0.0, -0.28), gun_dark)
			_add_box(weapon_root, Vector3(0.08, 0.1, 0.36), Vector3(0.0, 0.14, -0.08), gun_silver)
			var rail := _add_box(weapon_root, Vector3(0.13, 0.04, 0.78), Vector3(0.0, 0.03, -0.42), neon)
			rail.set_meta("neon_part", true)
			muzzle.position = Vector3(0.0, 0.02, -0.88)
		_:
			# بندقية هجومية متوازنة بأسلوب Sci-Fi
			_add_box(weapon_root, Vector3(0.12, 0.16, 0.76), Vector3(0.0, 0.0, -0.16), gun_dark)
			_add_box(weapon_root, Vector3(0.09, 0.22, 0.1), Vector3(0.0, -0.14, -0.12), gun_silver)
			_add_box(weapon_root, Vector3(0.1, 0.08, 0.22), Vector3(0.0, 0.11, 0.02), gun_silver)
			var strip := _add_box(weapon_root, Vector3(0.14, 0.045, 0.56), Vector3(0.0, 0.04, -0.22), neon)
			strip.set_meta("neon_part", true)
			muzzle.position = Vector3(0.0, 0.03, -0.62)


func trigger_recoil() -> void:
	_recoil = 1.0


func animate(delta: float, horiz_speed: float, on_floor: bool, is_sprinting: bool) -> void:
	_idle_time += delta
	_recoil = maxf(0.0, _recoil - delta * 9.0)

	var speed_ratio := clampf(horiz_speed / 9.5, 0.0, 1.25)
	if on_floor and speed_ratio > 0.08:
		_walk_phase += delta * (7.5 + speed_ratio * 6.5)
		var swing := sin(_walk_phase) * 0.72 * minf(speed_ratio, 1.0)
		_left_leg.rotation.x = swing
		_right_leg.rotation.x = -swing
		_left_arm.rotation.x = -swing * 0.85
		_body_pivot.position.y = 0.92 + absf(sin(_walk_phase)) * 0.065 * minf(speed_ratio, 1.0)
		_body_pivot.rotation.x = -0.12 * minf(speed_ratio, 1.0)
	elif not on_floor:
		# وضعية قفز ديناميكية
		_left_leg.rotation.x = lerpf(_left_leg.rotation.x, 0.45, delta * 10.0)
		_right_leg.rotation.x = lerpf(_right_leg.rotation.x, -0.35, delta * 10.0)
		_left_arm.rotation.x = lerpf(_left_arm.rotation.x, -0.55, delta * 10.0)
		_body_pivot.rotation.x = lerpf(_body_pivot.rotation.x, -0.16, delta * 8.0)
	else:
		# تنفّس هادئ أثناء الوقوف
		_left_leg.rotation.x = lerpf(_left_leg.rotation.x, 0.0, delta * 10.0)
		_right_leg.rotation.x = lerpf(_right_leg.rotation.x, 0.0, delta * 10.0)
		_left_arm.rotation.x = lerpf(_left_arm.rotation.x, sin(_idle_time * 2.0) * 0.04, delta * 8.0)
		_body_pivot.position.y = 0.92 + sin(_idle_time * 2.2) * 0.02
		_body_pivot.rotation.x = lerpf(_body_pivot.rotation.x, 0.0, delta * 8.0)

	# ارتداد الذراع والسلاح عند الإطلاق
	_right_arm.rotation.x = _recoil * 0.22
	weapon_root.position.z = -0.46 + _recoil * 0.14
	_head_pivot.rotation.y = sin(_idle_time * 0.9) * (0.04 if speed_ratio < 0.1 else 0.0)

	# شعلة حقيبة الطاقة أثناء القفز أو الجري السريع
	if is_instance_valid(_thruster_flame):
		_thruster_flame.visible = (not on_floor) or is_sprinting
		if _thruster_flame.visible:
			_thruster_flame.scale = Vector3(1.0, 0.8 + absf(sin(_idle_time * 28.0)) * 0.7, 1.0)


func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	mi.position = pos
	mi.rotation = rot
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _add_cyl(parent: Node3D, top_r: float, bot_r: float, h: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = top_r
	m.bottom_radius = bot_r
	m.height = h
	m.radial_segments = 12
	mi.mesh = m
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi
