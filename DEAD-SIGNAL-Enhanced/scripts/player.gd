extends CharacterBody3D

var health := 100
var ammo := 12
var reserve := 48
var walk_speed := 4.7
var sprint_speed := 7.1
var gravity := 19.0
var camera: Camera3D
var weapon: Node3D
var arms: Node3D
var cooldown := 0.0
var busy := false
var bob := 0.0
var sway := Vector2.ZERO
var recoil := 0.0

func _ready() -> void:
    var col := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = .34
    capsule.height = 1.75
    col.shape = capsule
    add_child(col)
    camera = Camera3D.new()
    camera.position = Vector3(0,.58,0)
    camera.current = true
    camera.fov = 78
    add_child(camera)
    _make_viewmodel()

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        rotate_y(-event.relative.x*.0021)
        camera.rotate_x(-event.relative.y*.0021)
        camera.rotation.x = clampf(camera.rotation.x,-1.45,1.45)
        sway = sway.lerp(Vector2(-event.relative.x,-event.relative.y)*.0015,.35)
    if event.is_action_pressed("ui_cancel"):
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        _fire()
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_R: _reload()
        if event.keycode == KEY_E: _scavenge()

func _physics_process(delta: float) -> void:
    cooldown = maxf(0,cooldown-delta)
    recoil = lerpf(recoil,0,delta*9)
    var raw := Vector2(
        float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),
        float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W))
    )
    var direction := (global_transform.basis * Vector3(raw.x,0,raw.y)).normalized()
    var moving := raw.length() > .1
    var sprinting := Input.is_key_pressed(KEY_SHIFT) and moving
    var spd := sprint_speed if sprinting else walk_speed
    velocity.x = direction.x*spd
    velocity.z = direction.z*spd
    if not is_on_floor():
        velocity.y -= gravity*delta
    else:
        velocity.y = 0
    move_and_slide()
    if moving:
        bob += delta*(13.0 if sprinting else 9.0)
    var target_y := .58 + (sin(bob)*.035 if moving else 0.0)
    camera.position.y = lerpf(camera.position.y,target_y,delta*9)
    if is_instance_valid(weapon):
        weapon.position = weapon.position.lerp(Vector3(.34,-.31,-.64)+Vector3(sway.x*.5,absf(sin(bob))*.018 if moving else 0,recoil),delta*12)
        weapon.rotation.x = lerpf(weapon.rotation.x,-recoil*.35,delta*12)
        sway = sway.lerp(Vector2.ZERO,delta*6)

func _make_viewmodel() -> void:
    arms = Node3D.new()
    camera.add_child(arms)
    # Sleeves and forearms frame the weapon; deliberately stylized but shaded.
    _view_box(arms,Vector3(.35,-.43,-.43),Vector3(.22,.25,.48),Color(.20,.24,.21))
    _view_box(arms,Vector3(.52,-.30,-.60),Vector3(.17,.18,.38),Color(.42,.34,.25))
    weapon = Node3D.new()
    weapon.position = Vector3(.34,-.31,-.64)
    camera.add_child(weapon)
    _view_box(weapon,Vector3(0,0,0),Vector3(.16,.17,.48),Color(.075,.085,.08),.55)
    _view_box(weapon,Vector3(0,-.105,.04),Vector3(.13,.21,.19),Color(.12,.13,.12),.65)
    _view_box(weapon,Vector3(0,.095,-.17),Vector3(.07,.045,.22),Color(.25,.27,.24),.4)
    _view_box(weapon,Vector3(0,-.01,-.30),Vector3(.045,.045,.18),Color(.025,.03,.03),.4)
    _view_box(weapon,Vector3(.085,.01,.03),Vector3(.018,.12,.20),Color(.16,.17,.15),.6)

func _view_box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, rough: float = .8) -> void:
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = size
    mesh.mesh = box
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = rough
    mat.metallic = .25
    mesh.material_override = mat
    mesh.position = pos
    parent.add_child(mesh)

func _fire() -> void:
    if busy or cooldown > 0: return
    if ammo <= 0:
        _reload()
        return
    ammo -= 1
    cooldown = .32
    recoil = .16
    var start := camera.global_position
    var finish := start-camera.global_transform.basis.z*55
    var query := PhysicsRayQueryParameters3D.create(start,finish)
    query.exclude = [self]
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    if not hit.is_empty() and hit.collider.has_method("take_damage"):
        hit.collider.take_damage(50)
    # Tiny muzzle flash
    var flash := OmniLight3D.new()
    flash.position = Vector3(0,0,-.48)
    flash.light_color = Color(1,.66,.30)
    flash.light_energy = 2.8
    flash.omni_range = 3.0
    weapon.add_child(flash)
    var timer := get_tree().create_timer(.045)
    timer.timeout.connect(func(): if is_instance_valid(flash): flash.queue_free())

func _reload() -> void:
    if busy or ammo >= 12 or reserve <= 0: return
    busy = true
    var amount := mini(12-ammo,reserve)
    var tween := create_tween()
    tween.tween_property(weapon,"rotation",Vector3(-.72,0,.08),.28)
    tween.tween_property(weapon,"position",Vector3(.30,-.48,-.56),.28)
    tween.tween_interval(.45)
    tween.tween_property(weapon,"rotation",Vector3.ZERO,.32)
    tween.parallel().tween_property(weapon,"position",Vector3(.34,-.31,-.64),.32)
    tween.finished.connect(func():
        ammo += amount
        reserve -= amount
        busy = false
    )

func _scavenge() -> void:
    if health < 100:
        health = mini(100,health+18)
    elif reserve < 72:
        reserve = mini(72,reserve+6)

func take_damage(amount: int) -> void:
    health = maxi(0,health-amount)
    if health == 0:
        get_tree().current_scene.player_down()
