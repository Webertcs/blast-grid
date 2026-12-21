extends "res://scripts/levels/factory_level_01.gd"

const ART = "res://assets/environments/cryogenic_vault/"
const REGION = Rect2i(-9,-9,19,19)
const H = 1.65
const S = Grid.STEP
const OFFSET = Vector3(4,19,24)
const STEPS = [Vector2i(-3,-5),Vector2i(5,-2),Vector2i(2,5),Vector2i(-5,2)]
const ICE = [Vector2i(-2,1),Vector2i(3,-2),Vector2i(-7,-4),Vector2i(6,6)]
const CASES = [
	Vector2i(-8,7),Vector2i(-5,8),Vector2i(-2,7),Vector2i(2,8),Vector2i(6,9),
	Vector2i(-9,3),Vector2i(-7,1),Vector2i(-8,-3),Vector2i(-6,-5),Vector2i(-9,-8),
	Vector2i(-5,-7),Vector2i(-3,-9),Vector2i(4,-8),Vector2i(6,-6),Vector2i(9,-4),
	Vector2i(8,-1),Vector2i(7,2),Vector2i(9,5),Vector2i(7,7),Vector2i(-4,-4),
	Vector2i(-3,-2),Vector2i(0,-4),Vector2i(3,-5),Vector2i(1,-2),Vector2i(4,0),
	Vector2i(-4,0),Vector2i(-2,3),Vector2i(0,1),Vector2i(2,2),Vector2i(4,4),Vector2i(-4,5)]
var belts := {} # Shared quadruped rig checks for conveyor support.
var blocks := []
var occluders := []
var boxes := {}
var systems
var reactor
var overview := false
var blue = lamp("#78dfff")
var amber = lamp("#ffab3e")
var crate_band = make_material("#d68230",.49)
var surface = ShaderMaterial.new()
var reduced := false

func lamp(html):
	var mat = make_material(html,.3)
	mat.emission_enabled = true
	mat.emission = Color(html)
	mat.emission_energy_multiplier = 1.65
	return mat

func _ready():
	set_meta("mission_id","cryo")
	add_to_group("cargo_layout")
	reduced = preload("res://scripts/components/game_progress.gd").setting("low_fx",OS.has_feature("mobile"))
	surface.shader = preload("res://scripts/environment/cryo_floor.gdshader")
	surface.set_shader_parameter("deck",load(ART+"cryo_floor.jpeg"))
	surface.set_shader_parameter("steel",preload("res://assets/environments/reactor_core/reactor_floor.png"))
	var patches = PackedVector2Array()
	for c in ICE:
		patches.append(Vector2(c)*S)
	surface.set_shader_parameter("ice",patches)
	var shell = load(ART+"vault_shell.scn").instantiate()
	add_child(shell)
	for piece in shell.find_children("*","MeshInstance3D",true,false):
		var mat = piece.get_active_material(0).duplicate()
		if piece.name=="strip":
			mat.emission_enabled = true
			mat.emission = Color("#def6ff")
		elif piece.name in ["alloy","graphite","rim"]:
			mat.albedo_texture = preload("res://assets/environments/reactor_core/reactor_floor.png")
			mat.uv1_triplanar = true
			mat.uv1_world_triplanar = true
			mat.uv1_scale = Vector3.ONE*.31
			mat.albedo_color = Color("#606e75") if piece.name=="graphite" else Color("#c1cbd0")
			mat.metallic = .39
		piece.material_override = mat
	build_vault()
	ash.position = world(Vector2i(-9,9))
	ash.floor_snap_length = .36
	ash.floor_constant_speed = true
	ash.collision_mask = 3
	systems = preload("res://scripts/systems/vault_session.gd").new()
	add_child(systems)
	if get_meta("lab","") != "gate":
		var pulse = preload("res://scripts/systems/repulsor.gd").new()
		pulse.name = "Repulsor"
		add_child(pulse)
	update_camera(1.)
	if OS.is_debug_build() and get_meta("lab","")=="gate":
		preload("res://scripts/levels/gate_lab.gd").install(self)

func cell(p):
	return Vector2i(roundi(p.x/S),roundi(p.z/S))

func elevation(p):
	var x = p.x/S
	var z = p.z/S
	if maxf(absf(x),absf(z))>=5.5:
		return H
	for stair in STEPS:
		var along = x*signf(stair.x) if absi(stair.x)==5 else z*signf(stair.y)
		var across = z-stair.y if absi(stair.x)==5 else x-stair.x
		if along>=3.5 and absf(across)<=1.5:
			return H*(along-3.5)*.5
	return 0.

