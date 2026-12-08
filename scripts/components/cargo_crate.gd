extends RefCounted


static func build_mesh() -> ArrayMesh:

    var result = ArrayMesh.new()

    var bronze = create_material("#B77A36", 0.35, 0.62)
    var steel = create_material("#58646C", 0.70, 0.38)
    var dark = create_material("#252D32", 0.40, 0.70)
    var yellow = create_material("#F0BD38", 0.15, 0.55)

    # MAIN CARGO BODY

    var body = SurfaceTool.new()
    body.begin(Mesh.PRIMITIVE_TRIANGLES)

    add_box(
        body,
        Vector3.ZERO,
        Vector3(1.12, 1.22, 1.12)
    )

    add_box(
        body,
        Vector3(0, 0.615, 0),
        Vector3(1.10, 0.06, 1.10)
    )

    body.set_material(bronze)
    body.commit(result)

    # STEEL FRAME

    var frame = SurfaceTool.new()
    frame.begin(Mesh.PRIMITIVE_TRIANGLES)

    for x in [-0.535, 0.535]:
        for z in [-0.535, 0.535]:

            add_box(
                frame,
                Vector3(x, 0, z),
                Vector3(0.13, 1.28, 0.13)
            )

    for y in [-0.60, 0.60]:

        for z in [-0.535, 0.535]:

            add_box(
                frame,
                Vector3(0, y, z),
                Vector3(1.20, 0.10, 0.13)
            )

        for x in [-0.535, 0.535]:

            add_box(
                frame,
                Vector3(x, y, 0),
                Vector3(0.13, 0.10, 0.94)
            )

    # Reinforced side panels

    for side in [-1.0, 1.0]:

        for y in [-0.28, 0.28]:

            add_box(
                frame,
                Vector3(0, y, side * 0.575),
                Vector3(0.94, 0.09, 0.05)
            )

            add_box(
                frame,
                Vector3(side * 0.575, y, 0),
                Vector3(0.05, 0.09, 0.94)
            )

    frame.set_material(steel)
    frame.commit(result)

    # DARK PANELS AND LOCKS

    var details = SurfaceTool.new()
    details.begin(Mesh.PRIMITIVE_TRIANGLES)

    for side in [-1.0, 1.0]:

        add_box(
            details,
            Vector3(0, 0, side * 0.58),
            Vector3(0.45, 0.30, 0.04)
        )

        add_box(
            details,
            Vector3(side * 0.58, 0, 0),
            Vector3(0.04, 0.30, 0.45)
        )

        add_box(
            details,
            Vector3(side * 0.36, 0.64, 0),
            Vector3(0.10, 0.02, 0.92)
        )

    # Top cargo identification panel

    add_box(
        details,
        Vector3(0, 0.64, 0),
        Vector3(0.38, 0.02, 0.52)
    )

    details.set_material(dark)
    details.commit(result)

    # SAFETY MARKINGS

    var markings = SurfaceTool.new()
    markings.begin(Mesh.PRIMITIVE_TRIANGLES)

    for z in [-0.17, 0.0, 0.17]:

        add_box(
            markings,
            Vector3(0, 0.648, z),
            Vector3(0.25, 0.004, 0.07)
        )

    for side in [-1.0, 1.0]:

        add_box(
            markings,
            Vector3(0, 0, side * 0.598),
            Vector3(0.28, 0.07, 0.004)
        )

        add_box(
            markings,
            Vector3(side * 0.598, 0, 0),
            Vector3(0.004, 0.07, 0.28)
        )

    markings.set_material(yellow)
    markings.commit(result)

    return result


static func create_material(
    hex: String,
    metal: float,
    roughness: float
) -> StandardMaterial3D:

    var mat = StandardMaterial3D.new()

    mat.albedo_color = Color(hex)
    mat.metallic = metal
    mat.roughness = roughness

    return mat


static func add_box(
    surface: SurfaceTool,
    at: Vector3,
    dimensions: Vector3
) -> void:

    var mesh = BoxMesh.new()
    mesh.size = dimensions

    surface.append_from(
        mesh,
        0,
        Transform3D(Basis.IDENTITY, at)
    )