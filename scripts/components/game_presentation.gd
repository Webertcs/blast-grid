extends Node3D

const Progress = preload("res://scripts/components/game_progress.gd")
const TouchUI = preload("res://scripts/ui/touch_controls.gd")
const BioAudio = preload("res://scripts/components/bio_audio.gd")
const RATE = 16000
static var factory_music: AudioStreamWAV
static var boss_music: AudioStreamWAV
var clips: Dictionary = {}
var voices: Array[AudioStreamPlayer] = []
var music: AudioStreamPlayer
var death_voice: AudioStreamPlayer
var touch
var low_fx: bool = false
var last_cue := {}
var shake: Tween
var bio_mix

func _ready() -> void:
	low_fx = bool(Progress.setting("low_fx", OS.has_feature("mobile")))
	if bool(Progress.setting("sfx", true)):
		clips["blast"] = BioAudio.bank_samples()["blast"]
		for spec in [["place", 0.12, 440.0, 180.0, 0.0], ["pickup", 0.18, 500.0, 980.0, 0.0], ["damage", 0.23, 190.0, 65.0, 0.25], ["robot", 0.46, 210.0, 45.0, 0.58], ["robot_hunter", 0.58, 330.0, 40.0, 0.62], ["robot_titan", 0.80, 105.0, 30.0, 0.62], ["shot", 0.15, 720.0, 140.0, 0.10], ["win", 0.65, 330.0, 880.0, 0.0]]:
			clips[spec[0]] = synth_effect(float(spec[1]), float(spec[2]), float(spec[3]), float(spec[4]))
		for spec in [["boss_charge",0.85,95.0,680.0,0.10],["boss_cannon",0.42,760.0,48.0,0.38],["boss_impact",0.70,92.0,28.0,0.52],["boss_arrival",1.1,180.0,45.0,0.23],["boss_hit",0.18,240.0,85.0,0.40]]:
			clips[spec[0]] = synth_effect(float(spec[1]),float(spec[2]),float(spec[3]),float(spec[4]))
		if get_parent().call("mission_key") in ["cargo","bio"]:
			clips["kick"] = synth_effect(0.21,360,48,0.33)
			clips["shock"] = synth_effect(0.74,132,24,0.65)
			clips["charge"] = synth_effect(0.65,71,343,0.31)
			clips["pulse"] = synth_effect(0.52,980,155,0.08)
			clips["overdrive"] = synth_effect(1.0,132,820,0.22)
		clips["boss_cannon"] = synth_plasma()
		clips["boss_ignite"] = synth_effect(0.48,60.0,220.0,0.48)
		clips["boss_inferno"] = synth_inferno()
		clips["boss_stage"] = synth_effect(0.68,90.0,42.0,0.35)
		clips["boss_destroy"] = synth_effect(1.45,115.0,22.0,0.63)
		clips["boost"] = synth_effect(0.35, 710, 1550, 0.01)
		clips["fuse"] = synth_effect(0.09, 930, 720, 0.02)
		death_voice = AudioStreamPlayer.new()
		death_voice.bus = "SFX"
		death_voice.volume_db = -5.0
		add_child(death_voice)
		for ext in [".wav",".ogg",".mp3"]:
			var file = "res://assets/audio/sfx/ash_death" + ext
			if ResourceLoader.exists(file):
				death_voice.stream = load(file) as AudioStream
				if death_voice.stream is AudioStreamWAV:
					death_voice.stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
				elif death_voice.stream is AudioStreamOggVorbis or death_voice.stream is AudioStreamMP3:
					death_voice.stream.loop = false
				if death_voice.stream != null:
					break
		for i in range(8):
			var voice = AudioStreamPlayer.new()
			voice.bus = "SFX"
			voice.volume_db = -13.0
			add_child(voice)
			voices.append(voice)
	if bool(Progress.setting("music", true)):
		music = AudioStreamPlayer.new()
		music.bus = "MUSIC"
		music.stream = load_music(false)
		music.volume_db = -10.0
		add_child(music)
		music.play()
	if OS.has_feature("mobile") or DisplayServer.is_touchscreen_available() or bool(Progress.setting("touch", false)):
		var layer = CanvasLayer.new()
		layer.layer = 15
		add_child(layer)
		touch = TouchUI.new()
		touch.setup(get_parent().get("ash") as CharacterBody3D, get_parent())
		layer.add_child(touch)
		touch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func make_stream(bytes: PackedByteArray, looping: bool = false) -> AudioStreamWAV:
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = bytes
	if looping:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = int(bytes.size() * 0.5)
	return stream

