extends Area3D
# Put this on an Area3D with a CollisionShape3D on the attacker's body.

@export var min_speed := 1.5   # hand speed needed to count as a hit (m/s)
var _cooldown := false

func _ready() -> void:
	area_entered.connect(_on_area_entered)

func _on_area_entered(area: Area3D) -> void:
	var hand = area.get_parent()
	if _cooldown or hand == null or not ("velocity" in hand):
		return
	var speed: float = hand.velocity.length()
	if speed < min_speed:
		return
	_cooldown = true
	print("HIT ", speed)
	Events.attacker_hit.emit(speed)
	Events.gesture_detected.emit(&"palm_strike", speed)
	await get_tree().create_timer(0.3).timeout
	_cooldown = false
