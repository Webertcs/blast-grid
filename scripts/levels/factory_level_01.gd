extends Node3D

@onready var ash: Node3D = $ASH
@onready var camera: Camera3D = $Camera3D

const CAMERA_OFFSET = Vector3(0, 12, 9)

var floor_mat = make_material("#38434D", 0.6)
var steel_mat = make_material("#596772", 0.7)
var dark_mat = make_material("#202831", 0.5)
var crate_mat = make_material("#916641", 0.2)
var yellow_mat = make_material("#E6B632", 0.2)
var green_mat = make_material("#21D98A", 0.3)

func _ready():
	build_factory()
	add_child(preload("res://scripts/components/factory_visuals.gd").new())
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

	var limit_x = maxf(12.0 - half_width, 0.0)
	var limit_z = maxf(12.0 - half_depth, 0.0)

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

	# Floor panel seams
	for i in range(-10, 12, 2):
		visual(self, Vector3(i, 0.012, 0), Vector3(0.025, 0.015, 24), dark_mat)
		visual(self, Vector3(0, 0.012, i), Vector3(24, 0.015, 0.025), dark_mat)

	# Perimeter walls
	solid(Vector3(0, 0.9, -11.8), Vector3(24, 1.8, 0.4), steel_mat)
	solid(Vector3(-11.8, 0.9, 0), Vector3(0.4, 1.8, 24), steel_mat)
	solid(Vector3(11.8, 0.9, 0), Vector3(0.4, 1.8, 24), steel_mat)
	solid(Vector3(0, 0.3, 11.8), Vector3(24, 0.6, 0.4), steel_mat)

	# Safety markings
	for i in range(-11, 11):
		var mat = yellow_mat if i % 2 == 0 else dark_mat
		visual(self, Vector3(i, 0.025, -10.8), Vector3(0.95, 0.02, 0.35), mat)
		visual(self, Vector3(i, 0.025, 10.8), Vector3(0.95, 0.02, 0.35), mat)

	# Reinforced industrial pillars
	for x in [-6, -2, 2, 6]:
		for z in [-6, -2, 2, 6]:
			var pillar = solid(Vector3(x, 0.8, z), Vector3(1.5, 1.6, 1.5), steel_mat)
			visual(pillar, Vector3(0, 0.83, 0), Vector3(1.65, 0.12, 1.65), dark_mat)
			visual(pillar, Vector3(0, -0.55, 0), Vector3(1.55, 0.18, 1.55), yellow_mat)

	# Cargo crates
	var positions = [
		Vector3(-8, 0.65, -8),
		Vector3(0, 0.65, -8),
		Vector3(8, 0.65, -4),
		Vector3(-8, 0.65, 0),
		Vector3(0, 0.65, 4),
		Vector3(8, 0.65, 8),
		Vector3(-4, 0.65, 8),
		Vector3(4, 0.65, -8)
	]

	for pos in positions:
		var crate = solid(pos, Vector3(1.4, 1.3, 1.4), crate_mat)
		crate.add_to_group("destructible")
		visual(crate, Vector3(0, 0.5, 0), Vector3(1.48, 0.16, 1.48), dark_mat)
		visual(crate, Vector3(0, -0.5, 0), Vector3(1.48, 0.16, 1.48), dark_mat)

	# Exit platform
	visual(self, Vector3(9, 0.04, -9), Vector3(2, 0.08, 2), green_mat)

	# Factory lighting
	for pos in [Vector3(-8, 4, -8), Vector3(8, 4, -8), Vector3(0, 4, 6)]:
		var lamp = OmniLight3D.new()
		lamp.position = pos
		lamp.light_color = Color("#FFD4A0")
		lamp.light_energy = 2.0
		lamp.omni_range = 10.0
		add_child(lamp)
