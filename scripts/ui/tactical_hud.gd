extends Control
## Presentation only. Values are supplied by the existing gameplay system.
const LABELS = ["LIVES", "BOMBS", "RANGE", "ROBOTS", "SCORE", "TIME"]
const ACCENTS = [Color("#FF7379"), Color("#65CFFF"), Color("#FFB454"), Color("#B6A1FF"), Color("#F4C64F"), Color("#A9C9DE")]
var values: Array[String] = ["03", "01", "02", "03", "000000", "00:00"]
var pulses: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var initialized: bool = false
var boost_text := ""
var banner: Label
var flash := 0.0
var message_tween: Tween

func notice(message: String, duration := 2.3) -> void:
	if message_tween:
		message_tween.kill()
	banner.text = message
	banner.modulate.a = 0.0
	message_tween = create_tween()
	message_tween.tween_property(banner, "modulate:a", 1.0, 0.15)
	message_tween.tween_interval(duration)
	message_tween.tween_property(banner, "modulate:a", 0.0, 0.35)
	message_tween.tween_callback(queue_redraw)

func layout() -> void:
	var small := size.x < 560.0
	banner.position = Vector2(0, 150 if small else (68 if size.y < 420 else 100))
	banner.size = Vector2(size.x, 0)
	banner.add_theme_font_size_override("font_size", clampi(int(size.x / 36.0), 10, 16))
	queue_redraw()

func damage() -> void:
	flash = 1.0
	set_process(true)

func show_boost(value: String) -> void:
	if boost_text != value:
		boost_text = value
		queue_redraw()

func points(at: Vector3, title: String, amount: int) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera or not camera.is_position_in_frustum(at):
		return
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = ("%s  +%d" % [title, amount]).strip_edges()
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color("#FFE083"))
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_color_override("font_outline_color", Color("#102432"))
	add_child(label)
	label.position = camera.unproject_position(at) - Vector2(label.get_minimum_size().x * 0.5, 24)
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - 35, 0.72)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.4).set_delay(0.32)
	tween.tween_callback(label.queue_free)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner = Label.new()
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_theme_color_override("font_color", Color("#ABEDFF"))
	banner.add_theme_color_override("font_outline_color", Color("#071421"))
	banner.add_theme_constant_override("outline_size", 6)
	add_child(banner)
	resized.connect(layout)
	layout()
	set_process(false)

func set_snapshot(lives: int, bombs: int, reach: int, robots: int, score: int, seconds: float, active_bombs: int = 0) -> void:
	var next: Array[String] = [
		"%02d" % lives, "%d/%d" % [bombs - active_bombs, bombs], "%02d" % reach, "%02d" % robots,
		"%06d" % score, "%02d:%02d" % [floori(seconds / 60.0), int(seconds) % 60]
	]
	var changed = false
	for i in range(next.size()):
		if next[i] != values[i]:
			if initialized and i != 5:
				pulses[i] = 1.0
				set_process(true)
			changed = true
	values = next
	if changed or not initialized:
		queue_redraw()
	initialized = true

func _process(delta: float) -> void:
	flash = maxf(0.0, flash - delta * 2.5)
	var active = flash > 0.0
	for i in range(pulses.size()):
		pulses[i] = maxf(0.0, pulses[i] - delta * 2.8)
		active = active or pulses[i] > 0.0
	queue_redraw()
	if not active:
		set_process(false)

func _draw() -> void:
	var w = size.x
	if w < 40.0:
		return
	if flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.14, 0.16, flash * 0.8), false, 9.0)
	var line := "LAST LIFE   " if values[0] == "01" else ""
	line += boost_text
	if not line.is_empty() and (banner.modulate.a < 0.05 or size.y >= 420 or w < 560):
		var y := 112.0 if w < 560 else 60.0
		draw_rect(Rect2(8,y,minf(w-130,264),26), Color("#101D2BED"))
		draw_string(ThemeDB.fallback_font, Vector2(14,y+18), line, HORIZONTAL_ALIGNMENT_LEFT, w-143, 11 if w < 480 else 14, Color("#FF987A") if values[0] == "01" else Color("#89FAD6"))
	var margin = 8.0
	var gap = 5.0
	if w >= 560.0:
		# Reserve the right side for the independent Nitro HUD.
		var available = minf(w - (165.0 if w < 740.0 else 210.0) - margin, 620.0)
		var unit = (available - gap * 5.0) / 7.0
		var x = margin
		for i in range(6):
			var cw = unit * (1.65 if i == 4 else (1.35 if i == 5 else 1.0))
			draw_card(Rect2(x, 8.0, cw, 46.0), i)
			x += cw + gap
	else:
		# Phones and small windows: four counters, followed by score and time.
		var cw = (w - margin * 2.0 - gap * 3.0) / 4.0
		for i in range(4):
			draw_card(Rect2(margin + (cw + gap) * i, 8.0, cw, 46.0), i)
		var nitro_width = minf(180.0, w * 0.44)
		var left_width = w - nitro_width - margin - 8.0 - gap
		var score_width = (left_width - gap) * 0.56
		draw_card(Rect2(margin, 60.0, score_width, 46.0), 4)
		draw_card(Rect2(margin + score_width + gap, 60.0, left_width - score_width - gap, 46.0), 5)

