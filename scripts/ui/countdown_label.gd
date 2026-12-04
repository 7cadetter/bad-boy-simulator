extends Label3D
# On-screen timer: shows the time left (seconds.milliseconds) until the step fails.

var _end_ms := 0

func _ready() -> void:
	text = ""
	Events.countdown.connect(_on_countdown)

func _on_countdown(seconds: float) -> void:
	if seconds <= 0.0:
		_end_ms = 0
		text = ""
	else:
		_end_ms = Time.get_ticks_msec() + int(seconds * 1000.0)

func _process(_delta: float) -> void:
	if _end_ms == 0:
		return
	var rem := maxi(_end_ms - Time.get_ticks_msec(), 0)
	text = "%d.%03d" % [int(rem / 1000.0), rem % 1000]
	modulate = Color(1.0, 0.3, 0.3) if rem < 2000 else Color.WHITE
	if rem == 0:
		_end_ms = 0
