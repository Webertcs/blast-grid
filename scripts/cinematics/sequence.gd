extends Node3D

const Progress = preload("res://scripts/components/game_progress.gd")
@export_file("*.tscn") var destination: String
@export var seen_key := ""
@export var duration := 15.
var elapsed := 0.
var ending := false
var campaign := false
var low := OS.has_feature("mobile") or bool(Progress.setting("low_fx",false))
var view := Camera3D.new()
var overlay := CanvasLayer.new()
var curtain := ColorRect.new()
var skip := Button.new()
var stage := Node3D.new()
var sounds := {}
var score := AudioStreamPlayer.new()
var cues := []

func _ready():
	add_child(stage)
	add_child(view)
	view.current = true
	view.near = .055
	view.far = 55.
	overlay.layer = 70
	add_child(overlay)
	if Progress.setting("sfx",true):
		sounds = preload("res://scripts/components/bio_audio.gd").bank_samples()
		var alternatives = {"impact":"blast","hum":"robot","hiss":"vent","servo":"servo","charge":"charge","overload":"entry"}
		for key in alternatives:
			if not sounds.has(key):
				sounds[key] = sounds.get(alternatives[key])
			var path = "res://assets/reactor_audio_local/"+key+".wav"
			if not OS.has_environment("BLAST_GRID_NO_REACTOR_AUDIO") and FileAccess.file_exists(path):
				sounds[key] = AudioStreamWAV.load_from_file(path)
	add_child(score)
	score.bus = "MUSIC"
	build()
	overlay.add_child(curtain)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.color = Color.BLACK
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(skip)
	skip.name = "Skip"
	skip.text = "SKIP   >>"
	skip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	skip.offset_left = -142
	skip.offset_top = -74
	skip.offset_right = -22
	skip.offset_bottom = -18
	skip.focus_mode = Control.FOCUS_NONE
	skip.pressed.connect(finish)
	cues.sort_custom(func(a,b): return a[0]<b[0])
	frame(0.)
	campaign = not seen_key.is_empty() and get_tree().has_meta("campaign_arrival")
	if campaign and stage.get_child_count()>0:
		get_tree().remove_meta("campaign_arrival")

func build():
	pass

func frame(_time):
	pass

func cue(t,key,db=-10.,pitch=1.):
	cues.append([t,key,db,pitch])

func _process(delta):
	if ending:
		return
	elapsed = minf(duration,elapsed+delta)
	while not cues.is_empty() and cues[0][0]<=elapsed:
		var event = cues.pop_front()
		var clip = sounds.get(event[1])
		if clip:
			var voice = AudioStreamPlayer.new()
			add_child(voice)
			voice.bus = "SFX"
			voice.stream = clip
			voice.volume_db = event[2]
			voice.pitch_scale = event[3]
			voice.finished.connect(voice.queue_free)
			voice.play()
	frame(elapsed)
	if elapsed>=duration:
		finish()

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		finish()
	elif event is InputEventScreenTouch and event.pressed and skip.get_global_rect().has_point(event.position):
		get_viewport().set_input_as_handled()
		finish()

func finish():
	if ending:
		return
	ending = true
	skip.hide()
	var tree = get_tree()
	var fade = create_tween().set_parallel()
	fade.tween_property(curtain,"color:a",1.,.22)
	fade.tween_property(score,"volume_db",-60.,.2)
	# The pitched final impact is longer than the title. Release all voices
	# before leaving the scene, including when the player skips early.
	for voice in get_children():
		if voice is AudioStreamPlayer and voice != score and voice.playing:
			fade.tween_property(voice,"volume_db",-60.,.2)
	await fade.finished
	for voice in get_children():
		if voice is AudioStreamPlayer:
			voice.stop()
	if not campaign:
		tree.quit()
		return
	# Carry the blackout across scene replacement, including slow loads.
	var cover = CanvasLayer.new()
	cover.layer = 100
	tree.root.add_child(cover)
	curtain.reparent(cover,false)
	var status = tree.change_scene_to_file(destination)
	if status!=OK:
		curtain.reparent(overlay,false)
		cover.queue_free()
		skip.show()
		ending = false
		push_error("Could not start "+destination)
		return
	if not seen_key.is_empty():
		Progress.save_setting(seen_key,true)
	var reveal = cover.create_tween()
	reveal.tween_interval(.08)
	reveal.tween_property(curtain,"color:a",0.,.48)
	reveal.tween_callback(cover.queue_free)

func shot(eye,aim,lens):
	view.position = eye
	view.look_at(aim)
	view.fov = lens
