extends Control

const Progress = preload("res://scripts/components/game_progress.gd")
const GOLD = Color("#F4C64F")
const MUTED = Color("#A9B8C8")
const ASH_PATH = "res://assets/characters/ash/ash.glb"
var content: VBoxContainer
var page_margin: MarginContainer
var wide_page: bool = false

func _ready() -> void:
	resized.connect(queue_redraw)
	var scroll = ScrollContainer.new()
	add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var center = CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	page_margin = MarginContainer.new()
	for edge in ["left", "right", "top", "bottom"]:
		page_margin.add_theme_constant_override("margin_" + edge, 18)
	center.add_child(page_margin)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	page_margin.add_child(content)
	resized.connect(refresh_width)
	refresh_width()
	show_home()

func refresh_width() -> void:
	content.custom_minimum_size.x = clampf(size.x - 48.0, 260.0, 670.0 if wide_page else 470.0)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#101923"))
	var step = 56
	for x in range(0, int(size.x) + step, step):
		draw_line(Vector2(x, 0), Vector2(x, size.y), Color(0.33, 0.45, 0.56, 0.08))
	for y in range(0, int(size.y) + step, step):
		draw_line(Vector2(0, y), Vector2(size.x, y), Color(0.33, 0.45, 0.56, 0.08))
	draw_rect(Rect2(0, 0, size.x, 7), GOLD)
	draw_rect(Rect2(0, size.y - 7, size.x, 7), GOLD)
	for x in range(0, int(size.x), 42):
		draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x+16, 0), Vector2(x+8, 7), Vector2(x-8, 7)]), Color("#273441"))
		draw_colored_polygon(PackedVector2Array([Vector2(x, size.y-7), Vector2(x+16, size.y-7), Vector2(x+8, size.y), Vector2(x-8, size.y)]), Color("#273441"))

func clear_page() -> void:
	wide_page = false
	refresh_width()
	for node in content.get_children():
		content.remove_child(node)
		node.queue_free()

func make_label(value: String, font_size: int, color: Color = Color.WHITE) -> Label:
	var label = Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func heading(value: String, font_size: int, color: Color = Color.WHITE) -> Label:
	var label = make_label(value, font_size, color)
	content.add_child(label)
	return label

func style_box(fill: Color, edge: Color, thickness: int = 1) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(thickness)
	style.set_corner_radius_all(9)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style

func make_button(value: String, callback: Callable, disabled: bool = false, primary: bool = false) -> Button:
	var button = Button.new()
	button.text = value
	button.custom_minimum_size = Vector2(0, 46)
	button.add_theme_font_size_override("font_size", 18)
	button.disabled = disabled
	var base = Color("#31465A") if primary else Color("#202F3D")
	button.add_theme_stylebox_override("normal", style_box(base, GOLD if primary else Color("#52667A"), 2 if primary else 1))
	button.add_theme_stylebox_override("hover", style_box(Color("#3B5369"), GOLD, 2))
	button.add_theme_stylebox_override("pressed", style_box(Color("#17232D"), GOLD, 2))
	button.add_theme_stylebox_override("focus", style_box(Color(0,0,0,0), Color.WHITE, 2))
	button.add_theme_stylebox_override("disabled", style_box(Color("#18232D"), Color("#374652")))
	button.pressed.connect(callback)
	return button

func action(value: String, callback: Callable, disabled: bool = false, primary: bool = false) -> Button:
	var button = make_button(value, callback, disabled, primary)
	content.add_child(button)
	return button

func show_home() -> void:
	clear_page()
	heading("BLAST GRID", 48, GOLD)
	heading("OPERAÇÃO INDUSTRIAL  /  SETOR 01", 17, MUTED)
	add_thumbnail(content, false, 126)
	action("JOGAR", show_levels, false, true)
	action("PERSONAGENS", show_characters)
	action("TUTORIAL", func(): show_tutorial(false))
	action("CONFIGURAÇÕES", show_settings)
	heading("WASD / SETAS   •   ESPAÇO   •   SHIFT   •   Q", 13, MUTED)
	heading("ESC: PAUSA  •  Teclado e controles de toque", 13, MUTED)
	if DisplayMode.supported():
		heading("F11: TELA CHEIA", 13, MUTED)

