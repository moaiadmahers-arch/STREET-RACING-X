extends Node3D

const CarScript = preload("res://scripts/car.gd")
var player: CharacterBody3D
var speed_label: Label
var position_label: Label
var time_label: Label
var race_time := 0.0
var distance := 0.0
var rivals: Array[Node3D] = []

func _ready() -> void:
	_setup_input()
	_build_environment()
	_build_road()
	_build_city()
	_build_player()
	_build_rivals()
	_build_hud()

func _process(delta: float) -> void:
	race_time += delta
	if player:
		distance = maxf(distance, -player.global_position.z)
		speed_label.text = "%03d KM/H" % int(absf(player.speed) * 3.6)
		position_label.text = "DISTANCE  %04d M" % int(distance)
		time_label.text = "TIME  %02d:%02d" % [int(race_time) / 60, int(race_time) % 60]
	for rival in rivals:
		rival.position.z -= 24.0 * delta
		if rival.position.z < player.position.z - 65.0:
			rival.position.z = player.position.z - randf_range(115.0, 190.0)
			rival.position.x = [-4.0, 0.0, 4.0].pick_random()

func _setup_input() -> void:
	for action in ["accelerate", "brake", "steer_left", "steer_right"]:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	_add_key("accelerate", KEY_W)
	_add_key("accelerate", KEY_UP)
	_add_key("brake", KEY_S)
	_add_key("brake", KEY_DOWN)
	_add_key("steer_left", KEY_A)
	_add_key("steer_left", KEY_LEFT)
	_add_key("steer_right", KEY_D)
	_add_key("steer_right", KEY_RIGHT)

func _add_key(action: String, key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	InputMap.action_add_event(action, event)

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.48, 0.55, 0.68)
	env.ambient_light_energy = 0.7
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -25, 0)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	add_child(sun)

func _build_road() -> void:
	_box(self, "Asphalt", Vector3(0, -0.18, -250), Vector3(18, 0.35, 650), Color(0.075, 0.085, 0.105), true)
	_box(self, "LeftShoulder", Vector3(-9.4, -0.08, -250), Vector3(1.0, 0.22, 650), Color(0.22, 0.23, 0.24), true)
	_box(self, "RightShoulder", Vector3(9.4, -0.08, -250), Vector3(1.0, 0.22, 650), Color(0.22, 0.23, 0.24), true)
	for z in range(-570, 60, 12):
		_box(self, "LaneDash", Vector3(0, 0.015, z), Vector3(0.16, 0.035, 5.5), Color(1.0, 0.82, 0.25))
	for x in [-8.7, 8.7]:
		_box(self, "RoadEdge", Vector3(x, 0.08, -250), Vector3(0.12, 0.12, 650), Color(0.78, 0.8, 0.82))

func _build_city() -> void:
	for side in [-1, 1]:
		for i in range(22):
			var z := -i * 27.0 - 12.0
			var height := randf_range(9.0, 27.0)
			var width := randf_range(7.0, 12.0)
			var color := [Color(0.12, 0.16, 0.22), Color(0.19, 0.2, 0.24), Color(0.23, 0.17, 0.15)].pick_random()
			_box(self, "CityBlock", Vector3(side * randf_range(15.0, 19.0), height / 2.0, z), Vector3(width, height, 16.0), color)
			for floor_index in range(int(height / 3.2)):
				for window_index in range(2):
					_box(self, "Window", Vector3(side * (15.0 + window_index * 2.2), 2.0 + floor_index * 3.2, z - 8.08), Vector3(0.12, 1.0, 1.15), Color(0.95, 0.67, 0.28))

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "PlayerCar"
	player.set_script(CarScript)
	player.position = Vector3(0, 0.65, 5)
	add_child(player)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 4.8, 9.5)
	camera.rotation_degrees = Vector3(-17, 0, 0)
	camera.current = true
	camera.fov = 76
	player.add_child(camera)

func _build_rivals() -> void:
	var colors := [Color(0.04, 0.25, 0.8), Color(0.9, 0.68, 0.05), Color(0.08, 0.58, 0.28)]
	for i in range(3):
		var rival := Node3D.new()
		rival.name = "RivalCar"
		rival.position = Vector3([-4.0, 4.0, 0.0][i], 0.0, -35.0 - i * 34.0)
		add_child(rival)
		_make_rival(rival, colors[i])
		rivals.append(rival)

