extends RefCounted

# No vendor types or preloads: a checkout without the commercial pack must parse.
const ROOT = "res://addons/arcflux_fx/presets/3d/"
static var cache := {}

static func make(key,low):
	if OS.has_environment("BLAST_GRID_NO_ARCFLUX"):
		return null
	if not cache.has(key):
		var path = ROOT+key+"_blue.tscn"
		cache[key] = load(path) if ResourceLoader.exists(path) else null
	if not cache[key]:
		return null
	var node = cache[key].instantiate()
	if not node.has_method("play"):
		node.free()
		return null
	node.autoplay = false
	node.light_enabled = not low
	node.light_shadows = false
	node.light_range = 2.5
	node.light_energy = 1.8
	return node

static func expire(node,seconds):
	node.create_tween().tween_callback(node.queue_free).set_delay(seconds)

static func impact(parent,point,normal,low):
	var fx = make("impact",low)
	if not fx:
		return
	fx.flash_size = 1.1
	fx.discharge_length = .72
	fx.discharge_width = .055
	fx.discharges = 2 if low else 5
	fx.sparks = 5 if low else 16
	fx.ring_radius = .57
	parent.add_child(fx)
	fx.burst(point,normal)
	expire(fx,.75)

static func beam(boss):
	var low = boss.visual_model.reduced
	var fx = make("energy_beam",low)
	if not fx:
		return false
	# The existing wind-up has already finished. Never raycast a second time.
	fx.name = "ReactorBeam"
	fx.collide = false
	fx.max_length = boss.span
	fx.charge_time = 0.
	fx.fire_duration = .17
	fx.dissipate_time = .21
	fx.ramp_time = .015
	fx.width = 1.1
	fx.core_ratio = .17
	fx.spiral_count = 1 if low else 2
	fx.spiral_radius = .36
	fx.impact_in_air = true
	fx.impact_flare_size = 1.8
	fx.muzzle_flare_size = 1.55
	fx.impact_sparks_per_second = 12 if low else 50
	fx.light_range = 3.8
	fx.light_energy = 3.5
	fx.position = boss.position
	fx.basis = Basis.looking_at(boss.aim,Vector3.UP)
	boss.game.add_child(fx)
	fx.fire()
	expire(fx,.78)
	var end = boss.global_position+boss.aim*boss.span
	impact(boss.game,end,-boss.aim,low)
	if not low and boss.span>3.:
		var lateral = boss.aim.cross(Vector3.UP)
		for sign_x in [-1,1]:
			var origin = boss.global_position+boss.aim*boss.span*(.48+.23*sign_x)
			bolt(fx,origin,origin+boss.aim*minf(2.,boss.span*.17)+lateral*.42*sign_x,false,true)
	if not low:
		var mix = boss.game.presentation
		mix.shake_camera(.072,.18)
		var smoke = Node3D.new()
		boss.game.add_child(smoke)
		smoke.global_position = end-boss.aim*.16
		var quad = QuadMesh.new()
		quad.size = Vector2.ONE*.85
		var soot = mix.fx_material(Color.WHITE,true)
		soot.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		soot.albedo_texture = boss.game.get_parent().halo_texture
		quad.material = soot
		var colors: Array[Color] = [Color(.85,.94,1,.9),Color(.35,.41,.47,.65),Color(.25,.28,.33,0)]
		mix.emit_burst(smoke,quad,9,.64,1.7,Vector3.UP,62.,mix.gradient_colors(colors),mix.scale_curve(.45,1.,1.8))
		expire(smoke,.8)
	return true

static func bolt(parent,start,end,low,filament=false):
	var fx = make("bolt",low)
	if not fx:
		return
	fx.light_enabled = false
	fx.leader_time = 0.
	fx.flicker_time = .15 if filament else .28
	fx.width = .062 if filament else .105
	fx.branches = 1. if low else 3.
	fx.branch_depth = 1
	fx.branch_length = .23
	fx.impact_sparks = 0 if filament else (2 if low else 6)
	fx.impact_flare_size = 0. if filament else .62
	parent.add_child(fx)
	fx.strike(start,end)
	expire(fx,.48)

static func emp(boss):
	var low = boss.visual_model.reduced
	var fx = make("emp",low)
	if not fx:
		return false
	fx.radius = boss.radius
	fx.duration = .44
	fx.dome = not low
	fx.dome_glow = .2
	fx.ring_arcs = 4 if low else 10
	fx.flash_size = 1.9
	fx.sparks = 8 if low else 24
	fx.position = Vector3(boss.position.x,.09,boss.position.z)
	boss.game.add_child(fx)
	fx.pulse()
	expire(fx,.72)
	return true

# Only create running fields on the live edge of the existing damage window.
static func field(parent,low,tesla):
	var fx = make("shock_field",low)
	if not fx:
		var fallback = preload("res://scripts/environment/voltage.gd").new()
		fallback.low = low
		parent.add_child(fallback)
		return
	fx.shape = 1 # BOX
	fx.size = Vector2.ONE*1.46
	fx.position.y = .055
	fx.arc_length = .87
	fx.arc_height = .23
	fx.width = .067
	fx.max_arcs = 3 if low else 6
	fx.fade_time = .04
	fx.light_enabled = false
	fx.sparks_per_second = 3 if low else 10
	parent.add_child(fx)
	fx.play()
	var point = parent.global_position+Vector3.UP*.08
	bolt(parent,point+Vector3(.18,1.46,-.1),point,low)
	if not tesla or low:
		return
	var coil = make("tesla_coil",low)
	if not coil:
		return
	coil.build_model = false
	coil.light_enabled = false
	coil.top_height = 1.15
	coil.top_radius = .12
	coil.reach = .37
	coil.max_streamers = 3
	coil.streamers_per_second = 9.
	coil.strike_ground = false
	coil.strike_targets.append(fx)
	coil.strike_rate = 3.
	coil.width = .046
	parent.add_child(coil)
	coil.play()

