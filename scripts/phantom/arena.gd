extends Node3D
const S = 2.4
const H = .82
const DIR = [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]
const EXIT = Vector3i(0,5,-8)
const START = Vector3i(0,0,8)
const Progress = preload("res://scripts/components/game_progress.gd")
const FX = preload("res://scripts/environment/vault_fx.gd")
var reduced = Progress.setting("low_fx",OS.has_feature("mobile"))
var belts = {}
var cells = {}
var ramps = {}
var walls = {}
var boxes = {}
const OFFSET = Vector3(4,19,24)
const STAIRS = [-8,0,8]
var chamber_lights = {}
var lights = []
var ash = preload("res://scenes/characters/ash_player.tscn").instantiate()
var systems = preload("res://scripts/phantom/session.gd").new()
var camera = Camera3D.new()
var blue = material("55c8df",.62)
var amber = material("ff9d40",.63)
var steel = material("536376")
var graphite = material("484744")
var floor_mat = ShaderMaterial.new()
var deck
const KIT = {
	"vent": preload("res://assets/phantom/vent73.glb"),
	"bonnet": preload("res://assets/phantom/bonnet73.glb"),
	"pier": preload("res://assets/phantom/pier71.glb"),
	"truss": preload("res://assets/phantom/truss71.glb"),
	"duct": preload("res://assets/phantom/duct71.glb"),
	"rock": preload("res://assets/phantom/basalt71.glb"),
	"cargo": preload("res://assets/phantom/cargo71.glb")
}

var finishes = {
	"Alloy0": graphite, "Alloy1": material("787976"), "Alloy2": material("c58132"),
	"Alloy3": amber, "Alloy4": material("242627"), "Alloy5": material("60574d")
}

func module(key,p,yaw=0.):
	var node = KIT[key].instantiate()
	add_child(node)
	node.position = p
	node.rotation.y = yaw
	var mesh = node.find_children("*","MeshInstance3D",true,false)[0]
	for i in mesh.mesh.get_surface_count():
		mesh.set_surface_override_material(i,finishes.get(mesh.mesh.surface_get_material(i).resource_name,graphite))
	if reduced:
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh

var beam_mesh
var cube = BoxMesh.new()
var focus = Vector3.ZERO

func material(hex,glow=0.):
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.metallic = .48
	m.roughness = .62
	if glow:
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = glow
	return m

func part(p,size,mat,bevel=false):
	var m = MeshInstance3D.new()
	m.mesh = beam_mesh if bevel else cube
	m.scale = size
	m.position = p
	m.material_override = mat
	if reduced or size.y<.15:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m

func world(c):
	return Vector3(c.x*S,c.y*H,c.z*S)

func cell(p):
	return Vector3i(roundi(p.x/S),roundi(p.y/H),roundi(p.z/S))

func link(c,d):
	var n = c+d
	if cells.has(n):
		return n
	if d.x==0:
		n.y -= d.z
		if cells.has(n) and (ramps.has(c) or ramps.has(n)):
			return n
	return Vector3i.MAX

func flood(start,blocked):
	var paths = {start:start}
	var queue = [start]
	var idx = 0
	while idx<queue.size():
		var c = queue[idx]
		idx+=1
		for d in DIR:
			var n = link(c,d)
			if n!=Vector3i.MAX and not paths.has(n) and not walls.has(n) and not blocked.has(n):
				paths[n] = c
				queue.append(n)
	return paths

func lamp(p,tint):
	if reduced and absf(p.x)>21.:
		return
	var l = OmniLight3D.new()
	l.position = p
	l.light_color = tint
	l.light_energy = 4.5
	l.omni_range = 5.4
	add_child(l)
	lights.append(l)

