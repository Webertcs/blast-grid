extends "res://scripts/enemies/sentinel.gd"

const MAX_ARMOR = 12
const COLOSSUS_MODEL_YAW_DEGREES = 0.0
const ATTACK_RADIUS = 2.7
const CANNON_RANGE = 8.0
const FireFX = preload("res://scripts/components/blast_flame.gd")
const Progress = preload("res://scripts/components/game_progress.gd")
const INFERNO_RANGE = 4.8
const INFERNO_HALF_ANGLE = 0.38
const INFERNO_DURATION = 2.1
var inferno_left: float = 0.0
var inferno_clock: float = 0.0
var inferno_hit: bool = false
var visual_reaches: Array[float] = []
var inferno_root: Node3D
var inferno_light: OmniLight3D
var inferno_warning: MeshInstance3D
var inferno_puffs: Array[Sprite3D] = []
var inferno_smoke: Array[Sprite3D] = []
var inferno_embers: Array[Sprite3D] = []
var inferno_low: bool = false
var last_stage: int = 1
var stage_light: OmniLight3D
var fury_smoke: Array[Sprite3D] = []
var fury_clock: float = 0.0
var inferno_voice: AudioStreamPlayer
var grid = AStarGrid2D.new()
var waypoint: Vector3 = Vector3.INF
var previous_cell = Vector2i(999,999)
var blocked_cell = Vector2i(999,999)
var stalled_time: float = 0.0
var chasing = true
var attack_kind = 0
var attack_count = 0
var aim = Vector3.FORWARD
var beam: MeshInstance3D
var beam_mat: StandardMaterial3D
var laser_fx: Node3D
var laser_layers: Array[MeshInstance3D] = []
var laser_mats: Array[StandardMaterial3D] = []
var laser_sparks: Array[Sprite3D] = []
var laser_muzzle: Sprite3D
var laser_impact: Sprite3D
var laser_light: OmniLight3D
var laser_length: float = 0.0
const LASER_FLASH = 0.30
var flash_left = 0.0
var cannon_core: MeshInstance3D
var armor: int = MAX_ARMOR
var received_blasts: Dictionary = {}
var target: CharacterBody3D
var attack_left: float = 0.0
var cooldown: float = 2.0
var corner: int = 0
var ring: MeshInstance3D
var ring_material: StandardMaterial3D
var hp_layer: CanvasLayer
var hp_label: Label
var hp_bar: ProgressBar
var corners: Array[Vector3] = [
    Vector3(-10.85,0.55,-10.85),Vector3(10.85,0.55,-10.85),
    Vector3(10.85,0.55,10.85),Vector3(-10.85,0.55,10.85)
]

func _ready() -> void:
    super._ready()
    add_to_group("titans")
    add_to_group("colossus")
    for child in get_children():
        if child is CollisionShape3D:
            var shape = child.shape as SphereShape3D
            if shape != null:
                shape.radius = 0.55
    var closest = INF
    for i in range(corners.size()):
        var d = position.distance_squared_to(corners[i])
        if d < closest:
            closest = d
            corner = (i+1)%corners.size()
    if not install_colossus_model():
        visual_model.scale = Vector3(1.4,1.9,1.4)
    set_process(is_instance_valid(walk_animator))
    grid.region = Rect2i(-7,-7,15,15)
    grid.cell_size = Vector2(1.55,1.55)
    grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
    grid.update()
    make_cannon()
    make_attack_ring()
    make_beam()
    make_hp_panel()
    make_inferno()
    print("COLOSSUS READY! ARMOR: ", armor)

func make_attack_ring() -> void:
    ring = MeshInstance3D.new()
    var torus = TorusMesh.new()
    torus.inner_radius = ATTACK_RADIUS-0.10
    torus.outer_radius = ATTACK_RADIUS
    torus.rings = 32
    torus.ring_segments = 8
    ring_material = StandardMaterial3D.new()
    ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    ring_material.albedo_color = Color(1,0.22,0.12,0.82)
    torus.material = ring_material
    ring.mesh = torus
    ring.position.y = -0.42
    ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(ring)
    ring.hide()

