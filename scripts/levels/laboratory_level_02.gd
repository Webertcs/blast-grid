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

func _ready() -> void:
	set_meta("mission_id","laboratory")
	var reduced := bool(LabProgress.setting("low_fx", OS.has_feature("mobile")))
	build_laboratory()
	preload("res://scripts/environment/laboratory_art.gd").new().setup(self, true, reduced)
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

func build_laboratory() -> void:
	floor_mat = make_material("#101B2B",0.5)
	steel_mat = make_material("#344F60",0.65)
	solid(Vector3(0,-0.2,0),Vector3(24,0.4,24),floor_mat)
	solid(Vector3(0,0.9,-11.8),Vector3(24,1.8,0.4),steel_mat)
	solid(Vector3(-11.8,0.3,0),Vector3(0.4,0.6,24),steel_mat)
	solid(Vector3(11.8,0.3,0),Vector3(0.4,0.6,24),steel_mat)
	solid(Vector3(0,0.3,11.8),Vector3(24,0.6,0.4),steel_mat)
	ash.position = Vector3(-Grid.EDGE,0,Grid.EDGE)
	ash.collision_mask = 3
	# Grid-compatible containment units. Collision stays on the standard bomb grid.
	for xi in range(-6,7,2):
		for zi in range(-6,7,2):
			var x = float(xi)*Grid.STEP
			var z = float(zi)*Grid.STEP
			var body = solid(Vector3(x,0.8,z),Vector3(1.85,1.6,1.85),steel_mat)
			(body.get_child(0) as MeshInstance3D).hide()
	# Destructible research cases, arranged differently from Sector 01.
	for xi in range(-6,7,2):
		for zi in range(-5,6,2):
			if zi == 1 or posmod(xi+zi,5) == 0:
				continue
			var body = solid(Vector3(float(xi)*Grid.STEP,0.65,float(zi)*Grid.STEP),Vector3(1.85,1.30,1.24),crate_mat)
			body.add_to_group("destructible")

	visual(self,Vector3(Grid.EDGE,0.04,-Grid.EDGE),Vector3(1.25,0.08,1.25),green_mat)
	for pos in [Vector3(-8,4,-8),Vector3(8,4,-8),Vector3(0,4,6)]:
		var lamp = OmniLight3D.new()
		lamp.position = pos
		lamp.light_color = Color("#47B9FF") if pos.x <= 0 else Color("#8E7AFF")
		lamp.light_energy = 1.7
		lamp.omni_range = 11.0
		add_child(lamp)
	for point in hazards:
		var mat = glow("#24465A",0.2)
		hazard_materials.append(mat)
		visual(self,point,Vector3(1.25,0.04,1.25),mat)
		for offset in [-0.51,0.51]:
			visual(self,point+Vector3(offset,0.026,0),Vector3(0.05,0.02,1.12),mat)
		# Low-cost energy bars, hidden until the hazard becomes live.
		visual(self,point+Vector3(0,0.12,0),Vector3(0.10,0.20,1.08),mat)
		var beam = get_child(get_child_count()-1) as MeshInstance3D
		hazard_meshes.append(beam)
		beam.hide()
	print("SECRET LABORATORY READY")

func _physics_process(delta: float) -> void:
	if not is_instance_valid(systems) or bool(systems.get("game_over")):
		return
	hazard_clock += delta
	for i in range(hazards.size()):
		var phase = fposmod(hazard_clock+float(i)*1.4,7.0)
		var state = 2 if phase >= 5.8 and phase < 6.7 else (1 if phase >= 4.3 and phase < 5.8 else 0)
		if state != hazard_states[i]:
			hazard_states[i] = state
			var color = Color("#F26321") if state == 2 else (Color("#E9AE32") if state == 1 else Color("#24465A"))
			hazard_materials[i].albedo_color = color
			hazard_materials[i].emission = color
			hazard_materials[i].emission_energy_multiplier = 0.86 if state == 2 else (0.48 if state == 1 else 0.06)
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
