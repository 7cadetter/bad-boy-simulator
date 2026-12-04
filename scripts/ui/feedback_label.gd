extends Label3D
# Floating text in front of the player. Shows Events.feedback messages.

@export var show_time := 3.5
var _token := 0

func _ready() -> void:
	text = ""
	Events.feedback.connect(_on_feedback)

func _on_feedback(msg: String, good: bool) -> void:
	_token += 1
	var tk := _token
	text = msg
	modulate = Color(0.6, 1.0, 0.6) if good else Color(1.0, 0.65, 0.5)
	await get_tree().create_timer(show_time).timeout
	if tk == _token:
		text = ""
