extends "res://scripts/enemies/sentinel.gd"

const TITAN_SPEED = 1.3
const MAX_ARMOR = 3

var armor: int = MAX_ARMOR
var received_blasts: Dictionary = {}

var armor_label: Label3D


func _ready() -> void:
    super._ready()

    add_to_group("titans")

    for child in get_children():
        if child is CollisionShape3D:
            var sphere = child.shape as SphereShape3D

            if sphere != null:
                sphere.radius = 0.52

    customize_titan()

    armor_label = Label3D.new()
    armor_label.position = Vector3(0, 0.95, 0)
    armor_label.font_size = 40
    armor_label.pixel_size = 0.008
    armor_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    armor_label.outline_size = 8

    add_child(armor_label)

    update_armor_label()

    print("TITAN READY! ARMOR: ", armor)


func _physics_process(delta: float) -> void:
    turn_timer -= delta

    if turn_timer <= 0.0:
        change_direction()

    velocity = direction * TITAN_SPEED

    move_and_slide()

    if is_on_wall():
        change_direction()

    visual_model.rotation.y = lerp_angle(
        visual_model.rotation.y,
        atan2(direction.x, direction.z),
        minf(delta * 10.0, 1.0)
    )


func receive_blast(source_id: int) -> bool:
    if armor <= 0:
        return true

    if received_blasts.has(source_id):
        return false

    received_blasts[source_id] = true

    armor -= 1

    update_armor_label()

    print("TITAN HIT! ARMOR: ", armor)

    return armor <= 0


func update_armor_label() -> void:
    if armor_label == null:
        return

    armor_label.text = "TITAN\n" + "■".repeat(armor)
    armor_label.text += "□".repeat(MAX_ARMOR - armor)

    if armor == 3:
        armor_label.modulate = Color("#C084FC")
    elif armor == 2:
        armor_label.modulate = Color("#F59E0B")
    else:
        armor_label.modulate = Color("#FF4040")


func customize_titan() -> void:

    for node in visual_model.get_children():

        var part = node as MeshInstance3D

        if part == null:
            continue

        var primitive = part.mesh as PrimitiveMesh

        if primitive == null:
            continue

        var mat = primitive.material as StandardMaterial3D

        if mat == null:
            continue

        if mat.emission_enabled:
            mat.albedo_color = Color("#A855F7")
            mat.emission = Color("#A855F7")
            mat.emission_energy_multiplier = 3.0

    var steel = StandardMaterial3D.new()
    steel.albedo_color = Color("#687788")
    steel.metallic = 0.85
    steel.roughness = 0.35

    var dark = StandardMaterial3D.new()
    dark.albedo_color = Color("#222831")
    dark.metallic = 0.5

    var side_armor = BoxMesh.new()
    side_armor.size = Vector3(0.23, 0.45, 0.48)
    side_armor.material = steel

    add_part(side_armor, Vector3(-0.34, 0, 0))
    add_part(side_armor, Vector3(0.34, 0, 0))

    var track = BoxMesh.new()
    track.size = Vector3(0.24, 0.18, 0.55)
    track.material = dark

    add_part(track, Vector3(-0.34, -0.28, 0))
    add_part(track, Vector3(0.34, -0.28, 0))

    var top_armor = BoxMesh.new()
    top_armor.size = Vector3(0.45, 0.12, 0.40)
    top_armor.material = steel

    add_part(top_armor, Vector3(0, 0.32, -0.08))