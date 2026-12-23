extends StaticBody3D
class_name BuildPiece
## قطعة بناء نيون قابلة للتدمير بإطارات معدنية وشبكة هولوغرام متوهجة.

var piece_type: String = "wall"
var max_hp: float = 120.0
var hp: float = 120.0
var _mat: StandardMaterial3D
var _frame_mat: StandardMaterial3D
var _base_color: Color = Color(0.0, 0.88, 1.0)


func setup(p_type: String, color: Color = Color(0.0, 0.88, 1.0)) -> void:
	piece_type = p_type
	_base_color = color
	add_to_group("build_pieces")

	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color(_base_color.r, _base_color.g, _base_color.b, 0.34)
	_mat.emission_enabled = true
	_mat.emission = _base_color
	_mat.emission_energy_multiplier = 1.4
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.roughness = 0.2
	_mat.metallic = 0.5

	_frame_mat = StandardMaterial3D.new()
	_frame_mat.albedo_color = Color(0.14, 0.18, 0.28)
	_frame_mat.metallic = 0.78
	_frame_mat.roughness = 0.25
	_frame_mat.emission_enabled = true
	_frame_mat.emission = _base_color
	_frame_mat.emission_energy_multiplier = 0.7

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
	scale = Vector3(1.0, 0.15, 1.0)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _add_panel(size: Vector3, offset: Vector3, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = _mat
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


func _add_strut(size: Vector3, offset: Vector3, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = _frame_mat
	mi.position = offset
	mi.rotation = rot
	add_child(mi)


func _build_wall_geometry() -> void:
	_add_panel(Vector3(4.0, 3.0, 0.18), Vector3(0.0, 1.5, 0.0))
	# أعمدة إطار وعوارض هولوغرام مميزة
	_add_strut(Vector3(0.22, 3.08, 0.28), Vector3(-1.92, 1.5, 0.0))
	_add_strut(Vector3(0.22, 3.08, 0.28), Vector3(1.92, 1.5, 0.0))
	_add_strut(Vector3(4.08, 0.22, 0.28), Vector3(0.0, 2.94, 0.0))
	_add_strut(Vector3(4.08, 0.22, 0.28), Vector3(0.0, 0.1, 0.0))
	_add_strut(Vector3(3.84, 0.12, 0.24), Vector3(0.0, 1.5, 0.0))


func _build_floor_geometry() -> void:
	_add_panel(Vector3(4.0, 0.18, 4.0), Vector3(0.0, 0.0, 0.0))
	_add_strut(Vector3(4.06, 0.24, 0.22), Vector3(0.0, 0.0, -1.92))
	_add_strut(Vector3(4.06, 0.24, 0.22), Vector3(0.0, 0.0, 1.92))
	_add_strut(Vector3(0.22, 0.24, 4.06), Vector3(-1.92, 0.0, 0.0))
	_add_strut(Vector3(0.22, 0.24, 4.06), Vector3(1.92, 0.0, 0.0))


func _build_ramp_geometry() -> void:
	var slope_angle := atan2(3.0, 4.0)
	_add_panel(Vector3(4.0, 0.2, 5.0), Vector3(0.0, 1.5, 0.0), Vector3(-slope_angle, 0.0, 0.0))
	_add_strut(Vector3(0.22, 0.28, 5.05), Vector3(-1.92, 1.5, 0.0), Vector3(-slope_angle, 0.0, 0.0))
	_add_strut(Vector3(0.22, 0.28, 5.05), Vector3(1.92, 1.5, 0.0), Vector3(-slope_angle, 0.0, 0.0))


func take_damage(amount: float, _attacker: Node = null) -> void:
	hp -= amount
	if _mat != null:
		var ratio := clampf(hp / max_hp, 0.0, 1.0)
		var dmg_col := Color(1.0, 0.16, 0.42).lerp(_base_color, ratio)
		_mat.emission = dmg_col
		_mat.albedo_color = Color(dmg_col.r, dmg_col.g, dmg_col.b, 0.26 + 0.22 * ratio)
		if _frame_mat != null:
			_frame_mat.emission = dmg_col

	if hp <= 0.0:
		queue_free()
