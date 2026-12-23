extends Node3D
class_name PickupItem
## عنصر غنائم طافٍ ومتوهج (سلاح، صحة، درع، أو موارد بناء).

var kind: String = "materials" # weapon, health, shield, materials
var weapon_data: WeaponData = null
var value: int = 40

var _visual: MeshInstance3D
var _time: float = 0.0
var _base_y: float = 0.8


func setup(p_kind: String, p_weapon: WeaponData = null, p_value: int = 40) -> void:
	kind = p_kind
	weapon_data = p_weapon
	value = p_value
	_base_y = global_position.y
	add_to_group("interactables")

	var col := Color(0.0, 0.96, 1.0)
	match kind:
		"weapon":
			col = weapon_data.accent_color if weapon_data != null else Color.CYAN
		"health":
			col = Color(0.2, 1.0, 0.45)
		"shield":
			col = Color(0.15, 0.72, 1.0)
		"materials":
			col = Color(1.0, 0.8, 0.18)

	_visual = MeshInstance3D.new()
	if kind == "weapon":
		var b := BoxMesh.new()
		b.size = Vector3(0.32, 0.25, 0.9)
		_visual.mesh = b
	else:
		var s := SphereMesh.new()
		s.radius = 0.28
		s.height = 0.56
		_visual.mesh = s

	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.6
	_visual.material_override = mat
	add_child(_visual)


func _process(delta: float) -> void:
	_time += delta
	if is_instance_valid(_visual):
		_visual.rotation.y += delta * 1.8
		_visual.position.y = sin(_time * 3.0) * 0.16


func can_interact() -> bool:
	return true


func get_prompt() -> String:
	match kind:
		"weapon":
			var wname := weapon_data.weapon_name if weapon_data != null else "Weapon"
			var rar := weapon_data.rarity if weapon_data != null else "Common"
			return "[E] %s (%s)" % [wname, rar]
		"health":
			return "[E] Medkit (+1)"
		"shield":
			return "[E] Shield Cell (+1)"
		_:
			return "[E] Nano Energy (+%d)" % value


func interact(player: Node) -> void:
	match kind:
		"weapon":
			if weapon_data != null and player.get("weapon_system") != null:
				player.weapon_system.equip_weapon(weapon_data)
		"health":
			if player.has_method("add_medkit"):
				player.add_medkit(1)
		"shield":
			if player.has_method("add_shield_cell"):
				player.add_shield_cell(1)
		"materials":
			if player.get("building_system") != null:
				player.building_system.add_materials(value)
	queue_free()
