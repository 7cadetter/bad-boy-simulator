extends Node
# Runs every menu scenario by chaining reusable steps.
# Starts when the menu emits Events.lesson_started(id). Desktop test keys are listed below.

@onready var voice_player: AudioStreamPlayer = $VoicePlayer

@export var engage_z := -1.1             # where the attacker stands when attacking (m)
@export var approach_time := 1.9         # seconds the attacker walks in
@export var guard_timeout := 8.0
@export var retreat_distance := 1.0      # metres the player must move away
@export var retreat_timeout := 10.0
@export var block_radius := 0.5          # hand within this distance of the head = block
@export var escape_timeout := 10.0
@export var strike_timeout := 8.0
@export var target_timeout := 8.0
@export var debug_key_start_wrist := KEY_B
@export var debug_key_block := KEY_K     # desktop: hold to fake a block
@export var debug_key_retreat := KEY_T   # desktop: hold to fake stepping/walking away

const SEQUENCES := {
	&"guard_retreat": [&"approach", &"guard", &"retreat"],
	&"block_punch": [&"approach", &"punch_left", &"punch_right", &"punch_body"],
	&"wrist_grab": [&"approach", &"wrist", &"strike"],
	&"weak_points": [&"approach", &"target", &"target", &"target"],
	&"final_scenario": [&"approach", &"guard", &"punch_left", &"wrist", &"strike", &"retreat"],
}

const VOICES := {
	&"punch_left": preload("res://audio/voice/punch_left.wav"),
	&"punch_right": preload("res://audio/voice/punch_right.wav"),
	&"punch_body": preload("res://audio/voice/punch_body.wav"),
	
	&"target_nose": preload("res://audio/voice/target_nose.wav"),
	&"target_solar": preload("res://audio/voice/target_solar.wav"),
	&"target_groin": preload("res://audio/voice/target_groin.wav"),
	
	&"freeplay_offensive": preload("res://audio/voice/freeplay_offensive.wav"),
	&"freeplay_defensive": preload("res://audio/voice/freeplay_defensive.wav"),
	
	&"hands": preload("res://audio/voice/hands.wav"),
	&"missed_hands": preload("res://audio/voice/missed_hands.wav"),
	&"success_hands": preload("res://audio/voice/success_hands.wav"),
	
	&"punch2_left": preload("res://audio/voice/punch2_left.wav"),
	&"punch2_right": preload("res://audio/voice/punch2_right.wav"),
	&"punch2_body": preload("res://audio/voice/punch2_body.wav"),
	
	&"success_blocked": preload("res://audio/voice/success_blocked.wav"),
	&"missed_blocked": preload("res://audio/voice/missed_blocked.wav"),
	
	&"wrist": preload("res://audio/voice/wrist.wav"),
	&"missed_wrist": preload("res://audio/voice/missed_wrist.wav"),
	&"success_wrist": preload("res://audio/voice/success_wrist.wav"),
	
	&"walking_toward": preload("res://audio/voice/walking_toward.wav"),
	
	&"handsup": preload("res://audio/voice/handsup.wav"),
	&"missed_handsup": preload("res://audio/voice/missed_handsup.wav"),
	&"success_handsup": preload("res://audio/voice/success_handsup.wav"),
	
	&"backaway": preload("res://audio/voice/backaway.wav"),
	&"success_backaway": preload("res://audio/voice/success_backaway.wav"),
	&"missed_backaway": preload("res://audio/voice/missed_backaway.wav"),
	
	&"wrist_again": preload("res://audio/voice/wrist_again.wav"),
	
	&"strike": preload("res://audio/voice/strike.wav"),
	&"missed_strike": preload("res://audio/voice/missed_strike.wav"),
	&"success_strike": preload("res://audio/voice/success_strike.wav"),
	
	&"wrong_target": preload("res://audio/voice/wrong_target.wav"),
	&"hit": preload("res://audio/voice/hit.wav"),
}