func synth_effect(duration: float, start_hz: float, end_hz: float, noise: float) -> AudioStreamWAV:
	var bytes = PackedByteArray()
	var count = int(duration * RATE)
	bytes.resize(count * 2)
	var phase = 0.0
	var rng = RandomNumberGenerator.new()
	rng.seed = 42
	for i in range(count):
		var t = float(i) / RATE
		var u = t / duration
		phase += TAU * lerpf(start_hz, end_hz, u) / RATE
		var envelope = minf(t / 0.008, 1.0) * pow(1.0 - u, 1.7)
		var value = (sin(phase) * (1.0 - noise) + rng.randf_range(-1.0, 1.0) * noise) * envelope
		bytes.encode_s16(i * 2, int(clampf(value, -1.0, 1.0) * 23000.0))
	return make_stream(bytes)

func synth_plasma() -> AudioStreamWAV:
	var duration = 0.54
	var count = roundi(duration*RATE)
	var bytes = PackedByteArray()
	bytes.resize(count*2)
	var rng = RandomNumberGenerator.new()
	rng.seed = 706
	var phase = 0.0
	var rumble = 0.0
	for i in range(count):
		var t = float(i)/RATE
		var white = rng.randf_range(-1.0,1.0)
		rumble = lerpf(rumble,white,0.08)
		phase += TAU*(90.0+850.0*exp(-t*14.0))/RATE
		var env = minf(t*180.0,1.0)*exp(-t*7.0)
		var pulse = sin(phase+0.8*sin(TAU*42.0*t))*0.33
		var low = sin(TAU*(52.0*t+2.0*(1.0-exp(-t*22.0))))*0.35
		var crack = (white*0.18+rumble*0.6)*exp(-t*13.0)
		var v = (pulse+low+crack)*env
		bytes.encode_s16(i*2,int(tanh(v*1.4)*30000.0))
	return make_stream(bytes)

func synth_inferno() -> AudioStreamWAV:
	# Layered, original roaring fire sound with low rumble and filtered crackle.
	var bytes = PackedByteArray()
	var count = roundi(2.25*RATE)
	bytes.resize(count*2)
	var rng = RandomNumberGenerator.new()
	rng.seed = 5531
	var low = 0.0
	var mid = 0.0
	for i in range(count):
		var t = float(i)/RATE
		var white = rng.randf_range(-1.0,1.0)
		low = lerpf(low,white,0.025)
		mid = lerpf(mid,white,0.19)
		var swell = 0.8+0.2*sin(TAU*7.5*t)
		var fade = minf(1.0,t/0.10)*minf(1.0,maxf(0.0,(2.25-t)/0.20))
		var crackle = white*0.35 if absf(white)>0.96 else 0.0
		var v = (low*2.5+mid*0.9+(white-mid)*0.13+crackle+sin(TAU*48.0*t)*0.13)*fade*swell
		bytes.encode_s16(i*2,int(tanh(v)*27000.0))
	return make_stream(bytes)

func shake_camera(strength: float, duration: float) -> void:
	if low_fx:
		return
	var camera = get_viewport().get_camera_3d()
	if not is_instance_valid(camera):
		return
	# Offset the view, without fighting the level's follow-camera transform.
	if shake and shake.is_running():
		if strength < 0.08:
			return
		shake.kill()
	var tween = camera.create_tween()
	shake = tween
	for i in range(5):
		var amount = strength*(1.0-float(i)/5.0)
		tween.tween_property(camera,"h_offset",amount*(1.0 if i%2==0 else -1.0),duration/6.0)
		tween.parallel().tween_property(camera,"v_offset",amount*0.45*(1.0 if i%2==1 else -1.0),duration/6.0)
	tween.tween_property(camera,"h_offset",0.0,duration/6.0)
	tween.parallel().tween_property(camera,"v_offset",0.0,duration/6.0)

