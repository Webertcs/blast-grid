extends Control

const Progress = preload("res://scripts/components/game_progress.gd")
const GOLD = Color("#F4C64F")
const MUTED = Color("#A9B8C8")
const ASH_PATH = "res://assets/characters/ash/ash.glb"
var content: VBoxContainer
var page_margin: MarginContainer
var wide_page: bool = false
const ART = "res://assets/ui/cinematic/"
var current_page: String = "home"
var art_cache: Dictionary = {}
var shimmer: float = 0.0
var animate_ui: bool = true
var home_picture: TextureRect
var menu_music: AudioStreamPlayer
var button_styles: Dictionary = {}

func _exit_tree() -> void:
	if is_instance_valid(menu_music):
		menu_music.stop()

func setup_menu_music() -> void:
	menu_music = AudioStreamPlayer.new()
	menu_music.bus = "MUSIC"
	menu_music.volume_db = -16.0
	add_child(menu_music)
	for ext in [".ogg", ".mp3", ".wav"]:
		var path = "res://assets/audio/music/menu" + ext
		if ResourceLoader.exists(path):
			menu_music.stream = load(path) as AudioStream
			if menu_music.stream != null:
				break
	menu_music.finished.connect(func(): sync_menu_music())
	sync_menu_music()

func sync_menu_music() -> void:
	if not is_instance_valid(menu_music):
		return
	if bool(Progress.setting("music",true)) and menu_music.stream != null:
		if not menu_music.playing:
			menu_music.play()
	else:
		menu_music.stop()

func metal_button(fill_top: String, fill_bottom: String, edge: String) -> StyleBox:
	var key = fill_top + fill_bottom + edge
	if button_styles.has(key):
		return button_styles[key] as StyleBox
	var svg = '<svg xmlns="http://www.w3.org/2000/svg" width="240" height="64" viewBox="0 0 240 64"><defs><linearGradient id="m" x1="0" y1="0" x2="0" y2="1"><stop stop-color="'+fill_top+'"/><stop offset=".48" stop-color="'+fill_bottom+'"/><stop offset=".56" stop-color="'+fill_bottom+'"/><stop offset="1" stop-color="'+fill_top+'"/></linearGradient></defs><path d="M14 2H226L238 14V50L226 62H14L2 50V14Z" fill="url(#m)" stroke="'+edge+'" stroke-width="2"/><path d="M16 7H224L233 16M7 48L16 57H224L233 48" fill="none" stroke="'+edge+'" stroke-opacity=".65"/><path d="M15 5H52M188 59H225" stroke="#ffffff" stroke-opacity=".48" stroke-width="2"/><path d="M12 45L20 37M12 51L26 37M218 27L228 17" stroke="'+edge+'" stroke-opacity=".45" stroke-width="2"/></svg>'
	var img = Image.new()
	if img.load_svg_from_string(svg) != OK:
		return style_box(Color(fill_bottom),Color(edge),2)
	var style = StyleBoxTexture.new()
	style.texture = ImageTexture.create_from_image(img)
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
		style.set_texture_margin(side,16.0)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	button_styles[key] = style
	return style

func art_texture(name: String) -> Texture2D:
	if art_cache.has(name):
		return art_cache[name] as Texture2D
	var path = ART + name + ".webp"
	if ResourceLoader.exists(path):
		var tex = load(path) as Texture2D
		art_cache[name] = tex
		return tex
	return null

func _process(delta: float) -> void:
	if animate_ui:
		shimmer = fposmod(shimmer + delta*0.35, 1.0)
		queue_redraw()

func set_page(name: String) -> void:
	current_page = name
	animate_ui = not bool(Progress.setting("low_fx", OS.has_feature("mobile")))
	refresh_width()
	queue_redraw()

func add_art(parent: Control, name: String, height: float, contain: bool = false) -> bool:
	var tex = art_texture(name)
	if tex == null:
		return false
	var picture = TextureRect.new()
	picture.texture = tex
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if contain else TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.custom_minimum_size.y = height
	picture.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.clip_contents = true
	parent.add_child(picture)
	return true

func draw_cover(tex: Texture2D, rect: Rect2) -> void:
	var source = Vector2(tex.get_size())
	var factor = maxf(rect.size.x/source.x, rect.size.y/source.y)
	var used = rect.size/factor
	draw_texture_rect_region(tex, rect, Rect2((source-used)*0.5,used))