static func colored(key,stage):
	var fx = make(key,true)
	if fx and stage>1:
		var path = "res://addons/arcflux_fx/palettes/"+("gold" if stage==2 else "red")+".tres"
		if ResourceLoader.exists(path):
			fx.palette = load(path)
	return fx

static func streak(parent,a,b,color,duration):
	var line = MeshInstance3D.new()
	line.mesh = BoxMesh.new()
	line.mesh.size = Vector3(.14,.14,a.distance_to(b))
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	line.material_override = mat
	parent.add_child(line)
	line.global_position = (a+b)*.5
	line.look_at(b,Vector3.RIGHT if absf((b-a).normalized().y)>.99 else Vector3.UP)
	expire(line,duration)

static func sky(parent,low,stage):
	var point = parent.global_position+Vector3.UP*.08
	var fx = colored("sky_strike",stage)
	if fx:
		fx.height = 7.
		fx.top_spread = .15
		fx.leader_time = 0.
		fx.flash_radius = .72
		fx.width = .12
		fx.scorch_enabled = false
		fx.impact_flare_size = 1.
		fx.impact_sparks = 2 if low else 7
		fx.branches = 1 if low else 3
		parent.add_child(fx)
		fx.strike_at(point)
	else:
		streak(parent,point,point+Vector3.UP*7.,Color.ORANGE_RED,.58)

static func orb(parent,low,stage,axis):
	var fx = colored("shock_orb",stage)
	if fx:
		# The physics carrier moves the whole local effect, including its core.
		fx.collide = false
		fx.speed = 0.
		fx.radius = .3
		fx.tendrils = 2 if low else 5
		fx.reach_arcs = 0
		parent.add_child(fx)
		fx.launch(parent.global_position,axis)
	var core = MeshInstance3D.new()
	core.mesh = SphereMesh.new()
	core.scale = Vector3.ONE*(.34 if fx else .6)
	core.material_override = parent.get_parent().get_parent().amber
	parent.add_child(core)

static func smoke(parent,point,low):
	var puff = CPUParticles3D.new()
	puff.amount = 3 if low else 8
	puff.one_shot = true
	puff.lifetime = .82
	puff.gravity = Vector3(.3,1.7,0)
	puff.direction = Vector3.UP
	puff.initial_velocity_max = .85
	puff.scale_amount_min = .14
	puff.scale_amount_max = .48
	puff.mesh = SphereMesh.new()
	var mat = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	puff.mesh.material = mat
	puff.color_ramp = Gradient.new()
	puff.color_ramp.colors = PackedColorArray([Color(.45,.48,.52,.65),Color(.16,.17,.2,0)])
	parent.add_child(puff)
	puff.global_position = point
	expire(puff,1.7)

static func rail(boss,point):
	rail_shot(boss.game,boss.global_position,point,boss.visual_model.reduced,3)

static func rail_shot(parent,origin,point,low,stage):
	var fx = colored("railgun",stage)
	if fx:
		fx.max_particles = 18 if low else 64
		fx.impact_sparks = 5 if low else 18
		fx.spiral_radius = .27
		parent.add_child(fx)
		fx.global_position = origin
		fx.fire_at(point)
		expire(fx,1.)
	else:
		streak(parent,origin,point,Color.ORANGE_RED if stage==3 else Color.CYAN,.2)
	smoke(parent,point,low)

static func aura(boss):
	var fx = colored("aura",boss.stage())
	if fx:
		fx.radius = 1.14
		fx.height = 1.23
		fx.max_arcs = 3 if boss.visual_model.reduced else 8
		fx.sparks_per_second = 4
		boss.add_child(fx)
		fx.play()
		expire(fx,boss.shield_left)

static func fault(boss,joint):
	var low = boss.visual_model.reduced
	var start = boss.global_position+Vector3.UP*.4
	var end = boss.to_global(joint)
	var fx = colored("chain" if boss.stage()==2 else "arc",boss.stage())
	if not fx:
		return
	boss.add_child(fx)
	if boss.stage()==2:
		var points: Array[Vector3] = [start,end]
		var nearest = 8.
		var destination = end
		for machine in boss.game.get_parent().equipment:
			var distance = end.distance_to(machine.global_position)
			if distance<nearest:
				nearest = distance
				destination = machine.global_position+Vector3.UP*.54
		if destination!=end:
			points.append(destination)
			preload("res://scripts/components/cargo_fx.gd").sparks(boss.game,boss.game.to_local(destination))
		fx.impact_sparks = 2 if low else 6
		fx.width = .065
		fx.chain(points)
	else:
		fx.position.y = .4
		fx.end_point = joint-fx.position
		fx.filaments = 1 if low else 2
		fx.sparks_per_second = 5
		fx.play()
	expire(fx,.86)
