extends Node3D

const FX = preload("res://scripts/enemies/predator_fx.gd")
var rng = RandomNumberGenerator.new()
var arcs = ImmediateMesh.new()
var ink = StandardMaterial3D.new()
var span := 0.
var low := false
var age := 0.
var redraw := 0.

static func fire(boss):
	if boss.span<.05:
		return
	var node = new()
	boss.game.add_child(node)
	node.build(boss)

func build(boss):
	rng.randomize()
	low = boss.visual_model.reduced
	span = boss.span
	var side = boss.aim.cross(Vector3.UP)
	position = boss.position+boss.aim*span*.5
	basis = Basis(side,boss.aim,Vector3.UP)
	var fade = create_tween().set_parallel()
	for core in [false,true]:
		var tube = MeshInstance3D.new()
		var mesh = CylinderMesh.new()
		mesh.height = span
		mesh.radial_segments = 12 if low else 20
		mesh.rings = ceili(span*3.)
		mesh.top_radius = .145 if core else .49
		mesh.bottom_radius = mesh.top_radius
		var material = ShaderMaterial.new()
		material.shader = preload("res://scripts/enemies/plasma52.gdshader")
		material.set_shader_parameter("core",core)
		material.set_shader_parameter("power",1.)
		mesh.material = material
		tube.mesh = mesh
		tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(tube)
		fade.tween_property(material,"shader_parameter/power",0.,.25).set_delay(.14)
	var lightning = MeshInstance3D.new()
	lightning.mesh = arcs
	lightning.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lightning)
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	ink.albedo_color = Color(1.,.88,.59)
	if not low:
		var heat = FX.energy(self,Vector2(2.25,span))
		var mat = heat.material_override
		mat.shader = preload("res://scripts/enemies/overload_heat.gdshader")
		mat.set_shader_parameter("power",1.)
		mat.render_priority = -2
		fade.tween_property(mat,"shader_parameter/power",0.,.52).set_delay(.16)
		var count = clampi(ceili(span/6.),1,4)
		for i in count:
			var light = OmniLight3D.new()
			light.position.y = span*((i+.5)/count-.5)
			light.light_color = Color(1,.17,.028)
			light.omni_range = 4.6
			light.light_energy = 6.
			add_child(light)
			fade.tween_property(light,"light_energy",0.,.39).set_delay(.03*i)
		var puffs = clampi(ceili(span/1.4),2,16)
		for i in puffs:
			var puff = Sprite3D.new()
			puff.texture = boss.game.get_parent().halo_texture
			puff.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			puff.pixel_size = 1.55/puff.texture.get_width()
			puff.position.y = span*((i+.5)/puffs-.5)
			puff.modulate = Color(.54,.48,.46,.8)
			add_child(puff)
			fade.tween_property(puff,"position:z",rng.randf_range(.5,1.15),.76)
			fade.tween_property(puff,"scale",Vector3.ONE*1.7,.76)
			fade.tween_property(puff,"modulate:a",0.,.53).set_delay(.23)
		boss.game.presentation.shake_camera(.072,.18)
	FX.impact(boss,boss.position+boss.aim*maxf(0,span-.07))
	fade.chain().tween_callback(queue_free)

func _process(delta):
	age += delta
	redraw -= delta
	if age>.31:
		arcs.clear_surfaces()
		set_process(false)
		return
	if redraw>0:
		return
	redraw = .066 if low else .035
	arcs.clear_surfaces()
	arcs.surface_begin(Mesh.PRIMITIVE_TRIANGLES,ink)
	var segments = maxi(3,ceili(span*(3. if low else 6.)))
	for strand in (1 if low else 3):
		var a = Vector3(0,-span*.5,0)
		var angle = rng.randf_range(0,TAU)
		for i in range(1,segments+1):
			angle += rng.randf_range(-.44,.56)
			var b = Vector3(cos(angle),0,sin(angle))*rng.randf_range(.37,.68)
			b.y = span*(float(i)/segments-.5)
			var w = Vector3(.018,0,.009)
			for p in [a-w,a+w,b+w,b+w,b-w,a-w]:
				arcs.surface_add_vertex(p)
			a = b
	arcs.surface_end()
