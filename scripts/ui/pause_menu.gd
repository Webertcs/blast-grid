extends CanvasLayer

const Progress = preload("res://scripts/components/game_progress.gd")
var system: Node
var root: Control
var pause_button: Button
var overlay: ColorRect
var confirmation: VBoxContainer
var menu_column: VBoxContainer
var paused_here: bool = false

func _ready() -> void:
	system = get_parent()
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 25
	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_button = make_button("Ⅱ  PAUSE", toggle_pause)
	pause_button.custom_minimum_size.y = 34.0
	pause_button.add_theme_font_size_override("font_size", 12)
	var compact_style = panel_style(Color("#253747"), Color("#617585"))
	compact_style.content_margin_top = 4
	compact_style.content_margin_bottom = 4
	compact_style.content_margin_left = 6
	compact_style.content_margin_right = 6
	pause_button.add_theme_stylebox_override("normal", compact_style)
	var hover_style = compact_style.duplicate() as StyleBoxFlat
	hover_style.border_color = Color("#F4C64F")
	pause_button.add_theme_stylebox_override("hover", hover_style)
	pause_button.add_theme_stylebox_override("pressed", hover_style)
	root.add_child(pause_button)
	pause_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	get_viewport().size_changed.connect(layout_button)
	layout_button()

	overlay = ColorRect.new()
	overlay.color = Color(0.025, 0.045, 0.065, 0.88)
	root.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center = CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", panel_style(Color("#192733"), Color("#E6B632")))
	center.add_child(panel)
	var stack = VBoxContainer.new()
	stack.custom_minimum_size.x = 250
	stack.add_theme_constant_override("separation", 10)
	panel.add_child(stack)
	menu_column = VBoxContainer.new()
	menu_column.add_theme_constant_override("separation", 10)
	stack.add_child(menu_column)
	add_label(menu_column, "GAME PAUSED", 27, Color("#F4C64F"))
	add_label(menu_column, "SECTOR 07 / PHANTOM COMPLEX" if system.call("mission_key")=="phantom" else "SECTOR 06 / CRYOGENIC VAULT" if system.call("mission_key") == "cryo" else "SECTOR 05 / REACTOR CORE" if system.call("mission_key") == "reactor" else "SECTOR 04 / BIOGENESIS" if system.call("mission_key") == "bio" else "SECTOR 03 / CARGO BAY" if system.call("mission_key") == "cargo" else "SECTOR 02 / SECRET LABORATORY" if system.call("is_laboratory") else "SECTOR 01 / INDUSTRIAL FACTORY", 14, Color("#A9B8C8"))
	menu_column.add_child(make_button("RESUME", resume_run))
	menu_column.add_child(make_button("RESTART MISSION", func(): confirm_exit(true)))
	menu_column.add_child(make_button("MAIN MENU", func(): confirm_exit(false)))
	add_label(menu_column, "Tap RESUME" if is_instance_valid(system.presentation.touch) else "ESC to resume", 14, Color("#A9B8C8"))
	confirmation = VBoxContainer.new()
	confirmation.add_theme_constant_override("separation", 10)
	stack.add_child(confirmation)
	confirmation.hide()
	overlay.hide()

func panel_style(fill: Color, edge: Color) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style

func make_button(title: String, callback: Callable) -> Button:
	var button = Button.new()
	button.text = title
	button.custom_minimum_size.y = 42
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_stylebox_override("normal", panel_style(Color("#253747"), Color("#617585")))
	button.add_theme_stylebox_override("hover", panel_style(Color("#3B5369"), Color("#F4C64F")))
	button.add_theme_stylebox_override("pressed", panel_style(Color("#17232D"), Color("#F4C64F")))
	button.pressed.connect(DisplayMode.mixer.play_click)
	button.pressed.connect(callback)
	return button

func add_label(parent: Control, value: String, font_size: int, color: Color) -> void:
	var label = Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)

func layout_button() -> void:
	var w = get_viewport().get_visible_rect().size.x
	var top = 60.0 if w >= 560.0 else 112.0
	pause_button.offset_left = -110.0
	pause_button.offset_right = -8.0
	pause_button.offset_top = top
	pause_button.offset_bottom = top + 34.0

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		if not bool(system.get("game_over")):
			toggle_pause()
			get_viewport().set_input_as_handled()

func toggle_pause() -> void:
	if bool(system.get("game_over")):
		return
	if paused_here:
		resume_run()
		return
	if get_tree().paused:
		return
	system.set("bomb_requested", false)
	var player = system.get("ash")
	if is_instance_valid(player):
		player.set("touch_direction", Vector2.ZERO)
		player.set("touch_run", false)
		player.set("touch_nitro_requested", false)
	var presentation = system.get("presentation")
	if is_instance_valid(presentation):
		presentation.set_run_paused(true)
	paused_here = true
	get_tree().paused = true
	pause_button.hide()
	confirmation.hide()
	menu_column.show()
	overlay.show()

func resume_run() -> void:
	if not paused_here:
		return
	overlay.hide()
	paused_here = false
	get_tree().paused = false
	var presentation = system.get("presentation")
	if is_instance_valid(presentation):
		presentation.set_run_paused(false)
	pause_button.show()

func confirm_exit(restart: bool) -> void:
	for child in confirmation.get_children():
		confirmation.remove_child(child)
		child.queue_free()
	add_label(confirmation, "RESTART?" if restart else "RETURN TO MAIN MENU?", 24, Color("#F4C64F"))
	add_label(confirmation, "Progress in this run will be lost.", 14, Color("#A9B8C8"))
	confirmation.add_child(make_button("CONFIRM", func(): leave_run(restart)))
	confirmation.add_child(make_button("CANCEL", func():
		confirmation.hide()
		menu_column.show()
	))
	menu_column.hide()
	confirmation.show()

func leave_run(restart: bool) -> void:
	resume_run()
	if restart:
		get_tree().call_deferred("reload_current_scene")
	else:
		get_tree().call_deferred("change_scene_to_file", Progress.MENU)

func end_run() -> void:
	if paused_here:
		resume_run()
	pause_button.hide()
	overlay.hide()
