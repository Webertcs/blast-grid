extends RefCounted
const Flux = preload("res://scripts/environment/reactor_flux.gd")

static func mark(session,at,radius,color):
	var root = Node3D.new()
	session.add_child(root)
	root.position = at+Vector3.UP*.09
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	var ring = MeshInstance3D.new()
	ring.mesh = TorusMesh.new()
	ring.mesh.inner_radius = radius-.075
	ring.mesh.outer_radius = radius
	ring.material_override = mat
	root.add_child(ring)
	var fill = MeshInstance3D.new()
	fill.mesh = CylinderMesh.new()
	fill.mesh.height = .014
	fill.mesh.top_radius = radius
	fill.mesh.bottom_radius = radius
	fill.material_override = mat.duplicate()
	fill.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fill.material_override.albedo_color = Color(color,.18)
	root.add_child(fill)
	return root

static func burst(session,at,steam=false):
	var fx = CPUParticles3D.new()
	var low = session.presentation.low_fx
	fx.amount = (9 if steam else 12) if low else (23 if steam else 34)
	fx.lifetime = .76 if steam else .48
	fx.one_shot = true
	fx.explosiveness = .18 if steam else .93
	fx.direction = Vector3.UP
	fx.spread = 27 if steam else 68
	fx.gravity = Vector3(0,1.,0) if steam else Vector3.DOWN*10
	fx.initial_velocity_min = 1.
	fx.initial_velocity_max = 2.1 if steam else 4.6
	fx.scale_amount_min = .4
	fx.scale_amount_max = 1.3
	fx.color_ramp = Gradient.new()
	fx.color_ramp.colors = PackedColorArray([Color(.64,.93,1,.72),Color(.8,.9,1,0.)])
	if steam:
		fx.mesh = preload("res://scripts/components/blast_flame.gd").particle_mesh(1.55,false)
	else:
		fx.mesh = BoxMesh.new()
		fx.mesh.size = Vector3(.048,.17,.047)
		var mat = StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fx.mesh.material = mat
	session.add_child(fx)
	fx.position = at
	Flux.expire(fx,1.65)
	if not low and steam:
		var light = OmniLight3D.new()
		light.light_color = Color("#76e0ff")
		light.light_energy = 2.
		light.omni_range = 2.8
		fx.add_child(light)
		light.position.y = .6
		light.create_tween().tween_property(light,"light_energy",0.,1.)

static func condensation(session,at):
	var mist = CPUParticles3D.new()
	mist.amount = 6
	mist.lifetime = 2.4
	mist.direction = Vector3.UP
	mist.gravity = Vector3(.09,.05,0)
	mist.initial_velocity_min = .16
	mist.initial_velocity_max = .35
	mist.mesh = preload("res://scripts/components/blast_flame.gd").particle_mesh(1.48,false)
	mist.color_ramp = Gradient.new()
	mist.color_ramp.colors = PackedColorArray([Color(.71,.92,1,.19),Color(.66,.8,.89,0)])
	mist.position = at
	session.add_child(mist)
