extends RefCounted
class_name NeonCityGenerator
## يولّد بيئة مدينة مستقبلية بألوان نيون (Sci-Fi) وإضاءة ACES + Bloom دون الحاجة لأصول خارجية.

var _rng := RandomNumberGenerator.new()


func generate(parent: Node3D) -> Array[Vector3]:
	_rng.randomize()
	var chest_spots: Array[Vector3] = []

	_setup_environment(parent)
	_build_ground(parent)
	_build_outer_boundary(parent)
	_build_city_towers(parent, chest_spots)
	_build_center_plaza(parent, chest_spots)
	return chest_spots


func _setup_environment(parent: Node3D) -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.045, 0.095)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.18, 0.24, 0.45)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.85
	env.glow_bloom = 0.28
	env.fog_enabled = true
	env.fog_light_color = Color(0.06, 0.04, 0.16)
	env.fog_density = 0.0075
	we.environment = env
	parent.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, 32.0, 0.0)
	sun.light_color = Color(0.62, 0.78, 1.0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	parent.add_child(sun)


func _build_ground(parent: Node3D) -> void:
	var floor_body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(156.0, 1.0, 156.0)
	col.shape = box_shape
	col.position = Vector3(0.0, -0.5, 0.0)
	floor_body.add_child(col)

	var mesh_inst := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(156.0, 1.0, 156.0)
	mesh_inst.mesh = box_mesh
	mesh_inst.position = Vector3(0.0, -0.5, 0.0)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.045, 0.065, 0.12)
	mat.roughness = 0.28
	mat.metallic = 0.45
	mesh_inst.material_override = mat
	floor_body.add_child(mesh_inst)
	parent.add_child(floor_body)

	# خطوط شبكة نيون على الأرضية لتسهيل تقدير مسافات البناء (كل 12م)
	var line_mat := StandardMaterial3D.new()
	line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line_mat.albedo_color = Color(0.0, 0.9, 1.0, 0.26)
	line_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	for i in range(-6, 7):
		var offset := float(i) * 12.0
		var lx := MeshInstance3D.new()
		var mx := BoxMesh.new()
		mx.size = Vector3(144.0, 0.02, 0.08)
		lx.mesh = mx
		lx.material_override = line_mat
		lx.position = Vector3(0.0, 0.01, offset)
		parent.add_child(lx)

		var lz := MeshInstance3D.new()
		var mz := BoxMesh.new()
		mz.size = Vector3(0.08, 0.02, 144.0)
		lz.mesh = mz
		lz.material_override = line_mat
		lz.position = Vector3(offset, 0.01, 0.0)
		parent.add_child(lz)


func _build_outer_boundary(parent: Node3D) -> void:
	var wall_positions := [
		[Vector3(0, 6, -74), Vector3(150, 12, 2)],
		[Vector3(0, 6, 74), Vector3(150, 12, 2)],
		[Vector3(-74, 6, 0), Vector3(2, 12, 150)],
		[Vector3(74, 6, 0), Vector3(2, 12, 150)],
	]
	for wp in wall_positions:
		_add_solid_block(parent, wp[0], wp[1], Color(0.08, 0.1, 0.18), Color(0.55, 0.18, 0.96), 0.7)


func _build_center_plaza(parent: Node3D, chest_spots: Array[Vector3]) -> void:
	# ساحة مركزية مرتفعة قليلًا مع حواجز غطاء قتالية
	_add_solid_block(parent, Vector3(0, 0.25, 0), Vector3(14, 0.5, 14), Color(0.09, 0.13, 0.24), Color(0.0, 0.95, 1.0), 0.9)
	_add_solid_block(parent, Vector3(-5.5, 1.3, 0), Vector3(1.0, 2.2, 5.0), Color(0.11, 0.15, 0.28), Color(1.0, 0.08, 0.62), 1.3)
	_add_solid_block(parent, Vector3(5.5, 1.3, 0), Vector3(1.0, 2.2, 5.0), Color(0.11, 0.15, 0.28), Color(0.0, 0.95, 1.0), 1.3)
	chest_spots.append(Vector3(0.0, 0.52, 0.0))


func _build_city_towers(parent: Node3D, chest_spots: Array[Vector3]) -> void:
	var neon_palette := [
		Color(0.0, 0.96, 1.0), # سيان
		Color(1.0, 0.08, 0.62), # أرجواني
		Color(0.56, 0.28, 1.0), # بنفسجي نيون
	]

	var rings := [
		{"dist": 24.0, "count": 6, "min_h": 8.0, "max_h": 18.0},
		{"dist": 46.0, "count": 10, "min_h": 14.0, "max_h": 32.0},
	]

	for r in rings:
		var count: int = r.count
		for i in range(count):
			var angle := (TAU / float(count)) * float(i) + _rng.randf_range(-0.18, 0.18)
			var dist: float = float(r.dist) + _rng.randf_range(-3.0, 3.0)
			var w := _rng.randf_range(6.0, 10.0)
			var d := _rng.randf_range(6.0, 10.0)
			var h := _rng.randf_range(float(r.min_h), float(r.max_h))
			var pos := Vector3(cos(angle) * dist, h * 0.5, sin(angle) * dist)
			var accent: Color = neon_palette[(i + count) % neon_palette.size()]

			_add_solid_block(parent, pos, Vector3(w, h, d), Color(0.06, 0.085, 0.16), accent, 1.2, true)

			# ضع نقطة صندوق غنائم بجانب بعض الأبراج
			if i % 2 == 0:
				var toward_center := Vector3(-cos(angle), 0.0, -sin(angle)).normalized()
				var spot := Vector3(pos.x, 0.0, pos.z) + toward_center * (maxf(w, d) * 0.5 + 2.5)
				chest_spots.append(spot)


func _add_solid_block(
	parent: Node3D,
	pos: Vector3,
	size: Vector3,
	base_color: Color,
	neon_color: Color,
	energy: float = 1.0,
	add_strips: bool = false
) -> void:
	var body := StaticBody3D.new()
	body.position = pos

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)

	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = base_color
	mat.metallic = 0.55
	mat.roughness = 0.35
	mi.material_override = mat
	body.add_child(mi)

	# شريط نيون علوي يميز شكل المدينة المستقبلية
	var trim := MeshInstance3D.new()
	var t_mesh := BoxMesh.new()
	t_mesh.size = Vector3(size.x + 0.12, 0.25, size.z + 0.12)
	trim.mesh = t_mesh
	var trim_y := clampf(size.y * 0.5 - 0.16, -size.y * 0.5 + 0.12, size.y * 0.5 - 0.12)
	trim.position = Vector3(0.0, trim_y, 0.0)
	var t_mat := StandardMaterial3D.new()
	t_mat.albedo_color = neon_color
	t_mat.emission_enabled = true
	t_mat.emission = neon_color
	t_mat.emission_energy_multiplier = energy * 2.2
	trim.material_override = t_mat
	body.add_child(trim)

	if add_strips and size.y > 7.0:
		for s_idx in range(1, 3):
			var stripe := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(size.x + 0.08, 0.16, size.z + 0.08)
			stripe.mesh = sm
			stripe.position = Vector3(0.0, -size.y * 0.5 + (size.y * 0.32 * float(s_idx)), 0.0)
			stripe.material_override = t_mat
			body.add_child(stripe)

	parent.add_child(body)
