extends "res://scripts/environment/sector_art.gd"
## Visual layer only. Imported scenes never enter the physics tree.
const LIB = preload("res://assets/lab23/equipment.res")
const STATUS = Color("#63AAB3")
var groups := {}

func deck_finish(key: String) -> Mesh:
	var mesh := source(key).duplicate() as ArrayMesh
	var finish := mesh.surface_get_material(0).duplicate() as StandardMaterial3D
	finish.metallic_specular = 0.25
	finish.roughness = 1.0
	finish.albedo_color = Color("#C1CCD1") if key=="Platform_3Plates" else Color("#EFF4F6")
	mesh.surface_set_material(0,finish)
	return mesh

func setup(level: Node3D, laboratory: bool, reduced: bool) -> void:
	name = "LaboratoryArt"
	level.add_child(self)
	lab = laboratory
	kit = Kit.new(reduced)
	set_process(not reduced)
	var sun := level.get_node("DirectionalLight3D") as DirectionalLight3D
	sun.light_color = Color("#EBF5FF")
	sun.light_energy = 1.32
	sun.shadow_enabled = not reduced
	var env: Environment = level.get_node("WorldEnvironment").environment
	env.ambient_light_color = Color("#BECBD6")
	env.ambient_light_energy = 0.66
	env.background_color = Color("#10161B")
	for lamp in level.get_children():
		if lamp is OmniLight3D:
			lamp.light_color = Color("#AED6E2")
			lamp.light_energy = 1.66
			lamp.omni_range = 8.3
			lamp.shadow_enabled = false
	deck()
	containers(level)
	boundary()
	preload("res://scripts/environment/extraction_gate.gd").new().install(self,level)
	for key in groups:
		var mesh := deck_finish(key) if key.begins_with("Platform_") else source(key)
		batch(key,mesh,groups[key],key in ["Column_Round","Prop_Barrel_Large","Prop_Computer"])
	kit.plate(Vector3(0,0.061,0),Vector3(0.94,0.027,1.17),0.11,Kit.IRON,Kit.STEEL)
	var frame := kit.electrodes()
	var arc := kit.surge()
	for i in level.hazards.size():
		var at: Vector3 = level.hazards[i]
		prop(frame,Vector3(at.x,0,at.z))
		var beam: MeshInstance3D = level.hazard_meshes[i]
		beam.mesh = arc
		if not reduced:
			var flash := OmniLight3D.new()
			flash.light_color = Color("#FFD694")
			flash.omni_range = 1.82
			flash.position.y = 0.68
			beam.add_child(flash)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arcs.append(beam)

func source(key: String) -> Mesh:
	return LIB.get_item_mesh(LIB.find_item_by_name(key))

# Anchor each module by its bottom centre, regardless of the author's pivot.
func place(key: String, at: Vector3, size: Vector3, yaw := 0.0, tilt := 0.0) -> void:
	var bounds := source(key).get_aabb()
	var scale_axes := size / bounds.size
	if key=="cryo":
		scale_axes = Vector3.ONE*size.y/bounds.size.y
	var axes := Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,tilt)*Basis.from_scale(scale_axes)
	var pivot := bounds.get_center()-Vector3.UP*bounds.size.y*0.5
	if not groups.has(key):
		groups[key] = []
	groups[key].append(Transform3D(axes,at-axes*pivot))