func visual_card(callback: Callable, height: float, active: bool, locked: bool = false) -> VBoxContainer:
	var button = make_button("", callback, locked, active)
	button.custom_minimum_size.y = height
	content.add_child(button)
	var column = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 4)
	button.add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 12
	column.offset_right = -12
	column.offset_top = 9
	column.offset_bottom = -9
	return column

func add_thumbnail(parent: Control, laboratory: bool, height: float) -> void:
	# A stylized map illustration, not a screenshot of a playable level.
	var bg = "#152D38" if laboratory else "#263645"
	var edge = "#407F83" if laboratory else "#526B80"
	var accent = "#71DDD4" if laboratory else "#F4C64F"
	var svg = '<svg xmlns="http://www.w3.org/2000/svg" width="440" height="128" viewBox="0 0 440 128"><rect width="440" height="128" rx="7" fill="'+bg+'"/>'
	for x in range(8, 440, 40):
		svg += '<path d="M%d 0V128" stroke="#607080" stroke-opacity=".23"/>' % x
	for y in range(8, 128, 24):
		svg += '<path d="M0 %dH440" stroke="#607080" stroke-opacity=".23"/>' % y
	for x in range(21, 440, 80):
		for y in [20, 70]:
			svg += '<rect x="%d" y="%d" width="38" height="36" rx="3" fill="#18232F" stroke="%s" stroke-width="2"/>' % [x,y,edge]
			svg += '<rect x="%d" y="%d" width="20" height="17" fill="%s"/><rect x="%d" y="%d" width="16" height="3" fill="%s"/>' % [x+9,y+6,edge,x+11,y+28,accent]
	svg += '<path d="M0 4H440M0 124H440" stroke="'+accent+'" stroke-width="4" stroke-dasharray="22 12"/></svg>'
	var img = Image.new()
	var thumb = TextureRect.new()
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	thumb.custom_minimum_size.y = height
	if img.load_svg_from_string(svg) == OK:
		thumb.texture = ImageTexture.create_from_image(img)
	parent.add_child(thumb)

func mission_art(parent: Control, laboratory: bool) -> void:
	# Original perspective illustration: industrial corridor / future laboratory.
	var accent = "#58D5D4" if laboratory else "#F4B54B"
	var svg = '<svg xmlns="http://www.w3.org/2000/svg" width="720" height="240" viewBox="0 0 720 240"><defs><linearGradient id="bg" x2="0" y2="1"><stop stop-color="#101B29"/><stop offset="1" stop-color="#334455"/></linearGradient><radialGradient id="glow"><stop stop-color="'+accent+'" stop-opacity=".45"/><stop offset="1" stop-color="#172432" stop-opacity="0"/></radialGradient></defs><rect width="720" height="240" fill="#101923"/><path d="M0 0H720L420 85H300Z" fill="#233343"/><path d="M0 240H720L420 145H300Z" fill="#384858"/><path d="M0 0L300 85V145L0 240Z" fill="#263747"/><path d="M720 0L420 85V145L720 240Z" fill="#263747"/><rect x="300" y="85" width="120" height="60" fill="#101923" stroke="'+accent+'" stroke-width="3"/>'
	for i in range(5):
		var k = float(i)/5.0
		var x = lerpf(18,276,k)
		var y = lerpf(8,78,k)
		var h = lerpf(222,74,k)
		svg += '<path d="M%f %fV%fM%f %fV%f" stroke="#566A7B" stroke-width="%f"/>' % [x,y,y+h,720-x,y,y+h,lerpf(12,3,k)]
		svg += '<path d="M%f %fV%fM%f %fV%f" stroke="%s" stroke-width="3"/>' % [x+8,y+8,y+h-8,712-x,y+8,y+h-8,accent]
	for i in range(7):
		var x = 50+i*103
		svg += '<path d="M%d 240L360 145" stroke="#657787" stroke-opacity=".6"/>' % x
	svg += '<ellipse cx="360" cy="118" rx="215" ry="115" fill="url(#glow)"/><path d="M0 230H720" stroke="'+accent+'" stroke-width="5" stroke-dasharray="27 17"/><path d="M0 0H720V240H0Z" fill="none" stroke="#607587" stroke-width="2"/></svg>'
	var img = Image.new()
	var art = TextureRect.new()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size.y = 146 if not laboratory else 80
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if img.load_svg_from_string(svg) == OK:
		art.texture = ImageTexture.create_from_image(img)
	parent.add_child(art)

