extends StaticBody3D
class_name BuildPiece
## قطعة بناء نيون قابلة للتدمير (جدار، منحدر، أرضية).

var piece_type: String = "wall"
var max_hp: float = 120.0
var hp: float = 120.0
var _mat: StandardMaterial3D
var _base_color: Color = Color(0.0, 0.85, 1.0)


func setup(p_type: String, color: Color = Color(0.0, 0.85, 1.0)) -> void:
	piece_type = p_type
	_base_color = color
	add_to_group("build_pieces")

	match p_type:
		"ramp":
			max_hp = 110.0
			_build_ramp_geometry()
		"floor":
			max_hp = 100.0
			_build_floor_geometry()
		_:
			max_hp = 140.0
			_build_wall_geometry()

	hp = max_hp
	# تأثير هولوغرام سريع عند التشييد
	scale = Vector3(1.0, 0.15, 1.0)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _create_neon_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(_base_color.r, _base_color.g, _base_color.b, 0.42)
	mat.emission_enabled = true
	mat.emission = _base_color
	mat.emission_energy_multiplier = 1.6
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.25
	mat.metallic = 0.6
	_mat = mat
	return mat


func _add_frame_box(size: Vector3, offset: Vector3, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = _create_neon_material()
	mi.position = offset
	mi.rotation = rot
	add_child(mi)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	col.position = offset
	col.rotation = rot
	add_child(col)


func _build_wall_geometry() -> void:
	# جدار بعرض 4م وارتفاع 3م وسُمك 0.22م
	_add_frame_box(Vector3(4.0, 3.0, 0.22), Vector3(0.0, 1.5, 0.0))


func _build_floor_geometry() -> void:
	# أرضية 4م × 4م بسُمك 0.2م
	_add_frame_box(Vector3(4.0, 0.2, 4.0), Vector3(0.0, 0.0, 0.0))


func _build_ramp_geometry() -> void:
	# منحدر قابل للمشي بطول مائل 5م يصل ارتفاع 3م على امتداد 4م
	var slope_angle := atan2(3.0, 4.0)
	_add_frame_box(Vector3(4.0, 0.24, 5.0), Vector3(0.0, 1.5, 0.0), Vector3(-slope_angle, 0.0, 0.0))


func take_damage(amount: float, _attacker: Node = null) -> void:
	hp -= amount
	if _mat != null:
		var ratio := clampf(hp / max_hp, 0.0, 1.0)
		var dmg_col := Color(1.0, 0.2, 0.45).lerp(_base_color, ratio)
		_mat.emission = dmg_col
		_mat.albedo_color = Color(dmg_col.r, dmg_col.g, dmg_col.b, 0.3 + 0.25 * ratio)

	if hp <= 0.0:
		queue_free()
