extends RefCounted
const Flux = preload("res://scripts/environment/reactor_flux.gd")
const FX = preload("res://scripts/environment/vault_fx.gd")

static func floor_mark(parent,point,mode,radius,tint,heading=0.,reach=0.):
	var field = MeshInstance3D.new()
	field.mesh = PlaneMesh.new()
	field.mesh.size = Vector2(2.*radius,2.*radius+reach)
	field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://scripts/phantom/footprint.gdshader")
	mat.set_shader_parameter("mode",mode)
	mat.set_shader_parameter("radius",radius)
	mat.set_shader_parameter("reach",reach)
	mat.set_shader_parameter("tint",Vector3(tint.r,tint.g,tint.b))
	field.material_override = mat
	parent.add_child(field)
	field.rotation.y = heading
	field.position = point+Vector3.UP*.095+field.basis.z*reach*.5
	return field

static func charge_warning(e):
	var mark = floor_mark(e.g,e.position,0,e.RADII[3]+.35,Color("#ffb341"),e.rotation.y,e.dash_left)
	if not e.map.reduced:
		var dust = CPUParticles3D.new()
		dust.amount = 18
		dust.lifetime = .45
		dust.direction = Vector3.BACK
		dust.spread = 4.
		dust.gravity = Vector3.ZERO
		dust.initial_velocity_min = e.dash_left*1.7
		dust.initial_velocity_max = e.dash_left*2.
		dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		dust.emission_box_extents = Vector3(.62,.035,.04)
		dust.mesh = BoxMesh.new()
		dust.mesh.size = Vector3(.035,.035,.19)
		dust.mesh.material = e.map.amber
		mark.add_child(dust)
		dust.position = Vector3(0,.07,-e.dash_left*.5)
	var sample = e.audio.samples.get("charge",e.g.presentation.clips.get("boss_charge"))
	if sample:
		var motor = AudioStreamPlayer3D.new()
		motor.stream = sample
		motor.bus = "SFX"
		motor.volume_db = -17.
		motor.pitch_scale = .65
		mark.add_child(motor)
		motor.play()
		var rise = motor.create_tween().set_parallel()
		rise.tween_property(motor,"pitch_scale",1.48,.76)
		rise.tween_property(motor,"volume_db",-7.,.76)
	return mark

static func brake(e,collision):
	var p = e.position+Vector3.UP*.24+e.global_basis.z*.6
	FX.burst(e.g,p)
	if collision:
		Flux.impact(e.g,p,Vector3.UP,e.map.reduced)
	e.audio.sound("impact" if collision else "servo",p,"blast")