func show_levels() -> void:
	clear_page()
	wide_page = true
	refresh_width()
	heading("OPERAÇÃO BLAST GRID", 14, MUTED)
	heading("SELEÇÃO DE MISSÕES", 30, GOLD)
	var cfg = Progress.load_data()
	var completed = bool(cfg.get_value("factory", "completed", false))
	var stars = clampi(int(cfg.get_value("factory", "stars", 0)), 0, 3)
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel",style_box(Color("#172633"),GOLD,2))
	content.add_child(panel)
	var first = VBoxContainer.new()
	first.add_theme_constant_override("separation",5)
	panel.add_child(first)
	var hero = HBoxContainer.new()
	hero.add_theme_constant_override("separation",6)
	first.add_child(hero)
	mission_art(hero,false)
	if ResourceLoader.exists("res://assets/enemies/colossus/colossus_animated.glb"):
		add_ash_portrait(hero,"res://assets/enemies/colossus/colossus_animated.glb",146.0)
	for child in hero.get_children():
		if child is Control:
			child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	first.add_child(make_label("SETOR 01  /  AMEAÇA CRÍTICA", 13, GOLD))
	first.add_child(make_label("FÁBRICA INDUSTRIAL", 25))
	var objective = make_label("Elimine os seis robôs. Sobreviva ao COLOSSUS X-01.", 15, MUTED)
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	first.add_child(objective)
	first.add_child(make_label("★".repeat(stars) + "☆".repeat(3-stars) + "   |   %06d" % int(cfg.get_value("factory", "score", 0)), 19, GOLD))
	var best = float(cfg.get_value("factory", "time", 0.0))
	var best_text = "%02d:%02d" % [floori(best / 60.0), int(best) % 60] if completed else "--:--"
	first.add_child(make_label("MELHOR TEMPO  /  " + best_text, 14, MUTED))
	first.add_child(make_button("REJOGAR MISSÃO  ›" if completed else "INICIAR MISSÃO  ›",start_factory,false,true))
	var locked = PanelContainer.new()
	locked.add_theme_stylebox_override("panel",style_box(Color("#141F29"),Color("#42656C")))
	content.add_child(locked)
	var next = VBoxContainer.new()
	locked.add_child(next)
	mission_art(next,true)
	next.add_child(make_label("02  /  LABORATÓRIO SECRETO", 18, MUTED))
	next.add_child(make_label("BLOQUEADO • EM DESENVOLVIMENTO", 13, MUTED))
	action("VOLTAR", show_home)

