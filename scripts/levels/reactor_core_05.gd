extends "res://scripts/levels/factory_level_01.gd"

const ART = "res://assets/environments/reactor_core/"
const REGION = Rect2i(-8,-8,17,17)
const EDGE = 8 * Grid.STEP
const OFFSET = Vector3(0,23,19)
const MAP = [
	"S...+......+.H...",
	"..GG..H.....X..+.",
	"+.......R...X....",
	"....+......+..S.+",
	".S.+..+......+...",
	".........S.....H.",
	".TTT.X....GG..+..",
	".....X.+........+",
	"..+.S.......T....",
	"+........+..T..S.",
	"...+...H....T.+..",
	"..S..X.....+.....",
	".+...X..+....+.H.",
	"....+.....S......",
	"......H..GG...+..",
	"...+...+....+...S",
	".....S.........+."
]
var blocks := []
var slots := {}
var systems
var hazards := []
var charged := {}
var models := {}
var amber = lamp("#ff911d")
var blue = lamp("#30cbff")
var paint = make_material("#c98b32",.35)
var iron = make_material("#424a54",.52)
var core
var halo_texture = GradientTexture2D.new()
@export var duel := false
var overview := false

func lamp(hex):
	var m = make_material(hex,.1)
	m.emission_enabled = true
	m.emission = Color(hex)
	m.emission_energy_multiplier = 2.4
	return m

func _ready():
	set_meta("mission_id","reactor")
	set_meta("training",duel)
	add_to_group("cargo_layout")
	ash.position = Vector3(-EDGE,0,EDGE)
	ash.collision_mask = 3
	var low = preload("res://scripts/components/game_progress.gd").setting("low_fx",OS.has_feature("mobile"))
	for key in ["reactor_core","industrial_generator","industrial_transformer","industrial_turbine","energy_crate","hexapod"]:
		models[key] = load(ART+"optimized/"+key+"_rig32"+("_low" if low else "")+".res")
	setup_glow()
	build_deck()
	for row in MAP.size():
		assert(MAP[row].length()==17)
		for col in 17:
			var c = Vector2i(col-8,row-8)
			var p = world(c)
			match MAP[row][col]:
				"S","H": slots[c] = MAP[row][col]
				"+": crate(p, c in [Vector2i(-5,-4),Vector2i(5,-4),Vector2i(1,1),Vector2i(-4,5),Vector2i(4,7)])
				"R":
					core = machine("reactor_core",c-Vector2i.ONE,3,3,3.65)
					light(p+Vector3(0,2,1.8),blue,6,8)
					glow(p+Vector3(0,2,1.4),blue,5.6)
					for side in [-1,1]:
						var elbow = p+Vector3(side*1.86,1.65,.75)
						pipe(elbow,elbow-Vector3(side*.8,0,0),.22)
						pipe(elbow,elbow-Vector3.UP*1.62,.22)
						for y in [.2,1.16,1.55]:
							pipe(elbow-Vector3.UP*y,elbow-Vector3.UP*(y-.11),.28)
						for k in 2:
							var channel = p+Vector3(side*(.68+k*.13),.035,2.2)
							pipe(channel,channel+Vector3.BACK*3.2,.045)
						for k in 5:
							visual(self,p+Vector3(side*(1.3+.19*k),.02,2.34),Vector3(.09,.03,.22),paint)
							get_child(-1).rotation.y = .55
				"G":
					if MAP[row][col-1]!="G":
						machine("industrial_generator",c,2,1,1.23)
						light(p+Vector3(.7,1,.72),amber,3.,3.)
						glow(p+Vector3(.7,.76,.62),amber,2.1)
				"X":
					if MAP[row-1][col]!="X":
						machine("industrial_transformer",c,1,2,1.68)
						for side in [-1,1]:
							hazard(p+Vector3(side*Grid.STEP,0,0),"arc",5.6,{1:3.2,6:4.6,11:0.0}[row])
				"T":
					if MAP[row][col-1]!="T" and MAP[row-1][col]!="T":
						var wide = MAP[row][col+1]=="T"
						machine("industrial_turbine",c,3 if wide else 1,1 if wide else 3,1.45)
						var vent = p+Vector3(1,0,-1)*Grid.STEP if wide else p+Vector3(-1,0,1)*Grid.STEP
						hazard(vent,"steam",6.4,4.7 if wide else 0.0)
						pipe(vent+Vector3.UP*.1,vent+Vector3.UP*.26,.27)
	systems = preload("res://scripts/systems/reactor_session.gd").new()
	add_child(systems)
	update_camera(1.)