func make_hp_panel() -> void:
    hp_layer = CanvasLayer.new()
    hp_layer.layer = 12
    add_child(hp_layer)
    var root = Control.new()
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hp_layer.add_child(root)
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var panel = PanelContainer.new()
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(panel)
    panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
    panel.offset_left = -135
    panel.offset_right = 135
    panel.offset_top = -64
    panel.offset_bottom = -10
    var style = StyleBoxFlat.new()
    style.bg_color = Color(0.04,0.06,0.08,0.94)
    style.border_color = Color("#FF6555")
    style.set_border_width_all(1)
    style.set_corner_radius_all(5)
    style.content_margin_left = 8
    style.content_margin_right = 8
    style.content_margin_top = 4
    style.content_margin_bottom = 4
    panel.add_theme_stylebox_override("panel",style)
    var column = VBoxContainer.new()
    column.mouse_filter = Control.MOUSE_FILTER_IGNORE
    panel.add_child(column)
    hp_label = Label.new()
    hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hp_label.add_theme_font_size_override("font_size",13)
    hp_label.add_theme_color_override("font_color",Color("#FF8975"))
    column.add_child(hp_label)
    hp_bar = ProgressBar.new()
    hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hp_bar.max_value = MAX_ARMOR
    hp_bar.show_percentage = false
    hp_bar.custom_minimum_size.y = 11
    var fill = StyleBoxFlat.new()
    fill.bg_color = Color("#EC5142")
    hp_bar.add_theme_stylebox_override("fill",fill)
    var bg = StyleBoxFlat.new()
    bg.bg_color = Color("#3C3037")
    hp_bar.add_theme_stylebox_override("background",bg)
    column.add_child(hp_bar)
    update_hp()

func update_hp() -> void:
    if is_instance_valid(hp_bar):
        hp_bar.value = armor
        hp_label.text = "COLOSSUS X-01  |  %d/%d" % [armor,MAX_ARMOR]
        if armor <= 4:
            hp_label.text += "  •  FÚRIA TOTAL"
        elif armor <= 8:
            hp_label.text += "  •  INFERNO"

func receive_blast(source_id: int) -> bool:
    if received_blasts.has(source_id):
        return false
    received_blasts[source_id] = true
    armor = maxi(0,armor-1)
    play_boss_sound("boss_hit")
    if armor > 0 and combat_stage() != last_stage:
        last_stage = combat_stage()
        cooldown = minf(cooldown,0.5)
        play_boss_sound("boss_stage")
    update_hp()
    return armor == 0

func horizontal_distance() -> float:
    if not is_instance_valid(target):
        return INF
    var offset = target.global_position-global_position
    offset.y = 0
    return offset.length()

func play_boss_sound(key: String) -> void:
    var audio = get_parent().get("presentation")
    if is_instance_valid(audio):
        audio.cue(key)

func make_cannon() -> void:
    var mount = Node3D.new()
    visual_model.add_child(mount)
    mount.position = Vector3(0.48,0.55,0.18)
    var shell = StandardMaterial3D.new()
    shell.albedo_color = Color("#303B46")
    shell.metallic = 0.75
    var barrel = CylinderMesh.new()
    barrel.top_radius = 0.15
    barrel.bottom_radius = 0.19
    barrel.height = 0.65
    barrel.radial_segments = 12
    barrel.material = shell
    var part = MeshInstance3D.new()
    part.mesh = barrel
    part.rotation.x = PI*0.5
    mount.add_child(part)
    var core = CylinderMesh.new()
    core.top_radius = 0.105
    core.bottom_radius = 0.105
    core.height = 0.08
    var core_mat = StandardMaterial3D.new()
    core_mat.albedo_color = Color("#FF7945")
    core_mat.emission_enabled = true
    core_mat.emission = Color("#FF4825")
    core_mat.emission_energy_multiplier = 2.5
    core.material = core_mat
    cannon_core = MeshInstance3D.new()
    cannon_core.mesh = core
    cannon_core.rotation.x = PI*0.5
    cannon_core.position.z = 0.36
    mount.add_child(cannon_core)