func section_rule() -> void:
	var line = ColorRect.new()
	line.color = Color("#B28C39")
	line.custom_minimum_size.y = 2
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(line)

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
	setup_menu_music()
	show_home()

func refresh_width() -> void:
	var split = current_page == "home" and size.x >= 850.0 and art_texture("ash") != null
	var tutorial_split = current_page == "tutorial" and size.x >= 1100.0 and art_texture("tutorial_ash") != null
	var left = roundi(size.x * 0.43) if split else (roundi(size.x * 0.26) if tutorial_split else 18)
	page_margin.add_theme_constant_override("margin_left", left)
	if is_instance_valid(home_picture):
		home_picture.visible = current_page == "home" and not split
	content.custom_minimum_size.x = clampf(size.x - float(left) - 42.0, 240.0, 790.0 if wide_page else 470.0)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#101923"))
	if size.x < 1.0 or size.y < 1.0:
		return
	var factory = art_texture("factory")
	if factory != null:
		draw_cover(factory,Rect2(Vector2.ZERO,size))
		draw_rect(Rect2(Vector2.ZERO,size),Color(0.025,0.045,0.075,0.67))
	var side = art_texture("tutorial_ash" if current_page == "tutorial" else "industrial")
	if side != null and size.x >= 850.0 and current_page != "home":
		var w = size.x*(0.28 if current_page == "tutorial" else 0.20)
		draw_cover(side,Rect2(0,0,w,size.y))
		for i in range(24):
			var f = float(i)/24.0
			draw_rect(Rect2(w*0.70+w*0.30*f,0,w*0.30/24.0+1,size.y),Color(0.025,0.045,0.075,f*0.8))
	var hero = art_texture("ash")
	if current_page == "home" and hero != null and size.x >= 850.0:
		var w = size.x*0.55
		draw_cover(hero,Rect2(0,0,w,size.y))
		for i in range(32):
			var f = float(i)/32.0
			draw_rect(Rect2(w*0.66+w*0.34*f,0,w*0.34/32.0+1,size.y),Color(0.025,0.045,0.075,f))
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

	if animate_ui:
		var x = shimmer*size.x
		draw_rect(Rect2(x,8,70,2),Color(1.0,0.76,0.25,0.7))
		draw_rect(Rect2(size.x-x-70,size.y-10,70,2),Color(0.4,0.8,1,0.6))

func clear_page() -> void:
	home_picture = null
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
	label.add_theme_color_override("font_shadow_color",Color(0,0,0,0.85))
	label.add_theme_constant_override("shadow_offset_x",2)
	label.add_theme_constant_override("shadow_offset_y",2)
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
	style.set_corner_radius_all(3)
	style.shadow_color = Color(edge.r,edge.g,edge.b,0.16)
	style.shadow_size = 5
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
	if primary:
		button.add_theme_color_override("font_color",Color("#111923"))
		button.add_theme_color_override("font_hover_color",Color.WHITE)
		button.add_theme_color_override("font_pressed_color",Color.WHITE)
		button.add_theme_color_override("font_focus_color",Color("#111923"))
	button.add_theme_stylebox_override("normal", metal_button("#FFDA67","#DDA42C","#FFE6A0") if primary else metal_button("#264861","#0E2233","#80B6D2"))
	button.add_theme_stylebox_override("hover", metal_button("#365C76","#1A3045","#F4C64F"))
	button.add_theme_stylebox_override("pressed", metal_button("#24384C","#0C1723","#F4C64F"))
	button.add_theme_stylebox_override("focus", style_box(Color(0,0,0,0), Color.WHITE, 2))
	button.add_theme_stylebox_override("disabled", style_box(Color("#18232D"), Color("#374652")))
	button.pressed.connect(DisplayMode.mixer.play_click)
	button.pressed.connect(callback)
	return button

func action(value: String, callback: Callable, disabled: bool = false, primary: bool = false) -> Button:
	var button = make_button(value, callback, disabled, primary)
	content.add_child(button)
	return button