func show_characters() -> void:
	clear_page()
	heading("SELEÇÃO DE PERSONAGENS", 28, GOLD)
	var selected = String(Progress.setting("character", "ash")) == "ash"
	var card = visual_card(select_ash, 335, selected)
	add_ash_portrait(card)
	card.add_child(make_label("ASH BLACKWOOD", 25))
	card.add_child(make_label("NITRO  /  VELOCIDADE TEMPORÁRIA", 15, MUTED))
	card.add_child(make_label("SELECIONADO  •  TOQUE PARA JOGAR  ›" if selected else "SELECIONAR ASH  ›", 15, GOLD))
	var locked = visual_card(func(): pass, 65, false, true)
	locked.add_child(make_label("NOVOS PERSONAGENS  /  BLOQUEADOS", 15, MUTED))
	action("VOLTAR", show_home)

func select_ash() -> void:
	Progress.save_setting("character", "ash")
	show_levels()

func add_ash_portrait(parent: Control, asset_path: String = ASH_PATH, height: float = 212.0) -> void:
	var picture = TextureRect.new()
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size.y = height
	parent.add_child(picture)
	if not ResourceLoader.exists(asset_path):
		picture.hide()
		parent.add_child(make_label("ASH / OPERADOR 01", 22, GOLD))
		return
	var packed = load(asset_path) as PackedScene
	if packed == null:
		picture.hide()
		parent.add_child(make_label("ASH / OPERADOR 01", 22, GOLD))
		return
	var viewport = SubViewport.new()
	viewport.size = Vector2i(420, 240)
	viewport.own_world_3d = true
	viewport.gui_disable_input = true
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	picture.add_child(viewport)
	var stage = Node3D.new()
	viewport.add_child(stage)
	var world = WorldEnvironment.new()
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#182833")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#CCDDF5")
	env.ambient_light_energy = 0.8
	world.environment = env
	stage.add_child(world)
	var model = packed.instantiate() as Node3D
	if model == null:
		picture.hide()
		parent.add_child(make_label("ASH / OPERADOR 01", 22, GOLD))
		return
	stage.add_child(model)
	var animator = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if animator != null and animator.has_animation("Idle"):
		animator.play("Idle")
		animator.advance(0.0)
		animator.pause()
	var bounds = AABB()
	var found = false
	var meshes = model.find_children("*", "MeshInstance3D", true, false)
	if model is MeshInstance3D:
		meshes.append(model)
	for node in meshes:
		var part = node as MeshInstance3D
		if part.mesh == null:
			continue
		var box = part.global_transform * part.get_aabb()
		bounds = bounds.merge(box) if found else box
		found = true
	var target = bounds.get_center() if found else Vector3(0, 0.9, 0)
	var extent = maxf(0.1, maxf(bounds.size.y, maxf(bounds.size.x, bounds.size.z))) if found else 1.8
	var camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = extent * 1.22
	camera.far = maxf(100.0, extent * 10.0)
	stage.add_child(camera)
	camera.position = target + Vector3(0.32, 0.10, 1.0).normalized() * extent * 2.8
	camera.look_at(target, Vector3.UP)
	camera.make_current()
	var key = DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-32, -25, 0)
	key.light_energy = 2.0
	stage.add_child(key)
	var rim = DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-30, 155, 0)
	rim.light_color = Color("#EBA35A")
	rim.light_energy = 1.4
	stage.add_child(rim)
	picture.texture = viewport.get_texture()

func show_settings() -> void:
	clear_page()
	heading("CONFIGURAÇÕES", 30, GOLD)
	if DisplayMode.supported():
		action("TELA CHEIA / JANELA (F11)", DisplayMode.toggle_fullscreen)
	for setting_data in [["music", "Trilha sonora", true], ["sfx", "Efeitos sonoros", true], ["touch", "Mostrar controles de toque no PC", false], ["low_fx", "Efeitos reduzidos", OS.has_feature("mobile")]]:
		var key = String(setting_data[0])
		var toggle = CheckButton.new()
		toggle.text = String(setting_data[1])
		toggle.button_pressed = bool(Progress.setting(key, setting_data[2]))
		toggle.toggled.connect(func(value: bool): Progress.save_setting(key, value))
		content.add_child(toggle)
	action("VOLTAR", show_home)