func deck() -> void:
	var mounts := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 231
	for x in range(-7,8):
		for z in range(-7,8):
			var p := Vector3(x,0,z)*Grid.STEP
			var fixed := x%2==0 and z%2==0
			var style := rng.randi_range(0,9)
			place("Platform_3Plates" if style<2 else "Platform_DarkPlates",p+Vector3.UP*0.009,Vector3(1.536,0.00001,1.536),PI/2*(style%4))
			if fixed:
				mounts.append(Transform3D(Basis.IDENTITY,p))
				station(p)
			elif style==8 and not kit.low:
				for i in 4:
					var scratch := p+Vector3(0.32+i*0.03,0.014,0.38-i*0.057)
					kit.box(scratch,Vector3(0.23-0.04*i,0.003,0.01),Kit.IRON,Kit.STEEL,-0.34)
			elif style==9 and not (abs(x)==3 and abs(z)==3):
				place("Prop_Vent_Big",p,Vector3(1.08,0.025,0.48),PI/2*(x%2))
	prop(kit.finish(),Vector3.ZERO)
	kit.plate(Vector3(0,0.17,0),Vector3(1.81,0.34,1.81),0.2,Kit.BLACK)
	kit.plate(Vector3(0,0.37,0),Vector3(1.74,0.13,1.74),0.17,Kit.ALLOY,Kit.STEEL)
	kit.plate(Vector3(0,0.45,0),Vector3(1.6,0.05,1.6),0.15,Kit.IRON)
	kit.bolts(Vector3(0,0.44,0),0.71,0.71,0.08)
	for side in [-1,1]:
		kit.box(Vector3(side*0.68,0.514,0.52),Vector3(0.14,0.08,0.4),Kit.ALLOY,Kit.STEEL)
		kit.box(Vector3(side*0.68,0.56,0.59),Vector3(0.1,0.02,0.09),Kit.GOLD)
		kit.box(Vector3(side*0.46,0.27,0.91),Vector3(0.3,0.035,0.02),STATUS,Kit.LAMP)
	batch("Mounts",kit.finish(),mounts,true)
	sector_sign("BIO CONTAINMENT",Vector3(-9.3,0.05,10.86),0.006)
	sector_sign("BIO RESEARCH",Vector3(-4.65,0.05,10.86),0.009)
	sector_sign("ROBOTICS DEVELOPMENT",Vector3(5.9,0.05,10.86),0.009)
	sector_sign("AI PROCESSING",Vector3(-5.8,0.057,-11.16),0.009)
	sector_sign("ENERGY CONTROL",Vector3(3.1,0.057,-11.16),0.009)
	for s in [-1,1]:
		for x in range(-6,7,2):
			var at := Vector3(x*Grid.STEP,0.023,s*Grid.STEP)
			kit.box(at,Vector3(2.85,0.009,0.032),TINT[zone(at)])
			for i in 3:
				kit.box(at+Vector3(i*0.14,0,0.115),Vector3(0.055,0.01,0.145),Kit.ALLOY,Kit.PAINT,0.4)
	prop(kit.finish(),Vector3.ZERO)

enum Zone { BIO, ROBOTICS, AI, ENERGY }
const TINT = [Color("#80BFC0"),Color("#DB9957"),Color("#90AACC"),Color("#E6C14F")]

func zone(p: Vector3) -> int:
	if p.z>0:
		return Zone.BIO if p.x<0 else Zone.ROBOTICS
	return Zone.AI if p.x<0 else Zone.ENERGY

func station(p: Vector3) -> void:
	p.y = 0.48
	var area := zone(p)
	var variant := posmod(roundi((p.x+2*p.z)/(2*Grid.STEP)),3)
	var tint: Color = TINT[area]
	kit.box(p+Vector3(0,0.025,0.69),Vector3(0.79,0.03,0.08),tint)
	match area:
		Zone.BIO:
			if p.x < -9 and p.z > 9:
				place("cryo",p+Vector3(0,0,0.69),Vector3(1,1.69,1),0,-0.91)
				for s in [-1,1]:
					var start := p+Vector3(s*0.64,0.17,0.49)
					kit.rod(start,start+Vector3(0,0.48,-0.98),0.067,Kit.IRON)
					kit.drum(start,0.12,0.08,tint,Kit.PULSE,8)
				place("Prop_Computer",p+Vector3(0.59,0,0.19),Vector3(0.47,0.76,0.4))
				if not kit.low:
					var lamp := OmniLight3D.new()
					lamp.position = p+Vector3(0,1.92,0.45)
					lamp.light_color = tint
					lamp.light_energy = 1.15
					lamp.omni_range = 2.7
					add_child(lamp)
			elif variant==1:
				terminal(p)
			else:
				tanks(p,variant==0)
		Zone.ROBOTICS:
			if variant==0:
				terminal(p)
			else:
				place("Prop_ItemHolder",p,Vector3(1.39,0.54,1.35),PI/3)
				place("Prop_Clamp",p+Vector3.UP*0.5,Vector3(1.04,0.42,0.82),PI/2 if variant==1 else 0.0)
				kit.drum(p+Vector3.UP*0.86,0.53,0.25,Kit.IRON,Kit.STEEL,8)
				kit.ring(p+Vector3.UP,0.46,tint)
				if variant==2:
					kit.box(p+Vector3.UP*1.11,Vector3(0.63,0.25,0.39),Kit.ALLOY)
					kit.box(p+Vector3(0,1.25,0.08),Vector3(0.42,0.028,0.076),STATUS,Kit.LAMP)
		Zone.AI:
			if variant==2 or (variant==1 and p.z < -8):
				terminal(p)
			else:
				for side in [-1,1]:
					var rack := p+Vector3(0.34*side,0.52,0)
					kit.box(rack,Vector3(0.62,1,1.16),Kit.BLACK)
					kit.box(rack+Vector3.UP*0.52,Vector3(0.6,0.05,1.14),Kit.IRON,Kit.STEEL)
					place("Prop_Vent_Small",rack+Vector3.UP*0.55,Vector3(0.46,0.05,0.75))
					for j in 4:
						kit.box(rack+Vector3(0,0.18*j-0.28,0.59),Vector3(0.51,0.11,0.04),Kit.IRON)
						kit.box(rack+Vector3(0.16,0.18*j-0.28,0.62),Vector3(0.062,0.044,0.02),tint,Kit.PULSE)
					kit.rod(rack+Vector3(0.39*side,-0.44,0.33),rack+Vector3(0.39*side,0.39,-0.43),0.07,tint)
		Zone.ENERGY:
			if variant==2:
				tanks(p,true)
			elif variant==1 and p.x>4:
				terminal(p)
			else:
				place("Column_Round",p,Vector3(1.3,0.89,1.3))
				kit.ring(p+Vector3.UP*0.91,1.05,Kit.BLACK)
				kit.drum(p+Vector3.UP*0.98,0.74,0.14,Kit.IRON)
				kit.ring(p+Vector3.UP*1.06,0.56,tint,Kit.PULSE)
				for s in [-1,1]:
					kit.rod(p+Vector3(s*0.64,0.08,0.49),p+Vector3(s*0.64,0.84,-0.39),0.102,Kit.GOLD)
				if variant==1:
					place("Prop_AccessPoint",p+Vector3(0,0.1,0.58),Vector3(0.22,0.47,1.06),PI/2)

