extends StaticBody3D
class_name LootChest
## صندوق إمدادات سايبراني (Cyber Pod) يُفتح بزر E ليُلقي بأسلحة ودروع وموارد بناء.

var world_root: Node3D
var _opened: bool = false
var _lid_mat: StandardMaterial3D
var _rng := RandomNumberGenerator.new()


func setup(p_world_root: Node3D) -> void:
	_rng.randomize()
	world_root = p_world_root
	add_to_group("interactables")

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.3, 0.9, 0.9)
	col.shape = shape
	col.position = Vector3(0.0, 0.45, 0.0)
	add_child(col)

	var base := MeshInstance3D.new()
	var b_mesh := BoxMesh.new()
	b_mesh.size = Vector3(1.3, 0.55, 0.9)
	base.mesh = b_mesh
	base.position = Vector3(0.0, 0.28, 0.0)
	var b_mat := StandardMaterial3D.new()
	b_mat.albedo_color = Color(0.12, 0.14, 0.24)
	b_mat.metallic = 0.75
	base.material_override = b_mat
	add_child(base)

	var lid := MeshInstance3D.new()
	var l_mesh := BoxMesh.new()
	l_mesh.size = Vector3(1.26, 0.26, 0.86)
	lid.mesh = l_mesh
	lid.position = Vector3(0.0, 0.68, 0.0)
	_lid_mat = StandardMaterial3D.new()
	_lid_mat.albedo_color = Color(1.0, 0.82, 0.18)
	_lid_mat.emission_enabled = true
	_lid_mat.emission = Color(1.0, 0.82, 0.18)
	_lid_mat.emission_energy_multiplier = 2.1
	lid.material_override = _lid_mat
	add_child(lid)


func can_interact() -> bool:
	return not _opened


func get_prompt() -> String:
	return "[E] Open Cyber Pod"


func interact(_player: Node) -> void:
	if _opened:
		return
	_opened = true
	if _lid_mat != null:
		_lid_mat.emission_energy_multiplier = 0.1
		_lid_mat.albedo_color = Color(0.25, 0.25, 0.3)

	var weapon_kinds := ["rifle", "shotgun", "sniper"]
	var rarities := ["Uncommon", "Rare", "Epic", "Legendary"]
	var w_kind: String = weapon_kinds[_rng.randi_range(0, weapon_kinds.size() - 1)]
	var w_rar: String = rarities[_rng.randi_range(0, rarities.size() - 1)]
	var w := WeaponData.create_preset(w_kind, w_rar)

	_spawn_pickup("weapon", Vector3(-1.1, 0.75, 0.9), w, 0)
	_spawn_pickup("shield" if _rng.randf() < 0.5 else "health", Vector3(0.0, 0.75, 1.3), null, 1)
	_spawn_pickup("materials", Vector3(1.1, 0.75, 0.9), null, 50)


func _spawn_pickup(kind: String, offset: Vector3, weapon: WeaponData, val: int) -> void:
	if world_root == null:
		return
	var p := PickupItem.new()
	world_root.add_child(p)
	p.global_position = global_position + offset
	p.setup(kind, weapon, val)
