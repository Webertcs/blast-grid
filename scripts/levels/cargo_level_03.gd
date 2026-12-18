extends "res://scripts/levels/factory_level_01.gd"

# S/H/T/K are available deployment slots. # = freight, + = breakable.
const MAP = [
	"S...H....T.....",
	".##.+.##..+.#..",
	"....+....S..#.H",
	".+.#..+.#.+....",
	"T..#..#...###..",
	"..+..K..+.....S",
	".##..+....+.#..",
	"...>>>>>>>>....",
	".+.#...##...+.T",
	"H..#.+....#....",
	".+...+.K..#.+..",
	"...#...+......S",
	".+.##....##.+..",
	".....<<<<<<....",
	"...+....+....+."
]
@export var counts := {"S":4,"H":3,"T":3,"K":2}
@export var evasion := true
@export var kicks := true
@export var conveyors := true
var blocks := []
var slots := {}
var belts := {}
var systems

func _ready():
	build_sector(MAP,"cargo",preload("res://scripts/environment/cargo_art.gd"),preload("res://scripts/systems/cargo_session.gd"))

func special_cell(_code,_cell,_p):
	pass

func build_sector(layout,key,art,session):
	set_meta("mission_id",key)
	add_to_group("cargo_layout")
	ash.position = Vector3(-Grid.EDGE,0,Grid.EDGE)
	ash.collision_mask = 3
	solid(Vector3(0,-0.2,0),Vector3(24,0.4,24),floor_mat)
	for side in [-1,1]:
		solid(Vector3(side*11.8,0.32,0),Vector3(0.4,0.64,24),dark_mat)
		solid(Vector3(0,0.32,side*11.8),Vector3(24,0.64,0.4),dark_mat)
	for row in layout.size():
		for col in layout[row].length():
			var cell = Vector2i(col-7,row-7)
			var p = Vector3(cell.x,0,cell.y)*Grid.STEP
			var code = layout[row][col]
			match code:
				"#":
					blocks.append(cell)
					solid(p+Vector3.UP*0.7,Vector3(1.5,1.4,1.5),steel_mat).get_child(0).hide()
				"+":
					solid(p+Vector3.UP*0.54,Vector3(1.34,1.08,1.3),crate_mat).add_to_group("destructible")
				">","<":
					belts[cell] = Vector3.RIGHT if code == ">" else Vector3.LEFT
				"S","H","T","K":
					slots[cell] = code
				_:
					special_cell(code,cell,p)
	visual(self,Vector3(Grid.EDGE,0.04,-Grid.EDGE),Vector3(1.25,0.08,1.25),green_mat)
	var low = preload("res://scripts/components/game_progress.gd").setting("low_fx",OS.has_feature("mobile"))
	art.new().setup(self,false,low)
	systems = session.new()
	add_child(systems)
	camera.global_position = camera_target()
	camera.look_at(camera.global_position-CAMERA_OFFSET,Vector3.UP)