func terminal(p: Vector3) -> void:
	place("Prop_Computer",p+Vector3(0,0,-0.22),Vector3(1.37,1.21,0.92),0,0.21)
	kit.box(p+Vector3(0,0.28,0.41),Vector3(0.81,0.12,0.35),Kit.BLACK)
	for j in 4:
		kit.box(p+Vector3(j*0.15-0.25,0.35,0.41),Vector3(0.105,0.02,0.13),STATUS if j==0 else Kit.ALLOY,Kit.PULSE if j==0 else Kit.STEEL)

func tanks(p: Vector3, twin: bool) -> void:
	if twin:
		for side in [-1,1]:
			place("Prop_Barrel_Large",p+Vector3(side*0.39,0,0),Vector3(0.73,1.12,0.78))
	else:
		place("Prop_Barrel_Large",p,Vector3(1.04,1.21,1.04))
		kit.ring(p+Vector3.UP*1.2,0.71,STATUS,Kit.LAMP)
	place("Prop_AccessPoint",p+Vector3(0,0.18,0.56),Vector3(0.29,0.53,1.31),PI/2)

func seal_mesh(area: int) -> ArrayMesh:
	# Ivory seal and amber clasps remain attached to each destructible parent.
	kit.plate(Vector3(0,0.615,0),Vector3(1.35,0.045,0.74),0.095,Color("#C8C6B9"))
	for s in [-1,1]:
		kit.box(Vector3(s*0.54,0.645,0),Vector3(0.15,0.025,0.91),Kit.ORANGE)
		kit.box(Vector3(s*0.54,0.663,0.31),Vector3(0.19,0.024,0.14),Kit.BLACK)
	kit.box(Vector3(0,0.648,0),Vector3(0.42,0.018,0.36),Kit.IRON)
	for i in 3:
		kit.box(Vector3((i-1)*0.115,0.664,0),Vector3(0.058,0.013,0.235),Kit.GOLD,Kit.PAINT,-0.35)
	for i in 5:
		kit.box(Vector3(0.28+i*0.033,0.642,0.16),Vector3(0.012+i%2*0.01,0.007,0.19),Kit.BLACK)
	kit.box(Vector3(-0.33,0.647,0),Vector3(0.14,0.012,0.42),TINT[area])
	for j in area+1:
		kit.box(Vector3(-0.33,0.66,-0.15+0.1*j),Vector3(0.12,0.012,0.035),Kit.BLACK)
	return kit.finish()

