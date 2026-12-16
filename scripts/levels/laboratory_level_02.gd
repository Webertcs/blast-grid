extends "res://scripts/levels/factory_level_01.gd"

const BombSystem = preload("res://scripts/systems/bomb_system.gd")
const LabProgress = preload("res://scripts/components/game_progress.gd")
var systems: Node
var hazard_clock: float = 0.0
var hazards: Array[Vector3] = [
	Vector3(-4.65,0.035,-4.65), Vector3(4.65,0.035,-4.65),
	Vector3(-4.65,0.035,4.65), Vector3(4.65,0.035,4.65)
]
var hazard_materials: Array[StandardMaterial3D] = []
var hazard_meshes: Array[MeshInstance3D] = []
var hazard_hits: Array[bool] = [false,false,false,false]
var hazard_states: Array[int] = [-1,-1,-1,-1]
var cyan_mat: StandardMaterial3D
var violet_mat: StandardMaterial3D
var capsule_mat: StandardMaterial3D

func _ready() -> void:
	set_meta("mission_id","laboratory")
	if bool(LabProgress.setting("low_fx", OS.has_feature("mobile"))):
		$DirectionalLight3D.shadow_enabled = false
	build_laboratory()
	systems = BombSystem.new()
	add_child(systems)
	camera.global_position = camera_target()
	camera.look_at(camera.global_position - CAMERA_OFFSET, Vector3.UP)

func glow(hex: String, energy: float) -> StandardMaterial3D:
	var mat = make_material(hex,0.25)
	mat.emission_enabled = true
	mat.emission = Color(hex)
	mat.emission_energy_multiplier = energy
	return mat

func cylinder(parent_node: Node3D, at: Vector3, radius: float, height: float, mat: Material) -> void:
	var mesh = CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	mesh.material = mat
	var part = MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	parent_node.add_child(part)

