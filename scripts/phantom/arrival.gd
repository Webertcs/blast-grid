extends "res://scripts/cinematics/sequence.gd"
var ash = preload("res://assets/characters/ash/ash.glb").instantiate()
var prime = preload("res://assets/phantom/phantom_prime.glb").instantiate()
var gate = preload("res://assets/environments/cryogenic_vault/extraction_gate.scn").instantiate()
var strip = StandardMaterial3D.new()
var light = OmniLight3D.new()
var outline = OmniLight3D.new()
var title = Label.new()
var parts = []
var veil = ShaderMaterial.new()

func box(at,size,mat):
	var obj = MeshInstance3D.new()
	obj.mesh = BoxMesh.new()
	obj.scale = size
	obj.material_override = mat
	obj.position = at
	stage.add_child(obj)

func build():
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#030913")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = .38
	env.ambient_light_color = Color("#afb9c6")
	env.fog_enabled = true
	env.fog_density = .063
	env.fog_light_color = Color("#102336")
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	view.environment = env
	var steel = StandardMaterial3D.new()
	steel.albedo_color = Color("#aaafb4")
	steel.metallic = .56
	steel.roughness = .47
	steel.albedo_texture = preload("res://assets/environments/phantom_complex/phantom_floor.png")
	steel.uv1_triplanar = true
	steel.uv1_scale = Vector3.ONE*.46
	var floor_mat = steel.duplicate()
	floor_mat.albedo_color = Color.WHITE
	floor_mat.albedo_texture = preload("res://assets/environments/phantom_complex/phantom_floor.png")
	strip.emission_enabled = true
	strip.emission = Color("#ff8c25")
	for i in range(-7,3):
		var z = i*2.4
		for s in [-1,1]:
			box(Vector3(s*1.2,-.11,z),Vector3(2.396,.22,2.396),floor_mat)
			box(Vector3(s*2.55,2,z),Vector3(.38,4,2.396),steel)
			box(Vector3(s*2.31,2,z),Vector3(.42,4,.3),steel)
			var duct = preload("res://assets/phantom/duct71.glb").instantiate()
			stage.add_child(duct)
			duct.position = Vector3(s*2.27,0,z)
			duct.rotation.y = -s*PI/2
			var mesh = duct.find_children("*","MeshInstance3D",true,false)[0]
			for k in mesh.mesh.get_surface_count():
				mesh.set_surface_override_material(k,strip if mesh.mesh.surface_get_material(k).resource_name=="Alloy3" else steel)
			box(Vector3(s*2.09,2,z),Vector3(.04,2.1,.075),strip)
			box(Vector3(s*1.95,.014,z),Vector3(.06,.02,2.32),strip)
		box(Vector3(0,3.88,z),Vector3(5,.35,2.39),steel)
		box(Vector3(0,3.67,z),Vector3(2.4,.12,.12),strip)
	stage.add_child(gate)
	gate.position.z = 1.
	gate.rotation.y = PI
	for mesh in gate.find_children("*","MeshInstance3D",true,false):
		for i in mesh.mesh.get_surface_count():
			var source = mesh.mesh.surface_get_material(i)
			mesh.set_surface_override_material(i,strip if source.resource_name=="Signal" else steel)
	gate.get_node("Left").position.x = -1.22
	gate.get_node("Right").position.x = 1.22
	stage.add_child(ash)
	ash.rotation.y = PI
	ash.find_child("AnimationPlayer",true,false).play("walking_2_inplace")
	stage.add_child(prime)
	prime.scale *= Vector3(.98,1.14,1.)
	var key = OmniLight3D.new()
	stage.add_child(key)
	key.position = Vector3(1.52,3.28,-11.36)
	key.omni_range = 4.3
	key.light_color = Color("#ffbb78")
	key.light_energy = 5.3
	prime.position = Vector3(.57,0,-12.4)
	parts = prime.find_children("*","MeshInstance3D",true,false)
	veil.shader = preload("res://scripts/phantom/cloak.gdshader")
	stage.add_child(light)
	light.light_color = Color("#ffad59")
	light.omni_range = 6.
	stage.add_child(outline)
	outline.position = Vector3(-.82,1.92,-11.15)
	outline.light_color = Color("#a3def1")
	outline.omni_range = 4.
	overlay.add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.text = "SECTOR 07  /  PHANTOM COMPLEX"
	title.add_theme_font_size_override("font_size",clampi(int(get_viewport().size.x/28.),14,42))
	title.modulate = Color("#ffbd65")
	if Progress.setting("music",true):
		score.stream = drone()
		score.volume_db = -13.
		score.play()
	cue(.2,"servo",-9,.66)
	for i in 17:
		cue(.4+i*.49,"step",-16,.88)
	for t in [3.8,5.33,6.7]:
		cue(t,"impact",-16,.58)
	cue(7.6,"charge",-10,.6)
	cue(9.35,"overload",-9,.71)
	cue(10.2,"hiss",-11,.6)
	cue(12.1,"impact",-9,.52)

func drone():
	var sound = AudioStreamWAV.new()
	sound.mix_rate = 16000
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	var data = PackedByteArray()
	data.resize(480000)
	for i in 240000:
		var t = i/16000.
		var bass = sin(TAU*49*t)+sin(TAU*49.57*t)+.4*sin(TAU*73.4*t)
		var swell = smoothstep(3.,10.,t)
		var tension = sin(TAU*(147.+.46*t)*t)+.44*sin(TAU*220.*t)
		data.encode_s16(2*i,int(5400*(bass+swell*tension)*smoothstep(0.,1.,t)*(1.-smoothstep(11.,15.,t))))
	sound.data = data
	return sound

func frame(t):
	ash.position.z = 1.8-t*1.28
	ash.visible = t<7.65
	light.position = ash.position+Vector3(1.3,2.5,-1.1)
	var flicker = t>3.7 and sin(t*13.)>.34 and sin(t*38.)>0.
	light.light_energy = .1 if flicker else 6.*(1.-smoothstep(6.,8.,t))
	strip.emission_energy_multiplier = .05 if flicker else 1.5
	outline.light_energy = 3.5*smoothstep(7.5,8.6,t)*(1.-smoothstep(9.8,11.4,t))
	var fade = smoothstep(9.2,10.8,t)
	for mesh in parts:
		mesh.material_override = veil if fade>.35 else null
	if t<3.:
		shot(Vector3(-1.28,1.31,-3.8-t*.79),ash.position+Vector3.UP*1.1,44.)
	elif t<7.65:
		shot(ash.position+Vector3(.85,1.67,2.3),Vector3(.12,1.14,-12.),52.)
	else:
		shot(Vector3(-1.08+.16*(t-8),.91,-9.4-.26*(t-8)),prime.position+Vector3.UP*1.53,59.)
	title.visible = t>=12.
	stage.visible = not title.visible
	curtain.color.a = max(1.-smoothstep(0.,.52,t),smoothstep(11.,12.,t)-smoothstep(12.,12.6,t),smoothstep(14.45,15.,t))