func world(c):
	return Vector3(c.x,0,c.y)*Grid.STEP

func model(parent,key,at,dims):
	var obj = MeshInstance3D.new()
	obj.mesh = models[key]
	var bounds = obj.mesh.get_aabb()
	var rotate_mesh = (bounds.size.x>bounds.size.z)!=(dims.x>dims.z) and dims.x!=dims.z
	if rotate_mesh:
		obj.rotation.y = PI/2
		dims = Vector3(dims.z,dims.y,dims.x)
	obj.scale = dims/bounds.size
	obj.position = at-obj.basis*bounds.get_center()
	parent.add_child(obj)
	return obj

var equipment := []

func machine(key,c,w,d,h):
	for x in w:
		for z in d:
			blocks.append(c+Vector2i(x,z))
	var center = world(c)+Vector3(w-1,0,d-1)*Grid.STEP*.5
	var dims = Vector3(w*Grid.STEP-.14,h,d*Grid.STEP-.14)
	var body = solid(center+Vector3.UP*h*.5,dims,iron)
	body.get_child(0).hide()
	visual(body,Vector3.DOWN*(h*.5-.055),Vector3(dims.x,.11,dims.z),steel_mat)
	equipment.append(body)
	return model(body,key,Vector3.ZERO,dims)

func crate(p,hot):
	var body = solid(p+Vector3.UP*.56,Vector3(1.13,1.12,1.13),iron)
	body.get_child(0).hide()
	model(body,"energy_crate",Vector3.ZERO,Vector3(1.15,1.12,1.15))
	body.add_to_group("destructible")
	if hot:
		charged[Vector2i(roundi(p.x/Grid.STEP),roundi(p.z/Grid.STEP))] = true
		for sign_x in [-1,1]:
			visual(body,Vector3(sign_x*.34,.57,0),Vector3(.07,.035,.92),blue)

func light(at,m,r,e):
	var l = OmniLight3D.new()
	l.position = at
	l.light_color = m.emission
	l.light_energy = e
	l.omni_range = r
	add_child(l)

func pipe(a,b,r):
	var part = MeshInstance3D.new()
	var tube = CylinderMesh.new()
	tube.radial_segments = 12
	tube.top_radius = r
	tube.bottom_radius = r
	tube.height = a.distance_to(b)
	tube.material = steel_mat
	part.mesh = tube
	part.position = (a+b)*.5
	part.quaternion = Quaternion(Vector3.UP,a.direction_to(b))
	add_child(part)

