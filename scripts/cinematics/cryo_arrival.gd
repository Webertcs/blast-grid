extends "res://scripts/cinematics/sequence.gd"

const Ash = preload("res://assets/characters/ash/ash.glb")
const Frost = preload("res://assets/enemies/frost_warden/frost_warden.glb")
const Tank = preload("res://assets/environments/cryogenic_vault/cryo_tank.glb")
var ash = Ash.instantiate()
var warden := Node3D.new()
var anim: AnimationPlayer
var doors := []
var jets := []
var embers := []
var mist := []
var title := VBoxContainer.new()
var env := Environment.new()
var core := OmniLight3D.new()
var fire := OmniLight3D.new()
var steel := StandardMaterial3D.new()
var ice := StandardMaterial3D.new()
var amber := StandardMaterial3D.new()
var walking := false

func box(parent, at_pos, size, mat):
	var obj := MeshInstance3D.new()
	obj.mesh = BoxMesh.new()
	obj.mesh.size = size
	obj.material_override = mat
	parent.add_child(obj)
	obj.position = at_pos
	return obj

func lamp(light, pos, tint, power, radius):
	stage.add_child(light)
	light.position = pos
	light.light_color = Color(tint)
	light.light_energy = power
	light.omni_range = radius

func build():
	view.environment = env
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#071121")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#93b4db")
	env.ambient_light_energy = .36
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_light_color = Color("#568bae")
	env.fog_light_energy = .48
	steel.albedo_color = Color("#374459")
	steel.metallic = .48
	steel.roughness = .42
	for mat in [ice,amber]:
		mat.emission_enabled = true
		mat.emission = Color("#61e7ff") if mat==ice else Color("#ff6726")
		mat.emission_energy_multiplier = 4.
	box(stage,Vector3(0,2.2,6),Vector3(6,5,.5),steel)
	for x in [-2,-1,0,1,2]:
		box(stage,Vector3(x,2,5.65),Vector3(.15,4,.25),steel)
		box(stage,Vector3(x,2.8,5.51),Vector3(.055,1.45,.04),amber)
	for i in range(-9,5):
		for x in [-2,0,2]:
			box(stage,Vector3(x,-.11,i*2),Vector3(1.985,.22,1.98),steel)
	box(stage,Vector3(0,4.6,-5),Vector3(6,.2,26),steel)
	for s in [-1,1]:
		box(stage,Vector3(s*3.25,2,-5),Vector3(.5,5,26),steel)
		for i in range(-5,3):
			var z = i*3.
			box(stage,Vector3(s*2.88,2,z),Vector3(.38,5,.48),steel)
			box(stage,Vector3(s*2.68,2,z),Vector3(.035,2,.085),ice if i<0 else amber)
			box(stage,Vector3(s*1.58,.005,z),Vector3(.055,.01,2.6),ice if i<0 else amber)
		var door = Node3D.new()
		stage.add_child(door)
		doors.append(door)
		box(door,Vector3.ZERO,Vector3(3,4,.32),steel)
		for h in [-1.5,0,1.5]:
			box(door,Vector3(0,h,.2),Vector3(2.78,.17,.12),steel)
		box(door,Vector3(-s*1.37,0,.18),Vector3(.045,3.5,.04),ice)
		for z in [-10,-14]:
			var tank = Tank.instantiate()
			stage.add_child(tank)
			tank.position = Vector3(2.28*s,0,z)
	box(stage,Vector3(0,4.25,-5.8),Vector3(6,.5,.7),steel)
	box(stage,Vector3(0,4,-5.4),Vector3(3,.06,.08),ice)
	stage.add_child(ash)
	ash.rotation.y = PI
	anim = ash.find_child("AnimationPlayer",true,false)
	anim.play("Idle")
	var wreck = MeshInstance3D.new()
	wreck.mesh = load("res://assets/environments/reactor_core/optimized/hexapod_rig32"+("_low" if low else "")+".res")
	stage.add_child(wreck)
	wreck.position = Vector3(-.72,.32,2.7)
	wreck.rotation = Vector3(.12,.36,-.22)
	wreck.scale = Vector3.ONE*1.35
	for i in (12 if low else 32):
		embers.append(box(stage,Vector3.ZERO,Vector3(.012,.058,.012),amber))
	var smoke = Shader.new()
	smoke.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform vec3 tint : source_color;