func _ready():
	var beam = preload("res://assets/phantom/beam.glb").instantiate()
	beam_mesh = beam.find_children("*","MeshInstance3D",true,false)[0].mesh
	beam.free()
	finishes["Alloy5"].roughness = .96
	finishes["Alloy5"].metallic = 0.
	finishes["Alloy5"].albedo_texture = preload("res://assets/environments/phantom_complex/phantom_floor.png")
	finishes["Alloy5"].uv1_triplanar = true
	finishes["Alloy5"].uv1_scale = Vector3.ONE*.28
	steel.albedo_color = Color("#d2cdc7")
	steel.albedo_texture = preload("res://assets/environments/phantom_complex/phantom_floor.png")
	steel.uv1_triplanar = true
	steel.uv1_scale = Vector3.ONE*.42
	graphite.albedo_texture = steel.albedo_texture
	graphite.uv1_triplanar = true
	graphite.uv1_scale = Vector3.ONE*.37
	graphite.albedo_color = Color("#89847c")
	graphite.roughness = .73
	for key in ["Alloy1","Alloy2"]:
		var finish = finishes[key]
		finish.albedo_texture = steel.albedo_texture
		finish.uv1_triplanar = true
		finish.uv1_scale = Vector3.ONE*.61
		finish.albedo_color = Color({"Alloy1":"edebe3","Alloy2":"ffa334"}[key])
		finish.roughness = .46
	finishes["Alloy2"].emission_enabled = true
	finishes["Alloy2"].emission = Color("#8b4c15")
	floor_mat.shader = preload("res://scripts/phantom/deck.gdshader")
	floor_mat.set_shader_parameter("plate",steel.albedo_texture)
	deck = floor_mat.duplicate()
	deck.set_shader_parameter("upper",1.)
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 16.8
	camera.near = 1.
	camera.far = 85.
	camera.current = true
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0b121b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#d2d4d6")
	env.ambient_light_energy = .87
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	camera.environment = env
	var sun = DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-56,-32,0)
	sun.shadow_enabled = not reduced
	sun.shadow_blur = 1.45
	sun.light_color = Color("#fff1e0")
	sun.light_energy = 1.48
	sun.directional_shadow_max_distance = 72.
	build()
	add_child(ash)
	ash.position = world(START)
	ash.collision_layer = 64
	ash.collision_mask = 128
	ash.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	focus = ash.position
	add_child(systems)
	ash.terrain_motion = systems.motion_step
	add_child(preload("res://scripts/phantom/pulse.gd").new())
	_process(1.)

func sparks(at):
	if reduced:
		return
	var fx = CPUParticles3D.new()
	fx.amount = 8
	fx.lifetime = 2.8
	fx.explosiveness = .94
	fx.randomness = .38
	fx.direction = Vector3(.35,.35,1)
	fx.spread = 34.
	fx.gravity = Vector3.DOWN*7.
	fx.initial_velocity_min = 1.
	fx.initial_velocity_max = 2.5
	fx.mesh = BoxMesh.new()
	fx.mesh.size = Vector3(.025,.09,.025)
	fx.mesh.material = material("ffd177",2.8)
	fx.scale_amount_curve = Curve.new()
	fx.scale_amount_curve.add_point(Vector2(0,1))
	fx.scale_amount_curve.add_point(Vector2(.21,0))
	fx.scale_amount_curve.add_point(Vector2(1,0))
	fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.position = at
	add_child(fx)

func machine(asset,at,size,tint="9b754f"):
	var obj = asset.instantiate()
	add_child(obj)
	var mesh = obj.find_children("*","MeshInstance3D",true,false)[0]
	var bounds = mesh.transform*mesh.get_aabb()
	obj.scale = size/bounds.size
	obj.position = at-obj.basis*bounds.get_center()
	for i in mesh.mesh.get_surface_count():
		var source = mesh.get_active_material(i)
		var shell = source.duplicate()
		shell.albedo_color = Color(tint)
		shell.metallic = .52
		shell.roughness = .78
		shell.emission_enabled = false
		mesh.set_surface_override_material(i,shell)
	if not reduced and at.y<1.:
		var shade = MeshInstance3D.new()
		shade.mesh = PlaneMesh.new()
		shade.mesh.size = Vector2(size.x,size.z)*1.55
		var contact = StandardMaterial3D.new()
		contact.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		contact.albedo_texture = preload("res://scripts/components/blast_flame.gd").texture()
		contact.albedo_color = Color(0,0,0,.76)
		shade.material_override = contact
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shade.position = at-Vector3.UP*(size.y*.5+.195)
		add_child(shade)