func slope_basis(p):
	var y = elevation(p)
	if y<=0 or y>=H:
		return Basis.IDENTITY
	var dx = elevation(p+Vector3.RIGHT*.01)-elevation(p-Vector3.RIGHT*.01)
	var dz = elevation(p+Vector3.BACK*.01)-elevation(p-Vector3.BACK*.01)
	return Basis(Quaternion(Vector3.UP,Vector3(-dx,.02,-dz).normalized()))

func world(c):
	var p = Vector3(c.x,0,c.y)*S
	p.y = elevation(p)
	return p

func traversable(a,b,allow_crate=false):
	if not REGION.has_point(b) or b in blocks or (not allow_crate and boxes.has(b)):
		return false
	var difference = absf(world(b).y-world(a).y)
	if difference>.84:
		return false
	# A stair's side rails block even the lowest step.
	for entry in STEPS:
		var normal = Vector2i(signi(entry.x),0) if absi(entry.x)==5 else Vector2i(0,signi(entry.y))
		var tangent = Vector2i(-normal.y,normal.x)
		if (b-a).abs()==tangent.abs() and a.x*normal.x+a.y*normal.y in [4,5]:
			if (absi((a-entry).x*tangent.x+(a-entry).y*tangent.y)<=1)!=(absi((b-entry).x*tangent.x+(b-entry).y*tangent.y)<=1):
				return false
	return true

func collider(at,dims):
	var body = StaticBody3D.new()
	body.position = at
	var shape = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = dims
	body.add_child(shape)
	add_child(body)
	return body

func slab(x,z,w,d,y):
	var body = collider(Vector3(x*S,y-.18,z*S),Vector3(w*S,.36,d*S))
	visual(body,Vector3.ZERO,Vector3(w*S,.36,d*S),surface)

func build_vault():
	slab(0,0,11,11,0)
	for side in [-1,1]:
		slab(0,side*7.5,19,4,H)
		slab(side*7.5,0,4,11,H)
		collider(Vector3(side*(9.5*S+.12),H,0),Vector3(.24,6,31))
		collider(Vector3(0,H,side*(9.5*S+.12)),Vector3(31,6,.24))
	for stair in STEPS:
		var axis = Vector3(signi(stair.x),0,0) if absi(stair.x)==5 else Vector3(0,0,signi(stair.y))
		var cross_axis = Vector3(axis.z,0,-axis.x)
		var entry = Vector3(stair.x,0,stair.y)*S+axis*.5*S
		var ramp = collider(Vector3.ZERO,Vector3(3*S,.16,Vector2(2*S,H).length()))
		var slope = (axis*2*S+Vector3.UP*H).normalized()
		ramp.basis = Basis(cross_axis,slope.cross(cross_axis),slope)
		ramp.position = entry-axis*S+Vector3.UP*(H*.5+.066)-ramp.basis.y*.08
		for side in [-1,1]:
			var edge = axis*5.5*S+cross_axis*side*5.5*S
			var corner = entry+cross_axis*side*1.5*S
			collider((edge+corner)*.5+Vector3.UP*1.26,(edge-corner).abs()+Vector3(.09,2.52,.09))
			collider(corner-axis*S+Vector3.UP*1.25,axis.abs()*2*S+Vector3(.10,2.5,.10))
	for x in [-7,0,6]:
		var light = OmniLight3D.new()
		light.light_color = Color("#b9e9ff")
		light.light_energy = 6.4
		light.omni_range = 7.
		light.position = Vector3(x*S,4.6,-13.4)
		add_child(light)
		var label = Label3D.new()
		label.text = "06   /   CRYO" if x==0 else "VAULT    06"
		label.font_size = 48
		label.pixel_size = .007
		label.position = Vector3(x*S,5.1,-14.14)
		add_child(label)
	reactor = machine("core",Vector2i(0,-8),3,3,6.3)
	for c in [Vector2i(-8,-7),Vector2i(-5,6),Vector2i(5,7),Vector2i(6,-8),Vector2i(-1,-1)]:
		machine("generator",c,2,1,1.31)
	for c in [Vector2i(-8,4),Vector2i(8,3),Vector2i(-6,-2),Vector2i(8,-7),Vector2i(3,1)]:
		machine("tank",c,1,2,1.43)
	for i in [-7,-4,0,4,7]:
		for side in [-1,1]:
			model(self,"pipe",Vector3(side*14.98,H+1.68,i*S),Vector3(.56,.45,4.58))
		model(self,"pipe",Vector3(i*S,H+3.44,-14.48),Vector3(4.63,.55,.59))
	for stair in STEPS:
		var guide = OmniLight3D.new()
		guide.omni_range = 4.7
		guide.light_color = Color("#bcdaee")
		guide.light_energy = 1.65
		guide.position = world(stair)+Vector3.UP*1.8
		add_child(guide)
	for c in CASES:
		var box = collider(world(c)+Vector3.UP*.58,Vector3(1.14,1.16,1.14))
		model(box,"crate",Vector3.ZERO,Vector3.ONE*1.18)
		for side in [-1,1]:
			visual(box,Vector3(.42*side,.604,0),Vector3(.085,.021,.99),crate_band)
		contact(box,1.72,.58)
		box.add_to_group("destructible")
		boxes[c] = box
	for c in [Vector2i(-9,9)]:
		for i in 4:
			var dir = Vector3.RIGHT.rotated(Vector3.UP,i*PI*.5)
			visual(self,world(c)+dir*.65+Vector3.UP*.052,Vector3(1.38,.064,1.38)-dir.abs()*1.3,amber)