func containers(level: Node3D) -> void:
	var seals := [seal_mesh(0),seal_mesh(1),seal_mesh(2),seal_mesh(3)]
	var mesh := source("Prop_Crate4")
	for body in level.get_children():
		if body.is_in_group("destructible"):
			var cargo := body.get_child(0) as MeshInstance3D
			cargo.mesh = mesh
			cargo.scale = Vector3(1.78,1.21,1.17)/mesh.get_aabb().size
			var label := MeshInstance3D.new()
			label.mesh = seals[zone(body.position)]
			label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body.add_child(label)

func boundary() -> void:
	for i in 5:
		var x := -10.0+4*i
		place("WallBand_Straight",Vector3(x,0,-11.58),Vector3(0.23,2.67,4),-PI/2)
		place("Column_Round",Vector3(x+1.85,0,-11.58),Vector3(0.36,2.78,0.36))
		place("Prop_Computer",Vector3(x,0.92,-11.55),Vector3(1.25,1.08,0.53),0,0.12)
	place("Door_Frame_Square",Vector3(10,0,-11.56),Vector3(3.96,3.12,0.46))
	for s in [-1,1]:
		for j in 6:
			var z := -10.0+j*4
			place("ShortWall_MetalPlates_Straight",Vector3(s*11.59,0,z),Vector3(0.00001,0.65,4),PI if s>0 else 0.0)
			place("Prop_Barrel_Large",Vector3(s*12.6,-0.56,z),Vector3(1,1.64,1))
		for i in 3:
			kit.rod(Vector3(s*(12.1+i*0.41),0,-12),Vector3(s*(12.1+i*0.41),0,12),0.28,Kit.ALLOY)
			kit.rod(Vector3(-12,-0.24,12.2+i*0.39),Vector3(12,-0.24,12.2+i*0.39),0.26,Kit.IRON)
		for j in range(-5,6):
			kit.box(Vector3(s*11.79,0.64,j*2),Vector3(0.48,0.08,1.96),Kit.IRON)
			if s<0:
				continue
			kit.box(Vector3(j*2,0.64,11.79),Vector3(1.96,0.08,0.48),Kit.IRON)
			kit.box(Vector3(j*2,0.69,11.79),Vector3(0.51,0.022,0.048),STATUS,Kit.LAMP)
	for s in [-1,1]:
		for i in range(-5,6):
			kit.box(Vector3(s*12.56,0.08,i*2+1),Vector3(1.6,0.18,0.17),Kit.IRON)
			if s<0:
				continue
			kit.box(Vector3(i*2,-0.12,12.71),Vector3(0.16,0.18,1.7),Kit.ALLOY)
	for i in 5:
		var x := -10.0+i*4
		kit.box(Vector3(x,2.72,-11.64),Vector3(3.94,0.18,0.66),Kit.IRON)
		kit.box(Vector3(x,2.82,-11.53),Vector3(2.44,0.036,0.13),Kit.EDGE,Kit.LAMP)
		for s in [-1,1]:
			kit.rod(Vector3(x+s*1.3,0.16,-11.38),Vector3(x+s*1.3,2.65,-11.38),0.085,Kit.ALLOY)
	for side in [-1,1]:
		for i in range(-3,4):
			var bay := Vector3(side*14.3,-0.98,i*4)
			if i==0:
				for leaf in [-1,1]:
					place("Door_Metal",bay+Vector3(-side*0.21,0,leaf*0.69),Vector3(1.37,2.44,0.14),leaf*PI/2)
			place("WallBand_Straight",bay,Vector3(0.24,2.5,4),PI if side>0 else 0.0)
			kit.box(bay+Vector3(0,1.27,1.88),Vector3(0.58,2.54,0.26),Kit.IRON)
			kit.box(bay+Vector3(0,2.57,0),Vector3(0.45,0.09,2.68),Kit.ALLOY)
			kit.box(bay+Vector3(0,2.63,0),Vector3(0.14,0.03,1.48),STATUS,Kit.LAMP)
			if not kit.low:
				place("Prop_Vent_Big",Vector3(side*13.62,-0.43,i*4),Vector3(2.3,0.25,0.92),PI/2)
	for i in range(-3,4):
		place("Platform_DarkPlates",Vector3(i*4,-0.67,14),Vector3(4,0.00001,4))
		kit.box(Vector3(i*4,0,13.65),Vector3(3.92,0.41,0.67),Kit.IRON)
		kit.box(Vector3(i*4,0.225,13.65),Vector3(1.4,0.042,0.09),STATUS,Kit.LAMP)
	kit.box(Vector3(0,-1.4,0),Vector3(55,0.1,50),Kit.BLACK)
	prop(kit.finish(),Vector3.ZERO)