func start_factory() -> void:
	if bool(Progress.setting("show_tutorial", true)):
		show_tutorial(true)
	else:
		launch_factory()

func launch_factory() -> void:
	get_tree().change_scene_to_file(Progress.FACTORY)

func show_tutorial(before_run: bool, lesson: int = 0) -> void:
	clear_page()
	wide_page = true
	refresh_width()
	var titles = ["MOVIMENTO","CORRER","BOMBAS","NITRO","RECOMPENSAS","OBJETIVO"]
	var instructions = [
		"Use WASD ou as setas para caminhar. No celular, mova o controle circular.",
		"Segure SHIFT e uma direção para correr. No celular, use CORRER junto do controle circular.",
		"Aperte ESPAÇO ou toque em BOMBA. Você tem dois segundos para sair da cruz de fogo. Mude de direção antes da explosão.",
		"Aperte Q enquanto se movimenta, ou toque em NITRO com uma direção. O impulso dura dois segundos e precisa recarregar.",
		"Cubo laranja: +1 alcance. Cubo azul: +1 bomba. Frango: +1 vida. Caminhe sobre o item para coletar.",
		"Elimine os seis robôs e depois o COLOSSUS. Vá até a saída quando ficar verde. ESC ou PAUSA interrompe a partida."
	]
	heading("TUTORIAL", 30, GOLD)
	heading("APRENDA A JOGAR COM ASH  /  %02d DE 06" % (lesson+1), 14, MUTED)
	heading(titles[lesson], 24, GOLD)
	var demo = preload("res://scripts/ui/tutorial_demo.gd").new()
	demo.step = lesson
	content.add_child(demo)
	var status = heading("", 14, Color("#9BD7FF"))
	demo.caption = status
	var description = heading(instructions[lesson], 16)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var nav = HBoxContainer.new()
	nav.add_theme_constant_override("separation", 6)
	content.add_child(nav)
	var back = make_button("ANTERIOR", func(): show_tutorial(before_run, lesson-1), lesson==0)
	var replay = make_button("REPETIR", func(): show_tutorial(before_run, lesson))
	var forward = make_button("PRÓXIMO", func(): show_tutorial(before_run, lesson+1), true, true)
	for button in [back,replay,forward]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 13)
		nav.add_child(button)
	demo.lesson_completed.connect(func(): forward.disabled = lesson==5)
	for button in [back,replay,forward]:
		button.focus_mode = Control.FOCUS_NONE
	# On-screen controls also work with mouse; run is a toggle for one-finger use.
	var controls = GridContainer.new()
	controls.columns = 4
	content.add_child(controls)
	for entry in [["←","left"],["↑","up"],["↓","down"],["→","right"],["CORRER","run"],["BOMBA","bomb"],["NITRO","nitro"]]:
		var key = String(entry[1])
		var control = Button.new()
		control.text = entry[0]
		control.focus_mode = Control.FOCUS_NONE
		control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		control.custom_minimum_size.y = 38
		control.add_theme_font_size_override("font_size", 11)
		if key == "run" or key == "nitro":
			control.toggle_mode = true
			control.toggled.connect(func(value: bool): demo.set_touch(key,value))
		else:
			control.button_down.connect(func(): demo.set_touch(key,true))
			control.button_up.connect(func(): demo.set_touch(key,false))
		controls.add_child(control)
	if before_run:
		var skip = CheckButton.new()
		skip.text = "Não mostrar nas próximas partidas"
		skip.button_pressed = not bool(Progress.setting("show_tutorial", true))
		skip.toggled.connect(func(value: bool): Progress.save_setting("show_tutorial", not value))
		content.add_child(skip)
		action("PULAR TUTORIAL / COMEÇAR MISSÃO", launch_factory, false, true)
		action("VOLTAR", show_levels)
	else:
		action("JOGAR", show_levels, false, true)
		action("VOLTAR", show_home)