const PUNCH_CLIPS := {&"left": &"punch_left", &"right": &"punch_right", &"body": &"body_shot"}
const PUNCH_TEXT := {
	&"left": "The bad boy is throwing a punch! Block it with your LEFT hand!",
	&"right": "Another one, block it with your RIGHT hand!",
	&"body": "Now a body shot, drop a hand down to cover your stomach!",
}
const PUNCH_VOICE := {
	&"left": &"punch_left",
	&"right": &"punch_right",
	&"body": &"punch_body",
}
# Free play: points per hit = base for the zone x speed multiplier (0.5x slow ... 2x fast).
const FREE_PLAY_TIME := 60.0
const FREE_PLAY_TARGET := 3000.0   # score that counts as 100%
const ZONE_BASE := {&"nose": 50, &"solar": 50, &"groin": 50, &"head": 40, &"torso": 20}
const OTHER_BASE := 10
const ZONE_LABEL := {&"nose": "NOSE", &"solar": "SOLAR PLEXUS", &"groin": "GROIN", &"head": "Head", &"torso": "Body"}
const TARGETS := [&"nose", &"solar", &"groin"]
const TARGET_TEXT := {
	&"nose": "Strike the NOSE (orange marker)",
	&"solar": "Strike the SOLAR PLEXUS - just below the breastbone (orange marker)",
	&"groin": "Strike the GROIN (orange marker)",
}

const DEFENSIVE_FREE_PLAY := &"defensive_free_play"

const DEFENSE_TYPES := [
	&"deescalate",
	&"block_left",
	&"block_right",
	&"block_body",
	&"wrist",
]

var _run := 0
var _active := false
var _target_i := 0
var _hands: Array = []
var _block_hand: Node3D = null
var _fp_run := 0
var _fp_score := 0
var _fp_pending := false
var _fp_best_pts := 0
var _fp_best_zone: StringName = &""

var _defensive_elapsed := 0.0
var _defensive_run := 0

var _expert_run := 0
var _expert_score := 0

func _ready() -> void:
	Events.lesson_started.connect(start)
	Events.lesson_cancelled.connect(_cancel)

func _cancel() -> void:
	_run += 1
	_active = false
	if Events.attacker_zone_hit.is_connected(_on_free_hit):
		Events.attacker_zone_hit.disconnect(_on_free_hit)
	Events.countdown.emit(0.0)
	Events.feedback.emit("", true)
	Events.attacker_reset.emit()

func _process(delta: float) -> void:
	if _active and _defensive_run == _run:
		_defensive_elapsed += delta
		Events.defensive_timer.emit(_defensive_elapsed)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == debug_key_start_wrist:
		Events.lesson_started.emit(&"wrist_grab")

func _alive(run: int) -> bool:
	return _active and run == _run

func _say(text: String, good := true, voice_id: StringName = &"") -> void:
	print("SCENARIO: ", text)
	Events.feedback.emit(text, good)
	if voice_id != &"":
		_voice(voice_id)

func _voice(id: StringName) -> void:
	if not VOICES.has(id):
		return
	voice_player.stream = VOICES[id]
	voice_player.play()

func start(id: StringName) -> void:
	if Events.attacker_zone_hit.is_connected(_on_free_hit):
		Events.attacker_zone_hit.disconnect(_on_free_hit)
	if id == &"free_play":
		_start_free_play()
		return
	if id == DEFENSIVE_FREE_PLAY:
		_start_defensive_free_play()
		return
	if id == &"expert_free_play":
		_start_expert_free_play()
		return
	if not SEQUENCES.has(id):
		return
	_run += 1
	var run := _run
	_active = true
	_target_i = 0
	Events.countdown.emit(0.0)
	var scores: Array[float] = []
	print("SCENARIO START ", id)
	for step in SEQUENCES[id]:
		var s: float = await _do_step(step, run)
		if not _alive(run):
			return
		if s >= 0.0:
			scores.append(s)
		if not await _wait(1.0, run):
			return
	var total := 0.0
	for s in scores:
		total += s
	var score := total / maxf(scores.size(), 1)
	Events.countdown.emit(0.0)
	_say(
		"Scenario complete: %d%%" % roundi(score * 100.0),
		score >= 0.5
	)
	print("SCENARIO SCORE ", id, " ", score)
	_active = false
	Events.lesson_completed.emit(id, score)
	await get_tree().create_timer(2.0).timeout
	if not _active and run == _run:
		Events.attacker_reset.emit()