void fragment(){
	vec2 p=UV*2.0-1.0;
	float a=1.0-smoothstep(0.1,1.0,length(p));
	ALBEDO=tint;
	ALPHA=a*(0.33+0.08*sin(p.x*11.0+sin(p.y*7.0+TIME)));
}"""
	for i in (12 if low else 24):
		var cloud = MeshInstance3D.new()
		cloud.mesh = QuadMesh.new()
		cloud.material_override = ShaderMaterial.new()
		cloud.material_override.shader = smoke
		cloud.material_override.set_shader_parameter("tint",Color("#352f30") if i%3==0 else Color("#97c3de"))
		stage.add_child(cloud)
		mist.append(cloud)
	stage.add_child(warden)
	var body = Frost.instantiate()
	warden.add_child(body)
	body.scale = Vector3.ONE*1.53
	for side in [-1,1]:
		var jet = MeshInstance3D.new()
		jet.mesh = CylinderMesh.new()
		jet.mesh.top_radius = .145
		jet.mesh.bottom_radius = .018
		jet.material_override = ice
		warden.add_child(jet)
		jet.position.x = side*1.05
		jets.append(jet)
	lamp(fire,Vector3(-.75,1,2),"ff5b19",6,5)
	lamp(core,Vector3(0,1,-11),"36cbff",0,3)
	var key = OmniLight3D.new()
	lamp(key,Vector3(1.6,3,-2),"bedcff",8,7)
	key.shadow_enabled = not low
	lamp(OmniLight3D.new(),Vector3(-1,2.6,-14),"54caff",14,6)
	overlay.add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title.alignment = BoxContainer.ALIGNMENT_CENTER
	title.add_theme_constant_override("separation",16)
	for line in ["SECTOR 06 — CRYOGENIC VAULT","HOSTILE PRESENCE DETECTED"]:
		var label = Label.new()
		title.add_child(label)
		label.text = line
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size",36 if line.begins_with("SECTOR") else 17)
		label.modulate = Color("#d6f7ff") if line.begins_with("SECTOR") else Color("#ff9868")
	cue(0,"impact",-6,.72)
	cue(.1,"hum",-12,.64)
	for i in 8:
		cue(4.22+i*.5,"step",-19,.94)
	cue(5.82,"servo",-6,.8)
	cue(6.35,"hiss",-5)
	cue(8.45,"charge",-8,.68)
	cue(10.16,"overload",-8,.72)
	cue(10.3,"hum",-8,.82)
	cue(12.3,"impact",-10,.54)

	# The original recording includes its entrance and final release.
	if Progress.setting("music",true):
		score.stream = preload("res://assets/audio/bio41/cryo_score.res")
		score.volume_db = -10.
		score.play()

const DUCK_TIMES = [0.,10.16,12.3]

func mix_score(t):
	if not score.playing:
		return
	var duck := 0.
	if not sounds.is_empty() and not AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")):
		for hit in DUCK_TIMES:
			var envelope = smoothstep(hit-.12,hit,t) * (1.-smoothstep(hit+.08,hit+.58,t))
			duck = maxf(duck,envelope)
	score.volume_db = -10. - 2.*duck

func frame(t):
	mix_score(t)
	var rise = smoothstep(10.1,11.95,t)
	var open = smoothstep(5.94,7.46,t)
	var charge = smoothstep(8.45,10.24,t)
	warden.position = Vector3(0,1.04+rise*.86,-12)
	core.position.y = warden.position.y
	core.light_energy = charge*(4.2+.35*sin(t*16))
	for jet in jets:
		jet.scale.y = .001+smoothstep(10.1,10.5,t)*(.26+.04*sin(t*42))
		jet.position.y = -.35-jet.scale.y
	for i in 2:
		doors[i].position = Vector3((2*i-1)*(1.5+open*1.46),2,-5.8)
	fire.light_energy = 6.+sin(t*19)+sin(t*33)
	for i in embers.size():
		var f = fmod(t*1.3+i*.618,1.)
		embers[i].position = Vector3(-.8+sin(i*71.)*f,.6+f*3.8-f*f*2.7,2.4+cos(i*47.)*f)
		embers[i].rotation.z = sin(i)*f
	for i in mist.size():
		var f = fmod(i*.721+t*.37,1.)
		var cloud = mist[i]
		match i%3:
			0: cloud.position = Vector3(-.7+.4*sin(i+t),.42+3.*f,2.65)
			1: cloud.position = Vector3(sin(i*23.+t)*1.8,.3+f,-6.1+open*f*2.)
			2: cloud.position = Vector3(2.*sin(i*3.+t*.54),.62+f,-10.-f)
		cloud.scale = Vector3.ONE*(1.+2.5*f)
		if i%3==2:
			cloud.position.x *= .72
			cloud.scale *= 1.36
		cloud.visible = i%3!=1 or (open>0 and t<8)
	if t>=4 and not walking:
		walking = true
		anim.play("walking_2_inplace",.12)
	ash.position.z = -maxf(0,t-4)*1.58
	ash.visible = t<8
	env.fog_density = .158 if t>=8 else .021
	if t<4:
		shot(Vector3(-2.2+t*.35,1.18+t*.09,-4.8+t*.55),Vector3(-.26,1.16,0),48.-t*2.)
	elif t<8:
		shot(ash.position+Vector3(.85,1.6,2.45),ash.position+Vector3(.05,1.24,-1.65),55.)
	else:
		shot(Vector3(1.92-(t-8)*.21,.78,-7.1-(t-8)*.39),warden.position+Vector3(.72,0,0),37.)
	title.visible = t>=12.18
	curtain.color.a = maxf(1.-smoothstep(0,.55,t),smoothstep(11.65,12.18,t)-smoothstep(12.18,12.78,t))
	if t>=12.18 and stage.visible:
		stage.hide()
		env.fog_enabled = false
		env.background_color = Color.BLACK
