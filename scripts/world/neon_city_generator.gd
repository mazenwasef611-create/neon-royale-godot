extends RefCounted
class_name NeonCityGenerator
## يولّد مدينة مستقبلية غنية بأسلوب Fortnite Mega City مع سماء غروب نيون، شوارع، أبراج متعددة الطوابق،
## لوحات هولوغرام، سيارات طائرة، أشجار نيون، ومنصات مرتفعة — مع مشاركة المواد ليبقى الأداء سريعًا على Android.

var _rng := RandomNumberGenerator.new()
var _mats := {}
var _rotating_nodes: Array[Node3D] = []


func generate(parent: Node3D) -> Array[Vector3]:
	_rng.randomize()
	_init_shared_materials()
	var chest_spots: Array[Vector3] = []

	_setup_environment(parent)
	_build_ground_and_roads(parent)
	_build_outer_skyline_wall(parent)
	_build_center_plaza(parent, chest_spots)
	_build_city_districts(parent, chest_spots)
	_build_street_props(parent)
	_attach_ambient_animator(parent)
	return chest_spots


func _init_shared_materials() -> void:
	_mats["asphalt"] = _make_mat(Color(0.06, 0.08, 0.14), 0.35, 0.32)
	_mats["sidewalk"] = _make_mat(Color(0.16, 0.2, 0.3), 0.15, 0.55)
	_mats["tower_a"] = _make_mat(Color(0.09, 0.13, 0.24), 0.55, 0.34)
	_mats["tower_b"] = _make_mat(Color(0.12, 0.11, 0.24), 0.55, 0.34)
	_mats["tower_trim"] = _make_mat(Color(0.24, 0.3, 0.46), 0.65, 0.28)
	_mats["dark_metal"] = _make_mat(Color(0.1, 0.12, 0.18), 0.78, 0.26)
	_mats["glass_dark"] = _make_mat(Color(0.08, 0.18, 0.32), 0.85, 0.12)
	_mats["trunk"] = _make_mat(Color(0.22, 0.18, 0.28), 0.2, 0.65)
	_mats["cyan"] = _make_emissive(Color(0.0, 0.96, 1.0), 2.3)
	_mats["magenta"] = _make_emissive(Color(1.0, 0.1, 0.62), 2.2)
	_mats["violet"] = _make_emissive(Color(0.62, 0.26, 1.0), 2.2)
	_mats["amber"] = _make_emissive(Color(1.0, 0.72, 0.16), 2.0)
	_mats["mint"] = _make_emissive(Color(0.18, 1.0, 0.68), 2.0)
	_mats["white_line"] = _make_emissive(Color(0.88, 0.95, 1.0), 0.9)
	_mats["window_cyan"] = _make_emissive(Color(0.18, 0.85, 1.0), 1.4)
	_mats["window_warm"] = _make_emissive(Color(1.0, 0.76, 0.42), 1.35)
	_mats["window_pink"] = _make_emissive(Color(1.0, 0.32, 0.72), 1.3)
	_mats["car_blue"] = _make_mat(Color(0.1, 0.42, 0.92), 0.82, 0.18)
	_mats["car_red"] = _make_mat(Color(0.85, 0.14, 0.32), 0.82, 0.18)
	_mats["car_silver"] = _make_mat(Color(0.62, 0.68, 0.8), 0.88, 0.16)
	_mats["holo_ring"] = _make_emissive(Color(0.0, 0.96, 1.0), 2.8, 0.72)


func _make_mat(col: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	return m


func _make_emissive(col: Color, energy: float, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _setup_environment(parent: Node3D) -> void:
	# سماء غروب نيون متدرجة بأسلوب Mega City بدلاً من الخلفية السوداء الصماء
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.08, 0.06, 0.24)
	sky_mat.sky_horizon_color = Color(0.58, 0.18, 0.56)
	sky_mat.ground_bottom_color = Color(0.05, 0.04, 0.14)
	sky_mat.ground_horizon_color = Color(0.32, 0.12, 0.38)
	sky_mat.sun_angle_max = 26.0
	sky.sky_material = sky_mat

	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.65
	env.glow_bloom = 0.22
	env.fog_enabled = true
	env.fog_light_color = Color(0.28, 0.12, 0.36)
	env.fog_density = 0.0052
	we.environment = env
	parent.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34.0, 42.0, 0.0)
	sun.light_color = Color(1.0, 0.78, 0.92)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	parent.add_child(sun)