func show_home() -> void:
	clear_page()
	set_page("home")
	heading("◆   OPERATION BLAST GRID", 14, GOLD)
	if not add_art(content,"logo",110.0,true):
		heading("BLAST GRID", 48, Color("#E6EEF6"))
	heading("INDUSTRIAL OPERATION  /  SECTOR 01", 15, MUTED)
	if add_art(content,"ash",148.0):
		home_picture = content.get_child(content.get_child_count()-1) as TextureRect
		refresh_width()
	section_rule()
	action("PLAY", show_levels, false, true)
	action("CHARACTERS", show_characters)
	action("TUTORIAL", func(): show_tutorial())
	action("SETTINGS", show_settings)
	section_rule()
	heading("ASH BLACKWOOD  /  OPERATOR 01", 19, GOLD)
	var story = heading("When the machines at an industrial complex go rogue, ASH Blackwood infiltrates Sector 01 to contain the threat. His mission: survive the robots and face COLOSSUS X-01.",14,Color("#DDE8F0"))
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func visual_card(callback: Callable, height: float, active: bool, locked: bool = false) -> VBoxContainer:
	var button = make_button("", callback, locked, false)
	if active:
		button.add_theme_stylebox_override("normal", style_box(Color("#101C29"),GOLD,2))
		button.add_theme_stylebox_override("hover", style_box(Color("#1D3040"),GOLD,3))
		button.add_theme_stylebox_override("pressed", style_box(Color("#0C1723"),GOLD,2))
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
	if add_art(parent,"laboratory" if laboratory else "factory",100.0 if laboratory else 146.0):
		return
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
	set_page("levels")
	wide_page = true
	refresh_width()
	heading("OPERATION BLAST GRID", 14, MUTED)
	heading("MISSION SELECT", 30, GOLD)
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
	if not add_art(hero,"colossus",146.0,true) and ResourceLoader.exists("res://assets/enemies/colossus/colossus_animated.glb"):
		add_ash_portrait(hero,"res://assets/enemies/colossus/colossus_animated.glb",146.0)
	for child in hero.get_children():
		if child is Control:
			child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	first.add_child(make_label("SECTOR 01  /  CRITICAL THREAT", 13, GOLD))
	first.add_child(make_label("INDUSTRIAL FACTORY", 25))
	var objective = make_label("Defeat six robots and COLOSSUS X-01. Reach extraction.", 15, MUTED)
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	first.add_child(objective)
	first.add_child(make_label("★".repeat(stars) + "☆".repeat(3-stars) + "   |   %06d" % int(cfg.get_value("factory", "score", 0)), 19, GOLD))
	var best = float(cfg.get_value("factory", "time", 0.0))
	var best_text = "%02d:%02d" % [floori(best / 60.0), int(best) % 60] if completed else "--:--"
	first.add_child(make_label("BEST TIME  /  " + best_text, 14, MUTED))
	first.add_child(make_button("REPLAY MISSION  ›" if completed else "START MISSION  ›",start_factory,false,true))
	var locked = PanelContainer.new()
	locked.add_theme_stylebox_override("panel",style_box(Color("#141F29"),Color("#40C5E6") if completed else Color("#42656C"),2 if completed else 1))
	content.add_child(locked)
	var next = VBoxContainer.new()
	next.add_theme_constant_override("separation",5)
	locked.add_child(next)
	mission_art(next,true)
	next.add_child(make_label("02  /  SECRET LABORATORY", 20, Color("#82DDF5") if completed else MUTED))
	if completed:
		var lab_done = bool(cfg.get_value("laboratory","completed",false))
		var lab_stars = clampi(int(cfg.get_value("laboratory","stars",0)),0,3)
		next.add_child(make_label("Defeat nine robots and COLOSSUS. Extract safely.",14,MUTED))
		next.add_child(make_label("★".repeat(lab_stars)+"☆".repeat(3-lab_stars)+"   |   %06d" % int(cfg.get_value("laboratory","score",0)),17,GOLD))
		var lab_best = float(cfg.get_value("laboratory","time",0.0))
		next.add_child(make_label("BEST TIME  /  "+("%02d:%02d" % [floori(lab_best/60.0),int(lab_best)%60] if lab_done else "--:--"),13,MUTED))
		next.add_child(make_button("REPLAY MISSION  ›" if lab_done else "START MISSION  ›",launch_laboratory,false,true))
	else:
		next.add_child(make_label("LOCKED • COMPLETE SECTOR 01", 13, MUTED))
	var dock = PanelContainer.new()
	dock.add_theme_stylebox_override("panel",style_box(Color("#202E27"),Color("#A8BC72"),2))
	content.add_child(dock)
	var bay = VBoxContainer.new()
	dock.add_child(bay)
	bay.add_child(make_label("SECTOR 03 — CARGO BAY",20,Color("#CDDF89")))
	if cfg.get_value("laboratory","completed",false):
		var cleared = cfg.get_value("cargo","completed",false)
		var rank = clampi(cfg.get_value("cargo","stars",0),0,3)
		bay.add_child(make_label("ELIMINATE ALL HOSTILES\nDEFEAT JUGGERNAUT X-02\nREACH EXTRACTION",14,MUTED))
		bay.add_child(make_label("★".repeat(rank)+"☆".repeat(3-rank)+"   |   %06d" % cfg.get_value("cargo","score",0),17,GOLD))
		var seconds = int(cfg.get_value("cargo","time",0))
		bay.add_child(make_label("BEST TIME  /  "+("%02d:%02d" % [seconds/60,seconds%60] if cleared else "--:--"),13,MUTED))
		bay.add_child(make_button("REPLAY MISSION" if cleared else "START MISSION",launch_cargo,false,true))
	else:
		bay.add_child(make_label("LOCKED • COMPLETE SECTOR 02",13,MUTED))
	var bio = PanelContainer.new()
	bio.add_theme_stylebox_override("panel",style_box(Color("#142826"),Color("#56BE9E"),2))
	content.add_child(bio)
	var research = VBoxContainer.new()
	bio.add_child(research)
	research.add_child(make_label("SECTOR 04 — BIOGENESIS",20,Color("#88E6BD")))
	if cfg.get_value("cargo","completed",false):
		var done = cfg.get_value("bio","completed",false)
		var stars4 = clampi(cfg.get_value("bio","stars",0),0,3)
		var time4 = int(cfg.get_value("bio","time",0))
		research.add_child(make_label("BREACH CONTAINMENT\nDEFEAT GRIDSTALKER\nREACH EXTRACTION",14,MUTED))
		research.add_child(make_label("★".repeat(stars4)+"☆".repeat(3-stars4)+"   |   %06d" % cfg.get_value("bio","score",0),17,GOLD))
		research.add_child(make_label("BEST TIME  /  "+("%02d:%02d" % [time4/60,time4%60] if done else "--:--"),13,MUTED))
		research.add_child(make_button("REPLAY MISSION" if done else "START MISSION",func(): get_tree().change_scene_to_file(Progress.BIO),false,true))
	else:
		research.add_child(make_label("LOCKED • COMPLETE SECTOR 03",13,MUTED))
	var reactor = PanelContainer.new()
	reactor.add_theme_stylebox_override("panel",style_box(Color("#122637"),Color("#35CFFF"),2))
	content.add_child(reactor)
	var core = VBoxContainer.new()
	reactor.add_child(core)
	core.add_child(make_label("SECTOR 05 — REACTOR CORE",20,Color("#74DFFF")))
	if cfg.get_value("bio","completed",false):
		var cleared = cfg.get_value("reactor","completed",false)
		var rank = clampi(cfg.get_value("reactor","stars",0),0,3)
		var record = int(cfg.get_value("reactor","time",0))
		core.add_child(make_label("★".repeat(rank)+"☆".repeat(3-rank)+"   |   %06d" % cfg.get_value("reactor","score",0),17,GOLD))
		core.add_child(make_label("BEST TIME  /  "+("%02d:%02d" % [record/60,record%60] if cleared else "--:--"),13,MUTED))
		core.add_child(make_button("REPLAY MISSION" if cleared else "START MISSION",func(): get_tree().change_scene_to_file(Progress.REACTOR),false,true))
	else:
		core.add_child(make_label("LOCKED • COMPLETE SECTOR 04",13,MUTED))
	var cryo = PanelContainer.new()
	cryo.add_theme_stylebox_override("panel",style_box(Color("#122637"),Color("#35CFFF"),2))
	content.add_child(cryo)
	var vault = VBoxContainer.new()
	cryo.add_child(vault)
	vault.add_child(make_label("SECTOR 06 — CRYOGENIC VAULT",20,Color("#74DFFF")))
	if cfg.get_value("reactor","completed",false):
		var cleared = cfg.get_value("cryo","completed",false)
		var rank = clampi(cfg.get_value("cryo","stars",0),0,3)
		var record = int(cfg.get_value("cryo","time",0))
		vault.add_child(make_label("★".repeat(rank)+"☆".repeat(3-rank)+"   |   %06d" % cfg.get_value("cryo","score",0),17,GOLD))
		vault.add_child(make_label("BEST TIME  /  "+("%02d:%02d" % [record/60,record%60] if cleared else "--:--"),13,MUTED))
		vault.add_child(make_button("REPLAY MISSION" if cleared else "START MISSION",func(): get_tree().change_scene_to_file(Progress.CRYO),false,true))
	else:
		vault.add_child(make_label("LOCKED • COMPLETE SECTOR 05",13,MUTED))
	var phantom_panel = PanelContainer.new()
	phantom_panel.add_theme_stylebox_override("panel",style_box(Color("#122637"),Color("#EF9A3A"),2))
	content.add_child(phantom_panel)
	var complex_box = VBoxContainer.new()
	phantom_panel.add_child(complex_box)
	complex_box.add_child(make_label("SECTOR 07 — PHANTOM COMPLEX",20,Color("#FFBB60")))
	if cfg.get_value("cryo","completed",false):
		var cleared = cfg.get_value("phantom","completed",false)
		var rank = clampi(cfg.get_value("phantom","stars",0),0,3)
		var record = int(cfg.get_value("phantom","time",0))
		complex_box.add_child(make_label("★".repeat(rank)+"☆".repeat(3-rank)+"   |   %06d" % cfg.get_value("phantom","score",0),17,GOLD))
		complex_box.add_child(make_label("BEST TIME  /  "+("%02d:%02d" % [record/60,record%60] if cleared else "--:--"),13,MUTED))
		complex_box.add_child(make_button("REPLAY MISSION" if cleared else "START MISSION",func(): preload("res://scripts/ui/mission_result.gd").enter_phantom(get_tree()),false,true))
	else:
		complex_box.add_child(make_label("LOCKED • COMPLETE SECTOR 06",13,MUTED))
	action("BACK", show_home)