func build():
	# Each horizontal address owns at most one walkable cell.
	for x in range(-9,10):
		for z in range(-8,9):
			if abs(x) in [2,3,4] and z in [-6,-5,-3,-2]:
				continue
			var stair = x in STAIRS and z in [1,2,3,4]
			var c = Vector3i(x,5-z if stair else 5 if z<=0 else 0,z)
			cells[c] = true
			if stair:
				ramps[c] = true
	for side in [-1,1]:
		walls[Vector3i(side,5,-8)] = true
		var shaft = Vector3(side*3*S,-2.7,-4*S)
		part(shaft,Vector3(3*S,.4,5*S),finishes["Alloy4"])
		for z in [-6.5,-3.5]:
			var back = Vector3(side*3*S,0,z*S)
			part(back+Vector3(0,.47,-.21),Vector3(7.19,6.6,.4),graphite)
			var copper = (side<0)==(z< -5.)
			for h in ([1.47,2.76] if copper else [1.8,2.53]):
				var at = back+Vector3(0,h,.52)
				machine(preload("res://assets/environments/cryogenic_vault/cryo_pipe.glb"),at,Vector3(7.12,.84 if copper else .58,.84 if copper else .58),"d09152" if copper else "858379")
			for x in ([-2.4,0.,2.4] if copper else [-1.74,1.74]):
				part(back+Vector3(x,1.18,.96),Vector3(.18,4.65,.16),steel,true)
				part(back+Vector3(x,2.13,1.06),Vector3(.13,.56,.08),amber)
			lamp(back+Vector3(0,2.02,1.48),Color("#ffab59") if copper else Color("#ffe2be"))
			if not reduced:
				if copper:
					FX.condensation(self,back+Vector3(-2.36,2.62,1.2))
				else:
					sparks(back+Vector3(1.74,2.63,1.15))
		for x in [1,5]:
			module("pier",Vector3(side*x*S,0,-4*S))
			for z in [-5.5,-2.5]:
				part(Vector3(side*(x+.49 if x==1 else x-.49)*S,.57,z*S),Vector3(.32,6.5,4.8),steel)
		for x in range(1,10):
			if x in STAIRS:
				continue
			var face = Vector3(side*x*S,0,S*.5)
			part(face-Vector3.BACK*.3+Vector3.UP*1.9,Vector3(S-.01,3.8,.55),graphite,true)
			module("vent" if x in [2,5,7] else "duct",face)
			if x in [1,5,7,9]:
				module("pier",face-Vector3.BACK*.91)
			if x in [3,7]:
				lamp(face+Vector3(0,2.85,.65),Color("#deb584"))
	for c in cells:
		var p = world(c)
		if ramps.has(c):
			for side in [-1,1]:
				var edge = p+Vector3(1.12*side,.41,0)
				part(edge,Vector3(.095,1.16,.095),steel)
				part(edge+Vector3.UP*.63,Vector3.ONE*.15,amber)
				var rail = part(edge+Vector3.UP*.5,Vector3(.085,.085,2.56),graphite)
				rail.rotation.x = atan(H/S)
			for i in 4:
				var top = p+Vector3(0,(1.5-i)*H/4.,(i-1.5)*S/4.)
				part(top-Vector3.UP*.18,Vector3(S,.36,S/4.),steel)
				for side in [-1,1]:
					part(top+Vector3(.96*side,.025,.24),Vector3(.25,.035,.085),amber)
				part(top+Vector3(0,.025,.26),Vector3(1.82,.03,.075),steel)
			part(p-Vector3.UP*(p.y*.5+.15),Vector3(S-.05,p.y-.46,S-.05),graphite)
			continue
		part(p-Vector3.UP*.13,Vector3(S-.025,.26,S-.025),floor_mat if c.y==0 else deck)
		if c.y==5:
			for s in [-1,1]:
				part(p+Vector3(0,.021,s*1.12),Vector3(2.13,.015,.052),amber if c.z in [-4,0] else graphite)
			for d in DIR:
				if link(c,d)!=Vector3i.MAX or (c==EXIT and d==Vector3i.FORWARD):
					continue
				var v = Vector3(d)
				var q = p+v*1.17
				var span = Vector3(absf(v.z),0,absf(v.x))
				for h in [.42,.88]:
					part(q+Vector3.UP*h,span*2.36+Vector3.ONE*.055,steel)
				part(q+Vector3.UP*.42,Vector3(.09,1,.09),graphite)
				part(q+Vector3.UP*.94,Vector3(.11,.12,.11),amber)
				module("truss",q-Vector3.UP*.51,atan2(v.x,v.z))
	var gratings = []
	for side in [-1,1]:
		for i in range(1,9):
			var bed = Vector3(side*4.45*S,.017,i*S)
			part(bed,Vector3(.43,.03,2.37),finishes["Alloy4"])
			for x in [-1,1]:
				gratings.append(Transform3D(Basis.from_scale(Vector3(.045,.05,2.38)),bed+Vector3(.24*x,.012,0)))
			for j in 9:
				gratings.append(Transform3D(Basis.from_scale(Vector3(.41,.031,.105)),bed+Vector3(0,.025,.26*(j-4))))
	var drain = MultiMeshInstance3D.new()
	drain.multimesh = MultiMesh.new()
	drain.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	drain.multimesh.mesh = cube
	drain.multimesh.instance_count = gratings.size()
	for i in gratings.size():
		drain.multimesh.set_instance_transform(i,gratings[i])
	drain.material_override = steel
	drain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drain)
	for x in range(-9,10):
		var p = Vector3(S*x,0,8.59*S)
		part(p+Vector3(0,-.76,2.55),Vector3(S-.03,.45,4.8),graphite,true)
		for j in range(3):
			part(p+Vector3(0,-.37,1.+j*.55),Vector3(S,.31,.32),steel,true)
		part(p,Vector3(S-.025,.65,.45),steel,true)
		part(p+Vector3.UP*.33,Vector3(1.55,.04,.11),amber)
		module("duct",p+Vector3(0,-.48,.52)).get_parent().rotation.x = PI/2
		if x%3==0:
			lamp(p+Vector3(0,1.,-1.),Color("#ff9e41"))
	for s in [-1,1]:
		for i in range(-8,9):
			part(Vector3(s*24.4,1.3,i*S),Vector3(1.65,3.4,2.37),graphite,true)
			wall(Vector3(s*23.3,0,i*S),PI/2,i)
		for x in range(1,10):
			wall(Vector3(x*s,0,-8.7)*S,0,x)
			part(Vector3(x*s*S,4.2,-22.7),Vector3(2.37,8.,3.),steel,true)
		for x in [3,6]:
			var c = Vector3i(s*x,0,4)
			walls[c] = true
			var p = world(c)
			part(p+Vector3.UP*.105,Vector3(2.09,.21,1.96),graphite,true)
			machine(preload("res://assets/environments/cryogenic_vault/cryo_generator.glb"),p+Vector3.UP*.82,Vector3(2.,1.22,1.69),"c98946" if x==3 else "929186")
			if x==6 and not reduced:
				module("bonnet",p+Vector3.UP*1.37,PI if s<0 else 0.)
			if s*x==-3:
				sparks(p+Vector3(.72,1.07,.79))
			part(p+Vector3(0,.16,1.),Vector3(1.36,.07,.05),amber)
		for x in [2,5,7]:
			var p = Vector3(s*x*S,.05,3*S)
			for j in 5:
				part(p+Vector3(0,0,j*.12),Vector3(1.73,.055,.075),graphite)
			for side in [-1,1]:
				part(p+Vector3(.92*side,0,.24),Vector3(.065,.045,.6),amber)
		for i in range(5,10):
			var p = Vector3(s*i*S,4.14,-7.44*S)
			part(p,Vector3(2.2,.04,.066),blue)
		for x in [5,9]:
			var c = Vector3i(s*x,5,-8)
			var p = world(c)+Vector3.BACK*.94
			part(p+Vector3.UP*1.78,Vector3(.36,3.56,.36),steel,true)
			part(p+Vector3.UP*3.4,Vector3(2.3,.19,.41),graphite,true)
			part(p+Vector3.UP*3.31,Vector3(1.95,.13,.31),blue)
			walls[c] = true
		var chamber = preload("res://assets/phantom/phantom_chamber.glb").instantiate()
		var base = Vector3i(s*7,5,-5)
		chamber.scale *= .73
		chamber.position = world(base)
		add_child(chamber)
		walls[base] = true
		lamp(chamber.position+Vector3(0,2,1.7),Color.CYAN)
		chamber_lights[base] = lights.back()
		for i in range(5,10):
			var c = Vector3i(s*i,5,-8)
			var p = world(c)
			walls[c] = true
			for item in [part(p+Vector3.UP*1.6,Vector3(2.32,3.2,1),graphite,true),part(p+Vector3(0,1.8,.51),Vector3(1.6,.98,.06),steel),part(p+Vector3(0,1,.68),Vector3(2.18,.2,.89),steel,true),part(p+Vector3(0,3,1),Vector3(1.91,.1,.15),blue)]:
				item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for z in [-6,-3]:
			for x in [1,5,9]:
				crate(Vector3i(s*x,5,z))
		for c in [Vector3i(7,5,-2),Vector3i(6,5,-5),Vector3i(9,0,7),Vector3i(4,0,7)]:
			crate(Vector3i(s*c.x,c.y,c.z))
		for x in [2,5,8]:
			for z in ([6] if x==8 else [2,6]):
				crate(Vector3i(s*x,0,z))
			crate(Vector3i(s*x,5,-1))
		for x in [3,7]:
			var station = Vector3(s*x*S,4.03,.36)
			lamp(station+Vector3(0,.78,0),Color("#ffc175"))

		for z in [-6,2,6]:
			lamp(Vector3(s*9.1*S,6.1 if z<0 else 2.,z*S),Color.ORANGE)
			if not reduced:
				FX.condensation(self,Vector3(s*9.25*S,4.15 if z<0 else .05,z*S))

