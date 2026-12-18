extends "res://scripts/levels/cargo_level_03.gd"

const FACILITY = [
	"S...+...K...H..",
	"..##..C..##..+.",
	".+...#..+...#T.",
	"..H..G...+.#...",
	"K..+.#.T..##.C.",
	"..#....+....S..",
	"C.#..+...#..+.#",
	"....S..Z.G..K..",
	".+..##...#..#..",
	"..Z....C...+..H",
	"...#.+..##..+.#",
	".+.G...K..Z...S",
	"...#..+..T..##.",
	"..+..#..C..+..H",
	"....+...+...+..",
]
var gates := []
var pools := []
var hazards := []
var hazard_meshes := []

func _ready():
	counts = {"S":4,"H":4,"T":3,"K":4}
	conveyors = false
	build_sector(FACILITY,"bio",preload("res://scripts/environment/bio_art.gd"),preload("res://scripts/systems/bio_session.gd"))

func special_cell(code,cell,p):
	match code:
		"C":
			var pod = solid(p+Vector3.UP*.64,Vector3(1.22,1.28,1.22),steel_mat)
			pod.add_to_group("destructible")
			pod.add_to_group("rupture")
		"G":
			var door = solid(p+Vector3.UP*.61,Vector3(1.48,1.22,1.48),steel_mat)
			door.collision_layer = 0
			door.collision_mask = 0
			door.get_child(0).hide()
			var lamp = make_material("#49eeb1",.3)
			lamp.emission_enabled = true
			visual(door,Vector3(0,-.55,0),Vector3(1.48,.04,.12),lamp)
			for side in [-1,1]:
				visual(door,Vector3(side*.65,-.53,0),Vector3(.08,.04,1.45),lamp)
				visual(door.get_child(0),Vector3(side*.61,.641,0),Vector3(.14,.08,1.48),dark_mat)
			for i in 5:
				visual(door.get_child(0),Vector3(0,.62,i*.25-.5),Vector3(.78,.04,.048),lamp)
			gates.append({"cell":cell,"body":door,"lamp":lamp,"closed":false,"timer":6.+gates.size()*4.,"warning":false})
		"Z":
			var mat = make_material("#437560",.16)
			mat.emission_enabled = true
			var disk = MeshInstance3D.new()
			var mesh = CylinderMesh.new()
			mesh.top_radius = 1.31
			mesh.bottom_radius = 1.31
			mesh.height = .018
			mesh.material = mat
			disk.mesh = mesh
			disk.position = p+Vector3.UP*.046
			add_child(disk)
			pools.append({"at":p,"disk":disk,"mat":mat,"phase":0,"hit":{}})
