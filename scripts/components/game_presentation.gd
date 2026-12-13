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
		for spec in [["place", 0.12, 440.0, 180.0, 0.0], ["blast", 0.40, 110.0, 35.0, 0.75], ["pickup", 0.18, 500.0, 980.0, 0.0], ["damage", 0.23, 190.0, 65.0, 0.25], ["robot", 0.32, 420.0, 55.0, 0.55], ["shot", 0.15, 720.0, 140.0, 0.10], ["win", 0.65, 330.0, 880.0, 0.0]]:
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

func end_run(won: bool) -> void:
	if is_instance_valid(touch):
		touch.reset_input()
		touch.hide()
		touch.set_process_input(false)
	if is_instance_valid(music):
		music.stop()
	if won:
		cue("win")

func robot_burst(at: Vector3, kind: int) -> void:
	cue("robot")
	var root = Node3D.new()
	add_child(root)
	root.global_position = Vector3(at.x, maxf(at.y, 0.4), at.z)
	var accent = Color("#FF4242") if kind == 0 else (Color("#FF9A25") if kind == 1 else Color("#D477FF"))
	var count = 14 if low_fx else (34 if kind == 2 else 22)
	var sparks = CPUParticles3D.new()
	sparks.emitting = false
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.amount = count
	sparks.lifetime = 0.65
	sparks.direction = Vector3.UP
	sparks.spread = 110.0
	sparks.gravity = Vector3(0, -7, 0)
	sparks.initial_velocity_min = 1.2
	sparks.initial_velocity_max = 3.4 if kind == 2 else 2.5
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var metal = StandardMaterial3D.new()
	metal.albedo_color = accent
	metal.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	metal.emission_enabled = true
	metal.emission = accent
	var fragment = BoxMesh.new()
	fragment.size = Vector3(0.065, 0.065, 0.15)
	fragment.material = metal
	sparks.mesh = fragment
	root.add_child(sparks)
	sparks.emitting = true
	var smoke = CPUParticles3D.new()
	smoke.emitting = false
	smoke.one_shot = true
	smoke.explosiveness = 0.9
	smoke.amount = 5 if low_fx else 12
	smoke.lifetime = 0.85
	smoke.direction = Vector3.UP
	smoke.spread = 40.0
	smoke.gravity = Vector3(0, 0.4, 0)
	smoke.initial_velocity_min = 0.5
	smoke.initial_velocity_max = 1.4
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	var sphere = SphereMesh.new()
	sphere.radius = 0.15
	sphere.height = 0.30
	sphere.radial_segments = 8
	sphere.rings = 4
	sphere.material = mat
	smoke.mesh = sphere
	var fade = Gradient.new()
	fade.colors = PackedColorArray([Color(0.3, 0.32, 0.35, 0.6), Color(0.12, 0.13, 0.15, 0.0)])
	smoke.color_ramp = fade
	root.add_child(smoke)
	smoke.emitting = true
	if not low_fx:
		var flash = OmniLight3D.new()
		flash.light_color = accent
		flash.light_energy = 2.5 if kind == 2 else 1.5
		flash.omni_range = 2.4
		root.add_child(flash)
		root.create_tween().tween_property(flash, "light_energy", 0.0, 0.22)
	await get_tree().create_timer(1.1).timeout
	root.queue_free()