func _build_ground_and_roads(parent: Node3D) -> void:
	# الأرضية الرئيسية
	_add_solid(parent, Vector3(0.0, -0.5, 0.0), Vector3(160.0, 1.0, 160.0), _mats["asphalt"])

	# شوارع عريضة متقاطعة بأسلوب المدينة مع أرصفة مضيئة
	for axis in [0, 1]:
		var road_size := Vector3(16.0, 0.04, 150.0) if axis == 0 else Vector3(150.0, 0.04, 16.0)
		_add_visual(parent, Vector3(0.0, 0.02, 0.0), road_size, _make_mat(Color(0.045, 0.055, 0.1), 0.3, 0.42))

		# خطوط منقطة في وسط الشارع
		for i in range(-6, 7):
			if abs(i) <= 1:
				continue
			var pos := Vector3(0.0, 0.05, float(i) * 10.0) if axis == 0 else Vector3(float(i) * 10.0, 0.05, 0.0)
			var dash := Vector3(0.35, 0.02, 4.2) if axis == 0 else Vector3(4.2, 0.02, 0.35)
			_add_visual(parent, pos, dash, _mats["amber"])

		# أرصفة جانبية وحواف نيون مضيئة
		for side in [-1.0, 1.0]:
			var sw_pos := Vector3(9.5 * side, 0.09, 0.0) if axis == 0 else Vector3(0.0, 0.09, 9.5 * side)
			var sw_size := Vector3(3.0, 0.18, 150.0) if axis == 0 else Vector3(150.0, 0.18, 3.0)
			_add_visual(parent, sw_pos, sw_size, _mats["sidewalk"])

			var curb_pos := Vector3(8.05 * side, 0.11, 0.0) if axis == 0 else Vector3(0.0, 0.11, 8.05 * side)
			var curb_size := Vector3(0.18, 0.2, 150.0) if axis == 0 else Vector3(150.0, 0.2, 0.18)
			_add_visual(parent, curb_pos, curb_size, _mats["cyan"] if axis == 0 else _mats["magenta"])

	# خطوط عبور المشاة (Crosswalks) عند الساحة المركزية
	for s in [-1.0, 1.0]:
		for k in range(-3, 4):
			_add_visual(parent, Vector3(float(k) * 1.9, 0.05, 11.5 * s), Vector3(0.9, 0.02, 2.4), _mats["white_line"])
			_add_visual(parent, Vector3(11.5 * s, 0.05, float(k) * 1.9), Vector3(2.4, 0.02, 0.9), _mats["white_line"])


func _build_outer_skyline_wall(parent: Node3D) -> void:
	var wall_positions := [
		[Vector3(0, 5.0, -75), Vector3(154, 10, 2.5)],
		[Vector3(0, 5.0, 75), Vector3(154, 10, 2.5)],
		[Vector3(-75, 5.0, 0), Vector3(2.5, 10, 154)],
		[Vector3(75, 5.0, 0), Vector3(2.5, 10, 154)],
	]
	for wp in wall_positions:
		_add_solid(parent, wp[0], wp[1], _mats["tower_a"])
		var top_p: Vector3 = wp[0] + Vector3(0, 5.1, 0)
		var top_s: Vector3 = Vector3(wp[1].x, 0.35, wp[1].z)
		_add_visual(parent, top_p, top_s, _mats["violet"])


