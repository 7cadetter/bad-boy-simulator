extends Node3D
# Home menu: floating panels you touch with a hand (or press 1-6 on desktop).
# Selecting one emits Events.scenario_selected(id) and Events.lesson_started(id).

# ready=false shows "coming soon" until that scenario's controller exists.
@export var scenarios: Array[Dictionary] = [
	{"id": &"guard_retreat", "title": "Guard &\nRetreat", "ready": true},
	{"id": &"block_punch", "title": "Block a\nPunch", "ready": true},
	{"id": &"wrist_grab", "title": "Wrist\nGrab", "ready": true},
	{"id": &"weak_points", "title": "Weak\nPoints", "ready": true},
	{"id": &"final_scenario", "title": "Final\nScenario", "ready": true},
	{"id": &"free_play", "title": "OFFENSIVE", "ready": true, "row": 1, "color": Color(0.75, 0.2, 0.15)},
	{"id": &"defensive_free_play", "title": "DEFENSIVE", "ready": true, "row": 1, "color": Color(0.75, 0.2, 0.15)},
	{"id": &"expert_free_play", "title": "EXPERT", "ready": true, "row": 1, "color": Color(0.75, 0.2, 0.15)},
]

# Shown on an instruction screen before each scenario starts. Edit the text here.
const INSTRUCTIONS := {
	&"guard_retreat": {
		"title": "Guard & Retreat",
		"summary": "A man is walking toward you and shouting. Your goal is to stay calm and get away safely.",
		"body": "1. Raise both hands in front of you, palms out, at chest height.\n\n2. Hold that guard while he shouts - it shows you are not a target.\n\n3. Keep your hands up and step back, away from him.",
	},

	&"block_punch": {
		"title": "Block a Punch",
		"summary": "He is going to throw punches. Keep yourself protected and react to each attack.",
		"body": "1. First punch: block with your LEFT hand.\n\n2. Second punch: block with your RIGHT hand.\n\n3. Body shot: drop a hand down to cover your stomach.\n\nTime is slowed down so you can react.",
	},

	&"wrist_grab": {
		"title": "Wrist Grab",
		"summary": "He is going to grab your left wrist. Stay calm, break free, and get away.",
		"body": "1. Twist your wrist and pull it free.\n\n2. Strike back with your palm.\n\nYour goal is to break his grip, then get away.",
	},

	&"weak_points": {
		"title": "Weak Points",
		"summary": "Some parts of the body are more vulnerable than others. Learn to identify them.",
		"body": "1. The nose.\n\n2. The solar plexus - just below the breastbone.\n\n3. The groin.\n\nHit each orange marker with a palm strike.",
	},

	&"free_play": {
		"title": "Free Play",
		"summary": "Practice your skills freely and see how high you can score.",
		"body": "1. Weak spots score the most: nose, solar plexus and groin.\n\n2. The head and body score less.\n\n3. The faster your strike, the more points you get.",
	},
	
	&"defensive_free_play": {
		"title": "Defensive Free Play",
		"summary": "De-escalate, protect yourself, and escape. Keep defending until you miss. Your timer counts up from zero.",
		"body": "1. Raise both hands when the attacker approaches.\n\n2. Block the incoming punch with the correct hand.\n\n3. Cover the body when attacked.\n\n4. If your wrist is grabbed, escape the grip.",
	},

	&"final_scenario": {
		"title": "Final Scenario",
		"summary": "Put everything you've learned together and respond to the situation without hints.",
		"body": "1. Raise your guard when he approaches.\n\n2. Block his punch.\n\n3. Break the wrist grab and strike back.\n\n4. Retreat to safety.",
	},
}

var _completed_scenarios: Dictionary = {}

const PROGRESS_FILE := "user://progress.cfg"

var _scenario_best: Dictionary = {}
var _offensive_high_score := 0
var _defensive_best_time := 0.0
var _expert_high_score := 0

@export var panel_size := Vector3(0.36, 0.22, 0.04)
@export var spacing := 0.38
@export var menu_height := 1.4
@export var menu_distance := 1.1
@export var reopen_delay := 2.5
@export var reopen_key := KEY_M