func synth_music(boss: bool = false) -> AudioStreamWAV:
	# Two original, beat-aligned minor-key action tracks. No external music.
	if boss and is_instance_valid(boss_music):
		return boss_music
	if not boss and is_instance_valid(factory_music):
		return factory_music
	var bpm = 150.0 if boss else 120.0
	var beat_samples = roundi(RATE*60.0/bpm)
	var sixteenth_samples = int(beat_samples/4)
	var count = beat_samples*32
	var roots = [45,45,41,43,45,48,41,40] if boss else [45,45,48,43,41,41,43,40]
	var bass_riff = [0,0,0,12,0,7,0,0,0,0,12,0,7,0,0,3] if boss else [0,0,7,0,0,0,12,0,0,0,7,0,0,3,7,0]
	var rng = RandomNumberGenerator.new()
	rng.seed = 9102 if boss else 4201
	var bytes = PackedByteArray()
	bytes.resize(count*2)
	var previous_noise = 0.0
	var bass_phase = 0.0
	var brass_phase = 0.0
	for i in range(count):
		var beat_index = int(i/beat_samples)
		var bar = int(beat_index/4)
		var beat = float(i%beat_samples)/RATE
		var step = int(i/sixteenth_samples)
		var tick = float(i%sixteenth_samples)/RATE
		var root = 440.0*pow(2.0,(float(roots[bar])-69.0)/12.0)
		var noise = rng.randf_range(-1.0,1.0)
		var high_noise = (noise-previous_noise)*0.5
		previous_noise = noise
		var kick = sin(TAU*(48.0*beat+2.8*(1.0-exp(-beat*42.0))))*exp(-beat*15.0)*minf(beat*400.0,1.0)
		var snare = 0.0
		if beat_index%2==1:
			snare = (noise*0.74+sin(TAU*175.0*beat)*0.26)*exp(-beat*20.0)*minf(beat*500.0,1.0)
		var hat = high_noise*exp(-tick*(35.0 if step%2==0 else 57.0))*minf(tick*500.0,1.0)
		var bass_hz = root*0.5*pow(2.0,float(bass_riff[step%16])/12.0)
		bass_phase = fposmod(bass_phase+TAU*bass_hz/RATE,TAU)
		var bass = (sin(bass_phase)*0.62+sin(bass_phase*2.0)*0.24+sin(bass_phase*3.0)*0.14)*minf(tick*140.0,1.0)*exp(-tick*6.0)
		var third = 3.0 if roots[bar] == 45 or roots[bar] == 40 else 4.0
		var chord = sin(TAU*root*2.0*i/RATE)*0.45+sin(TAU*root*2.0*pow(2.0,third/12.0)*i/RATE)*0.25+sin(TAU*root*3.0*i/RATE)*0.30
		var stab = minf(beat*35.0,1.0)*exp(-beat*(7.0 if boss else 10.0))
		var melody_note = [0,7,3,10,0,7,5,3][int(beat_index/2)%8]
		var lead_hz = root*2.0*pow(2.0,float(melody_note)/12.0)
		brass_phase = fposmod(brass_phase+TAU*lead_hz/RATE,TAU)
		var brass = (sin(brass_phase)+0.38*sin(brass_phase*2.0)+0.18*sin(brass_phase*3.0))*stab
		var accent = 1.0 if beat_index%4==0 or beat_index%4==2 else 0.48
		var v = kick*0.37+snare*0.24+hat*0.15+bass*0.34+chord*stab*accent*(0.28 if boss else 0.18)+brass*accent*(0.23 if boss else 0.13)
		var edge = minf(1.0,minf(float(i),float(count-1-i))/120.0)
		bytes.encode_s16(i*2,int(tanh(v*1.25)*edge*30000.0))
	var track = make_stream(bytes,true)
	if boss:
		boss_music = track
	else:
		factory_music = track
	return track

func load_external_music(name: String, looping: bool) -> AudioStream:
	var stem = "res://assets/audio/music/" + name
	for extension in [".ogg", ".mp3", ".wav"]:
		var path = stem + extension
		if not ResourceLoader.exists(path):
			continue
		var track = load(path) as AudioStream
		if track == null:
			continue
		track = track.duplicate() as AudioStream
		if track is AudioStreamOggVorbis:
			track.loop = looping
		elif track is AudioStreamMP3:
			track.loop = looping
		elif track is AudioStreamWAV:
			track.loop_mode = AudioStreamWAV.LOOP_FORWARD if looping else AudioStreamWAV.LOOP_DISABLED
			track.loop_begin = 0
			track.loop_end = roundi(track.get_length() * track.mix_rate)
		print("EXTERNAL MUSIC READY: ", path)
		return track
	print("EXTERNAL MUSIC NOT FOUND: ", stem)
	return null

func load_music(boss: bool) -> AudioStream:
	var track: AudioStream
	if get_parent().call("mission_key")=="bio":
		return BioAudio.score(self,boss)
	if get_parent().call("mission_key") == "cargo":
		track = load_external_music("juggernaut" if boss else "cargo",true)
	elif not boss and bool(get_parent().call("is_laboratory")):
		track = load_external_music("heavy_battle_",true)
	if track == null:
		track = load_external_music("boss" if boss else "factory",true)
	if track != null:
		return track
	return synth_music(boss)