func make_beam() -> void:
    beam = MeshInstance3D.new()
    var mesh = BoxMesh.new()
    mesh.size = Vector3.ONE
    beam_mat = StandardMaterial3D.new()
    beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    beam_mat.albedo_color = Color(1,0.15,0.07,0.6)
    mesh.material = beam_mat
    beam.mesh = mesh
    beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(beam)
    beam.hide()
    laser_fx = Node3D.new()
    add_child(laser_fx)
    for i in range(3):
        var tube = MeshInstance3D.new()
        var cylinder = CylinderMesh.new()
        cylinder.height = 1.0
        cylinder.top_radius = 0.5
        cylinder.bottom_radius = 0.5
        cylinder.radial_segments = 16
        var mat = StandardMaterial3D.new()
        mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
        mat.albedo_color = Color.WHITE
        cylinder.material = mat
        tube.mesh = cylinder
        tube.rotation.x = PI*0.5
        tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        laser_fx.add_child(tube)
        laser_layers.append(tube)
        laser_mats.append(mat)
    laser_muzzle = FireFX.make_puff(laser_fx)
    laser_impact = FireFX.make_puff(laser_fx)
    for i in range(6 if bool(Progress.setting("low_fx",OS.has_feature("mobile"))) else 16):
        laser_sparks.append(FireFX.make_puff(laser_fx))
    laser_light = OmniLight3D.new()
    laser_light.light_color = Color("#FF4930")
    laser_light.omni_range = 3.6
    laser_light.shadow_enabled = false
    laser_fx.add_child(laser_light)
    laser_fx.hide()

func beam_length() -> float:
    var origin = global_position
    var query = PhysicsRayQueryParameters3D.create(origin,origin+aim*CANNON_RANGE,1,[get_rid(),target.get_rid()])
    var hit = get_world_3d().direct_space_state.intersect_ray(query)
    if hit.is_empty():
        return CANNON_RANGE
    return minf(CANNON_RANGE,origin.distance_to(hit["position"]))

func show_beam(firing: bool) -> void:
    var length = beam_length()
    beam.position = aim*length*0.5 + Vector3(0,-0.31,0)
    beam.rotation.y = atan2(aim.x,aim.z)
    beam.scale = Vector3(0.16,0.03,length)
    beam_mat.albedo_color = Color(1,0.13,0.06,0.58)
    if not firing:
        beam.show()
        laser_fx.rotation.y = atan2(aim.x,aim.z)
        laser_fx.position = Vector3(0,0.02,0)
        laser_fx.show()
        for tube in laser_layers:
            tube.hide()
        for spark in laser_sparks:
            spark.hide()
        laser_impact.hide()
        laser_light.hide()
        laser_muzzle.position = Vector3(0,0,0.42)
        laser_muzzle.modulate = Color(1,0.22,0.06,0.8)
        laser_muzzle.scale = Vector3.ONE*0.6
        laser_muzzle.show()
        return
    beam.hide()
    laser_length = length
    laser_fx.rotation.y = atan2(aim.x,aim.z)
    laser_fx.show()
    for tube in laser_layers:
        tube.show()
    laser_light.visible = not inferno_low
    animate_laser(1.0)

func animate_laser(power: float) -> void:
    var length = maxf(0.001,laser_length)
    var fade = clampf(power,0.0,1.0)
    var widths = [0.78,0.36,0.13]
    var colors = [Color(1,0.06,0.015,0.22),Color(1,0.24,0.025,0.55),Color(1,0.94,0.70,0.95)]
    for i in range(laser_layers.size()):
        var tube = laser_layers[i]
        tube.position = Vector3(0,0,length*0.5)
        var width = float(widths[i])*(0.55+0.45*fade)
        tube.scale = Vector3(width,length,width)
        var c: Color = colors[i]
        c.a *= fade
        laser_mats[i].albedo_color = c
    laser_muzzle.modulate = Color(1,0.86,0.48,fade)
    laser_muzzle.scale = Vector3.ONE*(0.65+fade*0.8)
    laser_muzzle.show()
    laser_impact.position = Vector3(0,0,length)
    laser_impact.modulate = Color(1,0.54,0.13,fade*0.9)
    laser_impact.scale = Vector3.ONE*(0.5+fade*0.9)
    laser_impact.visible = laser_length < CANNON_RANGE-0.05
    for i in range(laser_sparks.size()):
        var spark = laser_sparks[i]
        var phase = fposmod(float(i)*0.618+(1.0-fade)*1.7,1.0)
        var angle = float(i)*2.399+fade*8.0
        spark.position = Vector3(sin(angle)*0.29,cos(angle)*0.20,phase*length)
        spark.scale = Vector3.ONE*(0.10+0.12*fade)
        spark.modulate = Color(1,0.62,0.12,fade*0.85)
        spark.show()
    laser_light.position = Vector3(0,0.2,minf(length*0.5,2.0))
    laser_light.light_energy = 3.0*fade