func build_deck():
	floor_mat.albedo_color = Color.WHITE
	floor_mat.albedo_texture = preload("res://assets/environments/reactor_core/reactor_floor.png")
	floor_mat.uv1_scale = Vector3(8.5,8.5,1)
	floor_mat.metallic = .34
	floor_mat.albedo_color = Color(.8,.85,.9)
	var span = Grid.STEP*17
	solid(Vector3.DOWN*.2,Vector3(span,.4,span),floor_mat)
	for i in 4:
		var outward = Vector3.FORWARD.rotated(Vector3.UP,i*PI/2)
		var along = outward.rotated(Vector3.UP,-PI/2)
		var wall = outward*(span*.5+.45)
		var h = 2.05 if i==0 else (.44 if i==2 else 1.18)
		var width = along.abs()*27.3+outward.abs()*.9
		solid(wall+Vector3.UP*h*.5,width+Vector3.UP*h,iron)
		for y in [.12,h*.65]:
			visual(self,wall-outward*.44+Vector3.UP*y,along.abs()*27+outward.abs()*.21+Vector3.UP*.12,dark_mat)
		for y in [h+.12,h+.41]:
			var mid = wall+Vector3.UP*y
			pipe(mid-along*13.6,mid+along*13.6,.135)
		for j in range(-4,5):
			var post = wall+along*3.15*j
			visual(self,post+Vector3.UP*(h+.55)*.5,Vector3(.72,h+.55, .98),steel_mat)
			visual(self,post+Vector3.UP*(h+.59),Vector3(.81,.09,1.04),iron)
			visual(self,post+Vector3.UP*(h+.63),Vector3(.52,.04,.74),dark_mat)
			if j<4:
				var panel = post+along*1.575
				visual(self,panel+Vector3.UP*(h+.015),along.abs()*2.36+outward.abs()*.83+Vector3.UP*.05,dark_mat)
				for k in [-1,1]:
					visual(self,panel+along*k*.94+Vector3.UP*(h+.26),along.abs()*.105+outward.abs()*.84+Vector3.UP*.49,iron)
			visual(self,post+Vector3.UP*(h+.66),Vector3(.32,.024,.52),steel_mat)
			var color = blue if j%2==0 else amber
			var lamp_at = post+Vector3.UP*(h+.37)-outward*.51
			visual(self,lamp_at,along.abs()*.47+outward.abs()*.12+Vector3.UP*.17,color)
			glow(lamp_at,color,1.8)
			if j%2==0 or i==0:
				light(lamp_at-outward*.42,color,4.,4.6)
			for k in 3:
				visual(self,post-outward*.69+along*(k-1)*.19+Vector3.UP*.012,along.abs()*.105+outward.abs()*.38+Vector3.UP*.02,paint)
		for j in [-5,5]:
			var start = outward*11.6+along*j*Grid.STEP
			visual(self,start-outward*2.3+Vector3.UP*.009,outward.abs()*4.6+along.abs()*.095+Vector3.UP*.015,paint)
			visual(self,start-outward*4.6+along*sign(j)*.75+Vector3.UP*.009,along.abs()*1.6+outward.abs()*.095+Vector3.UP*.015,paint)
	for z in [-3.5,3.5]:
		for x in [-4,0,4]:
			var p = Vector3(x,.012,z)*Grid.STEP
			visual(self,p,Vector3(1.24,.02,.47),dark_mat)
			for k in 10:
				visual(self,p+Vector3((k-4.5)*.12,.019,0),Vector3(.035,.023,.46),steel_mat)
	for side in [-1,1]:
		var p = Vector3(side*EDGE,.02,-side*EDGE)
		for i in 4:
			var axis = Vector3.RIGHT.rotated(Vector3.UP,i*PI/2)
			visual(self,p+axis*.66,Vector3(1.4,.035,1.4)-axis.abs()*1.31,green_mat if side>0 else paint)

func update_camera(weight):
	var screen = get_viewport().get_visible_rect().size
	var aspect = screen.x/maxf(screen.y,1.)
	camera.size = maxf(24.6,29./aspect) if overview else maxf(16.8,16./aspect)
	var limits = Vector3(maxf(0,15.55-camera.size*aspect*.5),0,maxf(0,15.7-camera.size*.649))
	var lower = -limits
	lower.z -= 1.9
	var focus = Vector3(0,0,-.65) if overview else ash.position.clamp(lower,limits)
	camera.position = camera.position.lerp(focus+OFFSET,weight)
	camera.look_at(camera.position-OFFSET)
	var behind = obscured(ash)
	for actor in systems.sentinels:
		if is_instance_valid(actor) and obscured(actor):
			behind = true
	for bomb in systems.placed_bombs:
		if is_instance_valid(bomb) and bomb is Node3D and obscured(bomb):
			behind = true
	core.transparency = .72 if behind and not overview else 0.

func obscured(actor):
	return actor.global_position.z < -6.8 and absf(actor.global_position.x)<2.6

func _process(delta):
	update_camera(1.-exp(-9.*delta))

const Flux = preload("res://scripts/environment/reactor_flux.gd")