func _make_rival(parent: Node3D, color: Color) -> void:
	_box(parent, "RivalBody", Vector3(0, 0.65, 0), Vector3(1.9, 0.62, 3.7), color)
	_box(parent, "RivalCabin", Vector3(0, 1.13, 0.2), Vector3(1.45, 0.55, 1.8), Color(0.025, 0.07, 0.12))
	for x in [-1.0, 1.0]:
		for z in [-1.15, 1.15]:
			var wheel := MeshInstance3D.new()
			var mesh := CylinderMesh.new()
			mesh.top_radius = 0.34
			mesh.bottom_radius = 0.34
			mesh.height = 0.22
			wheel.mesh = mesh
			wheel.position = Vector3(x, 0.35, z)
			wheel.rotation_degrees.z = 90
			var rubber := StandardMaterial3D.new()
			rubber.albedo_color = Color(0.01, 0.01, 0.015)
			wheel.material_override = rubber
			parent.add_child(wheel)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := ColorRect.new()
	panel.position = Vector2(22, 20)
	panel.size = Vector2(300, 112)
	panel.color = Color(0.015, 0.025, 0.045, 0.78)
	layer.add_child(panel)
	speed_label = _label(layer, "000 KM/H", Vector2(40, 25), 30, Color(1.0, 0.82, 0.22))
	position_label = _label(layer, "DISTANCE  0000 M", Vector2(42, 68), 17, Color.WHITE)
	time_label = _label(layer, "TIME  00:00", Vector2(42, 98), 15, Color(0.72, 0.82, 0.94))
	_label(layer, "STREET RACING X", Vector2(0, 18), 22, Color(1, 1, 1), true)
	_touch_button(layer, "◀", Vector2(34, -112), Vector2(92, 78), "steer_left")
	_touch_button(layer, "▶", Vector2(136, -112), Vector2(92, 78), "steer_right")
	_touch_button(layer, "BRAKE", Vector2(-220, -112), Vector2(96, 78), "brake", true)
	_touch_button(layer, "GAS", Vector2(-112, -112), Vector2(96, 78), "accelerate", true)

func _label(parent: Node, value: String, pos: Vector2, font_size: int, color: Color, centered: bool = false) -> Label:
	var label := Label.new()
	label.text = value
	label.position = pos
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if centered:
		label.anchor_left = 0.5
		label.anchor_right = 0.5
		label.position.x = -120
		label.size.x = 240
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label

func _touch_button(parent: Node, text_value: String, offset: Vector2, button_size: Vector2, action: String, right_side: bool = false) -> void:
	var button := Button.new()
	button.text = text_value
	button.size = button_size
	button.position = offset
	if right_side:
		button.anchor_left = 1.0
		button.anchor_right = 1.0
	else:
		button.anchor_top = 1.0
		button.anchor_bottom = 1.0
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_color_override("font_color", Color.WHITE)
	button.add_theme_stylebox_override("normal", _button_style(Color(0.04, 0.08, 0.14, 0.82)))
	button.add_theme_stylebox_override("pressed", _button_style(Color(0.75, 0.18, 0.08, 0.95)))
	button.button_down.connect(func(): Input.action_press(action))
	button.button_up.connect(func(): Input.action_release(action))
	parent.add_child(button)

func _button_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 14
	style.corner_radius_top_right = 14
	style.corner_radius_bottom_left = 14
	style.corner_radius_bottom_right = 14
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_color = Color(1.0, 0.78, 0.22, 0.9)
	return style

func _box(parent: Node, label: String, pos: Vector3, size: Vector3, color: Color, solid: bool = false) -> void:
	var target: Node = parent
	if solid:
		var body := StaticBody3D.new()
		body.name = label
		body.position = pos
		parent.add_child(body)
		target = body
	else:
		var holder := Node3D.new()
		holder.name = label
		holder.position = pos
		parent.add_child(holder)
		target = holder
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.82
	mesh_instance.material_override = mat
	target.add_child(mesh_instance)
	if solid:
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		target.add_child(collision)
