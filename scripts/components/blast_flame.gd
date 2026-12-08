extends RefCounted

static var ground_material: ShaderMaterial
static var flame_material: ShaderMaterial

const FIRE_SHADER = """
shader_type spatial;

render_mode unshaded, cull_disabled,
    blend_mix, depth_draw_never, shadows_disabled;

uniform bool upright = false;

varying vec3 world_pos;

void vertex() {
    world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash21(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);

    f = f * f * (3.0 - 2.0 * f);

    return mix(
        mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
        mix(hash21(i + vec2(0.0, 1.0)),
            hash21(i + vec2(1.0, 1.0)), f.x),
        f.y
    );
}

void fragment() {

    vec2 p = world_pos.xz * 5.0;

    float t = TIME * 9.0;

    float n = value_noise(
        p + vec2(t * 0.7, -t)
    );

    float detail = value_noise(
        p * 2.5 + vec2(-t, t * 1.4)
    );

    float heat = n * 0.65 + detail * 0.35;

    vec3 red = vec3(0.90, 0.06, 0.01);
    vec3 orange = vec3(1.0, 0.32, 0.02);
    vec3 yellow = vec3(1.0, 0.85, 0.16);
    vec3 white_hot = vec3(1.0, 0.98, 0.72);

    vec3 fire_color = mix(
        red, orange, smoothstep(0.0, 0.40, heat)
    );

    fire_color = mix(
        fire_color, yellow,
        smoothstep(0.35, 0.75, heat)
    );

    fire_color = mix(
        fire_color, white_hot,
        smoothstep(0.72, 1.0, heat)
    );

    float opacity = 1.0;

    if (upright) {

        float h = 1.0 - UV.y;

        float top = 0.40 + 0.55 * value_noise(
            vec2(p.x + p.y, t * 0.7)
        );

        opacity = 1.0 - smoothstep(
            top - 0.17, top, h
        );

        opacity *= smoothstep(
            0.0, 0.06, UV.x
        );

        opacity *= smoothstep(
            0.0, 0.06, 1.0 - UV.x
        );

        fire_color = mix(
            fire_color, red, h * 0.55
        );

    } else {

        vec2 edge = min(UV, vec2(1.0) - UV);

        opacity = smoothstep(
            0.0, 0.09,
            min(edge.x, edge.y)
        );

        opacity *= 0.75 + heat * 0.25;
    }

    ALBEDO = fire_color;
    EMISSION = fire_color * 0.7;
    ALPHA = opacity;
}
"""


static func prepare_materials() -> void:

    if ground_material != null:
        return

    var shader = Shader.new()
    shader.code = FIRE_SHADER

    ground_material = ShaderMaterial.new()
    ground_material.shader = shader

    flame_material = ShaderMaterial.new()
    flame_material.shader = shader
    flame_material.set_shader_parameter("upright", true)


static func create(
    parent_node: Node3D,
    at: Vector3,
    dimensions: Vector3
) -> void:

    prepare_materials()

    # FIRE ON THE FLOOR

    var ground = MeshInstance3D.new()
    var plane = PlaneMesh.new()

    plane.size = Vector2(
        dimensions.x, dimensions.z
    )

    ground.mesh = plane
    ground.material_override = ground_material
    ground.position = at + Vector3(0, -0.24, 0)
    ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

    parent_node.add_child(ground)

    # VERTICAL FLAMES

    var along_x = dimensions.x >= dimensions.z

    var length: float = maxf(
        dimensions.x, dimensions.z
    )

    add_flame_wall(
        parent_node, at, length, along_x
    )

    if at == Vector3.ZERO:
        add_flame_wall(
            parent_node, at, 1.1, not along_x
        )

    # SPARKS

    create_particles(
        parent_node, at, dimensions, false
    )

    # SMOKE AT THE CENTER

    if at == Vector3.ZERO:
        create_particles(
            parent_node, at, dimensions, true
        )


static func add_flame_wall(
    parent_node: Node3D,
    at: Vector3,
    length: float,
    along_x: bool
) -> void:

    var flame = MeshInstance3D.new()
    var quad = QuadMesh.new()

    quad.size = Vector2(length, 0.85)

    flame.mesh = quad
    flame.material_override = flame_material

    flame.position = at + Vector3(0, 0.18, 0)

    if not along_x:
        flame.rotation.y = PI * 0.5

    flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

    parent_node.add_child(flame)


static func create_particles(
    parent_node: Node3D,
    at: Vector3,
    dimensions: Vector3,
    smoke: bool
) -> void:

    var particles = CPUParticles3D.new()

    particles.emitting = false
    particles.one_shot = true
    particles.explosiveness = 1.0

    particles.amount = 6 if smoke else clampi(
        ceili(maxf(dimensions.x, dimensions.z) * 4.0),
        4, 20
    )

    particles.lifetime = 0.38 if smoke else 0.30
    particles.local_coords = true

    particles.position = at

    particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX

    particles.emission_box_extents = Vector3(
        dimensions.x * 0.32,
        0.08,
        dimensions.z * 0.32
    )

    particles.direction = Vector3.UP
    particles.spread = 22.0 if smoke else 40.0

    particles.initial_velocity_min = 0.6 if smoke else 1.8
    particles.initial_velocity_max = 1.3 if smoke else 3.5

    particles.gravity = Vector3(
        0, 0.1 if smoke else -4.0, 0
    )

    particles.scale_amount_min = 0.65
    particles.scale_amount_max = 1.4

    var mesh = SphereMesh.new()

    mesh.radius = 0.14 if smoke else 0.035
    mesh.height = mesh.radius * 2.0
    mesh.radial_segments = 6
    mesh.rings = 4

    var mat = StandardMaterial3D.new()

    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.vertex_color_use_as_albedo = true

    mat.albedo_color = Color.WHITE

    var gradient = Gradient.new()

    if smoke:
        gradient.set_color(
            0, Color(0.36, 0.33, 0.30, 0.55)
        )

        gradient.set_color(
            1, Color(0.20, 0.20, 0.20, 0.0)
        )

    else:
        gradient.set_color(
            0, Color(1.0, 0.95, 0.45, 1.0)
        )

        gradient.add_point(
            0.45, Color(1.0, 0.38, 0.03, 1.0)
        )

        gradient.set_color(
            gradient.get_point_count() - 1,
            Color(0.70, 0.08, 0.01, 0.0)
        )

    particles.color_ramp = gradient

    mesh.material = mat

    particles.mesh = mesh

    particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

    parent_node.add_child(particles)

    particles.emitting = true