func launch_cargo() -> void:
	if is_instance_valid(menu_music):
		menu_music.stop()
	get_tree().change_scene_to_file(Progress.CARGO)

func show_characters() -> void:
	clear_page()
	set_page("characters")
	heading("CHARACTER SELECT", 28, GOLD)
	var selected = String(Progress.setting("character", "ash")) == "ash"
	var card = visual_card(select_ash, 335, selected)
	if not add_art(card,"ash_card",212.0,true):
		add_ash_portrait(card)
	card.add_child(make_label("ASH BLACKWOOD", 25))
	card.add_child(make_label("NITRO  /  TEMPORARY SPEED BOOST", 15, MUTED))
	card.add_child(make_label("SELECTED  •  TAP TO PLAY  ›" if selected else "SELECT ASH  ›", 15, GOLD))
	var locked = visual_card(func(): pass, 65, false, true)
	locked.add_child(make_label("NEW CHARACTERS  /  LOCKED", 15, MUTED))
	action("BACK", show_home)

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
		parent.add_child(make_label("ASH / OPERATOR 01", 22, GOLD))
		return
	var packed = load(asset_path) as PackedScene
	if packed == null:
		picture.hide()
		parent.add_child(make_label("ASH / OPERATOR 01", 22, GOLD))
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
		parent.add_child(make_label("ASH / OPERATOR 01", 22, GOLD))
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

