extends CharacterBody3D

@export var acceleration: float = 34.0
@export var max_speed: float = 58.0
@export var reverse_speed: float = 15.0
@export var steering_strength: float = 1.75
var speed: float = 0.0

func _ready() -> void:
	_build_car()

func _physics_process(delta: float) -> void:
	var throttle := Input.get_action_strength("accelerate")
	var brake := Input.get_action_strength("brake")
	var steer := Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")
	if throttle > 0.0:
		speed = move_toward(speed, max_speed, acceleration * delta)
	elif brake > 0.0:
		speed = move_toward(speed, -reverse_speed, acceleration * delta)
	else:
		speed = move_toward(speed, 0.0, 10.0 * delta)
	rotation.y -= steer * steering_strength * clampf(absf(speed) / max_speed, 0.18, 1.0) * delta
	var forward := -global_transform.basis.z
	velocity.x = forward.x * speed
	velocity.z = forward.z * speed
	velocity.y -= 22.0 * delta
	move_and_slide()
	global_position.x = clampf(global_position.x, -7.0, 7.0)
	if global_position.y < -5.0:
		global_position = Vector3(0, 1, 0)
		velocity = Vector3.ZERO
		speed = 0.0

func _build_car() -> void:
	var paint := _material(Color(0.82, 0.025, 0.018), 0.72, 0.22)
	var glass := _material(Color(0.025, 0.09, 0.14), 0.25, 0.12)
	var rubber := _material(Color(0.012, 0.014, 0.019), 0.0, 0.88)
	var body := _box("Body", Vector3(0, 0.62, 0), Vector3(1.95, 0.62, 3.8), paint)
	var cabin := _box("Cabin", Vector3(0, 1.12, 0.18), Vector3(1.48, 0.62, 1.9), glass)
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
			add_child(wheel)
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(1.9, 1.25, 3.7)
	shape.shape = box_shape
	shape.position.y = 0.62
	add_child(shape)
	_box("FrontBumper", Vector3(0, 0.42, -1.94), Vector3(1.9, 0.22, 0.18), rubber)
	_box("RearBumper", Vector3(0, 0.42, 1.94), Vector3(1.9, 0.22, 0.18), rubber)
	for x in [-0.62, 0.62]:
		_box("Headlight", Vector3(x, 0.72, -1.94), Vector3(0.38, 0.18, 0.08), _material(Color(1.0, 0.86, 0.55), 0.1, 0.2))
	_box("Spoiler", Vector3(0, 1.18, 1.62), Vector3(1.75, 0.1, 0.28), rubber)

func _material(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = roughness
	return mat

func _box(label: String, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = mat
	mesh_instance.position = pos
	add_child(mesh_instance)
	return mesh_instance
