extends Node3D

const ZombieScript = preload("res://scripts/zombie.gd")
var player: CharacterBody3D
var stats: VBoxContainer
var message: Label
var spawn_clock := 0.0
var kills := 0
var wave := 1
var ended := false

func _ready() -> void:
    _setup_environment()
    _build_city()
    _build_player()
    _build_ui()
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    for i in range(4):
        _spawn_zombie()

func _process(delta: float) -> void:
    if ended:
        return
    spawn_clock += delta
    if spawn_clock >= maxf(2.4, 7.0 - float(wave) * 0.35):
        spawn_clock = 0.0
        _spawn_zombie()
    wave = 1 + int(kills / 7)
    if is_instance_valid(player):
        stats.get_child(1).text = "VITALS     %03d" % player.health
        stats.get_child(2).text = "SHELLS     %02d / %02d" % [player.ammo, player.reserve]
        stats.get_child(3).text = "INFECTED   %03d" % kills
        stats.get_child(4).text = "THREAT     %02d" % wave

func _setup_environment() -> void:
    var world := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.055, 0.085, 0.105)
    sky_mat.sky_horizon_color = Color(0.28, 0.30, 0.29)
    sky_mat.ground_bottom_color = Color(0.055, 0.06, 0.055)
    sky_mat.ground_horizon_color = Color(0.20, 0.21, 0.20)
    sky.sky_material = sky_mat
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.35, 0.39, 0.38)
    env.ambient_light_energy = 0.48
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.tonemap_exposure = 0.85
    env.fog_enabled = true
    env.fog_light_color = Color(0.30, 0.34, 0.33)
    env.fog_density = 0.012
    env.fog_sky_affect = 0.7
    world.environment = env
    add_child(world)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-32, -28, 0)
    sun.light_color = Color(0.72, 0.77, 0.72)
    sun.light_energy = 0.62
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 55.0
    add_child(sun)
    var moon := OmniLight3D.new()
    moon.position = Vector3(-3, 5, 3)
    moon.light_color = Color(0.25, 0.38, 0.48)
    moon.light_energy = 1.1
    moon.omni_range = 18
    add_child(moon)

func _build_city() -> void:
    _static_box(Vector3(0,-0.65,0), Vector3(90,1.2,90), _mat(Color(0.12,0.14,0.13), 0.95))
    _static_box(Vector3(0,-0.02,0), Vector3(13,0.08,90), _mat(Color(0.065,0.075,0.075), 0.95))
    for z in range(-40, 42, 8):
        _static_box(Vector3(0,0.035,z), Vector3(0.13,0.025,3.2), _mat(Color(0.62,0.56,0.39)))
    # Pavements and kerbs
    for x in [-7.3,7.3]:
        _static_box(Vector3(x,0.12,0), Vector3(1.7,0.25,90), _mat(Color(0.24,0.25,0.23)))
        _static_box(Vector3(x + (0.9 if x < 0 else -0.9),0.17,0), Vector3(.16,.34,90), _mat(Color(0.38,0.38,0.34)))
    # Buildings with inset-looking window grids and occasional lit rooms
    for side in [-1,1]:
        for z in range(-34, 38, 14):
            var x := side * randf_range(15.0,20.0)
            var w := randf_range(7.0,10.0)
            var depth := randf_range(8.0,11.0)
            var h := randf_range(8.0,16.0)
            var base := [Color(0.20,0.22,0.22),Color(0.26,0.24,0.21),Color(0.18,0.21,0.20),Color(0.29,0.28,0.25)].pick_random()
            _static_box(Vector3(x,h/2,z),Vector3(w,h,depth),_mat(base,0.92))
            var front_z := z - depth/2 - 0.035
            for floor_y in range(2,int(h)-1,3):
                for wx in [-w*0.28,0,w*0.28]:
                    var win_col := Color(0.045,0.075,0.08)
                    if randf() < 0.12:
                        win_col = Color(0.48,0.34,0.18)
                    _static_box(Vector3(x+wx,float(floor_y),front_z),Vector3(1.05,1.25,.07),_mat(win_col,0.28,0.45))
                    _static_box(Vector3(x+wx,float(floor_y)-.72,front_z-.015),Vector3(1.15,.09,.11),_mat(Color(.12,.13,.12)))
            # damaged roofline and shop sign
            _static_box(Vector3(x,h+0.12,z),Vector3(w+.2,.22,depth+.2),_mat(Color(.12,.13,.12)))
    # Abandoned vehicle silhouettes
    _car(Vector3(-4.8,0,-8), Color(0.20,0.24,0.23), 0.22)
    _car(Vector3(4.5,0,17), Color(0.29,0.18,0.13), -0.16)
    # Street furniture, rubbish and barricades
    for i in range(42):
        var x := randf_range(-32,32)
        var z := randf_range(-38,38)
        if absf(x) < 8.5: continue
        var size := randf_range(.25,.9)
        var debris := _static_box(Vector3(x,size*.35,z),Vector3(size,size*.7,size*randf_range(.7,1.5)),_mat(Color(0.20,0.19,0.16)))
        debris.rotation.y = randf_range(0,TAU)
    for z in [-22,4,29]:
        _static_box(Vector3(9.5,2.4,z),Vector3(.16,4.8,.16),_mat(Color(.10,.12,.12)))
        _static_box(Vector3(9.5,4.75,z),Vector3(1.0,.13,.2),_mat(Color(.16,.17,.15)))
        var lamp := OmniLight3D.new()
        lamp.position = Vector3(9.3,4.55,z)
        lamp.light_color = Color(0.85,0.61,0.34)
        lamp.light_energy = 1.4
        lamp.omni_range = 9
        add_child(lamp)
    # Safe-zone marker
    _static_box(Vector3(-3,1.1,-31),Vector3(3.2,2.2,.3),_mat(Color(.10,.19,.15)))
    var sign := Label3D.new()
    sign.text = "SAFE ZONE  //  GREYBRIDGE"
    sign.position = Vector3(-3,2.45,-30.8)
    sign.font_size = 48
    sign.modulate = Color(.55,.9,.66)
    add_child(sign)