func volume_row(channel: String) -> void:
	var row := HBoxContainer.new()
	content.add_child(row)
	var title := make_label(channel.to_upper(), 14)
	title.custom_minimum_size.x = 85.0
	row.add_child(title)
	var slider := HSlider.new()
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size.y = 34
	slider.value = 100.0 * float(Progress.setting("volume_" + channel, 1.0))
	row.add_child(slider)
	var amount := make_label("%d%%" % slider.value, 14)
	amount.custom_minimum_size.x = 55
	row.add_child(amount)
	var save := Timer.new()
	save.one_shot = true
	row.add_child(save)
	save.timeout.connect(func(): Progress.save_setting("volume_" + channel, slider.value / 100.0))
	slider.value_changed.connect(func(value: float):
		amount.text = "%d%%" % value
		DisplayMode.mixer.set_level(channel, value / 100.0)
		save.start(0.22)
	)
	row.tree_exiting.connect(func():
		if not save.is_stopped():
			Progress.save_setting("volume_" + channel, slider.value / 100.0)
	)

func show_settings() -> void:
	clear_page()
	set_page("settings")
	heading("BLAST GRID  /  CONTROL CENTER", 14, MUTED)
	heading("SETTINGS", 34, GOLD)
	section_rule()
	if DisplayMode.supported():
		action("FULLSCREEN / WINDOWED (F11)", DisplayMode.toggle_fullscreen)
	for channel in DisplayMode.mixer.CHANNELS:
		volume_row(channel)
	for setting_data in [["music", "Music", true], ["sfx", "Sound effects", true], ["touch", "Show touch controls on PC", false], ["low_fx", "Reduced effects", OS.has_feature("mobile")]]:
		var key = String(setting_data[0])
		var toggle = make_button("",func(): pass)
		var label_text = String(setting_data[1])
		toggle.toggle_mode = true
		toggle.button_pressed = bool(Progress.setting(key, setting_data[2]))
		toggle.text = label_text + ("  •  ON" if toggle.button_pressed else "  •  OFF")
		toggle.add_theme_font_size_override("font_size", 16)
		toggle.add_theme_stylebox_override("pressed",metal_button("#334A55","#152633","#F4C64F"))
		toggle.toggled.connect(func(value: bool):
			Progress.save_setting(key, value)
			if key == "music":
				sync_menu_music()
			toggle.text = label_text + ("  •  ON" if value else "  •  OFF")
			if key == "low_fx":
				animate_ui = not value
				queue_redraw()
		)
		content.add_child(toggle)
	action("BACK", show_home)