func start_boss_music() -> void:
	if bio_mix:
		bio_mix.transition(self,1)
		return
	if not is_instance_valid(music):
		return
	music.stop()
	music.stream = load_music(true)
	music.pitch_scale = 1.0
	music.volume_db = -8.0
	music.play()

func cue(key: String) -> void:
	if not clips.has(key):
		return
	if bio_mix and bio_mix.ROUTES.has(key):
		bio_mix.play(self,key)
		return
	var now := Time.get_ticks_msec()
	var interval := 125 if key == "blast" else 55
	if now - int(last_cue.get(key, -interval)) < interval:
		return
	last_cue[key] = now
	for voice in voices:
		if not voice.playing:
			voice.stream = clips[key]
			voice.volume_db = -7.0 if key.begins_with("boss_") else -13.0
			voice.play()
			return

func set_run_paused(value: bool) -> void:
	if is_instance_valid(touch):
		if value:
			touch.reset_input()
			touch.hide()
			touch.set_process_input(false)
		else:
			touch.show()
			touch.set_process_input(true)

func play_ash_death() -> void:
	if is_instance_valid(death_voice) and death_voice.stream != null:
		death_voice.play()
	else:
		cue("damage")

func end_run(won: bool) -> void:
	if bio_mix:
		bio_mix.close()
	if is_instance_valid(touch):
		touch.reset_input()
		touch.hide()
		touch.set_process_input(false)
	if is_instance_valid(music):
		music.stop()
		if won:
			var victory = load_external_music("victory",false)
			if victory != null:
				music.stream = victory
				music.pitch_scale = 1.0
				music.volume_db = -8.0
				music.play()
				return
	if won:
		cue("win")
	else:
		play_ash_death()

func fx_material(color: Color, particle: bool = false, additive: bool = false) -> StandardMaterial3D:
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = particle
	if additive:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return mat

func gradient_colors(colors: Array[Color]) -> Gradient:
	var ramp = Gradient.new()
	var offsets = PackedFloat32Array()
	for i in range(colors.size()):
		offsets.append(float(i) / float(maxi(colors.size() - 1, 1)))
	ramp.offsets = offsets
	ramp.colors = PackedColorArray(colors)
	return ramp

func scale_curve(start: float, peak: float, end: float) -> Curve:
	var curve = Curve.new()
	curve.max_value = maxf(1.0, maxf(start, maxf(peak, end)))
	curve.add_point(Vector2(0, start))
	curve.add_point(Vector2(0.25, peak))
	curve.add_point(Vector2(1, end))
	return curve

func emit_burst(root: Node3D, mesh: Mesh, count: int, life: float, speed: float, gravity: Vector3, spread: float, ramp: Gradient, sizes: Curve) -> void:
	var particles = CPUParticles3D.new()
	particles.emitting = false
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.amount = count
	particles.lifetime = life
	particles.direction = Vector3.UP
	particles.spread = spread
	particles.gravity = gravity
	particles.initial_velocity_min = speed * 0.35
	particles.initial_velocity_max = speed
	particles.scale_amount_min = 0.65
	particles.scale_amount_max = 1.0
	particles.scale_amount_curve = sizes
	particles.color_ramp = ramp
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.mesh = mesh
	root.add_child(particles)
	particles.emitting = true

func sphere_mesh(radius: float, mat: Material) -> SphereMesh:
	var mesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	mesh.material = mat
	return mesh

func energy_ring(root: Node3D, accent: Color, strength: float, delay: float = 0.0) -> void:
	var ring = MeshInstance3D.new()
	var torus = TorusMesh.new()
	torus.inner_radius = 0.42
	torus.outer_radius = 0.49
	torus.rings = 24
	torus.ring_segments = 8
	var mat = fx_material(Color(accent, 0.85), false, true)
	torus.material = mat
	ring.mesh = torus
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.scale = Vector3.ONE * 0.35
	ring.position.y = 0.18
	ring.visible = false
	root.add_child(ring)
	var tween = ring.create_tween()
	if delay > 0.0:
		tween.tween_interval(delay)
	tween.tween_callback(ring.show)
	tween.tween_property(ring, "scale", Vector3(strength * 2.6, 0.35, strength * 2.6), 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.36)
	tween.tween_callback(ring.queue_free)

func crate_burst(at: Vector3) -> void:
	var origin := Node3D.new()
	add_child(origin)
	origin.global_position = at
	var chip := BoxMesh.new()
	chip.size = Vector3(0.16,0.06,0.10)
	chip.material = fx_material(Color.WHITE, true)
	emit_burst(origin, chip, 4 if low_fx else 10, 0.54, 3.4, Vector3.DOWN * 10.0, 86.0,
		gradient_colors([Color("#FFE7A3"), Color("#91ABBD"), Color(0.26,0.31,0.37,0)]), scale_curve(1,1,0.15))
	origin.create_tween().tween_callback(origin.queue_free).set_delay(0.65)