var _active := true
var _cooldown := false
var _panels := {}   # id -> MeshInstance3D

var _intro_active := true
var _intro_nodes: Array[Node] = []
var _intro_menu_area: Area3D = null

var _button_locked := false

var _instr_id: StringName = &""
var _instr_nodes: Array[Node] = []

var _brief_id: StringName = &""
var _brief_nodes: Array[Node] = []

var _progress_nodes: Array[Node] = []
var _progress_active := false
var _progress_button_nodes: Array[Node] = []

@export var menu_music: AudioStream
@export var gameplay_music: AudioStream
@export var epic_music: AudioStream   # final scenario and extreme free play
@export var music_fade_time := 0.5
const TEXT_SCALE := 0.85   # all menu text size (1.0 = original)

@onready var music_player: AudioStreamPlayer = $"../BackgroundMusic"

func _ready() -> void:
	_load_progress()
	play_menu_music()
	_build()
	_show_intro()
	Events.lesson_completed.connect(_on_lesson_completed)
	Events.lesson_started.connect(_on_any_lesson_started)
	Events.lesson_cancelled.connect(_close_exit_button)
	Events.lesson_completed.connect(func(_id, _score): _close_exit_button())
	Events.free_play_score.connect(_on_free_play_score)
	Events.defensive_finished.connect(_on_defensive_finished)
	Events.expert_free_play_score.connect(
		_on_expert_free_play_score
	)

func _build() -> void:
	_add_label(
		"BAD BOY SIMULATOR",
		Vector3(0, menu_height + 0.45, -menu_distance),
		0.004,
		Color.WHITE
	)
	_add_label(
		"Touch a Scenario",
		Vector3(0, menu_height + 0.25, -menu_distance),
		0.0016,
		Color(0.8, 0.8, 0.8)
	)
	_add_label(
		"Free Play Mode",
		Vector3(0, menu_height - 0.25, -menu_distance),
		0.0016,
		Color(0.8, 0.8, 0.8)
	)
	# Count how many buttons are on each row.
	var n_top := 0
	var n_bottom := 0
	for s in scenarios:
		if s.get("row", 0) == 0:
			n_top += 1
		else:
			n_bottom += 1
	var top_i := 0
	var bottom_i := 0
	for s in scenarios:
		var row: int = s.get("row", 0)
		var x: float
		var y: float
		if row == 0:
			x = (
				top_i
				- (n_top - 1) / 2.0
			) * spacing
			y = menu_height
			top_i += 1
		else:
			x = (
				bottom_i
				- (n_bottom - 1) / 2.0
			) * spacing
			y = menu_height - 0.45
			bottom_i += 1
		var pos := Vector3(
			x,
			y,
			-menu_distance
		)
		# Button mesh.
		var mesh := MeshInstance3D.new()
		mesh.name = "ScenarioButton_%s" % String(s["id"])
		var box := BoxMesh.new()
		box.size = panel_size
		mesh.mesh = box
		mesh.material_override = _mat(
			_color_for(s)
		)
		mesh.position = pos
		add_child(mesh)
		_panels[s["id"]] = mesh
		# Button label.
		_add_label(
			s["title"],
			pos + Vector3(
				0,
				0.02,
				panel_size.z / 2 + 0.005
			),
			0.0013,
			Color.WHITE
		)
		# Coming-soon text.
		if not s["ready"]:
			_add_label(
				"coming soon",
				pos + Vector3(
					0,
					-0.07,
					panel_size.z / 2 + 0.005
				),
				0.0009,
				Color(1, 1, 1, 0.7)
			)
		# XR touch area.
		var area := Area3D.new()
		area.name = "ScenarioArea_%s" % String(s["id"])
		var shape := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = panel_size
		shape.shape = bs
		area.add_child(shape)
		area.position = pos
		area.area_entered.connect(
			_on_touched.bind(s["id"])
		)
		add_child(area)
	# Create the progress button separately.
	_create_progress_button()

