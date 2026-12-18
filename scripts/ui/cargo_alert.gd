extends CanvasLayer

func show_entry(game,bio=false):
	name = "CargoAlert"
	layer = 13
	game.add_child(self)
	var strip = PanelContainer.new()
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(strip)
	strip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	strip.offset_top = 72
	strip.offset_bottom = 150
	strip.offset_left = -147
	strip.offset_right = 147
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#101811ED")
	style.border_color = Color("#FF723B")
	style.border_width_top = 2
	style.border_width_bottom = 2
	strip.add_theme_stylebox_override("panel",style)
	var lines = VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(lines)
	for i in 3:
		var line = Label.new()
		line.text = ["WARNING","GRIDSTALKER","BIOMECHANICAL PREDATOR"][i] if bio else ["///   WARNING   ///","JUGGERNAUT X-02","HEAVY ASSAULT UNIT"][i]
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.add_theme_font_size_override("font_size",[12,19,11][i])
		line.modulate = [Color.CORAL,Color.WHITE,Color.KHAKI][i]
		lines.add_child(line)
	strip.pivot_offset = Vector2(147,39)
	strip.scale.y = 0
	var tween = create_tween()
	tween.tween_property(strip,"scale:y",1.0,0.24).set_trans(Tween.TRANS_QUAD)
	tween.tween_interval(1.65)
	tween.tween_property(strip,"modulate:a",0.0,0.34)
	tween.tween_callback(queue_free)