func _start_free_play() -> void:
	_run += 1
	var run := _run
	_active = true
	_fp_run = run
	_fp_score = 0
	_fp_pending = false
	_fp_best_pts = 0
	Events.countdown.emit(0.0)
	Events.attacker_reset.emit()
	await get_tree().process_frame
	_engage()
	_say("Free play! Hit him - weak spots and fast punches score more.",
	true,
	&"freeplay_offensive")
	Events.attacker_zone_hit.connect(_on_free_hit)
	Events.countdown.emit(FREE_PLAY_TIME)
	if not await _wait(FREE_PLAY_TIME, run):
		return
	if Events.attacker_zone_hit.is_connected(_on_free_hit):
		Events.attacker_zone_hit.disconnect(_on_free_hit)
	Events.countdown.emit(0.0)
	_say("Time! Final score: %d" % _fp_score)
	print("FREE PLAY SCORE ", _fp_score)
	Events.free_play_score.emit(_fp_score)
	_active = false
	Events.lesson_completed.emit(
		&"free_play",
		clampf(_fp_score / FREE_PLAY_TARGET, 0.0, 1.0)
	)
	await get_tree().create_timer(2.0).timeout
	if not _active and run == _run:
		Events.attacker_reset.emit()

func _start_defensive_free_play() -> void:
	_run += 1
	var run := _run
	_active = true
	_defensive_run = run
	_defensive_elapsed = 0.0
	Events.countdown.emit(0.0)
	Events.defensive_timer.emit(0.0)
	_say("Free play! Stay calm and defend yourself.",
	true,
	&"freeplay_defensive")
	Events.attacker_reset.emit()
	await get_tree().process_frame
	if not _alive(run):
		return
	_engage()
	var last_defense := &""
	while _alive(run):
		# Pick a defense, avoiding the same one twice in a row.
		var defense := _random_defense(last_defense)
		last_defense = defense
		var success := await _do_defensive_step(defense, run)
		if not _alive(run):
			return
		if not success:
			# Keep the final survival time visible.
			Events.defensive_timer.emit(_defensive_elapsed)
			_say(
				"Defense failed! Survival time: %.1f seconds" % _defensive_elapsed,
				false
			)
			print("DEFENSIVE FREE PLAY FAILED: ", _defensive_elapsed, " seconds")
			Events.defensive_finished.emit(_defensive_elapsed)
			_active = false
			Events.lesson_completed.emit(
				DEFENSIVE_FREE_PLAY,
				clampf(_defensive_elapsed / 60.0, 0.0, 1.0)
			)
			await get_tree().create_timer(2.0).timeout
			if run == _run:
				Events.defensive_timer.emit(-1.0)
				Events.attacker_reset.emit()
			return
		# Brief pause between successful defenses.
		if not await _wait(0.5, run):
			return

func _random_defense(previous: StringName) -> StringName:
	var choices := DEFENSE_TYPES.duplicate()
	if previous != &"" and choices.size() > 1:
		choices.erase(previous)
	return choices[randi() % choices.size()]

func _do_defensive_step(step: StringName, run: int) -> bool:
	match step:
		&"deescalate":
			return await _defense_deescalate(run)
		&"block_left":
			return await _defense_block(run, &"left")
		&"block_right":
			return await _defense_block(run, &"right")
		&"block_body":
			return await _defense_block(run, &"body")
		&"wrist":
			return await _defense_wrist(run)
	return false

func _defense_deescalate(run: int) -> bool:
	_engage()
	Events.attacker_play.emit(&"shout")
	_say("Stay calm. Put BOTH hands up to de-escalate.",
	true,
	&"hands")
	var q := await _wait_gesture(
		[&"guard_up"],
		guard_timeout,
		run,
		false
	)
	if not _alive(run):
		return false
	if q < 0.0:
		_say("You didn't put your hands up in time.", false, &"missed_hands")
		return false
	_say("Good. Stay calm and keep your hands up.", true, &"success_hands")
	# Let the attacker settle before the next threat.
	if not await _wait(0.7, run):
		return false
	return true

