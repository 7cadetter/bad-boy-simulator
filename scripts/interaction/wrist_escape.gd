extends Node

@export var window_time := 5.0   # seconds the player has to break free
@export var pull_speed := 1.2    # peak hand speed needed (m/s)
@export var twist_deg := 60.0    # wrist rotation needed (degrees)
@export var debug_key := KEY_G   # desktop test: pretend the attacker grabbed the right wrist
@export var debug_twist_key := KEY_R   # desktop test only: hold to add twist

@onready var left = get_node_or_null("../LeftHand")
@onready var right = get_node_or_null("../RightHand")

var _active := false
var _hand: Node3D
var _start_rot := Quaternion.IDENTITY
var _time_left := 0.0
var _peak_speed := 0.0
var _peak_twist := 0.0
var _desktop := false

func _ready() -> void:
	var xr := XRServer.find_interface("OpenXR")
	_desktop = xr == null or not xr.is_initialized()
	if left == null or right == null:
		push_error("WristEscape: LeftHand or RightHand not found next to this node")
		return
	Events.attacker_grab_contact.connect(start_grab)

func start_grab(side: StringName) -> void:
	_hand = left if side == &"left" else right
	_start_rot = _hand.global_basis.get_rotation_quaternion()
	_time_left = window_time
	_peak_speed = 0.0
	_peak_twist = 0.0
	_active = true
	print("GRAB on ", _hand.name, " - break free!")

func _unhandled_input(event: InputEvent) -> void:
	if _desktop and event is InputEventKey and event.pressed and not event.echo and event.keycode == debug_key:
		Events.attacker_grab_contact.emit(&"right")

func _process(delta: float) -> void:
	if not _active:
		return
	_time_left -= delta
	_peak_speed = maxf(_peak_speed, _hand.velocity.length())
	var rel := _start_rot.inverse() * _hand.global_basis.get_rotation_quaternion()
	_peak_twist = maxf(_peak_twist, rad_to_deg(rel.get_angle()))
	if _desktop and Input.is_key_pressed(debug_twist_key):
		_peak_twist += 90.0 * delta
	if _peak_speed >= pull_speed and _peak_twist >= twist_deg:
		_active = false
		var quality := clampf(_time_left / window_time, 0.0, 1.0)
		print("GESTURE wrist_escape quality=%.2f" % quality)
		Events.gesture_detected.emit(&"wrist_escape", quality)
	elif _time_left <= 0.0:
		_active = false
		print("ESCAPE FAILED speed=%.2f twist=%.0f" % [_peak_speed, _peak_twist])