func play_menu_music() -> void:
	_change_music(menu_music)

func play_gameplay_music() -> void:
	_change_music(gameplay_music)

func play_epic_music() -> void:
	_change_music(epic_music)

func _change_music(new_stream: AudioStream) -> void:
	if new_stream == null:
		return
	if new_stream is AudioStreamMP3:
		new_stream.loop = true
	# Already playing this song
	if music_player.stream == new_stream and music_player.playing:
		return
	# Fade current music out
	var fade_out := create_tween()
	fade_out.tween_property(
		music_player,
		"volume_db",
		-40.0,
		music_fade_time
	)
	await fade_out.finished
	# Change song
	music_player.stream = new_stream
	music_player.volume_db = -40.0
	music_player.play()
	# Fade new music in
	var fade_in := create_tween()
	fade_in.tween_property(
		music_player,
		"volume_db",
		0.0,
		music_fade_time
	)

func _show_intro() -> void:
	_intro_active = true
	_active = false
	# Hide the normal menu elements, but DON'T hide HomeMenu itself.
	for id in _panels:
		_panels[id].visible = false
	# Hide the PROGRESS button completely on the intro screen.
	for n in _progress_button_nodes:
		if is_instance_valid(n):
			if n is Area3D:
				n.monitorable = false
				n.monitoring = false
			else:
				n.visible = false
	for child in get_children():
		if child is Area3D:
			child.monitorable = false
			child.monitoring = false
		elif child is Label3D:
			child.visible = false
	# Hide attacker
	var attacker := get_tree().get_first_node_in_group("attacker")
	if attacker:
		attacker.visible = false
	# Intro title
	var title := _add_intro_label(
		"BAD BOY SIMULATOR",
		Vector3(0, 1.8, -1.1),
		0.004,
		Color.WHITE
	)
	# Desktop instruction
	_intro_nodes.append(title)
	_create_intro_menu_button()

func _add_intro_label(
	text: String,
	pos: Vector3,
	pixel: float,
	c: Color
) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.pixel_size = pixel * TEXT_SCALE
	l.font_size = 64
	l.modulate = c
	l.position = pos
	add_child(l)
	return l

func _try_button_action(action: Callable) -> void:
	if _button_locked:
		return
	_button_locked = true
	action.call()
	# Give the hand time to move away before another button can be pressed.
	await get_tree().create_timer(1.0).timeout
	_button_locked = false

func _create_intro_menu_button() -> void:
	var pos := Vector3(0, 1.1, -1.1)
	# Visual button
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.45, 0.22, 0.06)
	mesh.mesh = box
	mesh.material_override = _mat(Color(0.15, 0.45, 0.85))
	mesh.position = pos
	add_child(mesh)
	_intro_nodes.append(mesh)
	# Button text
	var label := _add_intro_label(
		"MENU",
		pos + Vector3(0, 0, 0.035),
		0.0025,
		Color.WHITE
	)
	_intro_nodes.append(label)
	# XR collision area
	var area := Area3D.new()
	area.name = "IntroMenuButton"
	area.position = pos
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(0.45, 0.22, 0.15)
	shape.shape = box_shape
	area.add_child(shape)
	add_child(area)
	_intro_menu_area = area
	_intro_nodes.append(area)
	# Same hand interaction used by scenario buttons
	area.area_entered.connect(_on_intro_menu_touched)

func _load_progress() -> void:
	var config := ConfigFile.new()
	if config.load(PROGRESS_FILE) != OK:
		return
	for id in [
		&"guard_retreat",
		&"block_punch",
		&"wrist_grab",
		&"weak_points",
		&"final_scenario",
	]:
		var value = config.get_value("scenarios", String(id), 0.0)
		_scenario_best[id] = float(value)
		if float(value) >= 1.0:
			_completed_scenarios[id] = true
	_offensive_high_score = int(
		config.get_value("free_play", "offensive_high_score", 0)
	)
	_defensive_best_time = float(
		config.get_value("free_play", "defensive_best_time", 0.0)
	)
	_expert_high_score = int(
		config.get_value(
			"free_play",
			"expert_high_score",
			0
		)
	)