func _defense_block(run: int, mode: StringName) -> bool:
	_engage()
	var clip: StringName
	match mode:
		&"left":
			clip = &"punch_left"
			_say("LEFT punch! Block with your LEFT hand!", true, &"punch2_left")
		&"right":
			clip = &"punch_right"
			_say("RIGHT punch! Block with your RIGHT hand!", true, &"punch2_right")
		&"body":
			clip = &"body_shot"
			_say("BODY SHOT! Cover your stomach!", true, &"punch2_body")
		_:
			return false
	var state := {"impact": false}
	var cb := func(_kind: StringName) -> void:
		state["impact"] = true
	Events.attacker_attack_impact.connect(cb)
	Events.attacker_play.emit(clip)
	var impact_time := _impact_time(clip)
	var t := 0.0
	var last_block := -10.0
	while not state["impact"] and t < impact_time + 0.5 and _alive(run):
		await get_tree().process_frame
		t += get_process_delta_time()
		if _block_pose(mode):
			last_block = t
	Events.attacker_attack_impact.disconnect(cb)
	if not _alive(run):
		return false
	var blocked := (t - last_block) <= 0.5
	if blocked:
		_say("Blocked!", true, &"success_blocked")
		var where := _cam().global_position - _cam().global_basis.z * 0.4
		if _block_hand:
			where = _block_hand.global_position
		Events.attack_blocked.emit(where)
		return true
	Events.player_hit.emit()
	_say("You got hit! Defense failed.", false, &"missed_blocked")
	return false

func _defense_wrist(run: int) -> bool:
	_engage()
	_say("He's grabbing your wrist! Pull it free!", true, &"wrist")
	Events.attacker_play.emit(&"grab_wrist")
	var q := await _wait_gesture(
		[&"wrist_escape"],
		escape_timeout,
		run,
		false
	)
	if not _alive(run):
		return false
	if q < 0.0:
		_say("You didn't escape the wrist grab.", false, &"missed_wrist")
		return false
	Events.attacker_play.emit(&"step_back")
	_say("Free! Good escape.", true, &"success_wrist")
	return true

func _free_points(zone: StringName, speed: float) -> int:
	var base: int = ZONE_BASE.get(zone, OTHER_BASE)
	var f := clampf(inverse_lerp(1.5, 5.0, speed), 0.0, 1.0)
	return roundi(base * (0.5 + 1.5 * f))

# One punch can touch overlapping zones (e.g. body + solar plexus), so wait a moment and score the best one.
func _on_free_hit(zone: StringName, speed: float) -> void:
	if not _active or _fp_run != _run:
		return
	var pts := _free_points(zone, speed)
	if pts > _fp_best_pts:
		_fp_best_pts = pts
		_fp_best_zone = zone
	if _fp_pending:
		return
	_fp_pending = true
	var run := _run
	await get_tree().create_timer(0.08).timeout
	_fp_pending = false
	if not _active or run != _run:
		return
	_fp_score += _fp_best_pts
	var label: String = ZONE_LABEL.get(_fp_best_zone, String(_fp_best_zone))
	_say("%s +%d    Score: %d" % [label, _fp_best_pts, _fp_score], ZONE_BASE.has(_fp_best_zone) and _fp_best_pts >= 50)
	_fp_best_pts = 0

func _do_step(step: StringName, run: int) -> float:
	match step:
		&"approach": return await _step_approach(run)
		&"guard": return await _step_guard(run)
		&"retreat": return await _step_retreat(run)
		&"punch_left": return await _step_punch(run, &"left")
		&"punch_right": return await _step_punch(run, &"right")
		&"punch_body": return await _step_punch(run, &"body")
		&"wrist": return await _step_wrist(run)
		&"strike": return await _step_strike(run)
		&"target": return await _step_target(run)
	return -1.0

# ---------- helpers ----------

func _wait(sec: float, run: int) -> bool:
	await get_tree().create_timer(sec).timeout
	return _alive(run)

func _cam() -> Camera3D:
	return get_viewport().get_camera_3d()

func _flat(n: Node3D) -> Vector2:
	return Vector2(n.global_position.x, n.global_position.z)

func _attacker() -> Node:
	return get_tree().get_first_node_in_group("attacker")