func draw_card(r: Rect2, index: int) -> void:
	var x = r.position.x
	var y = r.position.y
	var w = r.size.x
	var h = r.size.y
	var cut = minf(6.0, w * 0.12)
	var accent: Color = ACCENTS[index]
	var pulse = smoothstep(0.0, 1.0, pulses[index])
	var border = Color("#516B7D").lerp(accent, 0.42 + pulse * 0.58)
	var fill = Color(0.035, 0.065, 0.095, 0.94).lerp(Color(accent, 0.94), pulse * 0.17)
	var shape = PackedVector2Array([
		Vector2(x + cut, y), Vector2(x + w, y), Vector2(x + w, y + h - cut),
		Vector2(x + w - cut, y + h), Vector2(x, y + h), Vector2(x, y + cut)
	])
	draw_colored_polygon(shape, fill)
	var outline = shape.duplicate()
	outline.append(shape[0])
	draw_polyline(outline, border, 1.2, true)
	draw_line(Vector2(x + cut, y), Vector2(x + w * 0.52, y), accent, 2.0, true)
	draw_line(Vector2(x + 4, y + h - 4), Vector2(x + w * 0.25, y + h - 4), Color(accent, 0.52), 1.0, true)
	var font = ThemeDB.fallback_font
	var label_size = 11 if w >= 86.0 else 10
	var label = String(LABELS[index])
	var label_width = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size).x
	var use_icon = w >= label_width + 27.0
	if use_icon:
		draw_symbol(Vector2(x + (w - label_width - 16.0) * 0.5 + 6.0, y + 11.0), index, accent)
	var label_x = x + (w - label_width) * 0.5 + (8.0 if use_icon else 0.0)
	draw_string(font, Vector2(label_x, y + 14.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size, Color("#B9CDDB"))
	var value = values[index]
	var value_size = 20 if index < 4 else 18
	while value_size > 11 and font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, value_size).x > w - 10.0:
		value_size -= 1
	var value_width = font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, value_size).x
	var ink = Color("#F3F7FC").lerp(accent, pulse)
	if index == 4 or (index == 0 and value.to_int() <= 1):
		ink = accent
	draw_string(font, Vector2(x + (w - value_width) * 0.5, y + h - 9.0), value, HORIZONTAL_ALIGNMENT_LEFT, -1, value_size, ink)

func draw_symbol(p: Vector2, index: int, ink: Color) -> void:
	# Small original vector icons; no external textures or fonts.
	match index:
		0:
			draw_colored_polygon(PackedVector2Array([p+Vector2(-6,-3),p+Vector2(-3,-5),p,p+Vector2(3,-5),p+Vector2(6,-3),p+Vector2(6,0),p+Vector2(0,6),p+Vector2(-6,0)]), ink)
		1:
			draw_circle(p+Vector2(0,1), 4.5, ink, false, 1.5, true)
			draw_polyline(PackedVector2Array([p+Vector2(0,-4),p+Vector2(2,-6),p+Vector2(5,-6)]), ink, 1.5, true)
		2:
			draw_polyline(PackedVector2Array([p+Vector2(0,-6),p+Vector2(5,0),p+Vector2(3,5),p+Vector2(-3,5),p+Vector2(-5,0),p+Vector2(0,-6)]), ink, 1.4, true)
			draw_line(p+Vector2(0,0), p+Vector2(0,4), ink, 2.0, true)
		3:
			draw_rect(Rect2(p-Vector2(5,4),Vector2(10,8)), ink, false, 1.4)
			draw_circle(p+Vector2(-2,0), 1.1, ink)
			draw_circle(p+Vector2(2,0), 1.1, ink)
			draw_line(p+Vector2(0,-4),p+Vector2(0,-7),ink,1.4,true)
		4:
			draw_polyline(PackedVector2Array([p+Vector2(-5,0),p+Vector2(0,-5),p+Vector2(5,0),p+Vector2(0,5),p+Vector2(-5,0)]), ink, 1.5, true)
		5:
			draw_circle(p, 5.0, ink, false, 1.4, true)
			draw_polyline(PackedVector2Array([p+Vector2(0,-3),p,p+Vector2(3,1)]), ink, 1.4, true)