func combat_stage() -> int:
    return 3 if armor <= 4 else (2 if armor <= 8 else 1)

func make_inferno() -> void:
    inferno_low = bool(Progress.setting("low_fx",OS.has_feature("mobile")))
    inferno_root = Node3D.new()
    add_child(inferno_root)
    for i in range(20 if inferno_low else 55):
        inferno_puffs.append(FireFX.make_puff(inferno_root))
    for i in range(6 if inferno_low else 18):
        inferno_smoke.append(FireFX.make_puff(inferno_root,true))
    for i in range(8 if inferno_low else 24):
        inferno_embers.append(FireFX.make_puff(inferno_root))
    inferno_light = OmniLight3D.new()
    inferno_light.light_color = Color("#FF802B")
    inferno_light.omni_range = 4.0
    inferno_light.shadow_enabled = false
    inferno_root.add_child(inferno_light)
    inferno_light.hide()
    inferno_warning = MeshInstance3D.new()
    var mat = StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    mat.albedo_color = Color(1,0.23,0.035,0.34)
    inferno_warning.material_override = mat
    inferno_warning.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(inferno_warning)
    inferno_warning.hide()
    stage_light = OmniLight3D.new()
    stage_light.light_color = Color("#FF3120")
    stage_light.omni_range = 2.4
    stage_light.position = Vector3(0,0.8,0)
    add_child(stage_light)
    stage_light.hide()
    for i in range(3 if inferno_low else 8):
        fury_smoke.append(FireFX.make_puff(self,true))
    # Stylized game-only visual attached to the opposite side of the model.
    var pod = BoxMesh.new()
    pod.size = Vector3(0.26,0.31,0.62)
    var shell = StandardMaterial3D.new()
    shell.albedo_color = Color("#3C4148")
    shell.metallic = 0.65
    pod.material = shell
    var part = MeshInstance3D.new()
    part.mesh = pod
    visual_model.add_child(part)
    part.position = Vector3(-0.49,0.54,0.32)
    var audio = get_parent().get("presentation")
    if is_instance_valid(audio) and audio.clips.has("boss_inferno"):
        inferno_voice = AudioStreamPlayer.new()
        inferno_voice.stream = audio.clips["boss_inferno"]
        inferno_voice.volume_db = -6.0
        add_child(inferno_voice)

func inferno_reach(heading: Vector3) -> float:
    var origin = global_position
    var query = PhysicsRayQueryParameters3D.create(origin,origin+heading*INFERNO_RANGE,1,[get_rid(),target.get_rid()])
    var hit = get_world_3d().direct_space_state.intersect_ray(query)
    if hit.is_empty():
        return INFERNO_RANGE
    return maxf(0.0,origin.distance_to(hit["position"])-0.12)

func draw_inferno_warning() -> void:
    var mesh = ImmediateMesh.new()
    mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in range(12):
        var a = aim.rotated(Vector3.UP,lerpf(-INFERNO_HALF_ANGLE,INFERNO_HALF_ANGLE,float(i)/12.0))
        var b = aim.rotated(Vector3.UP,lerpf(-INFERNO_HALF_ANGLE,INFERNO_HALF_ANGLE,float(i+1)/12.0))
        mesh.surface_add_vertex(Vector3(0,-0.46,0))
        mesh.surface_add_vertex(a*inferno_reach(a)+Vector3(0,-0.46,0))
        mesh.surface_add_vertex(b*inferno_reach(b)+Vector3(0,-0.46,0))
    mesh.surface_end()
    inferno_warning.mesh = mesh
    inferno_warning.show()