func _impact_time(clip: StringName) -> float:
	var a := _attacker()
	if a and a.has_method("get_impact_delay"):
		return a.get_impact_delay(clip)
	return 1.0

func _engage() -> void:
	var a := _attacker()
	if a and a.has_method("snap_to") and absf(a.position.z - engage_z) > 0.25:
		a.snap_to(engage_z)

func _hand_nodes() -> Array:
	if _hands.is_empty():
		for n in ["LeftHand", "RightHand"]:
			var h := get_tree().root.find_child(n, true, false)
			if h:
				_hands.append(h)
	return _hands

func _block_pose(mode: StringName) -> bool:
	if Input.is_key_pressed(debug_key_block):
		_block_hand = null
		return true
	var cam := _cam()
	if cam == null:
		return false
	for h in _hand_nodes():
		if mode == &"left" and h.name != "LeftHand":
			continue
		if mode == &"right" and h.name != "RightHand":
			continue
		var d: Vector3 = h.global_position - cam.global_position
		if mode == &"body":
			# hand lowered in front of the chest/stomach
			if Vector2(d.x, d.z).length() < 0.5 and d.y < -0.3 and d.y > -0.9:
				_block_hand = h
				return true
		elif d.length() < block_radius and d.y > -0.35:
			_block_hand = h
			return true
	return false

# Returns the gesture quality, or -1.0 on timeout.
func _wait_gesture(names: Array, timeout: float, run: int, show_countdown := true) -> float:
	var state := {"hit": false, "q": 0.0}
	var cb := func(g: StringName, q: float) -> void:
		if g in names and not state["hit"]:
			state["hit"] = true
			state["q"] = q
	Events.gesture_detected.connect(cb)
	if show_countdown:
		Events.countdown.emit(timeout)
	var t := 0.0
	while not state["hit"] and t < timeout and _alive(run):
		await get_tree().process_frame
		t += get_process_delta_time()
	Events.gesture_detected.disconnect(cb)
	if show_countdown:
		Events.countdown.emit(0.0)
	return state["q"] if state["hit"] else -1.0

# ---------- steps (each returns a 0..1 score, or -1 for "not scored") ----------

func _step_approach(run: int) -> float:
	Events.attacker_reset.emit()
	await get_tree().process_frame
	_say("The bad boy is walking toward you...", true, &"walking_toward")
	Events.attacker_play.emit(&"approach")
	if await _wait(approach_time, run):
		Events.attacker_play.emit(&"idle")
	return -1.0

func _step_guard(run: int) -> float:
	_engage()
	Events.attacker_play.emit(&"shout")
	_say("He's getting aggressive! Keep your hands up and stay calm.", 
	true,
	&"handsup")
	var q := await _wait_gesture([&"guard_up", &"stay_back"], guard_timeout, run)
	if not _alive(run):
		return 0.0
	if q < 0.0:
		_say("Too slow - raise both hands in front of you", false, &"missed_handsup")
		return 0.0
	_say("He's hesitating", true, &"success_handsup")
	return 1.0

func _step_retreat(run: int) -> float:
	var cam := _cam()
	var start := _flat(cam)
	_say("Now back away to safety and keep your hands up!", true, &"backaway")
	Events.countdown.emit(retreat_timeout)
	var t := 0.0
	var done := false
	while t < retreat_timeout and _alive(run) and not done:
		await get_tree().process_frame
		t += get_process_delta_time()
		done = _flat(_cam()).distance_to(start) >= retreat_distance or Input.is_key_pressed(debug_key_retreat)
	Events.countdown.emit(0.0)
	if not _alive(run):
		return 0.0
	if done:
		Events.attacker_play.emit(&"walk_away")
		_say("Safe distance - the bad boy backs off", true, &"success_backaway")
		return 1.0
	_say("You didn't create distance - move away", false, &"missed_backaway")
	return 0.0

