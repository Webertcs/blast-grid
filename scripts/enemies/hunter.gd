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

    grid.region = Grid.REGION
    grid.cell_size = Vector2(Grid.STEP, Grid.STEP)
    grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
    grid.update()

    customize_hunter()
    set_process(is_instance_valid(walk_animator))

    print("HUNTER READY!")


var waypoint: Vector3 = Vector3.INF
var previous_cell: Vector2i = Vector2i(999, 999)


func _process(delta: float) -> void:
    if is_instance_valid(walk_animator):
        walk_animator.speed_scale = CHASE_SPEED / SPEED if chasing else 1.0

    super._process(delta)


func _physics_process(delta: float) -> void:
    if tactics and tactics.tick(self, delta):
        return
    if not is_instance_valid(target):
        super._physics_process(delta)
        return

    var offset: Vector3 = target.global_position - global_position
    offset.y = 0.0

    var distance: float = offset.length()

    if not chasing and distance <= DETECTION_RANGE:
        chasing = true
        marker.highlight(Color("#FFD14F"), 0.75, 2)
        print("HUNTER: TARGET DETECTED!")

    elif chasing and distance > ESCAPE_RANGE and not is_in_group("reactor_drones"):
        chasing = false
        print("HUNTER: TARGET LOST!")

    blocked_left -= delta
    if blocked_left <= 0.0:
        blocked_cell = Vector2i(999, 999)
    if recover_motion(delta, CHASE_SPEED if chasing else SPEED):
        return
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


    velocity = desired * speed
    if yield_to_robot(delta):
        waypoint = Vector3.INF
        return
    move_and_slide()

    if desired.length() > 0.01:
        visual_model.rotation.y = lerp_angle(
            visual_model.rotation.y,
            atan2(desired.x, desired.z),
            minf(delta * 12.0, 1.0)
        )

    waypoint = track_route(delta, desired, waypoint)


func refresh_obstacles() -> void:
    refresh_route(grid)


func pursuit_goal() -> Vector3:
    return target.global_position

func choose_waypoint() -> void:
    refresh_obstacles()

    var start: Vector2i = nearest_open_cell(global_position)

    var center = Vector3(
        start.x * Grid.STEP,
        global_position.y,
        start.y * Grid.STEP
    )

    # Center the robot before turning.
    if global_position.distance_to(center) > 0.08:
        waypoint = center
        return

    if chasing:
        var finish: Vector2i = nearest_open_cell(pursuit_goal())
        var path = grid.get_id_path(start, finish, true)

        if path.size() > 1:
            var next: Vector2i = path[1]

            previous_cell = start
            waypoint = Vector3(next.x * Grid.STEP, global_position.y, next.y * Grid.STEP)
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


        options.append(cell)

    if options.size() > 1:
        options.erase(previous_cell)

    if options.is_empty():
        blocked_cell = Vector2i(999, 999)
        return

    var chosen: Vector2i = options.pick_random()

    previous_cell = start

    waypoint = Vector3(
        chosen.x * Grid.STEP,
        global_position.y,
        chosen.y * Grid.STEP
    )


func nearest_open_cell(at: Vector3) -> Vector2i:
    var best = Vector2i.ZERO
    var best_distance: float = INF

    for x in range(grid.region.position.x, grid.region.end.x):
        for z in range(grid.region.position.y, grid.region.end.y):
            var cell = Vector2i(x, z)

            if grid.is_point_solid(cell):
                continue

            var point = Vector2(x * Grid.STEP, z * Grid.STEP)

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