func draw_puffs(puffs: Array[Sprite3D], smoke: bool, embers: bool = false) -> void:
    # Layered turbulent billboards stay inside ray-limited visual lanes.
    for i in range(puffs.size()):
        var sprite = puffs[i]
        var phase = fposmod(inferno_clock*(2.1 if smoke else (4.0 if embers else 2.8))+float(i)*0.618034,1.0)
        var spread = sin(float(i)*2.39996+inferno_clock*2.6)*INFERNO_HALF_ANGLE*phase
        var heading = aim.rotated(Vector3.UP,spread)
        var lane_index = clampi(roundi((spread/INFERNO_HALF_ANGLE+1.0)*6.0),0,12)
        var lane = visual_reaches[lane_index]
        var distance = lerpf(0.38,INFERNO_RANGE,phase)
        if distance > lane or inferno_clock < phase*0.24:
            sprite.hide()
            continue
        var height = 0.30+phase*(0.65 if smoke else 0.32)+sin(float(i)+inferno_clock*7.0)*0.10
        sprite.position = heading*distance+Vector3(0,height,0)
        var size = (0.55+phase*0.85) if smoke else ((0.10+phase*0.12) if embers else (0.30+phase*0.98))
        sprite.scale = Vector3.ONE*size
        if smoke:
            sprite.modulate = Color(0.21,0.19,0.18,sin(phase*PI)*0.46)
        elif embers:
            sprite.modulate = Color(1.0,0.64,0.12,(1.0-phase)*0.95)
        else:
            var hot = Color(1,0.97,0.66,0.98)
            var orange = Color(1,0.39,0.035,0.88)
            var red = Color(0.76,0.08,0.01,0.0)
            sprite.modulate = hot.lerp(orange,phase*2.0) if phase < 0.5 else orange.lerp(red,(phase-0.5)*2.0)
        sprite.show()

func stop_inferno() -> void:
    inferno_left = 0.0
    if is_instance_valid(inferno_warning):
        inferno_warning.hide()
    if is_instance_valid(inferno_root):
        inferno_root.hide()
    if is_instance_valid(inferno_voice):
        inferno_voice.stop()

func update_inferno(delta: float) -> void:
    inferno_left = maxf(0.0,inferno_left-delta)
    inferno_clock += delta
    velocity = Vector3.ZERO
    move_and_slide()
    var offset = target.global_position-global_position
    offset.y = 0.0
    if offset.length() > 0.01:
        var angle = atan2(aim.x,aim.z)
        var desired = atan2(offset.x,offset.z)
        angle = rotate_toward(angle,desired,delta*0.70)
        aim = Vector3(sin(angle),0,cos(angle))
        visual_model.rotation.y = angle
    visual_reaches.clear()
    for i in range(13):
        var ray_angle = lerpf(-INFERNO_HALF_ANGLE,INFERNO_HALF_ANGLE,float(i)/12.0)
        visual_reaches.append(inferno_reach(aim.rotated(Vector3.UP,ray_angle)))
    draw_puffs(inferno_puffs,false)
    draw_puffs(inferno_smoke,true)
    draw_puffs(inferno_embers,false,true)
    inferno_light.position = aim*minf(1.8,inferno_reach(aim)*0.5)+Vector3(0,0.5,0)
    inferno_light.light_energy = 2.2+0.6*sin(inferno_clock*34.0)
    var distance = offset.length()
    if not inferno_hit and distance > 0.01 and distance <= INFERNO_RANGE and aim.dot(offset.normalized()) >= cos(INFERNO_HALF_ANGLE):
        if distance <= inferno_reach(offset.normalized())+0.02:
            inferno_hit = true
            get_parent().call("receive_damage")
            if inferno_left <= 0.0:
                return
    if inferno_left <= 0.0:
        stop_inferno()
        cooldown = 1.55 if combat_stage()==3 else 2.3
        update_hp()

