extends RefCounted

# Short-lived ribbons. Geometry stays inside the telegraphed extent.
static func ribbon(parent,vertices,duration,color):
	var mesh = ImmediateMesh.new()
	var mat = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,mat)
	for v in vertices:
		mesh.surface_add_vertex(v)
	mesh.surface_end()
	var node = MeshInstance3D.new()
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.create_tween().tween_method(func(t):
		mat.albedo_color.a = color.a*(1.-t)
	,0.,1.,duration).finished.connect(node.queue_free)

static func cut(boss):
	var side = boss.visual_model.hand
	var yaw = boss.visual_model.rotation.y
	for k in 3:
		var vertices = []
		for i in 18:
			var t = i/17.
			var axis = Vector3.BACK.rotated(Vector3.UP,yaw+side*(t-.5)*2.28)
			var r = minf(boss.radius-.14,1.53)+k*.06
			var p = boss.position+axis*r+Vector3.UP*(.6-t*.8-k*.135)
			vertices.append(p)
			vertices.append(p+Vector3.UP*.088*sin(PI*t))
		ribbon(boss.game,vertices,.22,Color(1.,.55 if k==1 else .17,.055,.94))

static func wake(boss):
	var lateral = boss.aim.cross(Vector3.UP)
	var d = minf(1.65,boss.position.distance_to(boss.origin))
	for side in [-1,1]:
		var vertices = []
		for i in 9:
			var t = i*.125
			var p = boss.position-boss.aim*t*d+lateral*side*(.32+.2*t)
			vertices.append(p+Vector3.UP*(.5-t*.4))
			vertices.append(p-Vector3.UP*.24)
		ribbon(boss.game,vertices,.14,Color(1.,.23,.09,.22))

static func land(boss):
	preload("res://scripts/components/cargo_fx.gd").sparks(boss.game,boss.position)
	boss.game.presentation.shake_camera(.085,.21)

# One additive surface per phase, with no screen copy or lights on low FX.
static func energy(parent,size):
	var node = MeshInstance3D.new()
	node.mesh = QuadMesh.new()
	node.mesh.size = size
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://scripts/enemies/overload.gdshader")
	mat.render_priority = 2
	node.material_override = mat
	parent.add_child(node)
	return node

static func laser_charge(boss):
	var core = energy(boss,Vector2.ONE*2.3)
	core.position = boss.aim*.45+Vector3.UP*.58
	var mat = core.material_override
	mat.set_shader_parameter("charging",true)
	mat.set_shader_parameter("reduced",boss.visual_model.reduced)
	mat.set_shader_parameter("power",.18)
	core.rotation.x = -PI*.30
	core.create_tween().tween_property(mat,"shader_parameter/power",1.,boss.timer)
	return core

static func laser(boss):
	var start = boss.position+Vector3.UP*.58+boss.aim*minf(.45,boss.span)
	var end = boss.position+boss.aim*boss.span
	if boss.span<=.45:
		return
	var low = boss.visual_model.reduced
	var length = start.distance_to(end)
	var beam = energy(boss.game,Vector2(1.18,length))
	var side = boss.aim.cross(Vector3.UP)
	var axis = start.direction_to(end)
	beam.basis = Basis(side,axis,side.cross(axis))
	beam.position = (start+end)*.5
	var mat = beam.material_override
	mat.set_shader_parameter("extent",length)
	mat.set_shader_parameter("reduced",low)
	mat.set_shader_parameter("power",1.)
	var fade = beam.create_tween().set_parallel()
	fade.tween_property(mat,"shader_parameter/power",0.,.30).set_delay(.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if not low:
		var heat = energy(beam,Vector2(1.75,length))
		var distortion = heat.material_override
		distortion.shader = preload("res://scripts/enemies/overload_heat.gdshader")
		distortion.render_priority = -2
		distortion.set_shader_parameter("power",1.)
		fade.tween_property(distortion,"shader_parameter/power",0.,.32)
		for fraction in [.36,.94]:
			var glow = OmniLight3D.new()
			glow.light_color = Color("#ff551d")
			glow.light_energy = 3.5
			glow.omni_range = 3.25
			beam.add_child(glow)
			glow.position.y = length*(fraction-.5)
			fade.tween_property(glow,"light_energy",0.,.35)
		boss.game.presentation.shake_camera(.055,.14)
	fade.chain().tween_callback(beam.queue_free)
	impact(boss,end-boss.aim*.08)

static func impact(boss,at):
	var mix = boss.game.presentation
	var low = boss.visual_model.reduced
	var flare = energy(boss.game,Vector2.ONE*2.6)
	flare.position = at
	flare.rotation.x = -PI*.30
	var mat = flare.material_override
	mat.set_shader_parameter("impact",true)
	mat.set_shader_parameter("power",1.4)
	var fade = flare.create_tween()
	fade.tween_property(mat,"shader_parameter/power",0.,.45)
	fade.tween_callback(flare.queue_free)
	preload("res://scripts/components/cargo_fx.gd").sparks(boss.game,at)
	if low:
		return
	var smoke = Node3D.new()
	boss.game.add_child(smoke)
	smoke.position = at
	var puff = QuadMesh.new()
	puff.size = Vector2.ONE*.62
	var soot = mix.fx_material(Color.WHITE,true)
	soot.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var radial = GradientTexture2D.new()
	radial.width = 32
	radial.height = 32
	radial.fill = GradientTexture2D.FILL_RADIAL
	radial.fill_from = Vector2(.5,.5)
	radial.fill_to = Vector2(1.,.5)
	var mask: Array[Color] = [Color.WHITE,Color(1,1,1,0)]
	radial.gradient = mix.gradient_colors(mask)
	soot.albedo_texture = radial
	puff.material = soot
	var colors: Array[Color] = [Color(1.,.44,.15,.62),Color(.22,.18,.16,.54),Color(.35,.34,.33,0.)]
	mix.emit_burst(smoke,puff,7,.68,1.6,Vector3.UP,68.,mix.gradient_colors(colors),mix.scale_curve(.36,1.,1.65))
	smoke.create_tween().tween_callback(smoke.queue_free).set_delay(.8)
