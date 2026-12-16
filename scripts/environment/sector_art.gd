extends Node3D
## Rendering only. The level owns all collision bodies and hazard timing.
const Grid = preload("res://scripts/systems/arena_grid.gd")
const Kit = preload("res://scripts/environment/perimeter.gd")
var kit: Kit
var lab: bool
var rotors: Array[MeshInstance3D] = []
var arcs: Array[MeshInstance3D] = []
var elapsed := 0.0
var tick := 0.0
var cases: Array[ArrayMesh] = []

func setup(level: Node3D, laboratory: bool, reduced: bool) -> void:
	name = "SectorArt"
	level.add_child(self)
	lab = laboratory
	kit = Kit.new(reduced)
	kit.palette.set_shader_parameter("pitch",Grid.STEP*2.0)
	set_process(not reduced)
	var sun := level.get_node("DirectionalLight3D") as DirectionalLight3D
	sun.light_color = Color("#BDDDFF") if lab else Color("#FFE1B9")
	sun.light_energy = 1.15 if lab else 1.23
	sun.shadow_enabled = not reduced
	var env: Environment = level.get_node("WorldEnvironment").environment
	env.ambient_light_color = Color("#94B7DA") if lab else Color("#B4C4D7")
	env.ambient_light_energy = 0.68
	env.background_color = Color("#08111C")
	for lamp in level.get_children():
		if lamp is OmniLight3D:
			lamp.light_energy = 1.42
			lamp.light_color = (Color("#58C7FF") if lamp.position.x <= 0 else Color("#927FFF")) if lab else Color("#FFB568")
			lamp.shadow_enabled = false
	floor_and_columns()
	for variant in 2:
		cases.append(kit.case_mesh(lab,variant))
	for body in level.get_children():
		if body.is_in_group("destructible"):
			var model := body.get_child(0) as MeshInstance3D
			model.mesh = cases[1 if posmod(roundi(body.position.z/Grid.STEP),4) == 3 else 0]
			model.name = "ResearchCase" if lab else "IndustrialCargo"
	perimeter()
	preload("res://scripts/environment/extraction_gate.gd").new().install(self,level)
	if lab:
		var frame := kit.electrodes()
		var arc := kit.surge()
		for i in level.hazards.size():
			var at: Vector3 = level.hazards[i]
			prop(frame,Vector3(at.x,0,at.z))
			var beam: MeshInstance3D = level.hazard_meshes[i]
			beam.mesh = arc
			beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			arcs.append(beam)

func prop(mesh: Mesh, at: Vector3, angle := 0.0) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.position = at
	item.rotation.y = angle
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(item)
	return item

func batch(title: String, mesh: Mesh, transforms: Array, shadows := false) -> void:
	if transforms.is_empty():
		return
	var data := MultiMesh.new()
	data.transform_format = MultiMesh.TRANSFORM_3D
	data.mesh = mesh
	data.instance_count = transforms.size()
	for i in transforms.size():
		data.set_instance_transform(i,transforms[i])
	var node := MultiMeshInstance3D.new()
	node.name = title
	node.multimesh = data
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func floor_and_columns() -> void:
	var tiles := [[],[],[]]
	var pillars := [[],[],[],[]]
	var glass := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 2202 if lab else 2201
	for x in range(-Grid.HALF,Grid.HALF+1):
		for z in range(-Grid.HALF,Grid.HALF+1):
			var pos := Vector3(x*Grid.STEP,0,z*Grid.STEP)
			var fixed := x%2 == 0 and z%2 == 0
			if fixed:
				pillars[posmod((x>>1) + z,3) if lab or posmod(x*3+z,10)!=0 else 3].append(Transform3D(Basis.IDENTITY,pos))
				glass.append(Transform3D(Basis.IDENTITY,pos+Vector3.UP*0.94))
			else:
				var index := rng.randi_range(0,9)
				var turn := Basis(Vector3.UP,rng.randi_range(0,3)*PI/2)
				tiles[2 if index==9 else index%2].append(Transform3D(turn,pos+Vector3.UP*0.007))
	for i in 3:
		batch("Deck%d"%i,kit.floor_tile(lab,i),tiles[i])
		batch("Station%d"%i,kit.pod(i) if lab else kit.machine(i),pillars[i],true)
	if not lab:
		batch("Hydraulic",kit.machine(3),pillars[3],true)
	if lab and not kit.low:
		var sleeve := CylinderMesh.new()
		sleeve.cap_top = true
		sleeve.cap_bottom = false
		sleeve.height = 1.14
		sleeve.top_radius = 0.677
		sleeve.bottom_radius = 0.677
		sleeve.radial_segments = 20
		var mat := ShaderMaterial.new()
		mat.shader = Shader.new()
		mat.shader.code = """
shader_type spatial;
render_mode unshaded, blend_mix, cull_back;
void fragment(){
	float edge = pow(1.0 - max(dot(NORMAL,VIEW),0.0),3.0);
	float streak = smoothstep(0.965,1.0,cos(UV.x*12.566 + UV.y * 1.5));
	ALBEDO = vec3(0.055,0.82,1.0);
	ALPHA = 0.11 + edge*0.5 + streak*0.17;
}
"""
		sleeve.material = mat
		batch("ContainmentGlass",sleeve,glass)
	lanes()

