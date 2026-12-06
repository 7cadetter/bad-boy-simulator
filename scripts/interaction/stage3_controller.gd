extends Node
# Stage 3 scripted scenario: attacker approaches -> grabs wrist -> player escapes -> player strikes -> score.

@export var debug_key := KEY_B        # desktop: start the scenario
@export var approach_time := 2.2      # seconds the attacker walks before grabbing
@export var escape_timeout := 10.0    # seconds after the grab to escape

var _step := 0   # 0 idle, 1 approaching, 2 waiting for escape, 3 waiting for strike
var _escape_q := 0.0
var _run := 0

func _ready() -> void:
	Events.gesture_detected.connect(_on_gesture)
	Events.lesson_started.connect(_on_lesson_started)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == debug_key:
		begin()

func begin() -> void:
	Events.attacker_reset.emit()
	_run += 1
	var run := _run
	_step = 1
	print("STAGE3: attacker approaches")
	Events.attacker_play.emit(&"approach")
	await get_tree().create_timer(approach_time).timeout
	if run != _run or _step != 1:
		return
	_step = 2
	print("STAGE3: attacker grabs your wrist - break free!")
	Events.attacker_play.emit(&"grab_wrist")
	await get_tree().create_timer(escape_timeout).timeout
	if run == _run and _step == 2:
		_finish(0.0)

func _on_gesture(g: StringName, q: float) -> void:
	if _step == 2 and g == &"wrist_escape":
		_escape_q = clampf(q, 0.0, 1.0)
		_step = 3
		Events.attacker_play.emit(&"step_back")
		print("STAGE3: escaped - now strike!")
	elif _step == 3 and g == &"palm_strike":
		_finish(_escape_q * 0.5 + clampf(q / 4.0, 0.0, 1.0) * 0.5)

func _finish(score: float) -> void:
	_step = 0
	_run += 1
	print("STAGE3 SCORE ", score)
	Events.lesson_completed.emit(&"stage3", score)
	var run := _run
	await get_tree().create_timer(2.0).timeout
	if run == _run:
		Events.attacker_reset.emit()

func _on_lesson_started(id: StringName) -> void:
	if id == &"stage3" or id == &"wrist_grab":
		begin()
