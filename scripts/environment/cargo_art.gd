extends "res://scripts/environment/laboratory_art.gd"

const OLIVE = Color("#647448")
const ALERT = Color("#FF3821")

func setup(level: Node3D, _lab: bool, reduced: bool) -> void:
	level.add_child(self)
	var work = preload("res://scripts/environment/freight_work.gd").new(reduced)
	kit = work
	lighting(level,reduced)
	level.get_node("DirectionalLight3D").shadow_enabled = not reduced
	var arm = kit.manipulator()
	var freight := [[],[],[]]
	var belts := []
	var seal = work.transport_seal()
	var case_model = source("Prop_Crate4").duplicate()
	for surface in case_model.get_surface_count():
		var mat = case_model.surface_get_material(surface).duplicate()
		mat.albedo_color = Color("#B2BCBB")
		mat.roughness = .84
		case_model.surface_set_material(surface,mat)
	var bounds = case_model.get_aabb()
	for body in level.get_children():
		if body.is_in_group("destructible"):
			var model = body.get_child(0)
			model.mesh = case_model
			model.scale = Vector3(1.34,1.065,1.27)/bounds.size
			model.position = -bounds.get_center()*model.scale
			var cover = MeshInstance3D.new()
			cover.mesh = seal
			cover.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body.add_child(cover)
	for x in range(-7,8):
		for z in range(-7,8):
			var cell = Vector2i(x,z)
			var p = Vector3(x,0,z)*Grid.STEP
			place("Platform_3Plates" if z in [-3,4] else "Platform_DarkPlates",p+Vector3.UP*0.009,Vector3(1.54,0.001,1.54))
			if cell in level.blocks:
				freight[posmod(x*3+z*7+x*z,3)].append(Transform3D(Basis.IDENTITY,p))
			if cell in level.belts:
				belts.append(Transform3D(Basis(Vector3.UP,PI if level.belts[cell].x<0 else 0.0),p))
	for i in 3:
		var module = work.container(i)
		for half in [-1,1]:
			batch("Freight%d"%i,module,freight[i].filter(func(t):return (t.origin.z<0)==(half<0)),true)
	batch("Rollers",work.machinery(),belts)
	var slats = PlaneMesh.new()
	slats.size = Vector2(1.55,.96)
	slats.material = work.finish_material(preload("res://scripts/environment/freight_belt.gdshader"))
	for i in belts.size():
		belts[i].origin.y = .085
	batch("Treads",slats,belts)
	var deck_mat = work.finish_material(preload("res://scripts/environment/cargo_deck.gdshader"))
	deck_mat.set_shader_parameter("relief",kit.palette.get_shader_parameter("relief"))
	extensions(reduced)
	for x in [-9,0]:
		var base = Vector3(x,0,-11.98)
		place("Door_Frame_Square",base,Vector3(3.6,2.65,0.56))
		place("Door_Metal",base,Vector3(3.1,2.4,0.29))
		kit.box(base+Vector3(0,2.51,0.32),Vector3(2.3,0.09,0.08),ALERT,Kit.LAMP)
		sector_sign("BAY 03   //   SECURITY",base+Vector3(0,1.6,0.35),0.006,true)
	for side in [-1,1]:
		for z in [-5,3]:
			var dock = Vector3(side*12.99,0,z)
			place("Platform_3Plates",dock,Vector3(2.8,0.15,7.9))
			for j in [-2,0,2]:
				place("Prop_Barrel_Large",dock+Vector3(side*0.8,0.13,j),Vector3(0.84,1.29,0.84))
		for z in range(-10,11,2):
			kit.box(Vector3(side*11.8,0.65,z),Vector3(0.25,0.06,1.2),Kit.AMBER,Kit.LAMP)
	for x in [-5,5]:
		place("WallBand_Straight",Vector3(x,0,-12),Vector3(.4,2.1,5.7),-PI/2)
		place("Prop_Computer",Vector3(x,0,-11.89),Vector3(1.3,1.35,0.5))
		place("Prop_Clamp",Vector3(x+1.4,0,-11.92),Vector3(0.9,1.5,0.54))
		for y in [1.75,1.98]:
			kit.rod(Vector3(x-2.2,y,-11.69),Vector3(x+2.2,y,-11.69),0.14,Kit.ALLOY)
	for s in [-1,1]:
		var base = Vector3(12.25*s,0,0)
		for z in [-8,0,8]:
			var post = base+Vector3(0,0,z)
			kit.box(post+Vector3.UP*1.47,Vector3(0.45,2.94,0.43),OLIVE)
			kit.box(post+Vector3.UP*3,Vector3(1.7,0.24,0.34),Kit.GOLD)
			kit.rod(post+Vector3(-0.72*s,3,0),post+Vector3(-0.72*s,1.85,0),0.065,Kit.BLACK)
			place("Prop_Clamp",post+Vector3(-0.72*s,1.5,0),Vector3(0.51,0.42,0.41))
		kit.box(base+Vector3.UP*2.78,Vector3(0.29,0.34,22),Kit.IRON)
		for z in [-4,4]:
			prop(arm,base+Vector3(0,0,z),-s*PI/2)
		for x in range(-11,12):
			if x%3==0:
				continue
			kit.box(Vector3(x,0.665,11.8*s),Vector3(0.26,0.035,0.21),Kit.GOLD,Kit.PAINT,0.45)
	sector_sign("03   /   LOAD TRANSFER",Vector3(-6,0.035,9.3),0.008)
	sector_sign("ROBOT FREIGHT",Vector3(6,0.035,-7.75),0.007)
	prop(kit.finish(),Vector3.ZERO)
	for key in groups:
		var mesh = source(key)
		if key.begins_with("Platform"):
			mesh = mesh.duplicate()
			mesh.surface_set_material(0,deck_mat)
		if key in ["Column_Round","Prop_Barrel_Large","Prop_Vent_Big","Prop_Clamp"]:
			for side in [-1,1]:
				batch(key,mesh,groups[key].filter(func(t):return (t.origin.x if key!="Prop_Vent_Big" else t.origin.z)*side>=0))
		else:
			batch(key,mesh,groups[key])
	preload("res://scripts/environment/extraction_gate.gd").new().install(self,level)