func robot_burst(at: Vector3, kind: int) -> void:
	cue("boss_destroy" if kind == 3 else ("robot_titan" if kind == 2 else ("robot_hunter" if kind == 1 else "robot")))
	if kind == 3:
		shake_camera(0.26,0.42)
	var root = Node3D.new()
	add_child(root)
	# Lift the visual origin above the floor; no damage zone or collider.
	root.global_position = Vector3(at.x, maxf(at.y, 0.65) + 0.45, at.z)
	var accent = Color("#FF7426") if kind == 3 else (Color("#FF5140") if kind == 0 else (Color("#FFB02E") if kind == 1 else Color("#C26CFF")))
	var strength = 2.15 if kind == 3 else (1.45 if kind == 2 else (1.15 if kind == 1 else 1.0))
	var core = MeshInstance3D.new()
	var core_mat = fx_material(Color(1.0, 0.83, 0.54, 0.92), false, true)
	core.mesh = sphere_mesh(0.42, core_mat)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	core.scale = Vector3.ONE * 0.35
	root.add_child(core)
	var flash_tween = core.create_tween().set_parallel(true)
	flash_tween.tween_property(core, "scale", Vector3.ONE * strength * 1.75, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	flash_tween.tween_property(core_mat, "albedo_color:a", 0.0, 0.26)
	energy_ring(root, accent, strength)
	if kind == 3 and not low_fx:
		energy_ring(root, Color("#81EAFF"), strength * 1.4, 0.24)
	if kind >= 2 and not low_fx:
		energy_ring(root, Color("#FFB9FF"), strength * 1.16, 0.12)

	# Bright fire puffs expanding and fading.
	var fire = sphere_mesh(0.16 * strength, fx_material(Color.WHITE, true, true))
	emit_burst(root, fire, 8 if low_fx else (24 if kind >= 2 else 15), 0.48, 2.6 * strength, Vector3(0, 1.0, 0), 150.0, gradient_colors([Color(1, 0.94, 0.7, 1), accent, Color(0.8, 0.16, 0.04, 0)]), scale_curve(0.45, 1.6, 0.3))

	var spark = BoxMesh.new()
	spark.size = Vector3(0.045, 0.045, 0.20) * strength
	spark.material = fx_material(Color.WHITE, true, true)
	emit_burst(root, spark, 12 if low_fx else (44 if kind >= 2 else 26), 0.70, 4.3 * strength, Vector3(0, -7, 0), 150.0, gradient_colors([Color.WHITE, accent, Color(accent, 0)]), scale_curve(1, 1, 0.15))

	var debris = BoxMesh.new()
	debris.size = Vector3(0.12, 0.08, 0.17) * strength
	debris.material = fx_material(Color.WHITE, true)
	emit_burst(root, debris, 4 if low_fx else (16 if kind >= 2 else 9), 0.82, 2.8 * strength, Vector3(0, -5.5, 0), 110.0, gradient_colors([Color("#657382"), Color("#39434D"), Color(0.2,0.23,0.27,0)]), scale_curve(1, 1, 0.1))

	var smoke = sphere_mesh(0.19 * strength, fx_material(Color.WHITE, true))
	emit_burst(root, smoke, 5 if low_fx else (16 if kind >= 2 else 10), 1.05, 1.35 * strength, Vector3(0, 0.45, 0), 50.0, gradient_colors([Color(0.40,0.42,0.46,0.55), Color(0.20,0.22,0.25,0.4), Color(0.12,0.13,0.15,0)]), scale_curve(0.6, 1.6, 2.2))

	if not low_fx:
		var flash = OmniLight3D.new()
		flash.light_color = accent
		flash.light_energy = 3.0 * strength
		flash.omni_range = 3.0 * strength
		flash.shadow_enabled = false
		root.add_child(flash)
		root.create_tween().tween_property(flash, "light_energy", 0.0, 0.25)
	if kind == 3:
		preload("res://scripts/components/blast_flame.gd").create(root,Vector3.ZERO,Vector3(2.1,0.6,2.1))
		energy_ring(root,Color("#FF923C"),strength*1.5,0.24)
	await get_tree().create_timer(1.45 if kind == 3 else 1.25, false).timeout
	if is_instance_valid(root):
		root.queue_free()
