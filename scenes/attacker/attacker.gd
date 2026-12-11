extends Node3D
@onready var animation_player = $AnimationPlayer

@export var stagger_speed = 1.5
@export var grab_side = "left"
@export var walk_speed = 1.0
@export var back_speed = 0.6
@export var max_back_distance := 0.25   # most he can move backwards per step_back (m), so you can still reach him
@export var turn_time = 0.5

@export var impact_times := {&"punch": 0.9, &"punch_left": 0.9, &"punch_right": 0.9, &"body_shot": 0.9, &"shove": 1.0}
# Slow-motion lead-up to an attack so the player has time to block.
@export var slow_mo_clips: Array[StringName] = [&"punch", &"punch_left", &"punch_right", &"body_shot"]
@export var slow_mo_speed := 0.15    # animation playback speed during slow-mo
@export var slow_mo_window := 2.0    # real seconds of slow-mo until the hit lands (shorter window = slow-mo starts later)
@export var grab_contact_delay = 1.0   # seconds into grab_wrist when the hand reaches the wrist
# Clips where he turns his head to look straight at the player, and how fast it blends in/out.
@export var look_clips: Array[StringName] = [&"shout"]
@export var look_blend_time := 0.3


const FALLBACKS := {&"punch_left": &"punch", &"punch_right": &"punch", &"body_shot": &"punch", &"punch": &"shout", &"shove": &"shout", &"kick": &"shout"}
const BURST = preload("res://scenes/effects/explosion.tscn")
const HIT_ZONE_SCRIPT := preload("res://scenes/attacker/hit_zone.gd")
# Small weak-point zones, attached to bones so they follow the animation.
# pos is in the bone's local space (x = his left, y = up, z = forward). Tune in the Inspector.
@export var weak_zones := {
	"Solar": {"bone": "ChestBone", "pos": Vector3(0.0, -0.02, 0.1), "radius": 0.09},
}

@export var hit_cooldown := 1.0
var _hit_cooldown_timer := 0.0

var move_speed = 0.0
var _back_travelled := 0.0

var q1:Quaternion
var q2:Quaternion
var t = 1.0
var _start_xform: Transform3D
var _token := 0
var _look: LookAtModifier3D      # turns his head towards the player
var _look_target: Node3D         # follows the player's head (the headset camera)
var _look_tween: Tween

func _ready() -> void:
	add_to_group("attacker")
	_make_weak_zones()
	_make_head_look()
	_start_xform = transform
	Events.attacker_reset.connect(reset)
	Events.attacker_play.connect(_on_attacker_play)
	Events.attacker_hit.connect(_on_attacker_hit)
	Events.attack_blocked.connect(_on_attack_blocked)
	$AnimationPlayer.play("idle")

# Keep the look target on the player's head every frame.
func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if _look_target and cam:
		_look_target.global_position = cam.global_position

func _physics_process(delta: float) -> void:
	if _hit_cooldown_timer > 0.0:
		_hit_cooldown_timer -= delta
	if t < 1.0:
		t = t + delta / turn_time
		if t >= 1.0:
			t = 1.0
			if animation_player.current_animation == "walk_away":
				move_speed = walk_speed
		basis = Basis(q1.slerp(q2, t)).scaled_local(scale)
	position += basis.z.normalized() * move_speed * delta
	if move_speed < 0.0:
		_back_travelled += absf(move_speed) * delta
		if _back_travelled >= max_back_distance:
			move_speed = 0.0

func _on_attacker_play(anim: StringName) -> void:
	var clip: StringName = anim
	while not $AnimationPlayer.has_animation(clip) and FALLBACKS.has(clip):
		clip = FALLBACKS[clip]
	if $AnimationPlayer.has_animation(clip):
		_token += 1
		print("attacker playing " + str(anim))
		$AnimationPlayer.speed_scale = 1.0
		_schedule_impact(anim)
		$AnimationPlayer.play(clip, 0.2)
		_set_look(look_clips.has(anim))
		move_speed = 0.0
		if anim == "approach":
			move_speed = walk_speed
		if anim == "step_back" or anim == "back_off":
			move_speed = -back_speed
			_back_travelled = 0.0
		if anim == "grab_wrist":
			var tk := _token
			get_tree().create_timer(grab_contact_delay).timeout.connect(_delayed_grab_contact.bind(tk))
		if anim == "walk_away":
			q1 = basis.get_rotation_quaternion()
			q2 = q1 * Quaternion(Vector3.UP, PI)
			t = 0.0
	else:
		print("attacker has no clip called " + str(anim))

func _on_attacker_hit(strength: float) -> void:
	# Ignore hits during cooldown.
	if _hit_cooldown_timer > 0.0:
		return
	_hit_cooldown_timer = hit_cooldown
	print("attacker hit " + str(strength))
	$HurtSound.play()
	if strength >= stagger_speed:
		move_speed = 0.0
		_set_look(false)
		animation_player.play("stagger", 0.1)

func _on_animation_player_animation_finished(anim_name: StringName) -> void:
	$AnimationPlayer.speed_scale = 1.0
	move_speed = 0.0
	_set_look(look_clips.has(&"idle"))
	animation_player.play("idle", 0.2)
	Events.attacker_finished.emit(anim_name)

func grab_contact() -> void:
	print("grab contact " + grab_side)
	Events.attacker_grab_contact.emit(grab_side)
	
