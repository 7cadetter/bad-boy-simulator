extends XROrigin3D
# Makes the headset's own recenter (hold the Meta button / pinch gesture) work in the game.
# Godot's default OpenXR reference space ("Stage") does not move when you recenter, so the game
# has to react to the pose_recentered signal itself and re-centre on the headset.

func _ready() -> void:
	var xr := XRServer.find_interface("OpenXR")
	if xr == null or not xr.is_initialized():
		position.y = 1.6   # desktop test mode
		return
	xr.pose_recentered.connect(_recenter)
	await get_tree().create_timer(1.5).timeout   # let head tracking settle
	_recenter()   # start facing the menu

func _recenter() -> void:
	# camera moves to the origin and faces forward (-Z), keeping your real height
	XRServer.center_on_hmd(XRServer.RESET_BUT_KEEP_TILT, true)
