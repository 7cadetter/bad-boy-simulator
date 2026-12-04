extends Area3D

@export var min_speed = 1.5


func _on_area_entered(area: Area3D) -> void:
	var hand = area.get_parent()
	if "velocity" in hand:
		var speed = hand.velocity.length()
		print("hand touched " + name + " at speed " + str(speed))
		if speed >= min_speed:
			Events.attacker_hit.emit(speed)
