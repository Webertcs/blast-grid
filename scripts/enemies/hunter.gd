extends "res://scripts/enemies/sentinel.gd"

const CHASE_SPEED = 3.0
const DETECTION_RANGE = 8.0
const ESCAPE_RANGE = 10.0
const ROUTE_INTERVAL = 0.35
const HUNTER_MODEL_YAW_DEGREES = 0.0

var target: CharacterBody3D
var chasing: bool = false
var route_timer: float = 0.0
var direct_chase: bool = false

var grid = AStarGrid2D.new()
var route: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
    super._ready()

    add_to_group("hunters")

    grid.region = Rect2i(-7, -7, 15, 15)
    grid.cell_size = Vector2(1.55, 1.55)
    grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
    grid.update()

    customize_hunter()
    set_process(is_instance_valid(walk_animator))

    print("HUNTER READY!")


var waypoint: Vector3 = Vector3.INF
var previous_cell: Vector2i = Vector2i(999, 999)
var blocked_cell: Vector2i = Vector2i(999, 999)
var stalled_time: float = 0.0


func _process(delta: float) -> void:
    if is_instance_valid(walk_animator):
        walk_animator.speed_scale = CHASE_SPEED / SPEED if chasing else 1.0

    super._process(delta)


func _physics_process(delta: float) -> void:
    if not is_instance_valid(target):
        super._physics_process(delta)
        return

    var offset: Vector3 = target.global_position - global_position
    offset.y = 0.0

    var distance: float = offset.length()

    if not chasing and distance <= DETECTION_RANGE:
        chasing = true
        print("HUNTER: TARGET DETECTED!")

    elif chasing and distance > ESCAPE_RANGE:
        chasing = false
        print("HUNTER: TARGET LOST!")

    var desired: Vector3 = Vector3.ZERO
    var speed: float = CHASE_SPEED if chasing else SPEED

    # Direct contact only when the path is clear.
    if chasing and distance < 1.1 and has_clear_path():
        desired = offset.normalized()
        waypoint = Vector3.INF

    else:
        if waypoint != Vector3.INF:
            if global_position.distance_to(waypoint) < 0.06:
                waypoint = Vector3.INF
                blocked_cell = Vector2i(999, 999)

        if waypoint == Vector3.INF:
            choose_waypoint()

        if waypoint != Vector3.INF:
            var step: Vector3 = waypoint - global_position
            step.y = 0.0

            desired = step.normalized()
            speed = minf(speed, step.length() / maxf(delta, 0.001))

    var before: Vector3 = global_position

    velocity = desired * speed
    move_and_slide()

    if desired.length() > 0.01:
        visual_model.rotation.y = lerp_angle(
            visual_model.rotation.y,
            atan2(desired.x, desired.z),
            minf(delta * 12.0, 1.0)
        )

        if before.distance_to(global_position) < 0.001:
            stalled_time += delta
        else:
            stalled_time = 0.0

        if stalled_time > 0.5:
            if waypoint != Vector3.INF:
                blocked_cell = Vector2i(
                    roundi(waypoint.x / 1.55),
                    roundi(waypoint.z / 1.55)
                )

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


func customize_hunter() -> void:
    var imported = install_hunter_model()
    if not imported:
        for part in visual_model.get_children():
            var instance = part as MeshInstance3D

            if instance == null:
                continue

            var primitive = instance.mesh as PrimitiveMesh

            if primitive == null:
                continue

            var mat = primitive.material as StandardMaterial3D

            if mat == null:
                continue

            if mat.emission_enabled:
                mat.albedo_color = Color("#FF9500")
                mat.emission = Color("#FF9500")
                mat.emission_energy_multiplier = 3.0

        var armor = StandardMaterial3D.new()
        armor.albedo_color = Color("#344454")
        armor.metallic = 0.8
        armor.roughness = 0.3

        var wing = BoxMesh.new()
        wing.size = Vector3(0.20, 0.26, 0.45)
        wing.material = armor

        add_part(wing, Vector3(-0.34, 0.0, 0.0))
        add_part(wing, Vector3(0.34, 0.0, 0.0))

    var identifier = Label3D.new()
    identifier.text = "HUNTER"
    identifier.position = Vector3(0.0, 0.75, 0.0)
    identifier.font_size = 32
    identifier.pixel_size = 0.008
    identifier.modulate = Color("#FFAA33")
    identifier.billboard = BaseMaterial3D.BILLBOARD_ENABLED

    add_child(identifier)


func install_hunter_model() -> bool:
    var resource_path = "res://assets/enemies/hunter/hunter_animated.glb"
    if not ResourceLoader.exists(resource_path):
        resource_path = "res://assets/enemies/hunter/hunter.glb"

    if not ResourceLoader.exists(resource_path):
        push_warning("HUNTER model not imported; using fallback.")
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
    pivot.rotation_degrees.y = HUNTER_MODEL_YAW_DEGREES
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

    var model_scale = minf(0.92 / largest, 1.0 / maxf(bounds.size.y, 0.001))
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

    configure_hunter_walk(robot)
    print("HUNTER 3D MODEL READY: ", resource_path)
    return true


func configure_hunter_walk(robot: Node3D) -> void:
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
            print("HUNTER WALK ANIMATION READY: ", walk_animation)
            return

    push_warning("HUNTER walk animation not found; model remains static.")
