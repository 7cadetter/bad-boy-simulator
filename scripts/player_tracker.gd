extends XROrigin3D

@onready var cam: XRCamera3D = $XRCamera3D
var t := 0.0

func _ready() -> void:
	print("tracker script running")
	var xr := XRServer.find_interface("OpenXR")
	if xr == null or not xr.is_initialized():
		position.y = 1.6

func _process(delta: float) -> void:
	t += delta
	if t >= 1.0:
		t = 0.0
		var p := cam.global_position
