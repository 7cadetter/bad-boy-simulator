extends Node3D
# LeftHand / RightHand: the single "hand" the whole game uses (HitArea, velocity, gestures).
# It follows the tracked hand (hand tracking, as in the Godo Hands project) when the headset
# sees it, otherwise the controller (Quest controllers, or the XR simulator on desktop).

@export var side := &"left"            # &"left" or &"right"
@export var desktop_reach := 0.5

var velocity := Vector3.ZERO
var tracked := false                   # true while following a tracked hand
var _last_pos := Vector3.ZERO
var _desktop := false
var _controller: XRNode3D
var _hand_node: XRNode3D

func _ready() -> void:
	var xr := XRServer.find_interface("OpenXR")
	_desktop = xr == null or not xr.is_initialized()
	_controller = get_node_or_null("../%sController" % String(side).capitalize()) as XRNode3D
	_hand_node = get_node_or_null("../%sTracked" % String(side).capitalize()) as XRNode3D
	if _desktop:
		for child in get_children():
			if child is Node3D:
				child.position.z = -desktop_reach
	else:
		# debug sphere only on desktop; in VR you see the real hand model
		var mesh := get_node_or_null("MeshInstance3D") as Node3D
		if mesh:
			mesh.visible = false
	_follow_source()
	_last_pos = global_position

func _follow_source() -> void:
	var src: Node3D = _controller
	tracked = false
	if _hand_node != null and _hand_node.get_has_tracking_data():
		src = _hand_node
		tracked = true
	if src != null:
		global_transform = src.global_transform

func _process(_delta: float) -> void:
	_follow_source()

func _physics_process(delta: float) -> void:
	velocity = (global_position - _last_pos) / delta
	_last_pos = global_position
