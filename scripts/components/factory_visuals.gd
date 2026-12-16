extends Node3D

const Grid = preload("res://scripts/systems/arena_grid.gd")

var materials: Dictionary = {}
var batches: Dictionary = {}


func _ready() -> void:
    name = "IndustrialVisuals"

    create_materials()
    adjust_lighting()
    create_floor()
    create_pillars()
    create_walls()
    create_grilles()
    create_exit_frame()
    create_signs()
    render_batches()

    print("FACTORY VISUALS V1 READY!")


func create_materials() -> void:
    material("floor_a", "#46515B", 0.35, 0.78)
    material("floor_b", "#3D4852", 0.35, 0.78)
    material("floor_c", "#424C55", 0.35, 0.78)
    material("floor_d", "#4B555D", 0.35, 0.78)

    material("steel", "#71808C", 0.65, 0.42)
    material("armor", "#394A5B", 0.55, 0.55)
    material("dark", "#202932", 0.3, 0.7)
    material("black", "#111920", 0.2, 0.8)
    material("bolt", "#9BA9B5", 0.65, 0.4)

    material("yellow", "#DDAA28", 0.1, 0.6)
    material("scratch", "#56616A", 0.2, 0.85)
    material("pipe", "#667784", 0.6, 0.45)

    material("amber", "#FFAA22", 0.0, 0.5, 1.4)
    material("cyan", "#58B8DA", 0.0, 0.5, 0.8)


func material(
    key: String,
    hex: String,
    metal: float,
    roughness: float,
    glow: float = 0.0
) -> void:

    var mat = StandardMaterial3D.new()

    mat.albedo_color = Color(hex)
    mat.metallic = metal
    mat.roughness = roughness

    if glow > 0.0:
        mat.emission_enabled = true
        mat.emission = Color(hex)
        mat.emission_energy_multiplier = glow

    materials[key] = mat
    batches[key] = []


func part(
    key: String,
    at: Vector3,
    dimensions: Vector3,
    angle: float = 0.0
) -> void:

    var basis = Basis(
        Vector3.UP, angle
    ).scaled(dimensions)

    var transform = Transform3D(basis, at)

    batches[key].append(transform)


func render_batches() -> void:
    for key in batches.keys():
        var transforms: Array = batches[key]

        if transforms.is_empty():
            continue

        var mesh = BoxMesh.new()
        mesh.size = Vector3.ONE
        mesh.material = materials[key]

        var multi = MultiMesh.new()
        multi.transform_format = MultiMesh.TRANSFORM_3D
        multi.mesh = mesh
        multi.instance_count = transforms.size()

        for i in range(transforms.size()):
            multi.set_instance_transform(
                i, transforms[i]
            )

        var instance = MultiMeshInstance3D.new()

        instance.name = "Detail_" + str(key)
        instance.multimesh = multi

        instance.cast_shadow = (
            GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        )

        add_child(instance)


func create_floor() -> void:
    var rng = RandomNumberGenerator.new()
    rng.seed = 2801

    var tiles = [
        "floor_a",
        "floor_b",
        "floor_c",
        "floor_d"
    ]

    for x in range(-11, 12, 2):
        for z in range(-11, 12, 2):

            var key = tiles[rng.randi_range(0, 3)]

            part(
                key,
                Vector3(x, 0.004, z),
                Vector3(1.96, 0.008, 1.96)
            )

            for dx in [-0.82, 0.82]:
                for dz in [-0.82, 0.82]:

                    part(
                        "dark",
                        Vector3(
                            x + dx,
                            0.012,
                            z + dz
                        ),
                        Vector3(0.055, 0.008, 0.055)
                    )

            if rng.randf() < 0.35:
                for i in range(3):

                    part(
                        "scratch",
                        Vector3(
                            x + rng.randf_range(-0.5, 0.5),
                            0.013,
                            z + rng.randf_range(-0.5, 0.5)
                        ),
                        Vector3(
                            rng.randf_range(0.1, 0.45),
                            0.006,
                            0.015
                        ),
                        rng.randf_range(-0.3, 0.3)
                    )


func create_pillars() -> void:
    for xi in range(-6, 7, 2):
        for zi in range(-6, 7, 2):
            var x = float(xi) * Grid.STEP
            var z = float(zi) * Grid.STEP

            # Reinforced top
            part(
                "steel",
                Vector3(x, 1.72, z),
                Vector3(1.72, 0.06, 1.72)
            )

            part(
                "armor",
                Vector3(x, 1.77, z),
                Vector3(1.50, 0.06, 1.50)
            )

            # Central machinery panel
            part(
                "black",
                Vector3(x, 1.81, z),
                Vector3(0.76, 0.035, 0.76)
            )

            for i in range(-3, 4):
                part(
                    "steel",
                    Vector3(x, 1.84, z + i * 0.095),
                    Vector3(0.64, 0.035, 0.045)
                )

            # Corner bolts
            for dx in [-0.70, 0.70]:
                for dz in [-0.70, 0.70]:

                    part(
                        "bolt",
                        Vector3(x + dx, 1.79, z + dz),
                        Vector3(0.09, 0.06, 0.09)
                    )

            # Status indicators
            part(
                "amber",
                Vector3(x, 1.83, z + 0.47),
                Vector3(0.40, 0.025, 0.065)
            )

            # Front reinforcement
            part(
                "dark",
                Vector3(x, 0.85, z + 0.935),
                Vector3(1.12, 0.85, 0.035)
            )

            for i in range(-2, 3):
                part(
                    "armor",
                    Vector3(
                        x + i * 0.18,
                        0.85,
                        z + 0.96
                    ),
                    Vector3(0.08, 0.65, 0.025)
                )


