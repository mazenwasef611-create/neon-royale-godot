extends StaticBody3D
class_name LootChest
## صندوق إمدادات سايبراني (Cyber Pod) بشعاع ضوئي في السماء ليسهل رؤيته من بعيد مثل فورتنايت.

var world_root: Node3D
var _opened: bool = false
var _lid_mat: StandardMaterial3D
var _beacon: MeshInstance3D
var _rng := RandomNumberGenerator.new()


func setup(p_world_root: Node3D) -> void:
	_rng.randomize()
	world_root = p_world_root
	add_to_group("interactables")

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.4, 1.0, 1.0)
	col.shape = shape
	col.position = Vector3(0.0, 0.5, 0.0)
	add_child(col)

	var base := MeshInstance3D.new()
	var b_mesh := BoxMesh.new()
	b_mesh.size = Vector3(1.38, 0.58, 0.96)
	base.mesh = b_mesh
	base.position = Vector3(0.0, 0.29, 0.0)
	var b_mat := StandardMaterial3D.new()
	b_mat.albedo_color = Color(0.14, 0.16, 0.28)
	b_mat.metallic = 0.8
	b_mat.roughness = 0.28
	base.material_override = b_mat
	add_child(base)

	var lid := MeshInstance3D.new()
	var l_mesh := BoxMesh.new()
	l_mesh.size = Vector3(1.32, 0.3, 0.9)
	lid.mesh = l_mesh
	lid.position = Vector3(0.0, 0.72, 0.0)
	_lid_mat = StandardMaterial3D.new()
	_lid_mat.albedo_color = Color(1.0, 0.82, 0.18)
	_lid_mat.emission_enabled = true
	_lid_mat.emission = Color(1.0, 0.82, 0.18)
	_lid_mat.emission_energy_multiplier = 2.6
	lid.material_override = _lid_mat
	add_child(lid)

	# شعاع ضوئي عمودي ذهبي يميز الصناديق من مسافة بعيدة
	_beacon = MeshInstance3D.new()
	var beam := CylinderMesh.new()
	beam.top_radius = 0.12
	beam.bottom_radius = 0.35
	beam.height = 14.0
	beam.radial_segments = 10
	_beacon.mesh = beam
	_beacon.position = Vector3(0.0, 7.6, 0.0)
	var beam_mat := StandardMaterial3D.new()
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.albedo_color = Color(1.0, 0.86, 0.28, 0.22)
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beacon.material_override = beam_mat
	add_child(_beacon)


func can_interact() -> bool:
	return not _opened


func get_prompt() -> String:
	return "[USE] Open Cyber Pod"


func interact(_player: Node) -> void:
	if _opened:
		return
	_opened = true
	if _lid_mat != null:
		_lid_mat.emission_energy_multiplier = 0.08
		_lid_mat.albedo_color = Color(0.24, 0.24, 0.3)
	if is_instance_valid(_beacon):
		_beacon.visible = false

	var weapon_kinds := ["rifle", "shotgun", "sniper"]
	var rarities := ["Uncommon", "Rare", "Epic", "Legendary"]
	var w_kind: String = weapon_kinds[_rng.randi_range(0, weapon_kinds.size() - 1)]
	var w_rar: String = rarities[_rng.randi_range(0, rarities.size() - 1)]
	var w := WeaponData.create_preset(w_kind, w_rar)

	_spawn_pickup("weapon", Vector3(-1.1, 0.78, 0.9), w, 0)
	_spawn_pickup("shield" if _rng.randf() < 0.5 else "health", Vector3(0.0, 0.78, 1.3), null, 1)
	_spawn_pickup("materials", Vector3(1.1, 0.78, 0.9), null, 50)


func _spawn_pickup(kind: String, offset: Vector3, weapon: WeaponData, val: int) -> void:
	if world_root == null:
		return
	var p := PickupItem.new()
	world_root.add_child(p)
	p.global_position = global_position + offset
	p.setup(kind, weapon, val)