func crate(c):
	if not cells.has(c) or walls.has(c) or ramps.has(c):
		return
	var mesh = module("cargo",world(c))
	var box = mesh.get_parent()
	boxes[c] = box

func wall(p,yaw,i):
	var facing = PI/2 if p.x<0 else -PI/2
	if yaw==0:
		facing = 0.
	var normal = Vector3.BACK.rotated(Vector3.UP,facing)
	for level in ([1] if p.z<0. else [0,1]):
		module("vent" if (i+level)%3==0 else "duct",p+normal*.56+Vector3.UP*4.1*level,facing)
	if i%2==0:
		module("rock",p-normal*.94,facing).get_parent().scale.x = 1.52
	for row in ([1] if p.z<0. else [0,1]):
		var q = p+Vector3.UP*(row*4.1+1.95)
		for spec in [[Vector3.ZERO,Vector3(2.37,4.,.9),graphite],[Vector3(1.,0,0),Vector3(.29,4.1,1.13),steel],[Vector3(0,1.3,0),Vector3(1.3,.095,1.02),amber]]:
			var m = part(q+spec[0].rotated(Vector3.UP,yaw),spec[1],spec[2],true)
			m.rotation.y = yaw

func _process(dt):
	if systems.crossing:
		return
	var aspect = get_viewport().get_visible_rect().size.aspect()
	var weight = 1.-exp(-9.*dt)
	var dying = systems.death_focus!=null
	var size = maxf(16.8,16./aspect)
	camera.size = lerpf(camera.size,11. if dying else size,weight)
	# Cryogenic Vault framing with limits fitted to the wider Phantom footprint.
	var limit = Vector3(maxf(0.,26.-camera.size*aspect*.5),5*H,maxf(0.,23.-camera.size*.62))
	var aim = (systems.death_focus if dying else ash.position).clamp(-limit,limit)
	aim.z -= 2.35*smoothstep(2.,7.,-ash.position.z)
	focus = focus.lerp(aim,weight)
	camera.position = focus+OFFSET
	camera.look_at(focus)