func _step_punch(run: int, mode: StringName) -> float:
	_engage()
	_say(PUNCH_TEXT[mode], true, PUNCH_VOICE[mode])
	var state := {"impact": false}
	var cb := func(_kind: StringName) -> void:
		state["impact"] = true
	Events.attacker_attack_impact.connect(cb)
	Events.attacker_play.emit(PUNCH_CLIPS[mode])
	Events.countdown.emit(_impact_time(PUNCH_CLIPS[mode]))
	var t := 0.0
	var last_block := -10.0
	while not state["impact"] and t < 8.0 and _alive(run):
		await get_tree().process_frame
		t += get_process_delta_time()
		if _block_pose(mode):
			last_block = t
	Events.attacker_attack_impact.disconnect(cb)
	Events.countdown.emit(0.0)
	if not _alive(run):
		return 0.0
	var blocked := (t - last_block) <= 0.5
	if blocked:
		_say("Blocked!", true, &"success_blocked")
		var cam := _cam()
		var where := cam.global_position - cam.global_basis.z * 0.4
		if _block_hand:
			where = _block_hand.global_position
		Events.attack_blocked.emit(where)
	else:
		var hint := {&"left": "LEFT punch! Block with your LEFT hand!", &"right": "RIGHT punch! Block with your RIGHT hand!", &"body": "BODY SHOT! Cover your stomach!"}
		var hint_voice := {&"left": &"punch2_left",&"right": &"punch2_right",&"body": &"punch2_body"}
		Events.player_hit.emit()
		_say(hint[mode], false, hint_voice[mode])
	if not await _wait(1.0, run):
		return 0.0
	return 1.0 if blocked else 0.0

func _step_wrist(run: int) -> float:
	_engage()
	_say("He's grabbing your wrist! Pull it free!", true, &"wrist")
	Events.attacker_play.emit(&"grab_wrist")
	var q := await _wait_gesture([&"wrist_escape"], escape_timeout, run)
	if not _alive(run):
		return 0.0
	if q < 0.0:
		_say("Still caught, pull harder", false, &"missed_wrist")
		return 0.0
	Events.attacker_play.emit(&"step_back")
	_say("Free! Good escape.", true, &"success_wrist")
	return clampf(q, 0.0, 1.0)

func _step_strike(run: int) -> float:
	_say("Now strike back!", true, &"strike")
	var q := await _wait_gesture([&"palm_strike"], strike_timeout, run)
	if not _alive(run):
		return 0.0
	if q < 0.0:
		_say("No strike landed", false, &"missed_strike")
		return 0.0
	_say("Strike landed", true, &"success_strike")
	return 0.5 + 0.5 * clampf(inverse_lerp(1.5, 4.0, q), 0.0, 1.0)

func _step_target(run: int) -> float:
	_engage()
	var zone: StringName = TARGETS[_target_i % TARGETS.size()]
	_target_i += 1
	var marker := _add_marker(zone)
	var target_voice := {
		&"nose": &"target_nose",
		&"solar": &"target_solar",
		&"groin": &"target_groin",
	}
	_say(TARGET_TEXT[zone], true, target_voice[zone])
	var state := {"hit": false, "strength": 0.0}
	var cb := func(z: StringName, strength: float) -> void:
		if state["hit"]:
			return
		if z == zone:
			state["hit"] = true
			state["strength"] = strength
		elif z in TARGETS:
			_say("Missed the target - hit the orange marker", false, &"wrong_target")
	Events.attacker_zone_hit.connect(cb)
	Events.countdown.emit(target_timeout)
	var t := 0.0
	while not state["hit"] and t < target_timeout and _alive(run):
		await get_tree().process_frame
		t += get_process_delta_time()
	Events.attacker_zone_hit.disconnect(cb)
	Events.countdown.emit(0.0)
	if is_instance_valid(marker):
		marker.queue_free()
	if not _alive(run):
		return 0.0
	if not state["hit"]:
		_say("Missed the target", false, &"wrong_target")
		return 0.0
	_say("Hit!", true, &"hit")
	return 0.5 + 0.5 * clampf(inverse_lerp(1.5, 4.0, state["strength"]), 0.0, 1.0)

