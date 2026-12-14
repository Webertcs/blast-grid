extends "res://scripts/enemies/sentinel.gd"

const MAX_ARMOR = 8
const COLOSSUS_MODEL_YAW_DEGREES = 0.0
const ATTACK_RADIUS = 2.2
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
    make_attack_ring()
    make_hp_panel()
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
            hp_label.text += "  •  FASE 2"

func receive_blast(source_id: int) -> bool:
    if received_blasts.has(source_id):
        return false
    received_blasts[source_id] = true
    armor = maxi(0,armor-1)
    update_hp()
    return armor == 0

func horizontal_distance() -> float:
    if not is_instance_valid(target):
        return INF
    var offset = target.global_position-global_position
    offset.y = 0
    return offset.length()

func clear_attack() -> void:
    if is_instance_valid(ring):
        ring.hide()
    if is_instance_valid(hp_layer):
        hp_layer.hide()

func _physics_process(delta: float) -> void:
    if armor <= 0:
        return
    cooldown = maxf(0.0,cooldown-delta)
    if attack_left > 0:
        attack_left -= delta
        velocity = Vector3.ZERO
        move_and_slide()
        if attack_left > 0:
            ring_material.albedo_color.a = 0.35+0.55*absf(sin(attack_left*13.0))
            return
        ring.hide()
        cooldown = 2.2 if armor <= 4 else 3.5
        # A pillar/wall can shield the player from this fictional energy pulse.
        if horizontal_distance() < ATTACK_RADIUS and is_instance_valid(target):
            var origin = global_position+Vector3(0,0.15,0)
            var destination = target.global_position+Vector3(0,0.7,0)
            var query = PhysicsRayQueryParameters3D.create(origin,destination,1,[get_rid()])
            var hit = get_world_3d().direct_space_state.intersect_ray(query)
            if hit.is_empty() or hit.get("collider") == target:
                get_parent().call("receive_damage")
        update_hp()
        return
    if cooldown <= 0.0 and horizontal_distance() <= ATTACK_RADIUS:
        attack_left = 1.25
        velocity = Vector3.ZERO
        ring.show()
        hp_label.text = "COLOSSUS  |  AFASTE-SE!"
        return
    var offset = corners[corner]-global_position
    offset.y = 0.0
    if offset.length() < 0.20:
        corner = (corner+1)%corners.size()
        return
    direction = offset.normalized()
    velocity = direction*(2.1 if armor <= 4 else 1.45)
    move_and_slide()
    visual_model.rotation.y = lerp_angle(visual_model.rotation.y,atan2(direction.x,direction.z),minf(delta*7.0,1.0))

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