func _save_progress() -> void:
	var config := ConfigFile.new()
	for id in _scenario_best:
		config.set_value(
			"scenarios",
			String(id),
			_scenario_best[id]
		)
	config.set_value(
		"free_play",
		"offensive_high_score",
		_offensive_high_score
	)
	config.set_value(
		"free_play",
		"defensive_best_time",
		_defensive_best_time
	)
	config.set_value(
		"free_play",
		"expert_high_score",
		_expert_high_score
	)
	var err := config.save(PROGRESS_FILE)
	if err != OK:
		push_warning("Could not save progress: %s" % err)

func _color_for(s: Dictionary) -> Color:
	if s.has("color"):
		return s["color"]
	return Color(0.15, 0.45, 0.85) if s["ready"] else Color(0.3, 0.3, 0.35)

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	return m

func _add_label(text: String, pos: Vector3, pixel: float, c: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.pixel_size = pixel * TEXT_SCALE
	l.font_size = 64
	l.modulate = c
	l.position = pos
	add_child(l)

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	# Intro screen
	if _intro_active:
		if event.keycode == reopen_key:
			_open_menu()
		return
	# Brief screen
	if _brief_id != &"":
		# I = open detailed instructions
		if event.keycode == KEY_I:
			_show_detailed_instructions()
		# Enter / Space = skip instructions and enter scenario
		elif event.keycode == KEY_ENTER or event.keycode == KEY_SPACE:
			_start_from_brief()
		return
	# Instruction screen
	if _instr_id != &"":
		# Enter / Space = start scenario
		if event.keycode == KEY_ENTER or event.keycode == KEY_SPACE:
			_start_from_instructions()
		return
	# Progress screen
	if _progress_active:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_M:
			_close_progress()
		return
		# Normal menu
	if event.keycode == reopen_key:
		Events.lesson_cancelled.emit()
		show_menu()
		return
	# P = Progress
	if event.keycode == KEY_P:
		if _active:
			_show_progress()
		return
	var idx: int = event.keycode - KEY_1
	if _active and idx >= 0 and idx < scenarios.size():
		_select(scenarios[idx]["id"])

func _open_menu() -> void:
	if not _intro_active:
		return
	$SelectSound.play()
	_intro_active = false
	# Remove intro elements
	for node in _intro_nodes:
		if is_instance_valid(node):
			node.queue_free()
	_intro_nodes.clear()
	_intro_menu_area = null
	# Show attacker
	var attacker := get_tree().get_first_node_in_group("attacker")
	if attacker:
		attacker.visible = true
	# Show normal menu
	show_menu()

func _on_touched(area: Area3D, id: StringName) -> void:
	var hand := area.get_parent()
	if hand != null and "velocity" in hand:
		_try_button_action(func(): _select(id))

func _on_intro_menu_touched(area: Area3D) -> void:
	if not _intro_active:
		return
	var hand := area.get_parent()
	if hand != null and "velocity" in hand:
		_open_menu()

func _select(id: StringName) -> void:
	if not _active or _cooldown:
		return
	var s := _find(id)
	if s.is_empty() or not s["ready"]:
		print("MENU: ", id, " is not ready yet")
		_flash(id)
		return
	$SelectSound.play()
	print("MENU: instructions for ", id)
	hide_menu()
	_show_brief(id)

func _create_progress_button() -> void:
	var pos := Vector3(spacing * 2.1, menu_height - 0.45, -menu_distance)
	var mesh := MeshInstance3D.new()
	mesh.name = "ProgressButtonMesh"
	var box := BoxMesh.new()
	box.size = Vector3(0.42, 0.22, 0.04)
	mesh.mesh = box
	mesh.material_override = _mat(Color(0.35, 0.35, 0.45))
	mesh.position = pos
	add_child(mesh)
	_progress_button_nodes.append(mesh)
	var label := Label3D.new()
	label.name = "ProgressButtonLabel"
	label.text = "PROGRESS"
	label.pixel_size = 0.0013 * TEXT_SCALE
	label.font_size = 64
	label.modulate = Color.WHITE
	label.position = pos + Vector3(0, 0.02, panel_size.z / 2 + 0.005)
	add_child(label)
	_progress_button_nodes.append(label)
	var area := Area3D.new()
	area.name = "ProgressButtonArea"
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.42, 0.22, 0.15)
	shape.shape = bs
	area.add_child(shape)
	area.position = pos
	area.area_entered.connect(_on_progress_touched)
	add_child(area)
	_progress_button_nodes.append(area)

