extends XRController3D

var velocity := Vector3.ZERO
var _last_pos := Vector3.ZERO

func _ready() -> void:
	_last_pos = global_position

func _physics_process(delta: float) -> void:
	velocity = (global_position - _last_pos) / delta
	_last_pos = global_position
