extends Node3D

const Progress = preload("res://scripts/components/game_progress.gd")
const TouchUI = preload("res://scripts/ui/touch_controls.gd")
const RATE = 16000
var clips: Dictionary = {}
var voices: Array[AudioStreamPlayer] = []
var music: AudioStreamPlayer
var touch
var low_fx: bool = false

func _ready() -> void:
	low_fx = bool(Progress.setting("low_fx", OS.has_feature("mobile")))
	if bool(Progress.setting("sfx", true)):
		for spec in [["place", 0.12, 440.0, 180.0, 0.0], ["blast", 0.40, 110.0, 35.0, 0.75], ["pickup", 0.18, 500.0, 980.0, 0.0], ["damage", 0.23, 190.0, 65.0, 0.25], ["robot", 0.46, 210.0, 45.0, 0.58], ["robot_hunter", 0.58, 330.0, 40.0, 0.62], ["robot_titan", 0.80, 105.0, 30.0, 0.62], ["shot", 0.15, 720.0, 140.0, 0.10], ["win", 0.65, 330.0, 880.0, 0.0]]:
			clips[spec[0]] = synth_effect(float(spec[1]), float(spec[2]), float(spec[3]), float(spec[4]))
		for i in range(6):
			var voice = AudioStreamPlayer.new()
			voice.volume_db = -13.0
			add_child(voice)
			voices.append(voice)
	if bool(Progress.setting("music", true)):
		music = AudioStreamPlayer.new()
		music.stream = synth_music()
		music.volume_db = -23.0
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

func synth_music() -> AudioStreamWAV:
	# Original procedural eight-second industrial loop; no external media.
	var notes = [55.0, 55.0, 65.406, 49.0, 55.0, 82.407, 65.406, 49.0]
	var bytes = PackedByteArray()
	bytes.resize(RATE * 8 * 2)
	for i in range(RATE * 8):
		var t = float(i) / RATE
		var beat = fposmod(t, 0.5)
		var bar = int(t) % notes.size()
		var hz = float(notes[bar])
		var bass = sin(TAU * hz * beat) * exp(-beat * 7.0) * minf(beat * 200.0, 1.0)
		var kick = sin(TAU * (48.0 * beat + 4.0 * (1.0 - exp(-beat * 30.0)))) * exp(-beat * 16.0) * minf(beat * 300.0, 1.0)
		var tick = fposmod(t + 0.25, 0.5)
		var hat = sin(TAU * 2300.0 * tick) * sin(TAU * 3173.0 * tick) * exp(-tick * 70.0) * minf(tick * 400.0, 1.0)
		var v = bass * 0.40 + kick * 0.35 + hat * 0.12
		bytes.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 26000.0))
	return make_stream(bytes, true)

func cue(key: String) -> void:
	if not clips.has(key):
		return
	for voice in voices:
		if not voice.playing:
			voice.stream = clips[key]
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

func end_run(won: bool) -> void:
	if is_instance_valid(touch):
		touch.reset_input()
		touch.hide()
		touch.set_process_input(false)
	if is_instance_valid(music):
		music.stop()
	if won:
		cue("win")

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

func robot_burst(at: Vector3, kind: int) -> void:
	cue("robot_titan" if kind == 2 else ("robot_hunter" if kind == 1 else "robot"))
	var root = Node3D.new()
	add_child(root)
	# Lift the visual origin above the floor; no damage zone or collider.
	root.global_position = Vector3(at.x, maxf(at.y, 0.65) + 0.45, at.z)
	var accent = Color("#FF5140") if kind == 0 else (Color("#FFB02E") if kind == 1 else Color("#C26CFF"))
	var strength = 1.45 if kind == 2 else (1.15 if kind == 1 else 1.0)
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
	if kind == 2 and not low_fx:
		energy_ring(root, Color("#FFB9FF"), strength * 1.16, 0.12)

	# Bright fire puffs expanding and fading.
	var fire = sphere_mesh(0.16 * strength, fx_material(Color.WHITE, true, true))
	emit_burst(root, fire, 8 if low_fx else (24 if kind == 2 else 15), 0.48, 2.6 * strength, Vector3(0, 1.0, 0), 150.0, gradient_colors([Color(1, 0.94, 0.7, 1), accent, Color(0.8, 0.16, 0.04, 0)]), scale_curve(0.45, 1.6, 0.3))

	var spark = BoxMesh.new()
	spark.size = Vector3(0.045, 0.045, 0.20) * strength
	spark.material = fx_material(Color.WHITE, true, true)
	emit_burst(root, spark, 12 if low_fx else (44 if kind == 2 else 26), 0.70, 4.3 * strength, Vector3(0, -7, 0), 150.0, gradient_colors([Color.WHITE, accent, Color(accent, 0)]), scale_curve(1, 1, 0.15))

	var debris = BoxMesh.new()
	debris.size = Vector3(0.12, 0.08, 0.17) * strength
	debris.material = fx_material(Color.WHITE, true)
	emit_burst(root, debris, 4 if low_fx else (16 if kind == 2 else 9), 0.82, 2.8 * strength, Vector3(0, -5.5, 0), 110.0, gradient_colors([Color("#657382"), Color("#39434D"), Color(0.2,0.23,0.27,0)]), scale_curve(1, 1, 0.1))

	var smoke = sphere_mesh(0.19 * strength, fx_material(Color.WHITE, true))
	emit_burst(root, smoke, 5 if low_fx else (16 if kind == 2 else 10), 1.05, 1.35 * strength, Vector3(0, 0.45, 0), 50.0, gradient_colors([Color(0.40,0.42,0.46,0.55), Color(0.20,0.22,0.25,0.4), Color(0.12,0.13,0.15,0)]), scale_curve(0.6, 1.6, 2.2))

	if not low_fx:
		var flash = OmniLight3D.new()
		flash.light_color = accent
		flash.light_energy = 3.0 * strength
		flash.omni_range = 3.0 * strength
		flash.shadow_enabled = false
		root.add_child(flash)
		root.create_tween().tween_property(flash, "light_energy", 0.0, 0.25)
	await get_tree().create_timer(1.25, false).timeout
	if is_instance_valid(root):
		root.queue_free()
