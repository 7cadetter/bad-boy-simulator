extends Label3D
# On-screen timer: shows the time left (seconds.milliseconds) until the step fails.
# Normal scenarios: countdown timer.
# Defensive free play: counts up.

var _end_ms := 0
var _defensive_time := -1.0

func _ready() -> void:
	text = ""
	Events.countdown.connect(_on_countdown)
	Events.defensive_timer.connect(_on_defensive_timer)

func _on_countdown(seconds: float) -> void:
	if seconds <= 0.0:
		_end_ms = 0
		text = ""
	else:
		_end_ms = Time.get_ticks_msec() + int(seconds * 1000.0)

func _on_defensive_timer(seconds: float) -> void:
	_end_ms = 0
	if seconds < 0.0:
		_defensive_time = -1.0
		text = ""
		return
	_defensive_time = seconds

func _process(_delta: float) -> void:
	if _defensive_time >= 0.0:
		text = "%.1f" % _defensive_time
		modulate = Color.WHITE
		return
	if _end_ms == 0:
		return
	var rem := maxi(_end_ms - Time.get_ticks_msec(), 0)
	text = "%d.%03d" % [int(rem / 1000.0), rem % 1000]
	modulate = Color(1.0, 0.3, 0.3) if rem < 2000 else Color.WHITE
	if rem == 0:
		_end_ms = 0