func update_fury(delta: float) -> void:
    if combat_stage() < 3:
        return
    fury_clock += delta
    stage_light.show()
    stage_light.light_energy = 0.65+0.55*absf(sin(fury_clock*6.0))
    for i in range(fury_smoke.size()):
        var phase = fposmod(fury_clock*0.85+float(i)*0.618,1.0)
        var sprite = fury_smoke[i]
        sprite.position = Vector3(sin(float(i)*2.4)*0.25,0.8+phase*0.9,cos(float(i)*2.4)*0.25)
        sprite.scale = Vector3.ONE*(0.35+phase*0.65)
        sprite.modulate = Color(0.22,0.21,0.20,sin(phase*PI)*0.4)
        sprite.show()

func clear_attack() -> void:
    stop_inferno()
    if is_instance_valid(stage_light):
        stage_light.hide()
    for sprite in fury_smoke:
        sprite.hide()
    if is_instance_valid(ring):
        ring.hide()
    if is_instance_valid(beam):
        beam.hide()
    if is_instance_valid(laser_fx):
        laser_fx.hide()
    if is_instance_valid(hp_layer):
        hp_layer.hide()

func begin_attack(kind: int, offset: Vector3) -> void:
    attack_kind = kind
    attack_count += 1
    attack_left = 0.95 if combat_stage()==3 else 1.25
    velocity = Vector3.ZERO
    aim = offset.normalized()
    if aim == Vector3.ZERO:
        aim = direction
    visual_model.rotation.y = atan2(aim.x,aim.z)
    play_boss_sound("boss_charge")
    if kind == 3:
        draw_inferno_warning()
        play_boss_sound("boss_ignite")
        hp_label.text = "COLOSSUS  |  INFERNO — AFASTE-SE!"
    elif kind == 1:
        show_beam(false)
        hp_label.text = "COLOSSUS  |  CANHÃO DE ENERGIA!"
    else:
        ring.show()
        ring_material.albedo_color = Color(1,0.22,0.12,0.82)
        hp_label.text = "COLOSSUS  |  ONDA DE IMPACTO!"

func execute_attack() -> void:
    if attack_kind == 3:
        inferno_warning.hide()
        inferno_clock = 0.0
        inferno_hit = false
        inferno_left = INFERNO_DURATION
        inferno_root.show()
        inferno_light.visible = not inferno_low
        if is_instance_valid(inferno_voice):
            inferno_voice.play()
        hp_label.text = "COLOSSUS  |  INFERNO ATIVO!"
        return
    cooldown = 1.6 if combat_stage()==3 else 2.6
    flash_left = 0.30
    var offset = target.global_position-global_position
    offset.y = 0.0
    var damage = false
    if attack_kind == 1:
        show_beam(true)
        play_boss_sound("boss_cannon")
        var audio = get_parent().get("presentation")
        if is_instance_valid(audio):
            audio.shake_camera(0.085,0.15)
        var along = offset.dot(aim)
        damage = along >= 0.0 and along < beam_length() and (offset-aim*along).length() < 0.65
    else:
        ring_material.albedo_color = Color(1,0.75,0.15,0.95)
        ring.show()
        play_boss_sound("boss_impact")
        var audio = get_parent().get("presentation")
        if is_instance_valid(audio):
            audio.shake_camera(0.16,0.23)
        if horizontal_distance() < ATTACK_RADIUS and has_clear_path():
            damage = true
    update_hp()
    if damage:
        get_parent().call("receive_damage")

