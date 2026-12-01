extends CharacterBody3D

@export var acceleration := 27.0
@export var max_speed := 42.0
@export var reverse_speed := 12.0
@export var steering_strength := 1.8
@export var friction := 18.0
var speed := 0.0

func _ready() -> void:
    _make_car()

func _physics_process(delta:float) -> void:
    var throttle := Input.get_action_strength("accelerate")
    var brake_input := Input.get_action_strength("brake")
    var steer := Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")
    if throttle > 0.0:
        speed = move_toward(speed,max_speed,acceleration*delta)
    elif brake_input > 0.0:
        speed = move_toward(speed,-reverse_speed,acceleration*delta)
    else:
        speed = move_toward(speed,0.0,friction*delta)
    rotation.y -= steer*steering_strength*clamp(abs(speed)/max_speed,0.15,1.0)*delta
    var forward := -global_transform.basis.z
    velocity.x = forward.x*speed
    velocity.z = forward.z*speed
    velocity.y -= 22.0*delta
    move_and_slide()
    global_position.x = clamp(global_position.x,-8.0,8.0)

func _make_car() -> void:
    var paint := StandardMaterial3D.new()
    paint.albedo_color = Color(0.82,0.025,0.018)
    paint.metallic = 0.7
    paint.roughness = 0.23
    _part(Vector3(1.9,0.55,3.7),Vector3(0,0.55,0),paint)
    var glass := StandardMaterial3D.new()
    glass.albedo_color = Color(0.025,0.07,0.1)
    _part(Vector3(1.4,0.55,1.8),Vector3(0,1.08,-0.15),glass)
    var tire := StandardMaterial3D.new()
    tire.albedo_color = Color(0.015,0.018,0.02)
    for x in [-0.98,0.98]:
        for z in [-1.15,1.15]:
            var w := MeshInstance3D.new()
            var cyl := CylinderMesh.new()
            cyl.top_radius = 0.36
            cyl.bottom_radius = 0.36
            cyl.height = 0.22
            w.mesh = cyl
            w.position = Vector3(x,0.35,z)
            w.rotation_degrees.z = 90
            w.material_override = tire
            add_child(w)
    var cs := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(1.9,1.3,3.7)
    cs.shape = shape
    cs.position.y = 0.65
    add_child(cs)

func _part(size:Vector3,pos:Vector3,mat:Material) -> void:
    var mi := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mi.mesh = mesh
    mi.position = pos
    mi.material_override = mat
    add_child(mi)
