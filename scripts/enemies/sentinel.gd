extends CharacterBody3D

const SPEED = 2.0

var direction: Vector3 = Vector3.FORWARD
var turn_timer: float = 0.0
var visual_model: Node3D
var walk_animator: AnimationPlayer
var walk_animation: StringName = &""


func _ready() -> void:
    add_to_group("enemies")

    collision_layer = 2
    collision_mask = 3
    motion_mode = CharacterBody3D.MOTION_MODE_FLOATING

    var collision = CollisionShape3D.new()
    var shape = SphereShape3D.new()
    shape.radius = 0.42
    collision.shape = shape
    add_child(collision)

    create_robot()

    var directions: Array[Vector3] = [
        Vector3.LEFT,
        Vector3.RIGHT,
        Vector3.FORWARD,
        Vector3.BACK
    ]

    direction = directions[randi_range(0, 3)]
    turn_timer = randf_range(1.8, 3.0)
    set_process(is_instance_valid(walk_animator))


func _process(_delta: float) -> void:
    if not is_instance_valid(walk_animator):
        return

    var moving = is_physics_processing() and get_real_velocity().length_squared() > 0.01

    if moving:
        if not walk_animator.is_playing():
            walk_animator.play(walk_animation)
    elif walk_animator.is_playing():
        walk_animator.pause()


func _physics_process(delta: float) -> void:
    turn_timer -= delta

    if turn_timer <= 0.0:
        change_direction()

    velocity = direction * SPEED

    move_and_slide()

    if is_on_wall():
        change_direction()

    visual_model.rotation.y = lerp_angle(
        visual_model.rotation.y,
        atan2(direction.x, direction.z),
        minf(delta * 12.0, 1.0)
    )


func change_direction() -> void:
    var angle: float = PI * 0.5

    if randf() < 0.5:
        angle = -angle

    if randf() < 0.25:
        angle = PI

    direction = direction.rotated(
        Vector3.UP, angle
    ).normalized()

    turn_timer = randf_range(1.8, 3.0)


func create_robot() -> void:
    visual_model = Node3D.new()
    add_child(visual_model)

    if get_script().resource_path == "res://scripts/enemies/sentinel.gd":
        if install_sentinel_model():
            return

    var metal = StandardMaterial3D.new()
    metal.albedo_color = Color("#61788A")
    metal.metallic = 0.75
    metal.roughness = 0.35

    var dark = StandardMaterial3D.new()
    dark.albedo_color = Color("#18232E")
    dark.metallic = 0.6

    var red = StandardMaterial3D.new()
    red.albedo_color = Color("#FF2020")
    red.emission_enabled = true
    red.emission = Color("#FF1010")
    red.emission_energy_multiplier = 3.0

    var body_mesh = SphereMesh.new()
    body_mesh.radius = 0.40
    body_mesh.height = 0.80
    body_mesh.radial_segments = 16
    body_mesh.rings = 8
    body_mesh.material = metal

    add_part(body_mesh, Vector3.ZERO)

    var base_mesh = CylinderMesh.new()
    base_mesh.top_radius = 0.35
    base_mesh.bottom_radius = 0.30
    base_mesh.height = 0.18
    base_mesh.radial_segments = 12
    base_mesh.material = dark

    add_part(base_mesh, Vector3(0, -0.28, 0))

    var eye_mesh = SphereMesh.new()
    eye_mesh.radius = 0.16
    eye_mesh.height = 0.32
    eye_mesh.radial_segments = 12
    eye_mesh.rings = 6
    eye_mesh.material = red

    add_part(eye_mesh, Vector3(0, 0.12, 0.32))

    var sensor_mesh = SphereMesh.new()
    sensor_mesh.radius = 0.10
    sensor_mesh.height = 0.20
    sensor_mesh.material = red

    add_part(sensor_mesh, Vector3(0, 0.36, 0))


func add_part(mesh: Mesh, at: Vector3) -> void:
    var part = MeshInstance3D.new()
    part.mesh = mesh
    part.position = at
    visual_model.add_child(part)


func install_sentinel_model() -> bool:
    var resource_path = "res://assets/enemies/sentinel/sentinel.glb"
    var animated_path = "res://assets/enemies/sentinel/sentinel_animated.glb"

    if ResourceLoader.exists(animated_path):
        resource_path = animated_path

    if not ResourceLoader.exists(resource_path):
        push_warning("SENTINEL model not imported.")
        return false

    var scene = load(resource_path) as PackedScene

    if scene == null:
        return false

    var holder = Node3D.new()
    visual_model.add_child(holder)

    var robot = scene.instantiate() as Node3D

    if robot == null:
        holder.queue_free()
        return false

    holder.add_child(robot)

    var bounds = AABB()
    var found = false

    var meshes = robot.find_children(
        "*", "MeshInstance3D", true, false
    )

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

    if not found:
        holder.queue_free()
        return false

    var largest = maxf(bounds.size.x, bounds.size.z)

    if largest < 0.001:
        holder.queue_free()
        return false

    var model_scale = minf(
        0.82 / largest,
        1.15 / maxf(bounds.size.y, 0.001)
    )

    holder.scale = Vector3.ONE * model_scale

    var center = bounds.get_center()

    holder.position = Vector3(
        -center.x * model_scale,
        -0.53 - bounds.position.y * model_scale,
        -center.z * model_scale
    )

    configure_walk_animation(robot)

    print("SENTINEL 3D MODEL READY!")

    return true


func configure_walk_animation(robot: Node3D) -> void:
    var animator = robot.find_child("AnimationPlayer", true, false) as AnimationPlayer

    if animator == null:
        return

    for clip in animator.get_animation_list():
        if String(clip).to_lower().contains("walk"):
            walk_animation = clip
            break

    if walk_animation == &"":
        for clip in animator.get_animation_list():
            if clip != &"RESET":
                walk_animation = clip
                break

    if walk_animation == &"":
        return

    var walk = animator.get_animation(walk_animation)
    walk.loop_mode = Animation.LOOP_LINEAR
    walk_animator = animator
    walk_animator.play(walk_animation)
    walk_animator.advance(0.0)
    walk_animator.pause()
    print("SENTINEL WALK ANIMATION READY: ", walk_animation)