func _on_progress_touched(area: Area3D) -> void:
	var hand := area.get_parent()

	if hand != null and "velocity" in hand:
		_try_button_action(_show_progress)

func _show_brief(id: StringName) -> void:
	if not INSTRUCTIONS.has(id):
		_begin(id)
		return
	_brief_id = id
	var info: Dictionary = INSTRUCTIONS[id]
	var c := Vector3(0, 1.5, -menu_distance)
	# Background
	var bg := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.1, 0.9, 0.03)
	bg.mesh = box
	bg.material_override = _mat(Color(0.08, 0.1, 0.16))
	bg.position = c
	add_child(bg)
	_brief_nodes.append(bg)
	# Title
	var title := _add_intro_label(
		info["title"],
		c + Vector3(0, 0.32, 0.03),
		0.003,
		Color.WHITE
	)
	_brief_nodes.append(title)
	# Short description only
	var summary := _add_intro_label(
		info["summary"],
		c + Vector3(0, 0.05, 0.03),
		0.0015,
		Color(0.9, 0.9, 0.9)
	)
	summary.font_size = 44
	summary.width = 700.0
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_brief_nodes.append(summary)
	# INSTRUCTIONS button
	var ipos := c + Vector3(-0.25, -0.3, 0.03)
	var ibtn := MeshInstance3D.new()
	var ibox := BoxMesh.new()
	ibox.size = Vector3(0.4, 0.14, 0.05)
	ibtn.mesh = ibox
	ibtn.material_override = _mat(Color(0.15, 0.45, 0.85))
	ibtn.position = ipos
	add_child(ibtn)
	_brief_nodes.append(ibtn)
	var ilabel := _add_intro_label(
		"INSTRUCTIONS",
		ipos + Vector3(0, 0, 0.03),
		0.0014,
		Color.WHITE
	)
	_brief_nodes.append(ilabel)
	var iarea := Area3D.new()
	var ishape := CollisionShape3D.new()
	var ibs := BoxShape3D.new()
	ibs.size = Vector3(0.4, 0.14, 0.15)
	ishape.shape = ibs
	iarea.add_child(ishape)
	iarea.position = ipos
	iarea.area_entered.connect(_on_instructions_touched)
	add_child(iarea)
	_brief_nodes.append(iarea)
	# ENTER / START button
	var epos := c + Vector3(0.25, -0.3, 0.03)
	var ebtn := MeshInstance3D.new()
	var ebox := BoxMesh.new()
	ebox.size = Vector3(0.4, 0.14, 0.05)
	ebtn.mesh = ebox
	ebtn.material_override = _mat(Color(0.15, 0.6, 0.3))
	ebtn.position = epos
	add_child(ebtn)
	_brief_nodes.append(ebtn)
	var elabel := _add_intro_label(
		"ENTER",
		epos + Vector3(0, 0, 0.03),
		0.0018,
		Color.WHITE
	)
	_brief_nodes.append(elabel)
	var earea := Area3D.new()
	var eshape := CollisionShape3D.new()
	var ebs := BoxShape3D.new()
	ebs.size = Vector3(0.4, 0.14, 0.15)
	eshape.shape = ebs
	earea.add_child(eshape)
	earea.position = epos
	earea.area_entered.connect(_on_brief_enter_touched)
	add_child(earea)
	_brief_nodes.append(earea)