func _physics_process(delta: float) -> void:
    if armor <= 0 or not is_instance_valid(target):
        return
    update_fury(delta)
    if inferno_left > 0.0:
        update_inferno(delta)
        return
    if flash_left > 0.0:
        flash_left = maxf(0.0,flash_left-delta)
        if attack_kind == 1:
            animate_laser(flash_left/LASER_FLASH)
        if flash_left == 0.0:
            beam.hide()
            laser_fx.hide()
            ring.hide()
    cooldown = maxf(0.0,cooldown-delta)
    if attack_left > 0.0:
        attack_left = maxf(0.0,attack_left-delta)
        velocity = Vector3.ZERO
        move_and_slide()
        if attack_kind == 1:
            var charge = clampf(1.0-attack_left/1.25,0.0,1.0)
            laser_muzzle.scale = Vector3.ONE*(0.55+charge*0.85+0.07*sin(attack_left*35.0))
            laser_muzzle.modulate = Color(1,0.24+charge*0.6,0.06+charge*0.3,0.85)
            beam_mat.albedo_color.a = 0.42+0.20*absf(sin(attack_left*12.0))
        if attack_left == 0.0:
            execute_attack()
        return
    var offset = target.global_position-global_position
    offset.y = 0.0
    var distance = offset.length()
    if cooldown <= 0.0 and flash_left <= 0.0:
        var want_flame = attack_count%2==0 if combat_stage()==2 else attack_count%3==0
        if combat_stage() >= 2 and distance <= INFERNO_RANGE and distance > 0.1 and has_clear_path() and want_flame:
            begin_attack(3,offset)
            return
        if combat_stage()==3 and distance < ATTACK_RADIUS and has_clear_path() and attack_count%3==1:
            begin_attack(2,offset)
            return
        if distance <= CANNON_RANGE and distance > 0.1 and has_clear_path():
            begin_attack(1,offset)
            return
        if combat_stage()==3 and distance < ATTACK_RADIUS and has_clear_path():
            begin_attack(2,offset)
            return
    var speed = 3.65 if combat_stage()==3 else (3.0 if combat_stage()==2 else 2.55)
    var desired = Vector3.ZERO
    if distance < 1.05 and has_clear_path():
        desired = offset.normalized()
        waypoint = Vector3.INF
    else:
        if waypoint != Vector3.INF and global_position.distance_to(waypoint) < 0.08:
            waypoint = Vector3.INF
            blocked_cell = Vector2i(999,999)
        if waypoint == Vector3.INF:
            choose_waypoint()
        if waypoint != Vector3.INF:
            var next = waypoint-global_position
            next.y = 0.0
            desired = next.normalized()
            speed = minf(speed,next.length()/maxf(delta,0.001))
    var before = global_position
    velocity = desired*speed
    move_and_slide()
    if desired.length_squared() > 0.01:
        visual_model.rotation.y = lerp_angle(visual_model.rotation.y,atan2(desired.x,desired.z),minf(delta*10.0,1.0))
        stalled_time = stalled_time+delta if before.distance_to(global_position)<0.001 else 0.0
        if stalled_time > 0.5:
            if waypoint != Vector3.INF:
                blocked_cell = Vector2i(roundi(waypoint.x/1.55),roundi(waypoint.z/1.55))
            waypoint = Vector3.INF
            stalled_time = 0.0

func refresh_obstacles() -> void:
    grid.fill_solid_region(grid.region, false)

    for x in range(-6, 7, 2):
        for z in range(-6, 7, 2):
            grid.set_point_solid(Vector2i(x, z), true)

    for crate in get_tree().get_nodes_in_group("destructible"):
        if not is_instance_valid(crate):
            continue

        if crate.is_queued_for_deletion():
            continue

        var cell = Vector2i(
            roundi(crate.global_position.x / 1.55),
            roundi(crate.global_position.z / 1.55)
        )

        if grid.region.has_point(cell):
            grid.set_point_solid(cell, true)


func choose_waypoint() -> void:
    refresh_obstacles()

    var start: Vector2i = nearest_open_cell(global_position)

    var center = Vector3(
        start.x * 1.55,
        global_position.y,
        start.y * 1.55
    )

    # Center the robot before turning.
    if global_position.distance_to(center) > 0.08:
        waypoint = center
        return

    if chasing:
        var finish: Vector2i = nearest_open_cell(target.global_position)
        var path = grid.get_id_path(start, finish, true)

        if path.size() > 1:
            var next: Vector2i = path[1]

            if next != blocked_cell:
                previous_cell = start

                waypoint = Vector3(
                    next.x * 1.55,
                    global_position.y,
                    next.y * 1.55
                )

                return

    # Patrol if no usable route exists.
    var options: Array[Vector2i] = []

    for step in [
        Vector2i.LEFT,
        Vector2i.RIGHT,
        Vector2i.UP,
        Vector2i.DOWN
    ]:
        var cell: Vector2i = start + step

        if not grid.region.has_point(cell):
            continue

        if grid.is_point_solid(cell):
            continue

        if cell == blocked_cell:
            continue

        options.append(cell)

    if options.size() > 1:
        options.erase(previous_cell)

    if options.is_empty():
        blocked_cell = Vector2i(999, 999)
        return

    var chosen: Vector2i = options.pick_random()

    previous_cell = start

    waypoint = Vector3(
        chosen.x * 1.55,
        global_position.y,
        chosen.y * 1.55
    )


