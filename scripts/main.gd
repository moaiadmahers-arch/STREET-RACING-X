extends Node3D

const RACE_LENGTH := 1800.0
const LANES := [-4.0, 0.0, 4.0]
const SAVE_PATH := "user://street_racing_x.cfg"

var player: Node3D
var camera: Camera3D
var rivals: Array[Node3D] = []
var ui: CanvasLayer
var speed := 0.0
var max_speed := 62.0
var distance := 0.0
var race_time := 0.0
var coins := 0
var upgrades := 0
var state := "menu"
var gas_pressed := false
var brake_pressed := false
var left_pressed := false
var right_pressed := false
var steer := 0.0
var speed_label: Label
var distance_label: Label
var time_label: Label
var coins_label: Label
var message_label: Label
var menu_panel: PanelContainer
var race_panel: Control
var selected_color := Color(0.9, 0.035, 0.025)

func _ready() -> void:
	_load_save()
	_build_world()
	_build_player()
	_build_rivals()
	_build_ui()
	_show_menu()

func _process(delta: float) -> void:
	if state != "race":
		return
	race_time += delta
	var throttle := 1.0 if gas_pressed else 0.0
	var braking := 1.0 if brake_pressed else 0.0
	var target_speed := max_speed * throttle
	if throttle <= 0.0:
		target_speed = 12.0
	if braking > 0.0:
		target_speed = -8.0
	speed = move_toward(speed, target_speed, (27.0 if throttle > 0.0 else 38.0) * delta)
	steer = float(right_pressed) - float(left_pressed)
	player.position.x = clampf(player.position.x + steer * (5.8 + absf(speed) * 0.035) * delta, -6.5, 6.5)
	player.position.z -= maxf(speed, 0.0) * delta
	distance = maxf(distance, -player.position.z)
	camera.position = camera.position.lerp(player.position + Vector3(0, 5.2, 10.5), minf(delta * 4.0, 1.0))
	camera.look_at(player.position + Vector3(0, 1.0, -12.0), Vector3.UP)
	for i in range(rivals.size()):
		var rival := rivals[i]
		rival.position.z += (maxf(speed, 18.0) - float(34 + (i % 2) * 5)) * delta
		if rival.position.z > player.position.z + 35.0:
			rival.position.z = player.position.z - randf_range(150.0, 260.0)
			rival.position.x = LANES.pick_random()
		if absf(rival.position.z - player.position.z) < 3.4 and absf(rival.position.x - player.position.x) < 2.0:
			speed = minf(speed, 13.0)
			rival.position.z -= 12.0
			_show_message("انتبه! اصطدمت بسيارة")
	if distance >= RACE_LENGTH:
		_finish_race()
	_update_hud()

func _build_world() -> void:
	var env := WorldEnvironment.new()
	var world_env := Environment.new()
	world_env.background_mode = Environment.BG_SKY
	world_env.sky = Sky.new()
	world_env.sky.sky_material = ProceduralSkyMaterial.new()
	world_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world_env.ambient_light_color = Color(0.55, 0.62, 0.75)
	world_env.ambient_light_energy = 0.8
	env.environment = world_env
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -25, 0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	add_child(sun)
	_add_box("Road", Vector3(0, -0.2, -850), Vector3(20, 0.4, 1900), Color(0.075, 0.085, 0.105))
	_add_box("LeftShoulder", Vector3(-10.5, -0.1, -850), Vector3(1.0, 0.25, 1900), Color(0.25, 0.25, 0.27))
	_add_box("RightShoulder", Vector3(10.5, -0.1, -850), Vector3(1.0, 0.25, 1900), Color(0.25, 0.25, 0.27))
	for z in range(-1770, 80, 18):
		_add_box("CenterDash", Vector3(0, 0.025, z), Vector3(0.16, 0.04, 7.0), Color(1.0, 0.82, 0.25))
	for side in [-1, 1]:
		for i in range(65):
			var z := -i * 28.0 + 25.0
			var h := randf_range(8.0, 26.0)
			var w := randf_range(7.0, 12.0)
			var c := [Color(0.12, 0.16, 0.22), Color(0.19, 0.2, 0.24), Color(0.23, 0.17, 0.15)].pick_random()
			_add_box("CityBuilding", Vector3(side * randf_range(17.0, 22.0), h / 2.0, z), Vector3(w, h, 16.0), c)
			for floor_i in range(int(h / 3.2)):
				for win_i in range(2):
					_add_box("Window", Vector3(side * (17.0 + win_i * 2.2), 2.0 + floor_i * 3.2, z - 8.08), Vector3(0.12, 1.0, 1.15), Color(0.95, 0.67, 0.28))
	_add_box("StartLine", Vector3(0, 0.035, -8), Vector3(19.5, 0.05, 0.7), Color(0.95, 0.95, 0.95))

