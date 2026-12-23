extends Node3D
class_name StormManager
## يدير مراحل دائرة العاصفة المتقلصة وإلحاق الضرر المباشر بالصحة خارج الدائرة.

signal storm_updated(phase: int, shrinking: bool, time_left: float, radius: float)

const PHASES := [
	{"wait": 16.0, "shrink": 20.0, "radius": 44.0, "dps": 2.5},
	{"wait": 14.0, "shrink": 18.0, "radius": 26.0, "dps": 5.0},
	{"wait": 12.0, "shrink": 16.0, "radius": 13.0, "dps": 8.0},
	{"wait": 10.0, "shrink": 15.0, "radius": 3.5, "dps": 14.0},
]

var current_center: Vector3 = Vector3.ZERO
var current_radius: float = 68.0
var _start_radius: float = 68.0
var _target_radius: float = 44.0
var _phase_index: int = 0
var _is_shrinking: bool = false
var _timer: float = 0.0
var _damage_tick: float = 0.0
var _current_dps: float = 2.0

var _wall_mesh: MeshInstance3D
var _ground_ring: MeshInstance3D


func _ready() -> void:
	_build_visual()
	if PHASES.size() > 0:
		_target_radius = PHASES[0].radius
		_timer = PHASES[0].wait
		_current_dps = PHASES[0].dps


func _build_visual() -> void:
	_wall_mesh = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.0
	cyl.bottom_radius = 1.0
	cyl.height = 95.0
	cyl.radial_segments = 48
	cyl.cap_top = false
	cyl.cap_bottom = false
	_wall_mesh.mesh = cyl
	_wall_mesh.position = Vector3(0.0, 47.5, 0.0)

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.86, 0.14, 0.96, 0.28)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_wall_mesh.material_override = mat
	add_child(_wall_mesh)

	_ground_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.97
	torus.outer_radius = 1.0
	torus.rings = 48
	torus.ring_segments = 12
	_ground_ring.mesh = torus
	_ground_ring.position = Vector3(0.0, 0.22, 0.0)
	var r_mat := StandardMaterial3D.new()
	r_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	r_mat.albedo_color = Color(1.0, 0.25, 0.98)
	_ground_ring.material_override = r_mat
	add_child(_ground_ring)
	_update_mesh_scale()


func _update_mesh_scale() -> void:
	var r := maxf(0.5, current_radius)
	if is_instance_valid(_wall_mesh):
		_wall_mesh.scale = Vector3(r, 1.0, r)
	if is_instance_valid(_ground_ring):
		_ground_ring.scale = Vector3(r, 1.0, r)


func _process(delta: float) -> void:
	if _phase_index < PHASES.size():
		var p: Dictionary = PHASES[_phase_index]
		_timer -= delta

		if _is_shrinking:
			var t := 1.0 - clampf(_timer / float(p.shrink), 0.0, 1.0)
			current_radius = lerpf(_start_radius, _target_radius, t)
			_update_mesh_scale()
			if _timer <= 0.0:
				current_radius = _target_radius
				_update_mesh_scale()
				_is_shrinking = false
				_phase_index += 1
				if _phase_index < PHASES.size():
					_timer = PHASES[_phase_index].wait
					_target_radius = PHASES[_phase_index].radius
					_current_dps = PHASES[_phase_index].dps
		else:
			if _timer <= 0.0:
				_is_shrinking = true
				_start_radius = current_radius
				_timer = float(p.shrink)
				_current_dps = float(p.dps)

		storm_updated.emit(min(_phase_index + 1, PHASES.size()), _is_shrinking, maxf(0.0, _timer), current_radius)

	# ضرر العاصفة يتجاوز الدرع ويُطبّق كل ثانية
	_damage_tick += delta
	if _damage_tick >= 1.0:
		_damage_tick = 0.0
		_apply_storm_damage()


func _apply_storm_damage() -> void:
	for node in get_tree().get_nodes_in_group("fighters"):
		if not is_instance_valid(node):
			continue
		if is_outside_current_zone(node.global_position) and node.has_method("apply_storm_damage"):
			node.apply_storm_damage(_current_dps)


func is_outside_current_zone(pos: Vector3) -> bool:
	var dist := Vector2(pos.x - current_center.x, pos.z - current_center.z).length()
	return dist > current_radius


func is_outside_next_zone(pos: Vector3) -> bool:
	var dist := Vector2(pos.x - current_center.x, pos.z - current_center.z).length()
	return dist > (_target_radius * 0.92)
