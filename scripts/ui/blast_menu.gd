extends Control

const Progress = preload("res://scripts/components/game_progress.gd")
var content: VBoxContainer

func _ready() -> void:
	var bg = ColorRect.new()
	bg.color = Color("#101923")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scroll = ScrollContainer.new()
	add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var center = CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var margin = MarginContainer.new()
	for edge in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 16)
	center.add_child(margin)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	margin.add_child(content)
	show_home()

func clear_page() -> void:
	for node in content.get_children():
		content.remove_child(node)
		node.queue_free()

func heading(value: String, size: int, color: Color = Color.WHITE) -> Label:
	var label = Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	content.add_child(label)
	return label

func action(value: String, callback: Callable, disabled: bool = false) -> Button:
	var button = Button.new()
	button.text = value
	button.custom_minimum_size = Vector2(280, 48)
	button.add_theme_font_size_override("font_size", 19)
	button.disabled = disabled
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#253747")
	style.border_color = Color("#D9A933")
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	button.add_theme_stylebox_override("normal", style)
	var hover = style.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#3A5062")
	button.add_theme_stylebox_override("hover", hover)
	button.pressed.connect(callback)
	content.add_child(button)
	return button

func show_home() -> void:
	clear_page()
	heading("BLAST GRID", 42, Color("#FACC15"))
	heading("OPERAÇÃO INDUSTRIAL", 18, Color("#A9B8C8"))
	action("JOGAR", show_levels)
	action("PERSONAGENS", show_characters)
	action("CONFIGURAÇÕES", show_settings)
	heading("WASD / setas • ESPAÇO • SHIFT • Q", 14, Color("#A9B8C8"))
	heading("Controles de toque disponíveis", 14, Color("#A9B8C8"))

func show_levels() -> void:
	clear_page()
	heading("SELEÇÃO DE FASES", 28, Color("#FACC15"))
	var cfg = Progress.load_data()
	var completed = bool(cfg.get_value("factory", "completed", false))
	var stars = clampi(int(cfg.get_value("factory", "stars", 0)), 0, 3)
	heading("01  /  FÁBRICA INDUSTRIAL", 20)
	heading("★".repeat(stars) + "☆".repeat(3-stars) + "  |  %06d" % int(cfg.get_value("factory", "score", 0)), 20, Color("#FACC15"))
	action("REJOGAR" if completed else "INICIAR FASE", start_factory)
	action("02  /  LABORATÓRIO SECRETO\nEM DESENVOLVIMENTO", func(): pass, true)
	action("VOLTAR", show_home)

func show_characters() -> void:
	clear_page()
	heading("PERSONAGENS", 30, Color("#FACC15"))
	heading("ASH BLACKWOOD", 26)
	heading("NITRO — velocidade temporária", 17, Color("#A9B8C8"))
	action("SELECIONAR ASH", show_levels)
	action("OUTROS PERSONAGENS — EM BREVE", func(): pass, true)
	action("VOLTAR", show_home)

func show_settings() -> void:
	clear_page()
	heading("CONFIGURAÇÕES", 30, Color("#FACC15"))
	for setting_data in [["music", "Trilha sonora", true], ["sfx", "Efeitos sonoros", true], ["touch", "Mostrar controles de toque no PC", false], ["low_fx", "Efeitos reduzidos", OS.has_feature("mobile")]]:
		var key = String(setting_data[0])
		var toggle = CheckButton.new()
		toggle.text = String(setting_data[1])
		toggle.button_pressed = bool(Progress.setting(key, setting_data[2]))
		toggle.toggled.connect(func(value: bool): Progress.save_setting(key, value))
		content.add_child(toggle)
	action("VOLTAR", show_home)

func start_factory() -> void:
	get_tree().change_scene_to_file(Progress.FACTORY)