func _build_player() -> void:
	player = _make_car(selected_color, true)
	player.name = "PlayerCar"
	player.position = Vector3(0, 0.15, 0)
	add_child(player)
	camera = Camera3D.new()
	camera.position = Vector3(0, 5.2, 10.5)
	camera.fov = 76.0
	camera.current = true
	add_child(camera)

func _build_rivals() -> void:
	var colors := [Color(0.04, 0.25, 0.8), Color(0.9, 0.68, 0.05), Color(0.08, 0.58, 0.28), Color(0.55, 0.12, 0.68)]
	for i in range(4):
		var rival := _make_car(colors[i], false)
		rival.position = Vector3(LANES[i % 3], 0.15, -55.0 - i * 44.0)
		add_child(rival)
		rivals.append(rival)

func _make_car(color: Color, is_player: bool) -> Node3D:
	var root := Node3D.new()
	var paint := _mat(color, 0.72)
	var glass := _mat(Color(0.025, 0.09, 0.14), 0.18)
	var rubber := _mat(Color(0.012, 0.014, 0.019), 0.0)
	_add_mesh_box(root, "Body", Vector3(0, 0.62, 0), Vector3(1.95, 0.62, 3.8), paint)
	_add_mesh_box(root, "Cabin", Vector3(0, 1.12, 0.18), Vector3(1.48, 0.62, 1.9), glass)
	for x in [-0.99, 0.99]:
		for z in [-1.18, 1.18]:
			var wheel := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.37
			cylinder.bottom_radius = 0.37
			cylinder.height = 0.24
			wheel.mesh = cylinder
			wheel.material_override = rubber
			wheel.position = Vector3(x, 0.37, z)
			wheel.rotation_degrees.z = 90
			root.add_child(wheel)
	_add_mesh_box(root, "FrontBumper", Vector3(0, 0.42, -1.94), Vector3(1.9, 0.22, 0.18), rubber)
	_add_mesh_box(root, "RearBumper", Vector3(0, 0.42, 1.94), Vector3(1.9, 0.22, 0.18), rubber)
	for x in [-0.62, 0.62]:
		_add_mesh_box(root, "Headlight", Vector3(x, 0.72, -1.94), Vector3(0.38, 0.18, 0.08), _mat(Color(1.0, 0.88, 0.55), 0.1))
	if is_player:
		_add_mesh_box(root, "Spoiler", Vector3(0, 1.18, 1.62), Vector3(1.75, 0.1, 0.28), rubber)
	return root

func _add_mesh_box(parent: Node3D, label: String, pos: Vector3, size: Vector3, material: Material) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	mesh_instance.position = pos
	parent.add_child(mesh_instance)

