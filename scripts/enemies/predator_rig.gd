extends "res://scripts/enemies/meshy_rig.gd"

var echo := false
var veil := 0.
var rage := 0.
var airborne := 0.
var crouch := 0.
var slash := 0.
var hand := 1

func mesh_path():
	return "res://assets/enemies/gridstalker/gridstalker"

func _ready():
	factor = 1.145
	super._ready()
	finish.shader = preload("res://scripts/enemies/predator.gdshader")
	var mat = surface.mesh.surface_get_material(0)
	finish.set_shader_parameter("base_map",mat.albedo_texture)
	finish.set_shader_parameter("normal_map",mat.normal_texture)
	finish.set_shader_parameter("orm",mat.roughness_texture)
	finish.set_shader_parameter("echo",float(echo))
	if echo:
		reduced = true
		surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _process(delta):
	if dying:
		return
	update_time += delta
	if reduced and update_time<.033:
		return
	var dist = (actor.position-last).length()
	last = actor.position
	speed = move_toward(speed,minf(dist/update_time,6.),24.*update_time)
	phase = fposmod(phase+minf(dist,.22)/1.45,1.)
	pose(update_time)
	update_time = 0.

func pose(delta):
	clock += delta
	hit = maxf(0,hit-delta)
	slash = maxf(0,slash-delta)
	var gait = minf(speed*.45,1.)*(1.-airborne)
	var stride = sin(phase*TAU)*gait
	var swipe = sin(PI*slash/.36)
	var tuck = crouch*.13+airborne*.15
	var lean = -.13*rage-.043*speed-crouch*.24+hit*1.5
	var torso = joint(Vector3(0,-.17,0),Basis(Vector3.UP,stride*.14+hand*swipe*.76)*Basis(Vector3.RIGHT,lean))
	torso.origin.y += .029*sin(clock*4.)+.046*absf(stride)-tuck
	bone(0,torso)
	for i in 2:
		var s = -1 if i==0 else 1
		var lift = maxf(0,s*cos(phase*TAU))*gait
		var thigh = joint(Vector3(s*.26,-.24,0),Basis(Vector3.RIGHT,-s*stride*.41-lift*.44-tuck*3.))
		var shin = thigh*joint(Vector3(s*.33,-.53,.08),Basis(Vector3.RIGHT,lift*.74+tuck*5.))
		bone(1+i*3,thigh)
		bone(2+i*3,shin)
		bone(3+i*3,shin*joint(Vector3(s*.35,-.8,.04),shin.basis.inverse()))
		var cut = swipe if hand==s else 0.
		var shoulder = torso*joint(Vector3(.36*s,.34,0),Basis(Vector3.RIGHT,s*stride*.43-.94*cut-.63*crouch-.4*airborne)*Basis(Vector3.BACK,s*(.32*airborne+.39*crouch)))
		bone(7+i*2,shoulder)
		bone(8+i*2,shoulder*joint(Vector3(.51*s,-.04,.21),Basis(Vector3.UP,-s*cut*.86)))
	finish.set_shader_parameter("veil",veil)
	finish.set_shader_parameter("rush",float(not echo and actor.mode=="dash"))
	finish.set_shader_parameter("rage",rage)
	finish.set_shader_parameter("flash",hit*3.+crouch*.1)