func nearest_open_cell(at: Vector3) -> Vector2i:
    var best = Vector2i.ZERO
    var best_distance: float = INF

    for x in range(-7, 8):
        for z in range(-7, 8):
            var cell = Vector2i(x, z)

            if grid.is_point_solid(cell):
                continue

            var point = Vector2(x * 1.55, z * 1.55)

            var distance = point.distance_squared_to(
                Vector2(at.x, at.z)
            )

            if distance < best_distance:
                best_distance = distance
                best = cell

    return best


func has_clear_path() -> bool:
    var offset: Vector3 = target.global_position - global_position
    offset.y = 0.0

    if offset.length() < 0.01:
        return true

    var heading = offset.normalized()

    var side = Vector3(
        -heading.z, 0.0, heading.x
    )

    var space = get_world_3d().direct_space_state

    for lane in [-0.43, 0.0, 0.43]:
        var origin = global_position + side * lane

        var query = PhysicsRayQueryParameters3D.create(
            origin,
            origin + offset,
            1,
            [get_rid(), target.get_rid()]
        )

        if not space.intersect_ray(query).is_empty():
            return false

    return true


func install_colossus_model() -> bool:
    var resource_path = "res://assets/enemies/colossus/colossus_animated.glb"
    if not ResourceLoader.exists(resource_path):
        resource_path = "res://assets/enemies/colossus/colossus.glb"

    if not ResourceLoader.exists(resource_path):
        push_warning("COLOSSUS model not imported; using fallback.")
        return false

    var scene = load(resource_path) as PackedScene
    if scene == null:
        return false

    var robot = scene.instantiate() as Node3D
    if robot == null:
        return false

    var old_parts = visual_model.get_children()
    var holder = Node3D.new()
    visual_model.add_child(holder)

    var pivot = Node3D.new()
    holder.add_child(pivot)
    pivot.rotation_degrees.y = COLOSSUS_MODEL_YAW_DEGREES
    pivot.add_child(robot)

    var bounds = AABB()
    var found = false
    var meshes = robot.find_children("*", "MeshInstance3D", true, false)
    if robot is MeshInstance3D:
        meshes.append(robot)

    for node in meshes:
        var mesh_node = node as MeshInstance3D
        if mesh_node.mesh == null:
            continue
        var relative = holder.global_transform.affine_inverse() * mesh_node.global_transform
        var local_bounds = relative * mesh_node.get_aabb()
        if not found:
            bounds = local_bounds
            found = true
        else:
            bounds = bounds.merge(local_bounds)

    var largest = maxf(bounds.size.x, bounds.size.z)
    if not found or largest < 0.001:
        holder.queue_free()
        return false

    var model_scale = minf(1.26 / largest, 2.35 / maxf(bounds.size.y, 0.001))
    holder.scale = Vector3.ONE * model_scale
    var center = bounds.get_center()
    holder.position = Vector3(
        -center.x * model_scale,
        -0.53 - bounds.position.y * model_scale,
        -center.z * model_scale
    )


    for part in old_parts:
        visual_model.remove_child(part)
        part.queue_free()

    configure_colossus_walk(robot)
    print("COLOSSUS 3D MODEL READY: ", resource_path)
    return true


func configure_colossus_walk(robot: Node3D) -> void:
    var players = robot.find_children("*", "AnimationPlayer", true, false)
    for node in players:
        var animator = node as AnimationPlayer
        for clip in animator.get_animation_list():
            if not String(clip).to_lower().contains("walk"):
                continue
            walk_animation = clip
            var walk = animator.get_animation(clip)
            walk.loop_mode = Animation.LOOP_LINEAR
            walk_animator = animator
            walk_animator.play(walk_animation)
            walk_animator.advance(0.0)
            walk_animator.pause()
            print("COLOSSUS WALK ANIMATION READY: ", walk_animation)
            return

    push_warning("COLOSSUS walk animation not found; model remains static.")
