extends Node
class_name BuildingSystem
## نظام البناء الشبكي السريع على غرار فورتنايت (جدران، منحدرات، أرضيات).

signal build_mode_changed(active: bool, piece_type: String)
signal materials_changed(amount: int)

const GRID_SIZE := 4.0
const GRID_HEIGHT := 3.0
const BUILD_COST := 10
const BUILD_DISTANCE := 4.5

var owner_body: CharacterBody3D
var camera: Camera3D
var world_root: Node3D

var is_active: bool = false
var current_type: String = "wall" # wall, ramp, floor
var manual_rot_steps: int = 0
var materials: int = 180

var _ghost_root: Node3D
var _ghost_mesh: MeshInstance3D
var _ghost_mat: StandardMaterial3D
var _can_place: bool = true
var _last_snap_pos: Vector3 = Vector3.ZERO
var _last_snap_rot_y: float = 0.0


func _ready() -> void:
	_setup_ghost()
	call_deferred("_emit_initial")


func _emit_initial() -> void:
	materials_changed.emit(materials)
	build_mode_changed.emit(is_active, current_type)


func _setup_ghost() -> void:
	_ghost_root = Node3D.new()
	_ghost_mesh = MeshInstance3D.new()
	_ghost_mat = StandardMaterial3D.new()
	_ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_mat.albedo_color = Color(0.0, 0.96, 1.0, 0.36)
	_ghost_mesh.material_override = _ghost_mat
	_ghost_root.add_child(_ghost_mesh)
	_ghost_root.visible = false

	if world_root != null:
		world_root.add_child(_ghost_root)
	else:
		add_child(_ghost_root)
	_update_ghost_mesh()


func _update_ghost_mesh() -> void:
	var box := BoxMesh.new()
	match current_type:
		"ramp":
			box.size = Vector3(4.0, 0.24, 5.0)
			_ghost_mesh.position = Vector3(0.0, 1.5, 0.0)
			_ghost_mesh.rotation = Vector3(-atan2(3.0, 4.0), 0.0, 0.0)
		"floor":
			box.size = Vector3(4.0, 0.2, 4.0)
			_ghost_mesh.position = Vector3(0.0, 0.0, 0.0)
			_ghost_mesh.rotation = Vector3.ZERO
		_:
			box.size = Vector3(4.0, 3.0, 0.22)
			_ghost_mesh.position = Vector3(0.0, 1.5, 0.0)
			_ghost_mesh.rotation = Vector3.ZERO
	_ghost_mesh.mesh = box


func toggle_mode() -> void:
	is_active = not is_active
	if is_instance_valid(_ghost_root):
		_ghost_root.visible = is_active
	build_mode_changed.emit(is_active, current_type)


func set_piece_type(p_type: String) -> void:
	if current_type == p_type and is_active:
		return
	current_type = p_type
	if not is_active:
		is_active = true
		if is_instance_valid(_ghost_root):
			_ghost_root.visible = true
	_update_ghost_mesh()
	build_mode_changed.emit(is_active, current_type)


func rotate_piece() -> void:
	manual_rot_steps = (manual_rot_steps + 1) % 4


func add_materials(amount: int) -> void:
	materials += amount
	materials_changed.emit(materials)


func _process(_delta: float) -> void:
	if not is_active or owner_body == null or camera == null or not is_instance_valid(_ghost_root):
		return

	var forward := -camera.global_transform.basis.z
	forward.y = clampf(forward.y, -0.4, 0.65)
	var aim_pos := owner_body.global_position + Vector3(0.0, 1.2, 0.0) + forward * BUILD_DISTANCE

	var snap_x := roundf(aim_pos.x / GRID_SIZE) * GRID_SIZE
	var snap_z := roundf(aim_pos.z / GRID_SIZE) * GRID_SIZE
	var snap_y := maxf(0.0, floorf((aim_pos.y + 0.5) / GRID_HEIGHT) * GRID_HEIGHT)

	# دوران تلقائي بزاوية 90 درجة حسب اتجاه نظر اللاعب + دوران يدوي
	var yaw := atan2(-forward.x, -forward.z)
	var snapped_yaw := roundf(yaw / (PI * 0.5)) * (PI * 0.5) + manual_rot_steps * (PI * 0.5)

	_last_snap_pos = Vector3(snap_x, snap_y, snap_z)
	_last_snap_rot_y = snapped_yaw

	_ghost_root.global_position = _last_snap_pos
	_ghost_root.rotation = Vector3(0.0, _last_snap_rot_y, 0.0)

	_can_place = materials >= BUILD_COST and not _is_duplicate_piece(_last_snap_pos, current_type)
	if _can_place:
		_ghost_mat.albedo_color = Color(0.0, 0.96, 1.0, 0.42)
	else:
		_ghost_mat.albedo_color = Color(1.0, 0.18, 0.35, 0.42)


func _is_duplicate_piece(pos: Vector3, p_type: String) -> bool:
	for node in get_tree().get_nodes_in_group("build_pieces"):
		if is_instance_valid(node) and node is BuildPiece:
			if node.piece_type == p_type and node.global_position.distance_to(pos) < 0.8:
				return true
	return false


func try_place() -> bool:
	if not is_active or not _can_place or world_root == null:
		return false
	if materials < BUILD_COST:
		return false

	materials -= BUILD_COST
	materials_changed.emit(materials)

	var piece := BuildPiece.new()
	world_root.add_child(piece)
	piece.global_position = _last_snap_pos
	piece.rotation = Vector3(0.0, _last_snap_rot_y, 0.0)
	piece.setup(current_type, Color(0.0, 0.88, 1.0))
	return true


static func spawn_bot_wall(parent: Node3D, pos: Vector3, face_target: Vector3) -> void:
	if parent == null:
		return
	var piece := BuildPiece.new()
	parent.add_child(piece)
	piece.global_position = Vector3(pos.x, maxf(0.0, pos.y), pos.z)
	piece.look_at(Vector3(face_target.x, piece.global_position.y, face_target.z), Vector3.UP)
	piece.setup("wall", Color(1.0, 0.15, 0.72))
