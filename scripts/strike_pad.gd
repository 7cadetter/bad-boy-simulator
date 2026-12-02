extends Area3D

signal struck(speed: float)
@export var min_speed := 1.5
var _cooldown := false

func _ready() -> void:
	area_entered.connect(_on_area_entered)

func _on_area_entered(area: Area3D) -> void:
	var hand = area.get_parent()
	if hand == null or not ("velocity" in hand) or _cooldown:
		return
	var speed: float = hand.velocity.length()
	if speed >= min_speed:
		print("STRIKE ", speed)
		struck.emit(speed)
		Events.gesture_detected.emit(&"palm_strike", speed)
		_cooldown = true
		await get_tree().create_timer(0.3).timeout
		_cooldown = false
	else:
		print("too slow ", speed)