func model(parent,key,at,size):
	var obj = load(ART+"cryo_"+key+".glb").instantiate()
	parent.add_child(obj)
	var part = obj.find_children("*","MeshInstance3D",true,false)[0]
	var bounds = part.get_aabb()
	if size.z>size.x:
		obj.rotation.y = PI*.5
		size = Vector3(size.z,size.y,size.x)
	obj.scale = size/bounds.size
	obj.position = at-obj.basis*bounds.get_center()
	return part

func contact(body,width,height):
	var shadow = MeshInstance3D.new()
	shadow.mesh = PlaneMesh.new()
	shadow.mesh.size = Vector2.ONE*width*1.45
	var mat = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = preload("res://scripts/components/blast_flame.gd").texture()
	mat.albedo_color = Color(0,0,0,.86)
	shadow.material_override = mat
	shadow.position.y = .012-height
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(shadow)

func machine(key,c,w,d,height):
	for x in w:
		for z in d:
			blocks.append(c+Vector2i(x,z))
	var dims = Vector3(w*S-.19,height,d*S-.19)
	var origin = world(c)+Vector3(w-1,0,d-1)*S*.5
	var obj = collider(origin+Vector3.UP*height*.5,dims)
	visual(obj,Vector3.DOWN*(height*.5-.055),Vector3(dims.x,.11,dims.z),steel_mat)
	contact(obj,maxf(dims.x,dims.z)*1.4,height*.5)
	var part = model(obj,key,Vector3.ZERO,dims)
	occluders.append([part,obj,dims])
	return part

func update_camera(weight):
	var screen = get_viewport().get_visible_rect().size
	var aspect = screen.x/maxf(1,screen.y)
	camera.size = maxf(31.,37./aspect) if overview else maxf(16.8,16./aspect)
	var limit = Vector3(maxf(0,16.4-camera.size*aspect*.5),H,maxf(0,17.-camera.size*.62))
	var focus = Vector3(0,1.6,-1.5) if overview else ash.position.clamp(-limit,limit)
	if not overview:
		focus.z -= 2.35*smoothstep(2.,7.,-ash.position.z)
	camera.position = camera.position.lerp(focus+OFFSET,weight)
	camera.look_at(camera.position-OFFSET)
	var eye = ash.position+Vector3.UP*.68
	for entry in occluders:
		var bounds = AABB(entry[1].position-entry[2]*.5,entry[2])
		var covered = bounds.intersects_segment(eye,eye+OFFSET)!=null
		entry[0].transparency = lerpf(entry[0].transparency,.78 if covered else 0.,weight)

func _process(delta):
	update_camera(1.-exp(-9.*delta))

const CARDINALS = [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
var routes := {}
var destination := Vector2i.MAX

func route_to(goal):
	if destination==goal and not routes.is_empty():
		return
	destination = goal
	routes = {goal:goal}
	var queue = [goal]
	for c in queue:
		for d in CARDINALS:
			var next = c+d
			if not routes.has(next) and traversable(c,next):
				routes[next] = c
				queue.append(next)