func launch_laboratory() -> void:
	if is_instance_valid(menu_music):
		menu_music.stop()
	get_tree().change_scene_to_file(Progress.LABORATORY)

func start_factory() -> void:
	launch_factory()

func launch_factory() -> void:
	if is_instance_valid(menu_music):
		menu_music.stop()
	get_tree().change_scene_to_file(Progress.FACTORY)

func show_tutorial(lesson: int = 0) -> void:
	clear_page()
	set_page("tutorial")
	wide_page = true
	refresh_width()
	var titles = ["MOVEMENT","RUN","BOMBS","NITRO","POWER-UPS","OBJECTIVE"]
	var instructions = [
		"Use WASD or the arrow keys to move. On mobile, use the directional controls.",
		"Hold SHIFT and a direction to run. On mobile, use RUN with a directional control.",
		"Press SPACE or tap BOMB. You have two seconds to escape the blast. Turn a corner before it explodes.",
		"Press Q while moving, or tap NITRO with a direction. The boost lasts two seconds and must recharge.",
		"RANGE shows the blast upgrade level (02–06). Orange: +1 range. Blue: +1 bomb. Chicken: +1 life. Upgrades may also grant Shield, Speed Boost, Nitro Recharge or Fire Resistance.",
		"Defeat all patrol robots, then COLOSSUS. Reach the exit when it turns green. Press ESC or PAUSE to pause the game."
	]
	heading("◆   TRAINING CENTER", 13, MUTED)
	heading("TUTORIAL", 34, GOLD)
	heading("LEARN TO PLAY WITH ASH  /  %02d OF 06" % (lesson+1), 14, MUTED)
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
	var back = make_button("PREVIOUS", func(): show_tutorial(lesson-1), lesson==0)
	var replay = make_button("RETRY", func(): show_tutorial(lesson))
	var forward = make_button("NEXT", func(): show_tutorial(lesson+1), true, true)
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
	for entry in [["←","left"],["↑","up"],["↓","down"],["→","right"],["RUN","run"],["BOMB","bomb"],["NITRO","nitro"]]:
		var key = String(entry[1])
		var control = make_button(String(entry[0]),func(): pass)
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
	action("PLAY", show_levels, false, true)
	action("BACK", show_home)
