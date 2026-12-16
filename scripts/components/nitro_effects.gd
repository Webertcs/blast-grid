extends Node3D

var player: CharacterBody3D
var trail: CPUParticles3D
var nitro_count: int
var panel: PanelContainer
var status_label: Label
var energy_bar: ProgressBar
var fill_style: StyleBoxFlat


var ready_text := "NITRO [Q] - READY"
var was_ready := true

func _ready() -> void:
    if OS.has_feature("mobile") or DisplayServer.is_touchscreen_available() or bool(preload("res://scripts/components/game_progress.gd").setting("touch", false)):
        ready_text = "NITRO • READY"
    player = get_parent() as CharacterBody3D

    create_trail()
    create_hud()


func create_trail() -> void:
    trail = CPUParticles3D.new()

    trail.emitting = false
    trail.amount = 20 if bool(preload("res://scripts/components/game_progress.gd").setting("low_fx", OS.has_feature("mobile"))) else 48
    nitro_count = trail.amount
    trail.lifetime = 0.40
    trail.local_coords = false

    trail.position = Vector3(0.0, 0.35, 0.0)
    trail.direction = Vector3.UP
    trail.spread = 65.0
    trail.gravity = Vector3.ZERO

    trail.initial_velocity_min = 0.3
    trail.initial_velocity_max = 1.2

    trail.scale_amount_min = 0.4
    trail.scale_amount_max = 1.2

    var material = StandardMaterial3D.new()

    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.vertex_color_use_as_albedo = true
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    material.albedo_color = Color.WHITE

    var mesh = SphereMesh.new()
    mesh.radius = 0.10
    mesh.height = 0.20
    mesh.radial_segments = 8
    mesh.rings = 4
    mesh.material = material

    trail.mesh = mesh

    var gradient = Gradient.new()

    gradient.offsets = PackedFloat32Array([
        0.0, 0.35, 0.75, 1.0
    ])

    gradient.colors = PackedColorArray([
        Color(1.0, 0.95, 0.3, 1.0),
        Color(1.0, 0.45, 0.05, 1.0),
        Color(1.0, 0.08, 0.02, 0.6),
        Color(0.6, 0.02, 0.01, 0.0)
    ])

    trail.color_ramp = gradient
    trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

    add_child(trail)


func create_hud() -> void:
    var layer = CanvasLayer.new()
    layer.layer = 5
    add_child(layer)

    var root = Control.new()
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(root)

    root.set_anchors_and_offsets_preset(
        Control.PRESET_FULL_RECT
    )

    panel = PanelContainer.new()
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

    root.add_child(panel)

    panel.set_anchors_and_offsets_preset(
        Control.PRESET_TOP_RIGHT
    )

    panel.offset_left = -240.0
    panel.offset_right = -16.0
    panel.offset_top = 16.0
    panel.offset_bottom = 86.0

    var background = StyleBoxFlat.new()
    background.bg_color = Color(0.06, 0.09, 0.13, 0.92)

    background.set_corner_radius_all(4)
    background.border_color = Color("#4A9980")
    background.set_border_width_all(1)
    background.border_width_top = 2

    background.content_margin_left = 8.0
    background.content_margin_right = 8.0
    background.content_margin_top = 4.0
    background.content_margin_bottom = 4.0

    panel.add_theme_stylebox_override(
        "panel", background
    )

    var column = VBoxContainer.new()
    column.mouse_filter = Control.MOUSE_FILTER_IGNORE
    column.add_theme_constant_override("separation", 3)
    panel.add_child(column)

    status_label = Label.new()
    status_label.text = ready_text
    status_label.clip_text = true
    status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE

    status_label.add_theme_font_size_override(
        "font_size", 16
    )

    column.add_child(status_label)

    energy_bar = ProgressBar.new()

    energy_bar.max_value = 100.0
    energy_bar.value = 100.0
    energy_bar.show_percentage = false

    energy_bar.custom_minimum_size = Vector2(
        0.0, 10.0
    )

    energy_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

    var bar_background = StyleBoxFlat.new()
    bar_background.bg_color = Color("#344150")
    bar_background.set_corner_radius_all(4)

    fill_style = StyleBoxFlat.new()
    fill_style.bg_color = Color("#22C55E")
    fill_style.set_corner_radius_all(4)

    energy_bar.add_theme_stylebox_override(
        "background", bar_background
    )

    energy_bar.add_theme_stylebox_override(
        "fill", fill_style
    )

    column.add_child(energy_bar)

    get_viewport().size_changed.connect(update_layout)
    update_layout()


func update_layout() -> void:
    var screen_width: float = get_viewport().get_visible_rect().size.x

    var compact = screen_width < 560.0
    var top = 60.0 if compact else 8.0
    var panel_width = minf(180.0, screen_width * 0.44) if compact else (146.0 if screen_width < 740 else 180.0)
    panel.offset_left = -8.0 - panel_width
    panel.offset_right = -8.0
    panel.offset_top = top
    panel.offset_bottom = top + 46.0
    status_label.add_theme_font_size_override("font_size", 10 if panel_width < 150.0 else 13)


func _process(_delta: float) -> void:
    if not is_instance_valid(player):
        return

    if not player.is_physics_processing():
        trail.emitting = false
        panel.hide()
        return

    var remaining: float = float(
        player.get("nitro_remaining")
    )

    var cooldown: float = float(
        player.get("nitro_cooldown_remaining")
    )

    var moving: bool = Vector2(
        player.velocity.x,
        player.velocity.z
    ).length() > 0.5

    var sprinting = remaining <= 0.0 and player.velocity.length_squared() > 25.0
    var count = 5 if sprinting else nitro_count
    if trail.amount != count:
        trail.amount = count
        trail.scale_amount_max = 0.55 if sprinting else 1.2
    trail.emitting = moving and (remaining > 0.0 or sprinting)

    var available = remaining <= 0.0 and cooldown <= 0.0
    if available and not was_ready:
        var pulse = panel.create_tween()
        pulse.tween_property(panel, "modulate", Color(1.35, 1.65, 1.45), 0.15)
        pulse.tween_property(panel, "modulate", Color.WHITE, 0.45)
    was_ready = available
    if remaining > 0.0:
        status_label.text = "NITRO ACTIVE - %.1fs" % remaining
        energy_bar.value = remaining / float(player.NITRO_DURATION) * 100.0
        fill_style.bg_color = Color("#F59E0B")

    elif cooldown > 0.0:
        status_label.text = "RECHARGING - %.1fs" % cooldown
        energy_bar.value = (1.0 - cooldown / float(player.NITRO_COOLDOWN)) * 100.0
        fill_style.bg_color = Color("#64748B")

    else:
        status_label.text = ready_text
        energy_bar.value = 100.0
        fill_style.bg_color = Color("#22C55E")