func _on_instructions_touched(area: Area3D) -> void:
	var hand := area.get_parent()
	if hand != null and "velocity" in hand:
		_try_button_action(_show_detailed_instructions)

func _on_brief_enter_touched(area: Area3D) -> void:
	var hand := area.get_parent()
	if hand != null and "velocity" in hand:
		_try_button_action(_start_from_brief)

func _show_detailed_instructions() -> void:
	if _brief_id == &"":
		return
	var id := _brief_id
	_close_brief()
	_show_instructions(id)

func _start_from_brief() -> void:
	if _brief_id == &"":
		return
	$SelectSound.play()
	var id := _brief_id
	_close_brief()
	_begin(id)

func _close_brief() -> void:
	_brief_id = &""
	for n in _brief_nodes:
		if is_instance_valid(n):
			n.queue_free()
	_brief_nodes.clear()

func _show_instructions(id: StringName) -> void:
	if not INSTRUCTIONS.has(id):
		_begin(id)
		return
	_instr_id = id
	var info: Dictionary = INSTRUCTIONS[id]
	var c := Vector3(0, 1.5, -menu_distance)
	var bg := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.1, 1.0, 0.03)
	bg.mesh = box
	bg.material_override = _mat(Color(0.08, 0.1, 0.16))
	bg.position = c
	add_child(bg)
	_instr_nodes.append(bg)
	_instr_nodes.append(_add_intro_label(info["title"], c + Vector3(0, 0.4, 0.03), 0.003, Color.WHITE))
	var body := _add_intro_label(info["body"], c + Vector3(-0.5, 0.28, 0.03), 0.0013, Color(0.9, 0.9, 0.9))
	body.font_size = 44
	body.width = 760.0
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	body.offset = Vector2(0, 0)
	_instr_nodes.append(body)
	var bpos := c + Vector3(0, -0.4, 0.03)
	var btn := MeshInstance3D.new()
	var bbox := BoxMesh.new()
	bbox.size = Vector3(0.4, 0.14, 0.05)
	btn.mesh = bbox
	btn.material_override = _mat(Color(0.15, 0.6, 0.3))
	btn.position = bpos
	add_child(btn)
	_instr_nodes.append(btn)
	_instr_nodes.append(_add_intro_label("START", bpos + Vector3(0, 0, 0.03), 0.0018, Color.WHITE))
	var area := Area3D.new()
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.4, 0.14, 0.15)
	shape.shape = bs
	area.add_child(shape)
	area.position = bpos
	area.area_entered.connect(_on_start_touched)
	add_child(area)
	_instr_nodes.append(area)

func _on_start_touched(area: Area3D) -> void:
	var hand := area.get_parent()
	if hand != null and "velocity" in hand:
		_try_button_action(_start_from_instructions)

func _start_from_instructions() -> void:
	if _instr_id == &"":
		return
	$SelectSound.play()
	var id := _instr_id
	_close_instructions()
	_begin(id)

func _close_instructions() -> void:
	_instr_id = &""
	for n in _instr_nodes:
		if is_instance_valid(n):
			n.queue_free()
	_instr_nodes.clear()

func _begin(id: StringName) -> void:
	print("MENU: starting ", id)
	Events.scenario_selected.emit(id)
	Events.lesson_started.emit(id)

func _find(id: StringName) -> Dictionary:
	for s in scenarios:
		if s["id"] == id:
			return s
	return {}

func _flash(id: StringName) -> void:
	_cooldown = true
	var m: MeshInstance3D = _panels[id]
	m.material_override = _mat(Color(0.8, 0.2, 0.2))
	await get_tree().create_timer(0.4).timeout
	m.material_override = _mat(_color_for(_find(id)))
	_cooldown = false

func hide_menu() -> void:
	_active = false
	for id in _panels:
		_panels[id].visible = false
	for n in _progress_button_nodes:
		if is_instance_valid(n):
			if n is Area3D:
				n.monitorable = false
				n.monitoring = false
			else:
				n.visible = false
	for c in get_children():
		if c is Area3D and c != _intro_menu_area:
			c.monitorable = false
			c.monitoring = false
		if c is Label3D and c not in _intro_nodes:
			c.visible = false