func lighting(level,reduced):
	var sun = level.get_node("DirectionalLight3D")
	sun.light_color = Color("#FFEACB")
	sun.light_energy = 1.19
	sun.rotation_degrees = Vector3(-48,-31,0)
	var env = level.get_node("WorldEnvironment").environment
	env.ambient_light_color = Color("#ADBFCB")
	env.ambient_light_energy = .82
	env.background_color = Color("#0D141B")
	if reduced:
		return
	for p in [Vector3(-8,3.7,7.7),Vector3(7,3.9,-6),Vector3(-4,4,-6)]:
		var light = OmniLight3D.new()
		light.light_color = Color("#E5F6FF") if p.x<0 else Color("#FFCCA0")
		light.light_energy = 1.35
		light.omni_range = 7.4
		light.position = p
		add_child(light)

func extensions(reduced):
	for edge in [-1,1]:
		for ix in range(-4,5):
			var p = Vector3(ix*3,0,edge*13.6)
			place("Platform_DarkPlates",p-Vector3.UP*.8,Vector3(2.98,.06,3.6))
			if not reduced:
				place("Prop_Vent_Big",p+Vector3(0,-.69,-edge*.6),Vector3(1.94,.83,.078),0,-PI/2)
			kit.box(p+Vector3(0,-.49,0),Vector3(.27,.46,3.5),Kit.IRON,Kit.STEEL)
			kit.box(p+Vector3(0,.668,-edge*1.8),Vector3(.75,.042,.096),Color("#DBE7EB"),Kit.LAMP)
		for offset in [-.35,.03,.42]:
			kit.rod(Vector3(-14,-.37,edge*14+offset),Vector3(14,-.37,edge*14+offset),.27,Kit.ALLOY if offset>0 else OLIVE)
		prop(kit.finish(),Vector3.ZERO)
		for z in range(-12,14,2):
			var base = Vector3(edge*14.5,-.45,z)
			place("Platform_DarkPlates",base,Vector3(3.5,.03,1.994))
			kit.box(base+Vector3(0,.35,0),Vector3(.42,.74,.23),Kit.IRON)
			if z%4==0:
				if reduced:
					kit.box(base+Vector3.UP*1.6,Vector3(.49,3.14,.49),Kit.IRON)
				else:
					place("Column_Round",base,Vector3(.66,3.14,.66))
				kit.rod(base+Vector3(0,2.55,0),base+Vector3(-edge*2.26,3.27,0),.17,Kit.ALLOY)
				kit.box(base+Vector3(-edge*1.13,2.5,0),Vector3(2.41,.26,.24),OLIVE)
				kit.box(base+Vector3(-edge*1.13,2.35,0),Vector3(1.41,.05,.16),Color("#C1D6DD"),Kit.LAMP)
		for i in 3:
			kit.rod(Vector3(edge*(14.85+i*.29),.22,-14),Vector3(edge*(14.85+i*.29),.22,14),.22,Kit.IRON)
		if not reduced:
			for z in [-8,0,8]:
				for i in 6:
					var p = Vector3(edge*12.5,2.74,z)
					kit.rod(p+Vector3(0,sin(PI*i/6)*-.83,i*.54),p+Vector3(0,sin(PI*(i+1)/6)*-.83,(i+1)*.54),.045,Kit.BLACK)
		prop(kit.finish(),Vector3.ZERO)
	for p in [Vector3(-4.4,0,0),Vector3(6.75,0,0),Vector3(-2.1,0,9.3),Vector3(9.9,0,9.3)]:
		kit.rod(p+Vector3(0,.113,.55),p+Vector3(0,.113,.77),.247,Kit.IRON)
		kit.drum(p+Vector3(.21,.137,.63),.244,.084,Kit.BLACK,Kit.STEEL,8)
		for i in 8:
			kit.box(p+Vector3(.21+.113*cos(i*PI/4),.18,.63+.113*sin(i*PI/4)),Vector3(.074,.036,.045),Kit.ALLOY,Kit.STEEL,-i*PI/4)
		kit.drum(p+Vector3(.21,.18,.63),.116,.044,Kit.GOLD,Kit.STEEL,8)
