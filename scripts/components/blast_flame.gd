extends RefCounted

const Progress = preload("res://scripts/components/game_progress.gd")
static var soft_texture: ImageTexture
static var fire_mesh: QuadMesh
static var smoke_mesh: QuadMesh
static var spark_mesh: QuadMesh

static func texture() -> ImageTexture:
	if soft_texture != null:
		return soft_texture
	var image = Image.create(64,64,false,Image.FORMAT_RGBA8)
	var noise = FastNoiseLite.new()
	noise.seed = 821
	noise.frequency = 0.085
	for y in range(64):
		for x in range(64):
			var p = Vector2(x-31.5,y-31.5)/31.5
			var n = noise.get_noise_2d(float(x),float(y))
			var fine = noise.get_noise_2d(float(x)*2.4+73.0,float(y)*2.4)
			var edge = p.length() + n*0.30 + fine*0.10
			var alpha = pow(1.0-smoothstep(0.28,0.95,edge),1.35)
			image.set_pixel(x,y,Color(1,1,1,alpha))
	soft_texture = ImageTexture.create_from_image(image)
	return soft_texture

static func particle_mesh(size: float, additive: bool) -> QuadMesh:
	var mesh = QuadMesh.new()
	mesh.size = Vector2.ONE*size
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = texture()
	if additive:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mesh.material = mat
	return mesh

static func prepare() -> void:
	if fire_mesh != null:
		return
	fire_mesh = particle_mesh(0.78,true)
	smoke_mesh = particle_mesh(0.88,false)
	spark_mesh = particle_mesh(0.13,true)

static func ramp(colors: Array[Color]) -> Gradient:
	var gradient = Gradient.new()
	var offsets = PackedFloat32Array()
	for i in range(colors.size()):
		offsets.append(float(i)/float(colors.size()-1))
	gradient.offsets = offsets
	gradient.colors = PackedColorArray(colors)
	return gradient

static func burst(parent: Node3D, at: Vector3, dimensions: Vector3, mesh: Mesh, count: int, life: float, colors: Array[Color], speed: float, grow: float, gravity: Vector3) -> void:
	var p = CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = count
	p.lifetime = life
	p.local_coords = true
	p.position = at
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(dimensions.x*0.43,0.04,dimensions.z*0.43)
	p.direction = Vector3.UP
	p.spread = 32.0
	p.initial_velocity_min = speed*0.35
	p.initial_velocity_max = speed
	p.gravity = gravity
	p.scale_amount_min = 0.65
	p.scale_amount_max = 1.15
	var curve = Curve.new()
	curve.max_value = 3.0
	curve.add_point(Vector2(0,0.45))
	curve.add_point(Vector2(0.25,1.0))
	curve.add_point(Vector2(1,grow))
	p.scale_amount_curve = curve
	p.color_ramp = ramp(colors)
	p.mesh = mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.emitting = true

static func create(parent_node: Node3D, at: Vector3, dimensions: Vector3) -> void:
	prepare()
	var low = bool(Progress.setting("low_fx",OS.has_feature("mobile")))
	var length = maxf(dimensions.x,dimensions.z)
	var count = clampi(ceili(length*(8.0 if low else 15.0)),8,85)
	var base = at+Vector3(0,-0.12,0)
	burst(parent_node,base,dimensions,fire_mesh,count,0.40,[Color(1,0.98,0.78,0.9),Color(1,0.48,0.07,0.88),Color(0.9,0.13,0.015,0.62),Color(0.45,0.025,0,0)],2.7,1.7,Vector3(0,0.8,0))
	burst(parent_node,base,dimensions,spark_mesh,maxi(4,floori(float(count)/3.0)),0.58,[Color(1,1,0.7,1),Color(1,0.36,0.03,0.9),Color(0.8,0.08,0,0)],4.0,0.25,Vector3(0,-5,0))
	burst(parent_node,base+Vector3(0,0.12,0),dimensions,smoke_mesh,maxi(3,floori(float(count)/5.0)),0.95,[Color(0.34,0.23,0.15,0.08),Color(0.28,0.26,0.24,0.46),Color(0.12,0.13,0.14,0)],1.0,2.1,Vector3(0,0.35,0))
	# A short, irregular hot ground glow: not a solid rectangular wall.
	var glow = MeshInstance3D.new()
	var plane = PlaneMesh.new()
	plane.size = Vector2(dimensions.x,dimensions.z)
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_texture = texture()
	mat.albedo_color = Color(1,0.24,0.025,0.72)
	plane.material = mat
	glow.mesh = plane
	glow.position = at+Vector3(0,-0.23,0)
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent_node.add_child(glow)
	var fade = glow.create_tween()
	fade.tween_property(mat,"albedo_color:a",0.0,0.4)
	fade.tween_callback(glow.hide)

static func make_puff(parent: Node3D, smoke: bool = false) -> Sprite3D:
	var sprite = Sprite3D.new()
	sprite.texture = texture()
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.pixel_size = 0.012
	sprite.shaded = false
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.render_priority = -1 if smoke else 0
	parent.add_child(sprite)
	sprite.hide()
	return sprite