func show_menu() -> void:
	_active = true
	_progress_active = false
	for id in _panels:
		_panels[id].visible = true
		if _completed_scenarios.has(id):
			_panels[id].material_override = _mat(Color(0.102, 0.541, 0.251, 1.0))
		else:
			_panels[id].material_override = _mat(_color_for(_find(id)))
	for n in _progress_button_nodes:
		if is_instance_valid(n):
			if n is Area3D:
				n.monitorable = true
				n.monitoring = true
			else:
				n.visible = true
	for c in get_children():
		if c is Area3D and c != _intro_menu_area:
			c.monitorable = true
			c.monitoring = true
		if c is Label3D and c not in _intro_nodes:
			c.visible = true

func _show_progress() -> void:
	_progress_active = true
	_active = false
	for id in _panels:
		_panels[id].visible = false
	for n in _progress_button_nodes:
		if is_instance_valid(n):
			if n is Area3D:
				n.monitorable = false
				n.monitoring = false
			else:
				n.visible = false
	for child in get_children():
		if child is Area3D:
			child.monitoring = false
			child.monitorable = false
		elif child is Label3D:
			child.visible = false
	var c := Vector3(0, 1.5, -menu_distance)
	var bg := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.25, 1.25, 0.03)
	bg.mesh = box
	bg.material_override = _mat(Color(0.08, 0.1, 0.16))
	bg.position = c
	add_child(bg)
	_progress_nodes.append(bg)
	var title := _add_intro_label(
		"PROGRESS",
		c + Vector3(0, 0.48, 0.03),
		0.003,
		Color.WHITE
	)
	_progress_nodes.append(title)
	var text := ""
	text += "SCENARIOS\n\n"
	var scenario_names := {
		&"guard_retreat": "Guard & Retreat",
		&"block_punch": "Block a Punch",
		&"wrist_grab": "Wrist Grab",
		&"weak_points": "Weak Points",
		&"final_scenario": "Final Scenario",
	}
	for id in scenario_names:
		var best: float = float(_scenario_best.get(id, 0.0))
		var percent := roundi(best * 100.0)
		text += "%-20s %3d%%\n" % [
			scenario_names[id],
			percent
		]
	text += "\nFREE PLAY\n\n"
	text += "Offensive High Score: %d\n" % _offensive_high_score
	text += "Defensive Best: %.1f sec\n" % _defensive_best_time
	text += "EXPERT HIGH SCORE: %d" % _expert_high_score
	var stats := _add_intro_label(
		text,
		c + Vector3(-0.5, 0.35, 0.03),
		0.0014,
		Color(0.9, 0.9, 0.9)
	)
	stats.font_size = 40
	stats.width = 850.0
	stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	stats.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_progress_nodes.append(stats)
	# Back button
	var bpos := c + Vector3(0, -0.5, 0.03)
	var btn := MeshInstance3D.new()
	var bbox := BoxMesh.new()
	bbox.size = Vector3(0.4, 0.14, 0.05)
	btn.mesh = bbox
	btn.material_override = _mat(Color(0.15, 0.45, 0.85))
	btn.position = bpos
	add_child(btn)
	_progress_nodes.append(btn)
	var label := _add_intro_label(
		"BACK",
		bpos + Vector3(0, 0, 0.03),
		0.0018,
		Color.WHITE
	)
	_progress_nodes.append(label)
	var area := Area3D.new()
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.4, 0.14, 0.15)
	shape.shape = bs
	area.add_child(shape)
	area.position = bpos
	area.area_entered.connect(_on_progress_back_touched)
	add_child(area)
	_progress_nodes.append(area)

func _close_progress() -> void:
	_progress_active = false
	for n in _progress_nodes:
		if is_instance_valid(n):
			n.queue_free()
	_progress_nodes.clear()
	show_menu()