func _start_expert_free_play() -> void:
	_run += 1
	var run := _run
	_active = true
	_expert_run = run
	_expert_score = 0
	Events.countdown.emit(0.0)
	Events.defensive_timer.emit(-1.0)
	Events.attacker_reset.emit()
	await get_tree().process_frame
	if not _alive(run):
		return
	_engage()
	_say(
		"Expert mode! Attack and defend. Keep going until you fail a defense.",
		true,
		&"freeplay_defensive"
	)
	var last_was_defense := false
	while _alive(run):
		var do_defense := false
		# Never give two defensive challenges in a row.
		if last_was_defense:
			do_defense = false
		else:
			# Roughly 45% defensive / 55% offensive.
			do_defense = randf() < 0.45
		if do_defense:
			last_was_defense = true
			var defense := _random_defense(&"")
			var success := await _do_defensive_step(
				defense,
				run
			)
			if not _alive(run):
				return
			if not success:
				await _expert_finish(run)
				return
		else:
			last_was_defense = false
			var zone: StringName = TARGETS[
				randi() % TARGETS.size()
			]
			var success := await _expert_offensive_target(
				zone,
				run
			)
			if not _alive(run):
				return
			# Missing an offensive target does NOT end Expert mode.
			if not success:
				await _wait(0.5, run)
				continue
		if not await _wait(0.5, run):
			return

func _expert_offensive_target(
	zone: StringName,
	run: int
) -> bool:
	_engage()
	var marker := _add_marker(zone)
	var target_voice := {
		&"nose": &"target_nose",
		&"solar": &"target_solar",
		&"groin": &"target_groin",
	}
	_say(
		TARGET_TEXT[zone],
		true,
		target_voice[zone]
	)
	var state := {
		"hit": false,
		"strength": 0.0
	}
	var cb := func(
		z: StringName,
		strength: float
	) -> void:
		if state["hit"]:
			return
		if z == zone:
			state["hit"] = true
			state["strength"] = strength
		elif z in TARGETS:
			_say(
				"Missed the target - hit the orange marker",
				false,
				&"wrong_target"
			)
	Events.attacker_zone_hit.connect(cb)
	var t := 0.0
	while (
		not state["hit"]
		and t < target_timeout
		and _alive(run)
	):
		await get_tree().process_frame
		t += get_process_delta_time()
	Events.attacker_zone_hit.disconnect(cb)
	if is_instance_valid(marker):
		marker.queue_free()
	if not _alive(run):
		return false
	if not state["hit"]:
		_say(
			"Missed!",
			false,
			&"wrong_target"
		)
		return false
	var pts := _free_points(
		zone,
		state["strength"]
	)
	_expert_score += pts
	_say(
		"%s +%d    Score: %d"
		% [
			ZONE_LABEL.get(zone, String(zone)),
			pts,
			_expert_score
		],
		true,
		&"hit"
	)
	return true

func _expert_finish(run: int) -> void:
	if run != _run:
		return
	Events.countdown.emit(0.0)
	Events.defensive_timer.emit(-1.0)
	_say(
		"Defense failed! Expert score: %d"
		% _expert_score,
		false
	)
	print(
		"EXPERT FREE PLAY SCORE: ",
		_expert_score
	)
	Events.expert_free_play_score.emit(
		_expert_score
	)
	_active = false
	Events.lesson_completed.emit(
		&"expert_free_play",
		float(_expert_score)
	)
	await get_tree().create_timer(2.0).timeout
	if run == _run:
		Events.attacker_reset.emit()

func _add_marker(zone: StringName) -> Node3D:
	var a := _attacker()
	if a == null:
		return null
	var area := a.find_child(String(zone).capitalize(), true, false) as Area3D
	if area == null:
		return null
	var mesh: Mesh = null
	for c in area.get_children():
		if c is CollisionShape3D:
			if c.shape is SphereShape3D:
				var s := SphereMesh.new()
				s.radius = c.shape.radius
				s.height = c.shape.radius * 2.0
				mesh = s
			elif c.shape is BoxShape3D:
				var b := BoxMesh.new()
				b.size = c.shape.size
				mesh = b
	if mesh == null:
		return null
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.5, 0.0, 0.45)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mi := MeshInstance3D.new()
	mi.name = "TargetMarker"
	mi.mesh = mesh
	mi.material_override = m
	area.add_child(mi)
	var tween = mi.create_tween()
	tween.set_loops()
	tween.tween_property(mi, "scale", Vector3(1.25, 1.25, 1.25), 0.4)
	tween.tween_property(mi, "scale", Vector3(1, 1, 1), 0.4)
	return mi