func _build_center_plaza(parent: Node3D, chest_spots: Array[Vector3]) -> void:
	# ساحة دائرية متدرجة بأسلوب Fortnite Mega Plaza
	_add_cyl_solid(parent, Vector3(0.0, 0.3, 0.0), 10.8, 0.6, _mats["sidewalk"])

	var glow_ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 9.8
	torus.outer_radius = 10.35
	glow_ring.mesh = torus
	glow_ring.position = Vector3(0.0, 0.62, 0.0)
	glow_ring.material_override = _mats["cyan"]
	parent.add_child(glow_ring)

	# 4 بوابات نيون مقوسة حول الساحة المركزية
	for i in range(4):
		var ang := float(i) * PI * 0.5 + PI * 0.25
		var arch := Node3D.new()
		arch.position = Vector3(cos(ang) * 9.0, 0.6, sin(ang) * 9.0)
		arch.rotation.y = -ang + PI * 0.5
		parent.add_child(arch)
		_add_solid(arch, Vector3(-2.1, 2.8, 0.0), Vector3(0.55, 5.6, 0.55), _mats["dark_metal"])
		_add_solid(arch, Vector3(2.1, 2.8, 0.0), Vector3(0.55, 5.6, 0.55), _mats["dark_metal"])
		_add_visual(arch, Vector3(0.0, 5.6, 0.0), Vector3(4.9, 0.55, 0.72), _mats["magenta"] if i % 2 == 0 else _mats["cyan"])

	# معلم مركزي عائم يدور باستمرار في سماء الساحة
	var monument := Node3D.new()
	monument.position = Vector3(0.0, 6.2, 0.0)
	parent.add_child(monument)
	_rotating_nodes.append(monument)

	var core := MeshInstance3D.new()
	var c_box := BoxMesh.new()
	c_box.size = Vector3(2.2, 2.2, 2.2)
	core.mesh = c_box
	core.rotation = Vector3(0.62, 0.78, 0.45)
	core.material_override = _mats["magenta"]
	monument.add_child(core)

	var halo := MeshInstance3D.new()
	var ht := TorusMesh.new()
	ht.inner_radius = 2.6
	ht.outer_radius = 2.95
	halo.mesh = ht
	halo.rotation.x = 0.45
	halo.material_override = _mats["holo_ring"]
	monument.add_child(halo)

	# حواجز غطاء قتالية أنيقة في الساحة
	for side in [-1.0, 1.0]:
		_add_solid(parent, Vector3(5.2 * side, 1.35, 0.0), Vector3(0.9, 1.6, 4.2), _mats["tower_trim"])
		_add_visual(parent, Vector3(5.2 * side, 2.2, 0.0), Vector3(0.96, 0.16, 4.26), _mats["cyan"] if side > 0 else _mats["magenta"])

	# أشجار نيون مستقبلية حول الساحة
	for i in range(4):
		var ang := float(i) * PI * 0.5 + PI * 0.25
		_build_cyber_tree(parent, Vector3(cos(ang) * 14.5, 0.0, sin(ang) * 14.5), _mats["mint"] if i % 2 == 0 else _mats["magenta"])

	chest_spots.append(Vector3(0.0, 0.62, 0.0))