func create_walls() -> void:

    # Upper wall rail
    part(
        "dark",
        Vector3(0, 1.85, -11.8),
        Vector3(24, 0.10, 0.46)
    )

    for x in [-11.8, 11.8]:

        part(
            "dark",
            Vector3(x, 0.70, 0),
            Vector3(0.46, 0.10, 24)
        )

    part(
        "dark",
        Vector3(0, 0.65, 11.8),
        Vector3(24, 0.10, 0.46)
    )

    # Utility conduits
    for y in [0.55, 1.15]:

        part(
            "pipe",
            Vector3(0, y, -11.57),
            Vector3(23, 0.12, 0.08)
        )

        for x in [-11.57, 11.57]:

            part(
                "pipe",
                Vector3(x, y * 0.4, 0),
                Vector3(0.08, 0.12, 23)
            )

    # Banded pipe couplings share the existing material batches.
    for x in [-8, -4, 0, 4, 8]:
        part("black", Vector3(x, 0.85, -11.51), Vector3(0.16, 0.91, 0.09))
        for y in [0.55, 1.15]:
            part("yellow", Vector3(x, y, -11.44), Vector3(0.22, 0.18, 0.06))

    # Reinforced wall sections
    for i in range(-10, 11, 2):

        part(
            "steel",
            Vector3(i, 1.91, -11.8),
            Vector3(0.18, 0.12, 0.45)
        )

        for x in [-11.8, 11.8]:

            part(
                "steel",
                Vector3(x, 0.76, i),
                Vector3(0.45, 0.12, 0.18)
            )

        part(
            "steel",
            Vector3(i, 0.71, 11.8),
            Vector3(0.18, 0.10, 0.45)
        )

    # Emergency lights
    for x in [-10, -5, 0, 5, 10]:

        part(
            "black",
            Vector3(x, 1.15, -11.49),
            Vector3(0.55, 0.28, 0.12)
        )

        part(
            "amber",
            Vector3(x, 1.15, -11.41),
            Vector3(0.39, 0.10, 0.025)
        )


func create_grilles() -> void:
    for x in [-9, -5, -1, 3, 7]:
        for z in [-10.15, 10.15]:

            part(
                "black",
                Vector3(x, 0.022, z),
                Vector3(0.82, 0.025, 0.38)
            )

            for i in range(-4, 5):

                part(
                    "steel",
                    Vector3(x + i * 0.082, 0.042, z),
                    Vector3(0.035, 0.015, 0.32)
                )


func create_exit_frame() -> void:

    # Preserve the original red/green platform.

    for dx in [-0.67, 0.67]:

        part(
            "steel",
            Vector3(10.85 + dx, 0.065, -10.85),
            Vector3(0.10, 0.10, 1.40)
        )

    for dz in [-0.67, 0.67]:

        part(
            "steel",
            Vector3(10.85, 0.065, -10.85 + dz),
            Vector3(1.40, 0.10, 0.10)
        )

    for dx in [-0.67, 0.67]:
        for dz in [-0.67, 0.67]:

            part(
                "cyan",
                Vector3(
                    10.85 + dx,
                    0.13,
                    -10.85 + dz
                ),
                Vector3(0.13, 0.025, 0.13)
            )


func create_signs() -> void:
    floor_label(
        "SECTOR 01",
        Vector3(-7.75, 0.035, 10.85),
        0.012
    )

    floor_label(
        "EXTRACTION",
        Vector3(8.3, 0.035, -10.85),
        0.008
    )

    floor_label(
        "FACTORY",
        Vector3(0, 0.035, -10.85),
        0.018
    )


func floor_label(
    value: String,
    at: Vector3,
    pixel: float
) -> void:

    var label = Label3D.new()
    label.text = value
    label.font_size = 40
    label.pixel_size = pixel
    label.modulate = Color("#A4ADB5")
    label.outline_size = 0
    label.position = at
    label.rotation.x = -PI / 2.0

    add_child(label)


func adjust_lighting() -> void:
    var factory = get_parent()

    var sun = factory.get_node_or_null(
        "DirectionalLight3D"
    ) as DirectionalLight3D

    if sun != null:
        sun.light_color = Color("#FFE9CB")
        sun.light_energy = 1.25

    for child in factory.get_children():
        if child is OmniLight3D:

            child.light_energy = 1.6

            if child.position.x > 0:
                child.light_color = Color("#FFC078")
            else:
                child.light_color = Color("#FFDBAB")

    var world = factory.get_node_or_null(
        "WorldEnvironment"
    ) as WorldEnvironment

    if world != null and world.environment != null:

        world.environment.ambient_light_energy = 0.70