func _add_box(label: String, pos: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = pos
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	var material := _mat(color, 0.0)
	mesh_instance.material_override = material
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _mat(color: Color, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.55
	return material

func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(root)
	menu_panel = PanelContainer.new()
	menu_panel.set_anchors_preset(Control.PRESET_CENTER)
	menu_panel.position = Vector2(-190, -210)
	menu_panel.size = Vector2(380, 420)
	root.add_child(menu_panel)
	var menu := VBoxContainer.new()
	menu.add_theme_constant_override("separation", 16)
	menu_panel.add_child(menu)
	var title := Label.new()
	title.text = "STREET RACING X"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	menu.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "سباقات الشوارع"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 20)
	menu.add_child(subtitle)
	var balance := Label.new()
	balance.name = "Balance"
	balance.text = "رصيدك: %d عملة" % coins
	balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu.add_child(balance)
	_add_menu_button(menu, "ابدأ السباق", _start_race)
	_add_menu_button(menu, "المرآب - طوّر السيارة", _open_garage)
	_add_menu_button(menu, "متابعة", _start_race)
	race_panel = Control.new()
	race_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(race_panel)
	var hud := PanelContainer.new()
	hud.position = Vector2(14, 14)
	hud.size = Vector2(260, 112)
	race_panel.add_child(hud)
	var hud_col := VBoxContainer.new()
	hud.add_child(hud_col)
	speed_label = _new_label(hud_col, "000 KM/H", 24)
	distance_label = _new_label(hud_col, "المسافة: 0 م", 16)
	time_label = _new_label(hud_col, "الوقت: 00:00", 16)
	coins_label = _new_label(hud_col, "العملات: %d" % coins, 16)
	message_label = _new_label(race_panel, "", 22)
	message_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	message_label.position = Vector2(-180, 140)
	message_label.size = Vector2(360, 44)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var controls := HBoxContainer.new()
	controls.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	controls.offset_left = 12
	controls.offset_right = -12
	controls.offset_top = -112
	controls.offset_bottom = -12
	controls.alignment = BoxContainer.ALIGNMENT_CENTER
	controls.add_theme_constant_override("separation", 10)
	race_panel.add_child(controls)
	_add_hold_button(controls, "◀", "left")
	_add_hold_button(controls, "▶", "right")
	_add_hold_button(controls, "فرامل", "brake")
	_add_hold_button(controls, "بنزين", "gas")
	var pause := Button.new()
	pause.text = "إيقاف"
	pause.custom_minimum_size = Vector2(86, 74)
	pause.pressed.connect(_pause_race)
	controls.add_child(pause)
	race_panel.hide()

func _new_label(parent: Node, value: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label

func _add_menu_button(parent: VBoxContainer, caption: String, action: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(300, 54)
	button.add_theme_font_size_override("font_size", 20)
	button.pressed.connect(action)
	parent.add_child(button)

func _add_hold_button(parent: HBoxContainer, caption: String, action_name: String) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(76, 76)
	button.add_theme_font_size_override("font_size", 20)
	button.button_down.connect(func(): _set_control(action_name, true))
	button.button_up.connect(func(): _set_control(action_name, false))
	parent.add_child(button)

func _set_control(action_name: String, pressed: bool) -> void:
	match action_name:
		"gas": gas_pressed = pressed
		"brake": brake_pressed = pressed
		"left": left_pressed = pressed
		"right": right_pressed = pressed

func _show_menu() -> void:
	state = "menu"
	menu_panel.show()
	race_panel.hide()
	var balance := menu_panel.find_child("Balance", true, false) as Label
	if balance:
		balance.text = "رصيدك: %d عملة" % coins

func _start_race() -> void:
	distance = 0.0
	race_time = 0.0
	speed = 0.0
	player.position = Vector3(0, 0.15, 0)
	for i in range(rivals.size()):
		rivals[i].position = Vector3(LANES[i % 3], 0.15, -55.0 - i * 44.0)
	gas_pressed = false
	brake_pressed = false
	left_pressed = false
	right_pressed = false
	state = "race"
	menu_panel.hide()
	race_panel.show()
	_show_message("جاهز؟ انطلق!")

func _open_garage() -> void:
	var price := 100 + upgrades * 100
	var dialog := AcceptDialog.new()
	dialog.title = "المرآب"
	dialog.dialog_text = "ترقية المحرك تزيد السرعة القصوى 8 كم/س.\nالتكلفة: %d عملة.\nرصيدك: %d" % [price, coins]
	dialog.ok_button_text = "إغلاق"
	add_child(dialog)
	dialog.confirmed.connect(func():
		if coins >= price:
			coins -= price
			upgrades += 1
			max_speed += 8.0
			_save_game()
			_show_menu()
		else:
			_show_message("عملاتك غير كافية")
	)
	dialog.popup_centered()

func _pause_race() -> void:
	if state != "race":
		return
	state = "paused"
	gas_pressed = false
	var dialog := ConfirmationDialog.new()
	dialog.title = "إيقاف مؤقت"
	dialog.dialog_text = "تريد متابعة السباق؟"
	dialog.ok_button_text = "متابعة"
	dialog.cancel_button_text = "القائمة الرئيسية"
	add_child(dialog)
	dialog.confirmed.connect(func():
		state = "race"
		dialog.queue_free()
	)
	dialog.canceled.connect(func():
		dialog.queue_free()
		_show_menu()
	)
	dialog.popup_centered()

func _finish_race() -> void:
	state = "finished"
	gas_pressed = false
	var reward := 150 + int(maxf(0.0, 240.0 - race_time) * 2.0)
	coins += reward
	_save_game()
	var dialog := AcceptDialog.new()
	dialog.title = "انتهى السباق!"
	dialog.dialog_text = "وصلت إلى خط النهاية.\nالوقت: %02d:%02d\nمكافأتك: %d عملة" % [int(race_time) / 60, int(race_time) % 60, reward]
	dialog.confirmed.connect(func():
		dialog.queue_free()
		_show_menu()
	)
	add_child(dialog)
	dialog.popup_centered()

func _show_message(value: String) -> void:
	if message_label:
		message_label.text = value

func _update_hud() -> void:
	speed_label.text = "%03d KM/H" % int(absf(speed) * 3.6)
	distance_label.text = "المسافة: %d / %d م" % [int(distance), int(RACE_LENGTH)]
	time_label.text = "الوقت: %02d:%02d" % [int(race_time) / 60, int(race_time) % 60]
	coins_label.text = "العملات: %d" % coins

func _load_save() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		coins = int(config.get_value("player", "coins", 0))
		upgrades = int(config.get_value("player", "upgrades", 0))
		max_speed += float(upgrades) * 8.0

func _save_game() -> void:
	var config := ConfigFile.new()
	config.set_value("player", "coins", coins)
	config.set_value("player", "upgrades", upgrades)
	config.save(SAVE_PATH)