func _build_city_districts(parent: Node3D, chest_spots: Array[Vector3]) -> void:
	var neon_keys := ["cyan", "magenta", "violet", "amber", "mint"]
	var win_keys := ["window_cyan", "window_warm", "window_pink"]

	# 4 أحياء حول الشوارع المتقاطعة (موزعة بانتظام حتى تبقى الشوارع مفتوحة وواضحة!)
	var quadrants := [
		Vector2(1.0, 1.0),
		Vector2(-1.0, 1.0),
		Vector2(1.0, -1.0),
		Vector2(-1.0, -1.0),
	]

	var b_idx := 0
	for q: Vector2 in quadrants:
		var spots := [
			{"pos": Vector2(22.0 * q.x, 22.0 * q.y), "w": 9.5, "d": 9.5, "h": _rng.randf_range(16.0, 24.0), "chest": true},
			{"pos": Vector2(39.0 * q.x, 22.0 * q.y), "w": 11.0, "d": 10.0, "h": _rng.randf_range(22.0, 32.0), "chest": false},
			{"pos": Vector2(22.0 * q.x, 39.0 * q.y), "w": 10.0, "d": 11.0, "h": _rng.randf_range(20.0, 30.0), "chest": true},
			{"pos": Vector2(46.0 * q.x, 46.0 * q.y), "w": 14.0, "d": 14.0, "h": _rng.randf_range(30.0, 44.0), "chest": false},
		]
		for s: Dictionary in spots:
			var p2: Vector2 = s.pos
			var accent_mat: Material = _mats[neon_keys[b_idx % neon_keys.size()]]
			var win_mat: Material = _mats[win_keys[b_idx % win_keys.size()]]
			var base_mat: Material = _mats["tower_a"] if b_idx % 2 == 0 else _mats["tower_b"]
			_build_skyscraper(parent, Vector3(p2.x, 0.0, p2.y), float(s.w), float(s.d), float(s.h), base_mat, accent_mat, win_mat)

			if bool(s.chest):
				var toward := Vector3(-q.x, 0.0, -q.y).normalized()
				chest_spots.append(Vector3(p2.x, 0.0, p2.y) + toward * (maxf(float(s.w), float(s.d)) * 0.5 + 2.8))
			b_idx += 1

		# منصة قتال مرتفعة بمنحدر في كل حي لإضافة قتال عمودي ممتع مثل فورتنايت
		var plat_pos := Vector3(31.0 * q.x, 2.8, 31.0 * q.y)
		_add_solid(parent, plat_pos, Vector3(6.5, 0.45, 6.5), _mats["tower_trim"])
		_add_visual(parent, plat_pos + Vector3(0.0, 0.28, 0.0), Vector3(6.6, 0.12, 6.6), _mats["cyan"])
		# منحدر يؤدي للمنصة
		var ramp_body := StaticBody3D.new()
		ramp_body.position = plat_pos + Vector3(-4.6 * q.x, -1.4, 0.0)
		var r_rot: float = atan2(2.8, 5.2) * q.x
		var r_col := CollisionShape3D.new()
		var r_shape := BoxShape3D.new()
		r_shape.size = Vector3(6.0, 0.28, 3.2)
		r_col.shape = r_shape
		r_col.rotation.z = r_rot
		ramp_body.add_child(r_col)
		var r_mi := MeshInstance3D.new()
		var r_mesh := BoxMesh.new()
		r_mesh.size = Vector3(6.0, 0.28, 3.2)
		r_mi.mesh = r_mesh
		r_mi.rotation.z = r_rot
		r_mi.material_override = _mats["glass_dark"]
		ramp_body.add_child(r_mi)
		parent.add_child(ramp_body)