func build_laboratory() -> void:
	floor_mat = make_material("#263B49",0.5)
	steel_mat = make_material("#344F60",0.65)
	dark_mat = make_material("#101E2C",0.4)
	crate_mat = make_material("#56476E",0.45)
	cyan_mat = glow("#24C4F0",1.2)
	violet_mat = glow("#C297FF",0.8)
	capsule_mat = make_material("#15546D",0.35)
	capsule_mat.roughness = 0.25
	capsule_mat.emission_enabled = true
	capsule_mat.emission = Color("#0A7EAC")
	capsule_mat.emission_energy_multiplier = 0.45
	solid(Vector3(0,-0.2,0),Vector3(24,0.4,24),floor_mat)
	for i in range(-11,12):
		visual(self,Vector3(i,0.012,0),Vector3(0.024,0.015,24),dark_mat)
		visual(self,Vector3(0,0.012,i),Vector3(24,0.015,0.024),dark_mat)
	solid(Vector3(0,0.9,-11.8),Vector3(24,1.8,0.4),steel_mat)
	solid(Vector3(-11.8,0.3,0),Vector3(0.4,0.6,24),steel_mat)
	solid(Vector3(11.8,0.3,0),Vector3(0.4,0.6,24),steel_mat)
	solid(Vector3(0,0.3,11.8),Vector3(24,0.6,0.4),steel_mat)
	for x in [-11.5,11.5]:
		visual(self,Vector3(x,0.06,0),Vector3(0.07,0.04,22.8),cyan_mat)
	for z in [-11.5,11.5]:
		visual(self,Vector3(0,0.06,z),Vector3(22.8,0.04,0.07),cyan_mat)
	ash.position = Vector3(-Grid.EDGE,0,Grid.EDGE)
	ash.collision_mask = 3
	# Grid-compatible containment units. Collision stays on the standard bomb grid.
	for xi in range(-6,7,2):
		for zi in range(-6,7,2):
			var x = float(xi)*Grid.STEP
			var z = float(zi)*Grid.STEP
			var body = solid(Vector3(x,0.8,z),Vector3(1.85,1.6,1.85),steel_mat)
			(body.get_child(0) as MeshInstance3D).hide()
			visual(body,Vector3(0,-0.66,0),Vector3(1.85,0.28,1.85),dark_mat)
			cylinder(body,Vector3(0,0,0),0.73,1.17,capsule_mat)
			cylinder(body,Vector3(0,0.63,0),0.79,0.17,steel_mat)
			cylinder(body,Vector3(0,0.51,0),0.77,0.065,cyan_mat)
			cylinder(body,Vector3(0,-0.53,0),0.76,0.065,cyan_mat)
			for dx in [-0.77,0.77]:
				visual(body,Vector3(dx,0,0),Vector3(0.10,1.18,0.12),steel_mat)
			visual(body,Vector3(0,0.73,0),Vector3(0.47,0.05,0.32),violet_mat)
	# Destructible research cases, arranged differently from Sector 01.
	for xi in range(-6,7,2):
		for zi in range(-5,6,2):
			if zi == 1 or posmod(xi+zi,5) == 0:
				continue
			var body = solid(Vector3(float(xi)*Grid.STEP,0.65,float(zi)*Grid.STEP),Vector3(1.85,1.30,1.24),crate_mat)
			body.add_to_group("destructible")
			visual(body,Vector3(0,0.67,0),Vector3(1.72,0.09,1.13),dark_mat)
			for dx in [-0.68,0.68]:
				visual(body,Vector3(dx,0.73,0),Vector3(0.10,0.035,0.96),violet_mat)
			visual(body,Vector3(0,0.08,0.63),Vector3(0.46,0.24,0.035),cyan_mat)
	visual(self,Vector3(Grid.EDGE,0.04,-Grid.EDGE),Vector3(1.25,0.08,1.25),green_mat)
	floor_sign("SECTOR 02",Vector3(-7.75,0.035,Grid.EDGE),0.012)
	floor_sign("RESEARCH LAB",Vector3(0,0.035,-Grid.EDGE),0.014)
	floor_sign("EXIT",Vector3(8.3,0.035,-Grid.EDGE),0.008)
	for pos in [Vector3(-8,4,-8),Vector3(8,4,-8),Vector3(0,4,6)]:
		var lamp = OmniLight3D.new()
		lamp.position = pos
		lamp.light_color = Color("#47B9FF") if pos.x <= 0 else Color("#8E7AFF")
		lamp.light_energy = 1.7
		lamp.omni_range = 11.0
		add_child(lamp)
	$DirectionalLight3D.light_color = Color("#C3E8FF")
	for x in [-7.75, 0.0, 7.75]:
		visual(self,Vector3(x,1.05,-11.53),Vector3(2.1,0.82,0.09),dark_mat)
		for bar in range(5):
			var h := 0.14 + 0.10 * bar
			visual(self, Vector3(x-0.72+bar*0.36,0.78+h/2,-11.46), Vector3(0.23,h,0.03),cyan_mat if bar < 3 else violet_mat)
	for point in hazards:
		var mat = glow("#24465A",0.2)
		hazard_materials.append(mat)
		visual(self,point,Vector3(1.25,0.04,1.25),mat)
		for offset in [-0.51,0.51]:
			visual(self,point+Vector3(offset,0.026,0),Vector3(0.05,0.02,1.12),mat)
		# Low-cost energy bars, hidden until the hazard becomes live.
		visual(self,point+Vector3(0,0.12,0),Vector3(0.10,0.20,1.08),cyan_mat)
		var beam = get_child(get_child_count()-1) as MeshInstance3D
		hazard_meshes.append(beam)
		beam.hide()
	print("SECRET LABORATORY READY")

func floor_sign(value: String, at: Vector3, pixel: float) -> void:
	var label = Label3D.new()
	label.text = value
	label.font_size = 40
	label.pixel_size = pixel
	label.modulate = Color("#B5DFF0")
	label.outline_size = 0
	label.position = at
	label.rotation.x = -PI/2.0
	add_child(label)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(systems) or bool(systems.get("game_over")):
		return
	hazard_clock += delta
	for i in range(hazards.size()):
		var phase = fposmod(hazard_clock+float(i)*1.4,7.0)
		var state = 2 if phase >= 5.8 and phase < 6.7 else (1 if phase >= 4.3 and phase < 5.8 else 0)
		if state != hazard_states[i]:
			hazard_states[i] = state
			var color = Color("#FF456C") if state == 2 else (Color("#FFC24B") if state == 1 else Color("#24465A"))
			hazard_materials[i].albedo_color = color
			hazard_materials[i].emission = color
			hazard_materials[i].emission_energy_multiplier = 1.6 if state > 0 else 0.2
			hazard_meshes[i].visible = state == 2
		if state != 2:
			hazard_hits[i] = false
			continue
		var distance = ash.global_position-hazards[i]
		distance.y = 0.0
		if not hazard_hits[i] and absf(distance.x) < 0.67 and absf(distance.z) < 0.67:
			hazard_hits[i] = true
			systems.call("receive_damage")
			if bool(systems.get("game_over")):
				return
