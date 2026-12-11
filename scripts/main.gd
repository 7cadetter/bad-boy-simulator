extends Node3D

# Mixed reality: show the real room behind the game (Quest passthrough), as in the Godo Hands project.
@export var use_passthrough := true

func _ready() -> void:
	var xr := XRServer.find_interface("OpenXR")
	if xr and xr.is_initialized():
		get_viewport().use_xr = true
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		if use_passthrough and _enable_passthrough(xr):
			_hide_virtual_room()
	else:
		print("OpenXR not initialized")
	Events.gesture_detected.connect(func(g, q): print("gesture: ", g, " ", q))
	$XROrigin3D/XRCamera3D.add_child(preload("res://scenes/effects/hit_flash.tscn").instantiate())

func _enable_passthrough(xr: XRInterface) -> bool:
	get_viewport().transparent_bg = true
	var ok := false
	if xr.is_passthrough_supported():
		ok = xr.start_passthrough()
	else:
		var modes := xr.get_supported_environment_blend_modes()
		if XRInterface.XR_ENV_BLEND_MODE_ALPHA_BLEND in modes:
			xr.set_environment_blend_mode(XRInterface.XR_ENV_BLEND_MODE_ALPHA_BLEND)
			ok = true
	if not ok:
		get_viewport().transparent_bg = false
	print("passthrough enabled: ", ok)
	return ok

# The virtual floor would cover the real room, so hide it while passthrough is on.
# The Spire stays visible on the horizon.
func _hide_virtual_room() -> void:
	for path in ["Floor/MeshInstance3D"]:
		var n := get_node_or_null(path) as Node3D
		if n:
			n.visible = false