func _build_skyscraper(
	parent: Node3D,
	base_pos: Vector3,
	w: float,
	d: float,
	h: float,
	base_mat: Material,
	accent_mat: Material,
	win_mat: Material
) -> void:
	var root := Node3D.new()
	root.position = base_pos
	parent.add_child(root)

	# 1) قاعدة عريضة (اللوبي الأرضي)
	var lobby_h := 3.6
	_add_solid(root, Vector3(0.0, lobby_h * 0.5, 0.0), Vector3(w + 1.2, lobby_h, d + 1.2), _mats["tower_trim"])
	_add_visual(root, Vector3(0.0, lobby_h + 0.12, 0.0), Vector3(w + 1.4, 0.26, d + 1.4), accent_mat)

	# 2) جسم البرج الرئيسي
	var body_h := h - lobby_h
	_add_solid(root, Vector3(0.0, lobby_h + body_h * 0.5, 0.0), Vector3(w, body_h, d), base_mat)

	# 3) أعمدة زوايا نيون عمودية
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_add_visual(root, Vector3((w * 0.5 + 0.08) * sx, lobby_h + body_h * 0.5, (d * 0.5 + 0.08) * sz), Vector3(0.22, body_h, 0.22), accent_mat)

	# 4) صفوف نوافذ مضيئة تعطي إحساس مدينة حيّة
	var floor_count := int(body_h / 3.2)
	for f in range(1, floor_count):
		var fy := lobby_h + float(f) * 3.2
		_add_visual(root, Vector3(0.0, fy, 0.0), Vector3(w + 0.12, 0.45, d - 1.2), win_mat)
		_add_visual(root, Vector3(0.0, fy, 0.0), Vector3(w - 1.2, 0.45, d + 0.12), win_mat)

	# 5) طابق علوي متراجع + تاج نيون + هوائي
	var crown_h := 3.0
	_add_solid(root, Vector3(0.0, h + crown_h * 0.5, 0.0), Vector3(w * 0.68, crown_h, d * 0.68), _mats["dark_metal"])
	_add_visual(root, Vector3(0.0, h + crown_h + 0.14, 0.0), Vector3(w * 0.72, 0.28, d * 0.72), accent_mat)

	var spire := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.06
	sm.bottom_radius = 0.24
	sm.height = 7.5
	spire.mesh = sm
	spire.position = Vector3(0.0, h + crown_h + 3.75, 0.0)
	spire.material_override = _mats["dark_metal"]
	root.add_child(spire)

	var beacon := MeshInstance3D.new()
	var bs := SphereMesh.new()
	bs.radius = 0.45
	bs.height = 0.9
	beacon.mesh = bs
	beacon.position = Vector3(0.0, h + crown_h + 7.6, 0.0)
	beacon.material_override = accent_mat
	root.add_child(beacon)

	# 6) لوحة هولوغرام إعلانية على واجهة المبنى
	var billboard_y := lobby_h + body_h * 0.45
	_add_visual(root, Vector3(0.0, billboard_y, d * 0.5 + 0.45), Vector3(w * 0.72, 2.8, 0.16), accent_mat)
	_add_visual(root, Vector3(0.0, billboard_y, d * 0.5 + 0.56), Vector3(w * 0.62, 2.1, 0.08), _mats["dark_metal"])
	_add_visual(root, Vector3(0.0, billboard_y, d * 0.5 + 0.62), Vector3(w * 0.42, 0.45, 0.06), _mats["white_line"])


func _build_street_props(parent: Node3D) -> void:
	# أعمدة إنارة نيون على جانبي الشوارع
	for d in [16.0, 28.0, 42.0, 56.0]:
		for s in [-1.0, 1.0]:
			_build_streetlight(parent, Vector3(9.4 * s, 0.0, d), -s, 0.0)
			_build_streetlight(parent, Vector3(9.4 * s, 0.0, -d), -s, 0.0)
			_build_streetlight(parent, Vector3(d, 0.0, 9.4 * s), s, PI * 0.5)
			_build_streetlight(parent, Vector3(-d, 0.0, 9.4 * s), s, PI * 0.5)

	# سيارات طائرة مستقبلية مركونة كغطاء قتالي رائع في الشوارع
	_build_hover_car(parent, Vector3(-4.2, 0.0, 22.0), 0.0, _mats["car_blue"], _mats["cyan"])
	_build_hover_car(parent, Vector3(4.2, 0.0, -24.0), PI, _mats["car_red"], _mats["magenta"])
	_build_hover_car(parent, Vector3(24.0, 0.0, 4.2), PI * 0.5, _mats["car_silver"], _mats["amber"])
	_build_hover_car(parent, Vector3(-28.0, 0.0, -4.2), -PI * 0.5, _mats["car_blue"], _mats["mint"])
	_build_hover_car(parent, Vector3(-4.2, 0.0, -40.0), 0.12, _mats["car_silver"], _mats["cyan"])
	_build_hover_car(parent, Vector3(42.0, 0.0, -4.0), -PI * 0.5, _mats["car_red"], _mats["magenta"])

	# أشجار نيون إضافية على الأرصفة
	for p in [
		Vector3(14.5, 0.0, 32.0), Vector3(-14.5, 0.0, 32.0),
		Vector3(14.5, 0.0, -32.0), Vector3(-14.5, 0.0, -32.0),
		Vector3(32.0, 0.0, 14.5), Vector3(-32.0, 0.0, -14.5),
	]:
		_build_cyber_tree(parent, p, _mats["mint"] if (int(abs(p.x)) % 2 == 0) else _mats["violet"])


