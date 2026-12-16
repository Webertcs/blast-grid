extends Control

var player: CharacterBody3D
var system: Node
var move_id: int = -1
var run_id: int = -1
var direction = Vector2.ZERO
var mouse_down: bool = false
var nitro_ready := true

func _process(_delta: float) -> void:
	if not visible or not is_instance_valid(player):
		return
	var ready_now: bool = player.get("nitro_remaining") <= 0.0 and player.get("nitro_cooldown_remaining") <= 0.0
	if ready_now != nitro_ready:
		nitro_ready = ready_now
		queue_redraw()

func setup(ash: CharacterBody3D, bombs: Node) -> void:
	player = ash
	system = bombs

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(reset_input)
	resized.connect(queue_redraw)

func radius() -> float:
	return clampf(minf(size.x, size.y) * 0.115, 42.0, 76.0)

func pad() -> Vector2:
	return Vector2(radius() + 20.0, size.y - radius() - 20.0)

func bomb_button() -> Vector2:
	return Vector2(size.x - radius() - 18.0, size.y - radius() - 20.0)

func nitro_button() -> Vector2:
	return bomb_button() + Vector2(-radius() * 1.65, 0)

func run_button() -> Vector2:
	return bomb_button() + Vector2(0, -radius() * 1.65)

func _draw() -> void:
	var r = radius()
	draw_circle(pad(), r, Color(0.07, 0.12, 0.18, 0.65))
	draw_arc(pad(), r, 0.0, TAU, 48, Color("#9AAFC1"), 2.0, true)
	draw_circle(pad() + direction * r * 0.62, r * 0.32, Color("#8DA8BD"))
	draw_action(bomb_button(), r * 0.68, "BOMB", Color("#FACC15"))
	draw_action(nitro_button(), r * 0.57, "NITRO", Color("#57E5A1") if nitro_ready else Color("#617488"))
	draw_action(run_button(), r * 0.57, "RUN", Color("#FFD66A") if run_id != -1 else Color("#9AAFC1"))

func draw_action(at: Vector2, r: float, title: String, accent: Color) -> void:
	draw_circle(at, r, Color(0.07, 0.12, 0.18, 0.78))
	draw_arc(at, r, 0.0, TAU, 40, accent, 2.0, true)
	var font = ThemeDB.fallback_font
	var font_size = clampi(int(r * 0.48), 10, 14)
	var w = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, at + Vector2(-w * 0.5, 5), title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, accent)

func set_direction(at: Vector2) -> void:
	direction = ((at - pad()) / radius()).limit_length(1.0)
	if direction.length() < 0.15:
		direction = Vector2.ZERO
	player.set("touch_direction", direction)
	queue_redraw()

func press_at(id: int, at: Vector2) -> bool:
	if move_id == -1 and at.distance_to(pad()) <= radius() * 1.2:
		move_id = id
		set_direction(at)
		return true
	if at.distance_to(bomb_button()) <= radius() * 0.70:
		system.set("bomb_requested", true)
		return true
	if at.distance_to(nitro_button()) <= radius() * 0.60:
		player.set("touch_nitro_requested", true)
		return true
	if run_id == -1 and at.distance_to(run_button()) <= radius() * 0.60:
		run_id = id
		player.set("touch_run", true)
		queue_redraw()
		return true
	return false

func release_id(id: int) -> void:
	if id == move_id:
		move_id = -1
		direction = Vector2.ZERO
		player.set("touch_direction", direction)
		queue_redraw()
	if id == run_id:
		run_id = -1
		player.set("touch_run", false)
		queue_redraw()

func reset_input() -> void:
	release_id(move_id)
	release_id(run_id)
	mouse_down = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(player):
		reset_input()

func _input(event: InputEvent) -> void:
	if not visible or not is_instance_valid(player) or not player.is_physics_processing():
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if press_at(event.index, event.position):
				get_viewport().set_input_as_handled()
		else:
			release_id(event.index)
	elif event is InputEventScreenDrag and event.index == move_id:
		set_direction(event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != -1:
		if event.pressed:
			mouse_down = press_at(-2, event.position)
			if mouse_down:
				get_viewport().set_input_as_handled()
		else:
			release_id(-2)
			mouse_down = false
	elif event is InputEventMouseMotion and mouse_down and move_id == -2:
		set_direction(event.position)
