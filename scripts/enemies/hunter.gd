extends "res://scripts/enemies/sentinel.gd"

const CHASE_SPEED = 3.0
const DETECTION_RANGE = 8.0
const ESCAPE_RANGE = 10.0
const ROUTE_INTERVAL = 0.35

var target: CharacterBody3D
var chasing: bool = false
var route_timer: float = 0.0
var direct_chase: bool = false

var grid = AStarGrid2D.new()
var route: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
    super._ready()

    add_to_group("hunters")

    grid.region = Rect2i(-5, -5, 11, 11)
    grid.cell_size = Vector2(2.0, 2.0)
    grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
    grid.update()

    customize_hunter()

    print("HUNTER READY!")


func _physics_process(delta: float) -> void:
    if not is_instance_valid(target):
        super._physics_process(delta)
        return

    var offset: Vector3 = target.global_position - global_position
    offset.y = 0.0

    var distance: float = offset.length()

    if not chasing and distance <= DETECTION_RANGE:
        chasing = true
        route_timer = 0.0

        print("HUNTER: TARGET DETECTED!")

    elif chasing and distance > ESCAPE_RANGE:
        chasing = false
        route.clear()

        print("HUNTER: TARGET LOST!")

    if not chasing:
        super._physics_process(delta)
        return

    route_timer -= delta

    if route_timer <= 0.0:
        refresh_route()
        route_timer = ROUTE_INTERVAL

    var desired: Vector3 = Vector3.ZERO

    if direct_chase:
        desired = offset.normalized()

    else:
        while not route.is_empty():
            var waypoint: Vector2 = route[0]

            var step_direction = Vector3(
                waypoint.x - global_position.x,
                0.0,
                waypoint.y - global_position.z
            )

            if step_direction.length() < 0.20:
                route.remove_at(0)
            else:
                desired = step_direction.normalized()
                break

    velocity = desired * CHASE_SPEED

    move_and_slide()

    if desired.length() > 0.0:
        visual_model.rotation.y = lerp_angle(
            visual_model.rotation.y,
            atan2(desired.x, desired.z),
            minf(delta * 12.0, 1.0)
        )


func refresh_route() -> void:
    direct_chase = has_clear_path()

    if direct_chase:
        route.clear()
        return

    grid.fill_solid_region(grid.region, false)

    # Reinforced pillars
    for x in [-3, -1, 1, 3]:
        for z in [-3, -1, 1, 3]:
            grid.set_point_solid(Vector2i(x, z), true)

    # Existing cargo crates
    for crate in get_tree().get_nodes_in_group("destructible"):
        if not is_instance_valid(crate):
            continue

        if crate.is_queued_for_deletion():
            continue

        var cell = Vector2i(
            roundi(crate.global_position.x / 2.0),
            roundi(crate.global_position.z / 2.0)
        )

        if grid.region.has_point(cell):
            grid.set_point_solid(cell, true)

    var start = nearest_open_cell(global_position)
    var finish = nearest_open_cell(target.global_position)

    route = grid.get_point_path(start, finish)


func nearest_open_cell(at: Vector3) -> Vector2i:
    var best = Vector2i.ZERO
    var best_distance: float = INF

    for x in range(-5, 6):
        for z in range(-5, 6):
            var cell = Vector2i(x, z)

            if grid.is_point_solid(cell):
                continue

            var point = Vector2(x * 2.0, z * 2.0)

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