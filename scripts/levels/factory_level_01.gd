extends Node3D

const SectorArt = preload("res://scripts/environment/sector_art.gd")
const Grid = preload("res://scripts/systems/arena_grid.gd")

@onready var ash: CharacterBody3D = $ASH
@onready var camera: Camera3D = $Camera3D

const CAMERA_OFFSET = Vector3(0, 12, 9)

var floor_mat = make_material("#18232C", 0.6)
var steel_mat = make_material("#596772", 0.7)
var dark_mat = make_material("#202831", 0.5)
var crate_mat = make_material("#916641", 0.2)
var yellow_mat = make_material("#E6B632", 0.2)
var green_mat = make_material("#21D98A", 0.3)

func _ready():
	var reduced := bool(preload("res://scripts/components/game_progress.gd").setting("low_fx", OS.has_feature("mobile")))
	build_factory()
	SectorArt.new().setup(self, false, reduced)
	add_child(preload("res://scripts/systems/bomb_system.gd").new())
	camera.global_position = camera_target()
	camera.look_at(camera.global_position - CAMERA_OFFSET, Vector3.UP)

func _process(delta):
	camera.global_position = camera.global_position.lerp(
		camera_target(), 1.0 - exp(-8.0 * delta)
	)
	camera.look_at(camera.global_position - CAMERA_OFFSET, Vector3.UP)

func camera_target() -> Vector3:
	var screen = get_viewport().get_visible_rect().size
	var aspect = screen.x / maxf(screen.y, 1.0)

	var half_width = camera.size * aspect * 0.5
	var half_depth = camera.size * 0.5 / 0.8

	var limit_x = maxf(12.8 - half_width, 0.0)
	var limit_z = maxf(12.65 - half_depth, 0.0)

	var target = ash.global_position
	target.x = clampf(target.x, -limit_x, limit_x)
	target.z = clampf(target.z, -limit_z - 1.8, limit_z)
	target.y = 0.0

	return target + CAMERA_OFFSET

func make_material(hex: String, metal: float) -> StandardMaterial3D:
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(hex)
	mat.metallic = metal
	mat.roughness = 0.65
	return mat

func visual(parent_node: Node3D, at: Vector3, dimensions: Vector3, mat: Material):
	var instance = MeshInstance3D.new()
	var mesh = BoxMesh.new()
	mesh.size = dimensions
	mesh.material = mat
	instance.mesh = mesh
	instance.position = at
	parent_node.add_child(instance)

func solid(at: Vector3, dimensions: Vector3, mat: Material) -> StaticBody3D:
	var body = StaticBody3D.new()
	body.position = at
	add_child(body)

	visual(body, Vector3.ZERO, dimensions, mat)

	var collision = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	body.add_child(collision)
	return body

func build_factory():
	# Industrial floor
	solid(Vector3(0, -0.2, 0), Vector3(24, 0.4, 24), floor_mat)

	# Perimeter walls - WALL_VISIBILITY_V2
	solid(Vector3(0, 0.9, -11.8), Vector3(24, 1.8, 0.4), steel_mat)
	var wall_left = solid(Vector3(-11.8, 0.9, 0), Vector3(0.4, 1.8, 24), steel_mat)
	var mesh_left = wall_left.get_child(0) as MeshInstance3D
	var box_left = mesh_left.mesh as BoxMesh
	box_left.size.y = 0.65
	mesh_left.position.y = -0.575
	var wall_right = solid(Vector3(11.8, 0.9, 0), Vector3(0.4, 1.8, 24), steel_mat)
	var mesh_right = wall_right.get_child(0) as MeshInstance3D
	var box_right = mesh_right.mesh as BoxMesh
	box_right.size.y = 0.65
	mesh_right.position.y = -0.575
	solid(Vector3(0, 0.3, 11.8), Vector3(24, 0.6, 0.4), steel_mat)

	# GRID_FACTORY_V2

	ash.position = Vector3(-Grid.EDGE, 0, Grid.EDGE)
	ash.collision_mask = 3

	# Fixed pillars

	for xi in range(-6, 7, 2):
		for zi in range(-6, 7, 2):

			var x = float(xi) * Grid.STEP
			var z = float(zi) * Grid.STEP

			var pillar = solid(
				Vector3(x, 0.8, z),
				Vector3(1.85, 1.6, 1.85),
				steel_mat
			)

			# The collision proxy stays on the level. The housing is instanced by SectorArt.
			pillar.get_child(0).hide()

	# Destructible cargo crates

	for col in range(15):
		for row in range(15):

			if col % 2 == 0:
				continue

			if row % 2 != 0:
				continue

			if row == 0 or row == 14:
				continue

			if row == 8:
				continue

			if posmod(col + row, 8) == 1:
				continue

			var pos = Vector3(
				float(col - 7) * Grid.STEP,
				0.65,
				float(row - 7) * Grid.STEP
			)

			var crate = solid(
				pos,
				Vector3(1.85, 1.30, 1.24),
				crate_mat
			)

			crate.add_to_group("destructible")

	# Extraction platform

	visual(
		self,
		Vector3(Grid.EDGE, 0.04, -Grid.EDGE),
		Vector3(1.25, 0.08, 1.25),
		green_mat
	)

	print("FACTORY GRID V2 READY: 225 CELLS, 49 PILLARS")

	# Factory lighting
	for pos in [Vector3(-8, 4, -8), Vector3(8, 4, -8), Vector3(0, 4, 6)]:
		var lamp = OmniLight3D.new()
		lamp.position = pos
		lamp.light_color = Color("#FFD4A0")
		lamp.light_energy = 2.0
		lamp.omni_range = 10.0
		add_child(lamp)