func _on_progress_back_touched(area: Area3D) -> void:
	var hand := area.get_parent()

	if hand != null and "velocity" in hand:
		_try_button_action(_close_progress)

func _set_scenario_completed(id: StringName) -> void:
	if not _panels.has(id):
		return
	var panel: MeshInstance3D = _panels[id]
	panel.material_override = _mat(Color(0.1, 0.75, 0.25))

func _on_lesson_completed(
	id: StringName,
	score: float
) -> void:
	if id == &"free_play":
		await get_tree().create_timer(
			reopen_delay
		).timeout
		play_menu_music()
		show_menu()
		return
	if id == &"defensive_free_play":
		await get_tree().create_timer(
			reopen_delay
		).timeout
		play_menu_music()
		show_menu()
		return
	if id == &"expert_free_play":
		await get_tree().create_timer(
			reopen_delay
		).timeout
		play_menu_music()
		show_menu()
		return
	var old_best: float = float(
		_scenario_best.get(id, 0.0)
	)
	if score > old_best:
		_scenario_best[id] = score
		_save_progress()
	if score >= 1.0:
		_completed_scenarios[id] = true
		_set_scenario_completed(id)
	await get_tree().create_timer(
		reopen_delay
	).timeout
	play_menu_music()
	show_menu()

func _on_any_lesson_started(id: StringName) -> void:
	_close_exit_button()
	if id == &"final_scenario" or id == &"expert_free_play":
		play_epic_music()
	else:
		play_gameplay_music()
	if _active:
		hide_menu()
	if id == &"defensive_free_play" or id == &"expert_free_play":
		_show_exit_button()

# ---------- exit button (defensive + expert free play never end on their own) ----------

const EXIT_HOLD_TIME := 0.8   # seconds a hand must stay on the button

var _exit_nodes: Array[Node] = []
var _exit_area: Area3D = null
var _exit_label: Label3D = null
var _exit_hold := 0.0

func _show_exit_button() -> void:
	var pos := Vector3(0.6, 0.95, -0.7)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.24, 0.12, 0.03)
	mesh.mesh = box
	mesh.material_override = _mat(Color(0.85, 0.15, 0.15))
	mesh.position = pos
	add_child(mesh)
	_exit_nodes.append(mesh)
	_exit_label = _add_intro_label("EXIT", pos + Vector3(0, 0, 0.025), 0.0018, Color.WHITE)
	_exit_nodes.append(_exit_label)
	var area := Area3D.new()
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.24, 0.12, 0.1)
	shape.shape = bs
	area.add_child(shape)
	area.position = pos
	add_child(area)
	_exit_nodes.append(area)
	_exit_area = area
	_exit_hold = 0.0

func _close_exit_button() -> void:
	for n in _exit_nodes:
		if is_instance_valid(n):
			n.queue_free()
	_exit_nodes.clear()
	_exit_area = null
	_exit_label = null
	_exit_hold = 0.0

func _process(delta: float) -> void:
	if _exit_area == null:
		return
	var touching := false
	for a in _exit_area.get_overlapping_areas():
		var hand := a.get_parent()
		if hand != null and "velocity" in hand:
			touching = true
			break
	if touching:
		_exit_hold += delta
		_exit_label.text = "EXIT %d%%" % roundi(minf(_exit_hold / EXIT_HOLD_TIME, 1.0) * 100.0)
		if _exit_hold >= EXIT_HOLD_TIME:
			_exit_to_menu()
	else:
		_exit_hold = 0.0
		_exit_label.text = "EXIT"

func _exit_to_menu() -> void:
	Events.lesson_cancelled.emit()
	play_menu_music()
	show_menu()

func _on_free_play_score(score: int) -> void:
	if score > _offensive_high_score:
		_offensive_high_score = score
		_save_progress()

func _on_defensive_finished(seconds: float) -> void:
	if seconds > _defensive_best_time:
		_defensive_best_time = seconds
		_save_progress()

func _on_expert_free_play_score(score: int) -> void:
	if score > _expert_high_score:
		_expert_high_score = score
		_save_progress()
