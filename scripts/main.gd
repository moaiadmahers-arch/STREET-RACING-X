extends Node3D

func _ready() -> void:
    _build_world()
    _build_rivals()

func _build_world() -> void:
    var env := WorldEnvironment.new()
    var e := Environment.new()
    e.background_mode = Environment.BG_SKY
    e.sky = Sky.new()
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color(0.55, 0.62, 0.75)
    e.ambient_light_energy = 0.7
    env.environment = e
    add_child(env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -25, 0)
    sun.light_energy = 1.1
    add_child(sun)
    _box("Road", Vector3(0,-0.12,-65), Vector3(18,0.2,180), Color(0.09,0.10,0.12))
    for z in range(-150,30,12):
        _box("LaneMark", Vector3(0,0.005,z), Vector3(0.22,0.025,5), Color(0.95,0.85,0.55))
    for side in [-1,1]:
        for i in range(12):
            var z := -i * 14.0 - 12.0
            var h := 8.0 + float((i * 7) % 9)
            _box("Building", Vector3(side*(15.0+float(i%3)*4.0),h/2,z), Vector3(7,h,10), Color(0.16,0.19,0.24))
    var cam := Camera3D.new()
    cam.position = Vector3(0,4.4,10)
    cam.rotation_degrees = Vector3(-14,0,0)
    cam.current = true
    $PlayerCar.add_child(cam)

func _build_rivals() -> void:
    for i in range(3):
        var rival := Node3D.new()
        rival.position = Vector3(-3.5 + i*3.5,0.45,-24.0-i*17.0)
        add_child(rival)
        var body := MeshInstance3D.new()
        var mesh := BoxMesh.new()
        mesh.size = Vector3(1.8,0.65,3.5)
        body.mesh = mesh
        var mat := StandardMaterial3D.new()
        mat.albedo_color = [Color(0.8,0.05,0.04),Color(0.05,0.2,0.8),Color(0.9,0.7,0.05)][i]
        body.material_override = mat
        body.position.y = 0.45
        rival.add_child(body)

func _box(n:String,pos:Vector3,size:Vector3,color:Color) -> void:
    var node := StaticBody3D.new()
    node.name = n
    node.position = pos
    var mi := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mi.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mi.material_override = mat
    node.add_child(mi)
    var cs := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    cs.shape = shape
    node.add_child(cs)
    add_child(node)
