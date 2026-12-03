extends Control

var joystick_id: int = -1
var run_id: int = -1
var movement: Vector2 = Vector2.ZERO

@onready var player = get_parent().get_parent().get_node("ASH")

func _ready():
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    get_viewport().size_changed.connect(reset_controls)

func radius() -> float:
    var screen = get_viewport_rect().size
    return clampf(minf(screen.x, screen.y) * 0.12, 45.0, 100.0)

func joystick_center() -> Vector2:
    var r = radius()
    return Vector2(r * 1.6, get_viewport_rect().size.y - r * 1.6)

func run_center() -> Vector2:
    var r = radius()
    return get_viewport_rect().size - Vector2(r * 1.6, r * 1.6)

func _draw():
    var r = radius()
    var center = joystick_center()

    draw_circle(center, r, Color(0.06, 0.09, 0.13, 0.65))
    draw_arc(center, r, 0, TAU, 64, Color(0.7, 0.8, 0.9, 0.7), 2.0, true)
    draw_circle(center + movement * r * 0.65, r * 0.38, Color(0.7, 0.8, 0.9, 0.8))

    var run_pos = run_center()
    var run_color = Color("#A67C22") if run_id != -1 else Color(0.08, 0.12, 0.16, 0.75)

    draw_circle(run_pos, r * 0.75, run_color)
    draw_arc(run_pos, r * 0.75, 0, TAU, 64, Color("#E6B632"), 2.0, true)

    draw_string(ThemeDB.fallback_font,
        run_pos + Vector2(-r * 0.75, 6),
        "RUN", HORIZONTAL_ALIGNMENT_CENTER,
        r * 1.5, int(r * 0.3), Color.WHITE)

func _input(event):
    if event is InputEventScreenTouch:
        if event.pressed:
            if joystick_id == -1 and event.position.distance_to(joystick_center()) <= radius():
                joystick_id = event.index
                update_joystick(event.position)
            elif run_id == -1 and event.position.distance_to(run_center()) <= radius():
                run_id = event.index
                player.touch_run = true
        else:
            if event.index == joystick_id:
                joystick_id = -1
                movement = Vector2.ZERO
                player.touch_direction = Vector2.ZERO
            if event.index == run_id:
                run_id = -1
                player.touch_run = false

        queue_redraw()

    elif event is InputEventScreenDrag:
        if event.index == joystick_id:
            update_joystick(event.position)

func update_joystick(touch_position: Vector2):
    movement = ((touch_position - joystick_center()) / radius()).limit_length()

    if movement.length() < 0.12:
        movement = Vector2.ZERO

    player.touch_direction = movement
    queue_redraw()

func reset_controls():
    joystick_id = -1
    run_id = -1
    movement = Vector2.ZERO
    player.touch_direction = Vector2.ZERO
    player.touch_run = false
    queue_redraw()

func _notification(what):
    if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(player):
        reset_controls()
