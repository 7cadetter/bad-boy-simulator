extends Area3D

const BURST = preload("res://scenes/effects/explosion.tscn")

@export var min_speed = 1.5
var _cooldown := false

# Checked every physics frame, so a fast hand counts even if the animated zone moved onto it.
func _physics_process(_delta: float) -> void:
	if _cooldown:
		return
	for area in get_overlapping_areas():
		var hand = area.get_parent()
		if hand == null or not ("velocity" in hand):
			continue
		var speed = hand.velocity.length()
		if speed >= min_speed:
			_hit(speed, area.global_position)
			return

func _hit(speed: float, where: Vector3) -> void:
	_cooldown = true
	print("HIT " + name + " at speed " + str(speed))
	Events.attacker_hit.emit(speed)
	Events.attacker_zone_hit.emit(StringName(name.to_lower()), speed)
	Events.gesture_detected.emit(&"palm_strike", speed)
	# spark burst where the hand made contact
	var burst = BURST.instantiate()
	get_tree().current_scene.add_child(burst)
	burst.global_position = where
	burst.emitting = true
	burst.finished.connect(burst.queue_free)
	await get_tree().create_timer(0.3).timeout
	_cooldown = false

# Still connected in Attacker.tscn. detection now happens in _physics_process.
func _on_area_entered(_area: Area3D) -> void:
	pass
