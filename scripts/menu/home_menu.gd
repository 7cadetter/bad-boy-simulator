extends Node3D
# Home menu: floating panels you touch with a hand (or press 1-5 on desktop).
# Selecting one emits Events.scenario_selected(id) and Events.lesson_started(id).

# ready=false shows "coming soon" until that scenario's controller exists.
@export var scenarios: Array[Dictionary] = [
	{"id": &"guard_retreat", "title": "Guard &\nRetreat", "ready": true},
	{"id": &"block_punch", "title": "Block a\nPunch", "ready": true},
	{"id": &"wrist_grab", "title": "Wrist\nGrab", "ready": true},
	{"id": &"weak_points", "title": "Weak\nPoints", "ready": true},
	{"id": &"final_scenario", "title": "Final\nScenario", "ready": true},
]
@export var panel_size := Vector3(0.33, 0.22, 0.04)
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

func _ready() -> void:
	_build()
	_show_intro()
	Events.lesson_completed.connect(_on_lesson_completed)
	Events.lesson_started.connect(_on_any_lesson_started)

func _build() -> void:
	_add_label("BAD BOY SIMULATOR", Vector3(0, menu_height + 0.45, -menu_distance), 0.004, Color.WHITE)
	_add_label("Touch a scenario  (desktop: press 1-5, M = menu)", Vector3(0, menu_height + 0.32, -menu_distance), 0.0016, Color(0.8, 0.8, 0.8))
	var n := scenarios.size()
	for i in n:
		var s: Dictionary = scenarios[i]
		var x := (i - (n - 1) / 2.0) * spacing
		var pos := Vector3(x, menu_height, -menu_distance)

		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = panel_size
		mesh.mesh = box
		mesh.material_override = _mat(_color_for(s))
		mesh.position = pos
		add_child(mesh)
		_panels[s["id"]] = mesh

		_add_label("%d\n%s" % [i + 1, s["title"]], pos + Vector3(0, 0.02, panel_size.z / 2 + 0.005), 0.0013, Color.WHITE)
		if not s["ready"]:
			_add_label("coming soon", pos + Vector3(0, -0.07, panel_size.z / 2 + 0.005), 0.0009, Color(1, 1, 1, 0.7))

		var area := Area3D.new()
		var shape := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = panel_size
		shape.shape = bs
		area.add_child(shape)
		area.position = pos
		area.area_entered.connect(_on_touched.bind(s["id"]))
		add_child(area)

func _show_intro() -> void:
	_intro_active = true
	_active = false
	# Hide the normal menu elements, but DON'T hide HomeMenu itself.
	for id in _panels:
		_panels[id].visible = false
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
	var instruction := _add_intro_label(
		"Press M on desktop",
		Vector3(0, 1.5, -1.1),
		0.0018,
		Color(0.8, 0.8, 0.8)
	)
	_intro_nodes.append(title)
	_intro_nodes.append(instruction)
	_create_intro_menu_button()


func _add_intro_label(
	text: String,
	pos: Vector3,
	pixel: float,
	c: Color
) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.pixel_size = pixel
	l.font_size = 64
	l.modulate = c
	l.position = pos
	add_child(l)
	return l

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
	# Same hand interaction used by your scenario buttons
	area.area_entered.connect(_on_intro_menu_touched)

func _color_for(s: Dictionary) -> Color:
	return Color(0.15, 0.45, 0.85) if s["ready"] else Color(0.3, 0.3, 0.35)

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	return m

func _add_label(text: String, pos: Vector3, pixel: float, c: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.pixel_size = pixel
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
	# Normal menu
	if event.keycode == reopen_key:
		show_menu()
		return
	var idx: int = event.keycode - KEY_1
	if _active and idx >= 0 and idx < scenarios.size():
		_select(scenarios[idx]["id"])

func _open_menu() -> void:
	if not _intro_active:
		return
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
		_select(id)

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
	print("MENU: starting ", id)
	hide_menu()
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
	for c in get_children():
		if c is Area3D and c != _intro_menu_area:
			c.monitorable = false
			c.monitoring = false
		if c is Label3D and c not in _intro_nodes:
			c.visible = false


func show_menu() -> void:
	_active = true
	for id in _panels:
		_panels[id].visible = true
	for c in get_children():
		if c is Area3D and c != _intro_menu_area:
			c.monitorable = true
			c.monitoring = true
		if c is Label3D and c not in _intro_nodes:
			c.visible = true

func _on_lesson_completed(_id: StringName, _score: float) -> void:
	await get_tree().create_timer(reopen_delay).timeout
	show_menu()

func _on_any_lesson_started(_id: StringName) -> void:
	if _active:
		hide_menu()
