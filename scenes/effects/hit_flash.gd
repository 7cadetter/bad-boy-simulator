extends Node3D
# Red screen flash plus a burst of red particles when the player gets hit.
# Added under the camera by main.gd.

@export var peak_alpha := 0.45
@export var flash_time := 0.35

var _mat := StandardMaterial3D.new()

func _ready() -> void:
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.no_depth_test = true
	_mat.render_priority = 100
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.albedo_color = Color(1, 0, 0, 0)
	$Flash.material_override = _mat
	Events.player_hit.connect(_flash)

func _flash() -> void:
	_mat.albedo_color = Color(1, 0, 0, peak_alpha)
	var tween := create_tween()
	tween.tween_property(_mat, "albedo_color:a", 0.0, flash_time)
	$Particles.restart()
	$Particles.emitting = true
