extends CharacterBody3D

const Grid = preload("res://scripts/systems/arena_grid.gd")

var marker = preload("res://scripts/components/contact_marker.gd").new()
const SPEED = 2.0

# Measure net progress, not per-frame velocity: bouncing between two faces
# can look like movement even when a robot never leaves the same cell.
const PROGRESS_RADIUS = 0.34
const STALL_SECONDS = 0.34
var progress_anchor := Vector3.INF
var stalled_time := 0.0
var traffic_probe := KinematicCollision3D.new()
var patrol_goal := Vector3.INF
var recovery_goal := Vector3.INF
var recovery_time := 0.0
var last_escape := Vector3.ZERO
var blocked_cell := Vector2i(999,999)
var blocked_left := 0.0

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
    marker.attach(self, 0.55, 0.49, Color(1.0,0.41,0.28,0.55))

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
            walk_animator.play(walk_animation, 0.12)
    elif walk_animator.is_playing():
        walk_animator.pause()


var tactics

func _physics_process(delta: float) -> void:
    if tactics and tactics.tick(self, delta):
        return
    patrol(delta, SPEED)


func patrol(delta: float, speed: float) -> void:
    if recover_motion(delta, speed):
        return
    turn_timer -= delta
    if patrol_goal == Vector3.INF or global_position.distance_to(patrol_goal) < 0.002:
        var center := global_position.snapped(Vector3(Grid.STEP, 0, Grid.STEP))
        if global_position.distance_to(center) > 0.02 and not test_move(global_transform, center - global_position):
            patrol_goal = center
        else:
            var heading := patrol_heading()
            if heading == Vector3.ZERO:
                velocity = Vector3.ZERO
                track_progress(delta, direction)
                return
            direction = heading
            patrol_goal = center + direction * Grid.STEP
    var offset := patrol_goal - global_position
    velocity = offset.normalized() * minf(speed, offset.length() / delta)
    # Include one step of oncoming travel before two patrols share a gap.
    if yield_to_robot(delta):
        patrol_goal = Vector3.INF
        return
    move_and_slide()
    if track_progress(delta, direction) or is_on_wall():
        patrol_goal = Vector3.INF
        if is_on_wall() and recovery_goal == Vector3.INF:
            # An oncoming robot can enter a previously clear step.
            # Yield immediately instead of repeatedly approaching its centre.
            var collision := get_last_slide_collision()
            if collision and collision.get_collider() is CharacterBody3D:
                start_escape(direction)
    face_patrol(delta)


func yield_to_robot(delta: float) -> bool:
    if velocity.is_zero_approx():
        return false
    var motion := velocity.normalized() * (velocity.length() + 3.0) * delta
    if not test_move(global_transform, motion, traffic_probe):
        return false
    var other := traffic_probe.get_collider() as CharacterBody3D
    if other == null or not other.is_in_group("enemies"):
        return false
    var intended := velocity.normalized()
    start_escape(intended)
    if recovery_goal == Vector3.INF:
        return false
    velocity = Vector3.ZERO
    return true


func patrol_heading() -> Vector3:
    # Turns only at cell centres. Sweep the real sphere, including other
    # robots, through the entire next step before committing to the turn.
    var options: Array[Vector3] = []
    for axis: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
        if not test_move(global_transform, axis * Grid.STEP):
            options.append(axis)
    if options.is_empty():
        return Vector3.ZERO
    if turn_timer > 0.0 and direction in options:
        return direction
    turn_timer = randf_range(1.8, 3.0)
    if options.size() > 1:
        options.erase(direction)
    return options.pick_random()


func open_heading(failed: Vector3) -> Vector3:
    var best := Vector3.ZERO
    var best_score := -INF
    for axis: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
        if test_move(global_transform, axis * 0.55):
            continue
        var score := 2.0 if not test_move(global_transform, axis * Grid.STEP) else 0.0
        score -= maxf(0.0, axis.dot(failed)) * 4.0
        if axis == last_escape:
            score -= 0.6
        score += randf() * 0.3
        if score > best_score:
            best_score = score
            best = axis
    return best


func refresh_route(grid: AStarGrid2D) -> void:
    Grid.refresh(grid, get_tree())
    # Never mark our own centre solid while trying to recover.
    var here := Vector2i(roundi(position.x / Grid.STEP), roundi(position.z / Grid.STEP))
    if blocked_left > 0.0 and grid.region.has_point(blocked_cell) and here != blocked_cell:
        grid.set_point_solid(blocked_cell)


func track_route(delta: float, desired: Vector3, goal: Vector3) -> Vector3:
    if not track_progress(delta, desired):
        return goal
    if goal != Vector3.INF:
        blocked_cell = Vector2i(roundi(goal.x / Grid.STEP), roundi(goal.z / Grid.STEP))
        blocked_left = 1.35
    return Vector3.INF


func track_progress(delta: float, intended: Vector3) -> bool:
    if global_position.distance_to(progress_anchor) >= PROGRESS_RADIUS:
        progress_anchor = global_position
        stalled_time = 0.0
        last_escape = Vector3.ZERO
        return false
    stalled_time += delta
    if stalled_time < STALL_SECONDS:
        return false
    stalled_time = 0.0
    start_escape(intended)
    return true


func start_escape(intended: Vector3) -> void:
    var escape := open_heading(intended)
    if escape != Vector3.ZERO:
        last_escape = escape
        direction = escape
        # Reach the next grid axis before handing control back to A*.
        var along := global_position.dot(escape)
        var distance := (floorf((along + 0.50) / Grid.STEP) + 1.0) * Grid.STEP - along
        recovery_goal = global_position + escape * distance
        recovery_time = 1.8
        turn_timer = 0.8


func recover_motion(delta: float, speed: float) -> bool:
    if recovery_goal == Vector3.INF:
        return false
    var offset := recovery_goal - global_position
    recovery_time -= delta
    if offset.dot(direction) <= 0.035 or recovery_time <= 0.0:
        recovery_goal = Vector3.INF
        return false
    velocity = direction * minf(speed, offset.dot(direction) / delta)
    move_and_slide()
    face_patrol(delta)
    if is_on_wall():
        recovery_goal = Vector3.INF
    return true


func face_patrol(delta: float) -> void:

    visual_model.rotation.y = lerp_angle(
        visual_model.rotation.y,
        atan2(direction.x, direction.z),
        minf(delta * 12.0, 1.0)
    )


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