func _car(pos: Vector3, color: Color, yaw: float) -> void:
    var car := Node3D.new()
    car.position = pos
    car.rotation.y = yaw
    add_child(car)
    _static_box(Vector3(0,.65,0),Vector3(2.2,.8,4.1),_mat(color,.65),car)
    _static_box(Vector3(0,1.25,-.1),Vector3(1.8,.65,1.9),_mat(Color(.07,.10,.11),.25,.55),car)
    for x in [-1.12,1.12]:
        for z in [-1.25,1.25]:
            var wheel := MeshInstance3D.new()
            var cyl := CylinderMesh.new()
            cyl.top_radius = .38
            cyl.bottom_radius = .38
            cyl.height = .22
            wheel.mesh = cyl
            wheel.position = Vector3(x,.38,z)
            wheel.rotation.z = PI/2
            wheel.material_override = _mat(Color(.035,.04,.04))
            car.add_child(wheel)

func _build_player() -> void:
    player = CharacterBody3D.new()
    player.set_script(load("res://scripts/player.gd"))
    player.position = Vector3(0,1.15,10)
    add_child(player)

func _build_ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var panel := PanelContainer.new()
    panel.position = Vector2(22,20)
    panel.add_theme_stylebox_override("panel",_panel_style())
    layer.add_child(panel)
    stats = VBoxContainer.new()
    panel.add_child(stats)
    var labels := ["D E A D   S I G N A L   //   FIELD LOG","VITALS     100","SHELLS     012 / 048","INFECTED   000","THREAT     01"]
    for i in labels.size():
        var l := Label.new()
        l.text = labels[i]
        l.add_theme_font_size_override("font_size",13 if i==0 else 17)
        l.add_theme_color_override("font_color",Color(.73,.88,.77))
        stats.add_child(l)
    var help := Label.new()
    help.text = "WASD MOVE   SHIFT SPRINT   LMB FIRE   R RELOAD   E SCAVENGE   ESC CURSOR"
    help.position = Vector2(22,770)
    help.add_theme_font_size_override("font_size",13)
    help.add_theme_color_override("font_color",Color(.70,.76,.72))
    layer.add_child(help)
    var cross := Label.new()
    cross.text = "·"
    cross.position = Vector2(714,389)
    cross.add_theme_font_size_override("font_size",28)
    cross.add_theme_color_override("font_color",Color(.9,1,.9))
    layer.add_child(cross)
    message = Label.new()
    message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    message.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    message.add_theme_font_size_override("font_size",32)
    message.add_theme_color_override("font_color",Color(.85,.94,.87))
    layer.add_child(message)

func _spawn_zombie() -> void:
    if not is_instance_valid(player) or ended: return
    var z := CharacterBody3D.new()
    z.set_script(ZombieScript)
    var a := randf()*TAU
    var d := randf_range(16,28)
    z.position = player.global_position + Vector3(cos(a)*d,0,sin(a)*d)
    add_child(z)
    z.target = player
    z.died.connect(_zombie_down)

func _zombie_down() -> void:
    kills += 1

func player_down() -> void:
    ended = true
    message.text = "SIGNAL LOST\n\nThe district has gone quiet.\n\nPress F5 to restart"
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _static_box(pos: Vector3, size: Vector3, material: Material, parent: Node = self) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.position = pos
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = size
    mesh.mesh = box
    mesh.material_override = material
    body.add_child(mesh)
    var shape := CollisionShape3D.new()
    var collision := BoxShape3D.new()
    collision.size = size
    shape.shape = collision
    body.add_child(shape)
    parent.add_child(body)
    return body

func _mat(color: Color, roughness: float = .85, metallic: float = 0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    m.metallic = metallic
    return m

func _panel_style() -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = Color(.018,.035,.03,.88)
    s.border_color = Color(.22,.40,.29,.85)
    s.set_border_width_all(1)
    s.set_corner_radius_all(3)
    s.content_margin_left = 13
    s.content_margin_right = 13
    s.content_margin_top = 9
    s.content_margin_bottom = 9
    return s