func lanes() -> void:
	var light := Kit.ICE if lab else Kit.GOLD
	for side in [-1,1]:
		for axis in 2:
			var turn := Basis(Vector3.UP,axis*PI/2)
			var edge := turn*Vector3(0,0.028,side*11.42)
			kit.part("box",edge,Vector3(22.88,0.016,0.205),Kit.INK,Kit.PAINT,turn)
			var stripe := turn * Basis(Vector3.UP,0.45)
			for i in range(-26,27):
				var at := edge+turn*Vector3(i*0.42,0.011,0)
				if lab:
					kit.part("box",at,Vector3(0.39,0.008,0.04),light,Kit.PULSE,turn)
				else:
					kit.part("box",at,Vector3(0.17,0.008,0.178),light,Kit.PAINT,stripe)
		for j in range(-3,4):
			var x := j * 2 * Grid.STEP
			if lab:
				for lane in [-0.44,0.44]:
					kit.box(Vector3(x,0.024,side*Grid.STEP+lane),Vector3(2.93,0.008,0.024),Color("#397990"),Kit.LAMP)
			else:
				for k in [-1,1]:
					kit.box(Vector3(x+0.14*k,0.024,1.55*side),Vector3(0.35,0.009,0.07),Color("#CB9B48"),Kit.PAINT,0.55*k*side)
	for axis in 4:
		var turn := Basis(Vector3.UP,axis*PI/2)
		kit.part("box",Vector3(Grid.EDGE,0.07,-Grid.EDGE)+turn*Vector3(0,0,0.675),Vector3(1.4,0.1,0.085),Kit.ALLOY,Kit.STEEL,turn)
	prop(kit.finish(),Vector3.ZERO)
	sector_sign("SECTOR 02" if lab else "SECTOR 01",Vector3(-7.75,0.045,10.85),0.010)
	sector_sign("AI  /  RESEARCH" if lab else "ASSEMBLY  /  01",Vector3(0,0.045,10.85),0.011)
	for side in [-1,1]:
		sector_sign("R-07" if lab else "07",Vector3(side*Grid.EDGE,0.045,0),0.008)

func sector_sign(value: String, at: Vector3, scale_px: float, wall := false) -> void:
	var label := Label3D.new()
	label.text = value
	label.font_size = 40
	label.pixel_size = scale_px
	label.modulate = Color("#ADDFEF") if lab else Color("#F1C678")
	label.outline_size = 0
	label.position = at
	if not wall:
		label.rotation.x = -PI/2
	add_child(label)

func perimeter() -> void:
	var trenches := []
	for side in 4:
		var turn := Basis(Vector3.UP,side*PI/2)
		for i in range(-3,4):
			trenches.append(Transform3D(turn,turn*Vector3(i*4,-0.42 if side==2 else 0,-12)))
	batch("UtilityTrenches",kit.service_trench(lab),trenches)
	if not lab:
		var arm := kit.manipulator()
		for s in [-1,1]:
			for j in [-8,0,8]:
				prop(arm,Vector3(s*12,0,j),-s*PI/2)
	var station := kit.wall_bay(lab)
	var fan := kit.rotor() if not lab else null
	for x in [-10,-6,-2,2,6]:
		var origin := Vector3(x,0,-12)
		prop(station,origin)
		if not lab:
			rotors.append(prop(fan,origin+Vector3(0,1.17,0.45)))
	# Low foreground sill and a deep utility well beyond the playable walls.
	kit.box(Vector3(0,-2.35,0),Vector3(58,0.16,54),Kit.INK)
	for s in [-1,1]:
		kit.box(Vector3(s*11.8,0.68,0),Vector3(0.44,0.084,24),Kit.BLACK)
		kit.rod(Vector3(s*11.78,0.74,-11.68),Vector3(s*11.78,0.74,11.68),0.081,Kit.ICE if lab else Kit.GOLD,Kit.LAMP if lab else Kit.PAINT)
		for j in range(-5,6):
			kit.box(Vector3(s*11.82,0.73,j*2),Vector3(0.51,0.13,0.16),Kit.ALLOY,Kit.STEEL)
	kit.box(Vector3(0,0.61,11.8),Vector3(24,0.065,0.44),Kit.IRON)
	for i in range(-11,12):
		kit.box(Vector3(i,0.652,11.8),Vector3(0.092,0.052,0.48),Kit.BLACK)
		kit.box(Vector3(i,0.33,12.03),Vector3(0.093,0.62,0.1),Kit.BLACK)
	kit.rod(Vector3(-11.8,0.43,12.028),Vector3(11.8,0.43,12.028),0.075,Kit.ALLOY)
	for i in range(-5,6):
		kit.box(Vector3(i*2,0.655,11.8),Vector3(0.5,0.04,0.082),Kit.ICE if lab else Kit.AMBER,Kit.LAMP)
	prop(kit.finish(),Vector3.ZERO)
	if not lab and not kit.low:
		for point in [Vector3(-12.45,0.5,4), Vector3(12.45,0.5,-6),Vector3(-5,0,12.7)]:
			steam(point)

func steam(at: Vector3) -> void:
	var vapor := CPUParticles3D.new()
	vapor.mesh = preload("res://scripts/components/blast_flame.gd").particle_mesh(0.82,false)
	vapor.amount = 5
	vapor.position = at
	vapor.lifetime = 1.85
	vapor.gravity = Vector3(0.13,0.24,0)
	vapor.initial_velocity_min = 0.24
	vapor.initial_velocity_max = 0.46
	vapor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var gradient := Gradient.new()
	gradient.set_color(0,Color(0.83,0.88,0.94,0.18))
	gradient.set_color(1,Color(0.85,0.89,0.96,0.0))
	vapor.color_ramp = gradient
	add_child(vapor)

func _process(delta: float) -> void:
	elapsed += delta
	for rotor in rotors:
		rotor.rotate_z(0.78*delta)
	tick -= delta
	if tick > 0:
		return
	tick = 0.08
	kit.palette.set_shader_parameter("activity",0.32*sin(elapsed*2.1))
	for arc in arcs:
		if arc.visible:
			arc.rotation.y += PI/2
			arc.scale.y = 0.85+0.3*sin(elapsed*21.0)