func _on_attack_blocked(where: Vector3) -> void:
	var burst = BURST.instantiate()
	get_tree().current_scene.add_child(burst)
	burst.global_position = where
	burst.emitting = true
	burst.finished.connect(burst.queue_free)

func reset() -> void:
	_token += 1
	_hit_cooldown_timer = 0.0
	_back_travelled = 0.0
	$AnimationPlayer.speed_scale = 1.0
	move_speed = 0.0
	t = 1.0
	transform = _start_xform
	_set_look(look_clips.has(&"idle"))
	$AnimationPlayer.play("idle")

# Put the attacker back in his starting orientation at a given z.
func snap_to(z: float) -> void:
	_token += 1
	_hit_cooldown_timer = 0.0
	$AnimationPlayer.speed_scale = 1.0
	move_speed = 0.0
	t = 1.0
	transform = _start_xform
	position.z = z
	_set_look(look_clips.has(&"idle"))
	$AnimationPlayer.play("idle")

func _delayed_grab_contact(tk: int) -> void:
	if tk == _token:
		grab_contact()

func _delayed_impact(tk: int, anim: StringName) -> void:
	if tk == _token:
		$AnimationPlayer.speed_scale = 1.0
		Events.attacker_attack_impact.emit(anim)

# Press Z (desktop) to show/hide the hit zones so you can see them follow the animation.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Z:
		_toggle_zone_debug()

func _toggle_zone_debug() -> void:
	for zone in find_children("*", "Area3D", true, false):
		var old := zone.get_node_or_null("ZoneDebug")
		if old:
			old.queue_free()
			continue
		for c in zone.get_children():
			if c is CollisionShape3D:
				var mesh: Mesh = null
				if c.shape is SphereShape3D:
					var s := SphereMesh.new()
					s.radius = c.shape.radius
					s.height = c.shape.radius * 2.0
					mesh = s
				elif c.shape is BoxShape3D:
					var b := BoxMesh.new()
					b.size = c.shape.size
					mesh = b
				if mesh:
					var m := StandardMaterial3D.new()
					m.albedo_color = Color(1, 0, 0, 0.35)
					m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					var mi := MeshInstance3D.new()
					mi.name = "ZoneDebug"
					mi.mesh = mesh
					mi.material_override = m
					zone.add_child(mi)

func _make_weak_zones() -> void:
	for zone_name in weak_zones:
		var d: Dictionary = weak_zones[zone_name]
		var bone := get_node_or_null("Model/GeneralSkeleton/" + str(d["bone"]))
		if bone == null:
			push_warning("weak zone " + str(zone_name) + ": bone attachment " + str(d["bone"]) + " not found")
			continue
		var zone := Area3D.new()
		zone.name = zone_name
		zone.set_script(HIT_ZONE_SCRIPT)
		zone.position = d["pos"]
		var shape := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = d["radius"]
		shape.shape = sphere
		zone.add_child(shape)
		bone.add_child(zone)

# Real seconds from the start of the clip until the hit lands (includes the slow-mo stretch).
func get_impact_delay(anim: StringName) -> float:
	var impact: float = impact_times.get(anim, 1.0)
	if slow_mo_clips.has(anim):
		return maxf(impact - slow_mo_speed * slow_mo_window, 0.0) + slow_mo_window
	return impact

func _schedule_impact(anim: StringName) -> void:
	if not impact_times.has(anim):
		return
	var impact: float = impact_times[anim]
	if slow_mo_clips.has(anim):
		var t1 := maxf(impact - slow_mo_speed * slow_mo_window, 0.0)
		var speed := slow_mo_speed
		get_tree().create_timer(t1).timeout.connect(_begin_slow_mo.bind(_token, speed))
	get_tree().create_timer(get_impact_delay(anim)).timeout.connect(_delayed_impact.bind(_token, anim))

func _begin_slow_mo(tk: int, speed: float) -> void:
	if tk == _token:
		$AnimationPlayer.speed_scale = speed

# Adds a LookAtModifier3D to his Head bone. It sits on top of the animation,
# so he keeps shouting/gesturing but his face turns to the player.
func _make_head_look() -> void:
	var sk := get_node_or_null("Model/GeneralSkeleton") as Skeleton3D
	if sk == null:
		push_warning("head look: GeneralSkeleton not found")
		return
	_look_target = Node3D.new()
	_look_target.name = "LookTarget"
	_look_target.top_level = true   # moves in world space, not with him
	add_child(_look_target)
	_look = LookAtModifier3D.new()
	_look.name = "LookAtPlayer"
	_look.bone_name = "Head"
	_look.forward_axis = SkeletonModifier3D.BONE_AXIS_PLUS_Z   # his face points along +Z
	_look.primary_rotation_axis = Vector3.AXIS_Y               # turn left/right first...
	_look.use_secondary_rotation = true                         # ...then tilt up/down
	_look.influence = 0.0                                       # off until he shouts
	sk.add_child(_look)
	_look.target_node = _look.get_path_to(_look_target)

# Smoothly fade the head look on (1) or off (0) with a tween.
func _set_look(on: bool) -> void:
	if _look == null:
		return
	if _look_tween:
		_look_tween.kill()
	_look_tween = create_tween()
	_look_tween.tween_property(_look, "influence", 1.0 if on else 0.0, look_blend_time)
