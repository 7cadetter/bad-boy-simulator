extends Node3D
@onready var animation_player = $AnimationPlayer

@export var stagger_speed = 1.5
@export var grab_side = "right"
@export var walk_speed = 1.0
@export var back_speed = 0.6
@export var turn_time = 0.5

var move_speed = 0.0

var q1:Quaternion
var q2:Quaternion
var t = 1.0

func _ready() -> void:
	Events.attacker_play.connect(_on_attacker_play)
	Events.attacker_hit.connect(_on_attacker_hit)
	animation_player.play("idle")

func _physics_process(delta: float) -> void:
	if t < 1.0:
		t = t + delta / turn_time
		if t >= 1.0:
			t = 1.0
			if animation_player.current_animation == "walk_away":
				move_speed = walk_speed
		basis = Basis(q1.slerp(q2, t))
	position += basis.z * move_speed * delta

func _on_attacker_play(anim: StringName) -> void:
	if animation_player.has_animation(anim):
		print("attacker playing " + str(anim))
		animation_player.play(anim, 0.2)
		move_speed = 0.0
		if anim == "approach":
			move_speed = walk_speed
		if anim == "step_back" or anim == "back_off":
			move_speed = -back_speed
		if anim == "walk_away":
			q1 = basis.get_rotation_quaternion()
			q2 = q1 * Quaternion(Vector3.UP, PI)
			t = 0.0
	else:
		print("attacker has no clip called " + str(anim))

func _on_attacker_hit(strength: float) -> void:
	print("attacker hit " + str(strength))
	if strength >= stagger_speed:
		move_speed = 0.0
		animation_player.play("stagger", 0.1)

func _on_animation_player_animation_finished(anim_name: StringName) -> void:
	move_speed = 0.0
	animation_player.play("idle", 0.2)
	Events.attacker_finished.emit(anim_name)

func grab_contact() -> void:
	print("grab contact " + grab_side)
	Events.attacker_grab_contact.emit(grab_side)
