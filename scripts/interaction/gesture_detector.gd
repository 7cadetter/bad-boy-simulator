extends Node

@export var hold_time := 1.0   # seconds the pose must be held
@export var min_reach := 0.35  # metres in front of the head
@export var max_reach := 0.85
@export var rise := 0.05       # how far above the head still counts
@export var drop := 0.45       # how far below the head still counts
@export var side := 0.35       # how far left or right of the head
@export var max_speed := 0.5   # hands must be nearly still (m/s)
@export var show_zone := true  # outline, desktop testing only
@export var print_depth := true  # depth readout, desktop testing only

var cam: XRCamera3D
var left: Node3D
var right: Node3D
var _held := {&"stay_back": 0.0, &"guard_up": 0.0}
var _fired := {&"stay_back": false, &"guard_up": false}
var _zone: MeshInstance3D
var _mat: StandardMaterial3D
var _desktop := false
var _ready_ok := false
var _report_t := 0.0

func _ready() -> void:
	var xr := XRServer.find_interface("OpenXR")
	_desktop = xr == null or not xr.is_initialized()
	cam = get_node_or_null("../XRCamera3D")
	left = get_node_or_null("../LeftHand")
	right = get_node_or_null("../RightHand")
	if cam == null:
		push_error("GestureDetector: XRCamera3D not found next to this node")
	if left == null:
		push_error("GestureDetector: LeftHand not found next to this node")
	if right == null:
		push_error("GestureDetector: RightHand not found next to this node")
	if cam == null or left == null or right == null:
		return
	_zone = MeshInstance3D.new()
	_zone.mesh = ImmediateMesh.new()
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.vertex_color_use_as_albedo = true
	_zone.material_override = _mat
	cam.add_child(_zone)
	_ready_ok = true

func _update_zone(inside: bool) -> void:
	_zone.visible = show_zone and _desktop
	if not _zone.visible:
		return
	var z0 := -min_reach
	var z1 := -max_reach
	var c: Array = [
		Vector3(-side, -drop, z0), Vector3(side, -drop, z0), Vector3(side, rise, z0), Vector3(-side, rise, z0),
		Vector3(-side, -drop, z1), Vector3(side, -drop, z1), Vector3(side, rise, z1), Vector3(-side, rise, z1)]
	var edges: Array = [[0, 1], [1, 2], [2, 3], [3, 0], [4, 5], [5, 6], [6, 7], [7, 4], [0, 4], [1, 5], [2, 6], [3, 7]]
	var m := _zone.mesh as ImmediateMesh
	m.clear_surfaces()
	m.surface_begin(Mesh.PRIMITIVE_LINES)
	for i in edges.size():
		var col := Color(0.6, 0.6, 0.6)
		if i < 4:
			col = Color(1.0, 0.6, 0.1)   # near face: orange
		elif i < 8:
			col = Color(0.7, 0.3, 1.0)   # far face: purple
		if inside:
			col = Color(0.2, 1.0, 0.3)   # a hand is inside: all green
		for k in 2:
			m.surface_set_color(col)
			m.surface_add_vertex(c[edges[i][k]])
	m.surface_end()

func _hand_point(hand: Node3D) -> Vector3:
	var area := hand.get_node_or_null("HitArea") as Node3D
	return area.global_position if area else hand.global_position

func _in_zone(world_pos: Vector3) -> bool:
	var p := cam.global_transform.affine_inverse() * world_pos
	return p.z < -min_reach and p.z > -max_reach and p.y > -drop and p.y < rise and absf(p.x) < side

func _process(delta: float) -> void:
	if not _ready_ok:
		return
	var l_in := _in_zone(_hand_point(left))
	var r_in := _in_zone(_hand_point(right))
	_update_zone(l_in or r_in)
	var calm: bool = left.velocity.length() < max_speed and right.velocity.length() < max_speed
	_track(&"stay_back", (l_in != r_in) and calm, delta)
	_track(&"guard_up", l_in and r_in and calm, delta)

func _track(gesture: StringName, active: bool, delta: float) -> void:
	if not active:
		_held[gesture] = 0.0
		_fired[gesture] = false
		return
	_held[gesture] += delta
	if _held[gesture] >= hold_time and not _fired[gesture]:
		_fired[gesture] = true
		print("GESTURE ", gesture)
		Events.gesture_detected.emit(gesture, 1.0)