func _build_streetlight(parent: Node3D, pos: Vector3, arm_dir: float, yaw: float) -> void:
	var lamp := Node3D.new()
	lamp.position = pos
	lamp.rotation.y = yaw
	parent.add_child(lamp)
	_add_cyl_solid(lamp, Vector3(0.0, 3.0, 0.0), 0.12, 6.0, _mats["dark_metal"])
	_add_visual(lamp, Vector3(0.8 * arm_dir, 5.9, 0.0), Vector3(1.8, 0.18, 0.24), _mats["dark_metal"])
	_add_visual(lamp, Vector3(1.4 * arm_dir, 5.75, 0.0), Vector3(1.1, 0.12, 0.28), _mats["cyan"] if arm_dir > 0.0 else _mats["magenta"])


func _build_cyber_tree(parent: Node3D, pos: Vector3, leaf_mat: Material) -> void:
	var tree := Node3D.new()
	tree.position = pos
	parent.add_child(tree)
	_add_solid(tree, Vector3(0.0, 0.28, 0.0), Vector3(2.2, 0.56, 2.2), _mats["sidewalk"])
	_add_cyl_solid(tree, Vector3(0.0, 2.0, 0.0), 0.26, 3.4, _mats["trunk"])
	var crown := MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = 1.65
	cm.height = 2.2
	cm.radial_segments = 12
	cm.rings = 8
	crown.mesh = cm
	crown.position = Vector3(0.0, 4.1, 0.0)
	crown.material_override = leaf_mat
	tree.add_child(crown)


func _build_hover_car(parent: Node3D, pos: Vector3, yaw: float, body_mat: Material, neon_mat: Material) -> void:
	var car := Node3D.new()
	car.position = pos
	car.rotation.y = yaw
	parent.add_child(car)

	# هيكل السيارة الطائرة مرتفع قليلًا عن الأرض
	_add_solid(car, Vector3(0.0, 0.85, 0.0), Vector3(2.2, 0.72, 4.7), body_mat)
	_add_visual(car, Vector3(0.0, 1.38, -0.2), Vector3(1.82, 0.56, 2.3), _mats["glass_dark"])
	# شريط مصابيح أمامية وخلفية نيون
	_add_visual(car, Vector3(0.0, 0.9, -2.38), Vector3(1.9, 0.16, 0.12), _mats["cyan"])
	_add_visual(car, Vector3(0.0, 0.9, 2.38), Vector3(1.9, 0.16, 0.12), _mats["magenta"])
	# منصات طيران متوهجة أسفل السيارة
	for sx in [-0.95, 0.95]:
		for sz in [-1.5, 1.5]:
			_add_visual(car, Vector3(sx, 0.42, sz), Vector3(0.45, 0.12, 0.65), neon_mat)


func _attach_ambient_animator(parent: Node3D) -> void:
	var anim := AmbientRotator.new()
	anim.name = "CityAmbientAnimator"
	anim.targets = _rotating_nodes
	parent.add_child(anim)


func _add_solid(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> void:
	var b := StaticBody3D.new()
	b.position = pos
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.material_override = mat
	b.add_child(m)
	parent.add_child(b)


func _add_cyl_solid(parent: Node3D, pos: Vector3, radius: float, height: float, mat: Material) -> void:
	var b := StaticBody3D.new()
	b.position = pos
	var c := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = radius
	s.height = height
	c.shape = s
	b.add_child(c)
	var m := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 14
	m.mesh = cm
	m.material_override = mat
	b.add_child(m)
	parent.add_child(b)


func _add_visual(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.position = pos
	m.material_override = mat
	parent.add_child(m)