func hazard(p,kind,period,phase,tesla=false,stage=1):
	var root = Node3D.new()
	root.position = p
	add_child(root)
	var warning = Node3D.new()
	root.add_child(warning)
	var effect = Node3D.new()
	root.add_child(effect)
	for i in 4:
		var axis = Vector3.RIGHT.rotated(Vector3.UP,i*PI/2)
		visual(warning,axis*.67+Vector3.UP*.04,Vector3(1.38,.045,1.38)-axis.abs()*1.3,amber)
	if kind=="steam":
		var smoke = CPUParticles3D.new()
		smoke.amount = 44
		smoke.lifetime = .68
		smoke.direction = Vector3.UP
		smoke.gravity = Vector3(.6,.6,0)
		smoke.initial_velocity_min = 1.7
		smoke.initial_velocity_max = 3.
		smoke.spread = 31
		smoke.angular_velocity_max = 45
		smoke.scale_amount_min = .28
		smoke.scale_amount_max = .64
		var quad = QuadMesh.new()
		var mat = StandardMaterial3D.new()
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var tex = GradientTexture2D.new()
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(.5,.5)
		tex.fill_to = Vector2(1,.5)
		tex.gradient = Gradient.new()
		tex.gradient.colors = PackedColorArray([Color(.86,.94,1,.42),Color(.87,.94,1,0)])
		mat.albedo_texture = tex
		quad.material = mat
		smoke.mesh = quad
		smoke.preprocess = .36
		effect.add_child(smoke)
	elif kind=="mine":
		visual(effect,Vector3.UP*.11,Vector3(.62,.17,.62),iron)
		visual(effect,Vector3.UP*.22,Vector3(.44,.07,.44),amber)
		glow(p+Vector3.UP*.32,amber,1.1)
		get_child(-1).reparent(effect,false)
		effect.get_child(-1).position = Vector3.UP*.32

	effect.hide()
	root.hide()
	hazards.append({"root":root,"warning":warning,"effect":effect,"period":period,"phase":phase,"kind":kind,"tesla":tesla,"stage":stage})

func advance_hazards(delta):
	for i in range(hazards.size()-1,-1,-1):
		var h = hazards[i]
		h.phase += delta
		if h.kind=="mine":
			h.root.visible = true
			h.warning.visible = h.phase<1.25 or fmod(h.phase,.36)<.13
			h.effect.visible = h.phase>=1.25
			var offset = ash.position-h.root.position
			if h.phase>=1.25 and maxf(absf(offset.x),absf(offset.z))<.73:
				systems.receive_damage(true)
				systems.presentation.cue("voltage")
				Flux.impact(self,h.root.global_position+Vector3.UP*.12,Vector3.UP,systems.presentation.low_fx)
				preload("res://scripts/components/cargo_fx.gd").sparks(self,h.root.position)
				h.phase = 7.
			if h.phase>=7.:
				h.root.queue_free()
				hazards.remove_at(i)
			continue
		if h.period==0 and h.phase>=(1.83 if h.kind=="sky" else 2.1):
			h.root.queue_free()
			hazards.remove_at(i)
			continue
		var t = fmod(h.phase,h.period) if h.period>0 else h.phase
		h.root.visible = t<2.1
		h.warning.visible = t<1.25 and fmod(t,.28)<.21
		if t>=1.25 and t<2.1 and not h.effect.visible and h.kind not in ["steam","sky"] and ash.position.distance_to(h.root.position)<10.:
			systems.presentation.cue("voltage")
		var live = t>=1.25 and t<2.1
		if h.kind=="sky":
			h.warning.visible = not live
			if live and not h.effect.visible:
				Flux.sky(h.effect,systems.presentation.low_fx,h.stage)
				if h.tesla and is_instance_valid(systems.boss):
					systems.boss.audio.sound("tesla",h.root.global_position,"voltage")
		if h.kind=="arc" and live!=h.effect.visible:
			if live:
				Flux.field(h.effect,systems.presentation.low_fx,h.tesla)
			else:
				for child in h.effect.get_children():
					child.queue_free()
		h.effect.visible = live
		if h.effect.visible:
			if h.kind=="steam":
				h.effect.rotation.y = sin(t*44)*.45
			var d = ash.position-h.root.position
			if maxf(absf(d.x),absf(d.z))<.73:
				systems.receive_damage(true)

func setup_glow():
	halo_texture.fill = GradientTexture2D.FILL_RADIAL
	halo_texture.fill_from = Vector2(.5,.5)
	halo_texture.fill_to = Vector2(1,.5)
	halo_texture.gradient = Gradient.new()
	halo_texture.gradient.offsets = PackedFloat32Array([0,.33,1])
	halo_texture.gradient.colors = PackedColorArray([Color(1,1,1,.64),Color(1,1,1,.21),Color(1,1,1,0)])

func glow(at,color,diameter):
	var sprite = Sprite3D.new()
	sprite.texture = halo_texture
	sprite.pixel_size = diameter/halo_texture.width
	sprite.position = at
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.modulate = color.emission
	add_child(sprite)
