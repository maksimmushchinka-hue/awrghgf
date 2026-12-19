extends CharacterBody3D

signal died
var target: CharacterBody3D
var health := 100
var attack_clock := 0.0
var anim := 0.0
var body_root: Node3D
var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var speed := 1.75

func _ready() -> void:
    var col := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = .39
    capsule.height = 1.85
    col.shape = capsule
    col.position.y = .93
    add_child(col)
    body_root = Node3D.new()
    add_child(body_root)
    _mesh_piece(Vector3(0,1.08,0),Vector3(.64,.83,.37),Color(.23,.29,.23))
    _mesh_piece(Vector3(0,1.72,-.015),Vector3(.43,.48,.42),Color(.39,.40,.32),true)
    _mesh_piece(Vector3(0,1.35,-.215),Vector3(.34,.18,.035),Color(.18,.12,.10))
    _mesh_piece(Vector3(-.105,1.77,-.225),Vector3(.055,.055,.025),Color(.86,.58,.22))
    _mesh_piece(Vector3(.105,1.77,-.225),Vector3(.055,.055,.025),Color(.86,.58,.22))
    _mesh_piece(Vector3(-.18,1.48,-.22),Vector3(.09,.18,.035),Color(.29,.12,.10))
    left_arm = _limb(Vector3(-.43,1.25,0),Vector3(.16,.68,.17),Color(.34,.37,.29))
    right_arm = _limb(Vector3(.43,1.25,0),Vector3(.16,.68,.17),Color(.34,.37,.29))
    left_leg = _limb(Vector3(-.18,.43,0),Vector3(.21,.72,.24),Color(.16,.19,.17))
    right_leg = _limb(Vector3(.18,.43,0),Vector3(.21,.72,.24),Color(.16,.19,.17))
    # Ragged clothing strips
    _mesh_piece(Vector3(-.23,.99,-.2),Vector3(.15,.43,.045),Color(.12,.16,.14))
    _mesh_piece(Vector3(.22,.91,-.2),Vector3(.13,.30,.045),Color(.10,.13,.12))

func _physics_process(delta: float) -> void:
    if not is_instance_valid(target): return
    anim += delta
    attack_clock -= delta
    var to_player := target.global_position-global_position
    to_player.y = 0
    var distance := to_player.length()
    if distance > 1.55:
        var dir := to_player.normalized()
        velocity.x = dir.x*speed
        velocity.z = dir.z*speed
        rotation.y = atan2(-dir.x,-dir.z)
        move_and_slide()
        var swing := sin(anim*7.2)*.48
        left_arm.rotation.x = swing-.25
        right_arm.rotation.x = -swing-.25
        left_leg.rotation.x = -swing*.75
        right_leg.rotation.x = swing*.75
        body_root.position.y = absf(sin(anim*7.2))*.035
    else:
        velocity.x = 0
        velocity.z = 0
        left_arm.rotation.x = -1.05+sin(anim*4)*.08
        right_arm.rotation.x = -1.05-sin(anim*4)*.08
        if attack_clock <= 0:
            attack_clock = 1.25
            target.take_damage(7)

func _mesh_piece(pos: Vector3, size: Vector3, color: Color, sphere: bool = false) -> MeshInstance3D:
    var mesh := MeshInstance3D.new()
    if sphere:
        var shape := SphereMesh.new()
        shape.radius = size.x*.5
        shape.height = size.y
        mesh.mesh = shape
    else:
        var box := BoxMesh.new()
        box.size = size
        mesh.mesh = box
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = .96
    mesh.material_override = mat
    mesh.position = pos
    body_root.add_child(mesh)
    return mesh

func _limb(pos: Vector3, size: Vector3, color: Color) -> Node3D:
    var pivot := Node3D.new()
    pivot.position = pos
    body_root.add_child(pivot)
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = size
    mesh.mesh = box
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = .95
    mesh.material_override = mat
    mesh.position.y = -.25
    pivot.add_child(mesh)
    return pivot

func take_damage(amount: int) -> void:
    health -= amount
    if health <= 0:
        died.emit()
        queue_free()
