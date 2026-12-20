extends Node3D

const Model = preload("res://assets/items/vital_core/vital_core.glb")
var source_id: int
var ready_at: int
var body
var glow: StandardMaterial3D
var elapsed := 0.
var hearts := []

func _ready():
	var session = get_parent()
	ready_at = session.clock_msec()+500
	body = Model.instantiate()
	add_child(body)
	glow = StandardMaterial3D.new()
	glow.albedo_color = Color("#c71839")
	glow.emission_enabled = true
	glow.emission = Color("#ff1238")
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	var jewel = heart_mesh()
	for side in [-1,1]:
		var heart = MeshInstance3D.new()
		heart.mesh = jewel
		heart.material_override = glow
		heart.position = Vector3(0,-.05,side*.554)
		heart.rotation.y = PI if side<0 else 0.
		body.add_child(heart)
		hearts.append(heart)
	if session.presentation.clips.has("blast"):
		session.presentation.clips["vital_core"] = chime()
	animate(0.)

func heart_mesh():
	var surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 32:
		surface.add_vertex(Vector3(0,0,.105))
		for j in [i+1,i]:
			var t = TAU*j/32.
			var x = 16.*pow(sin(t),3)
			var y = 13.*cos(t)-5.*cos(2.*t)-2.*cos(3.*t)-cos(4.*t)+2.
			surface.add_vertex(Vector3(x*.017,y*.017,0))
	surface.generate_normals()
	return surface.commit()

func animate(delta):
	elapsed += delta
	var beat = pow(.5+.5*sin(elapsed*6.),4)
	body.rotation.y = elapsed*1.6
	body.position.y = 1.10+.13*sin(elapsed*3.)
	body.scale = Vector3.ONE*.49
	for heart in hearts:
		heart.scale = Vector3.ONE*(.88+.21*beat)
	glow.emission_energy_multiplier = .45+1.55*beat

func advance(delta):
	var session = get_parent()
	animate(delta)
	if session.fire_touches_position(global_position,source_id):
		queue_free()
		return
	if session.clock_msec()<ready_at or session.lives>=3:
		return
	var distance = global_position-session.ash.global_position
	distance.y = 0.
	if distance.length()<.8:
		session.lives = mini(3,session.lives+2)
		session.stats.pickups += 1
		session.update_upgrade_hud()
		session.presentation.cue("vital_core")
		queue_free()

# Three overlapping bell tones, exclusively for this pickup.
func chime():
	var sound = AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = 22050
	var data = PackedByteArray()
	data.resize(2*sound.mix_rate)
	var notes = [523.25,659.25,1046.5]
	for i in sound.mix_rate:
		var value = 0.
		for n in 3:
			var t = float(i)/sound.mix_rate-n*.092
			if t>0:
				value += sin(TAU*notes[n]*t)*minf(1.,t*125.)*exp(-6.*t)
		data.encode_s16(i*2,roundi(value*13000))
	sound.data = data
	return sound
