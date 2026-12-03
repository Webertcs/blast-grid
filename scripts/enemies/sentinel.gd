extends CharacterBody3D

const SPEED = 2.0

var direction: Vector3 = Vector3.FORWARD
var turn_timer: float = 0.0
var visual_model: Node3D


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