extends MeshInstance3D

var rng := RandomNumberGenerator.new()
var low := false
var wait := 0.
var lamp := OmniLight3D.new()
var ink := StandardMaterial3D.new()

func _ready():
	rng.randomize()
	mesh = ImmediateMesh.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.vertex_color_use_as_albedo = true
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not low:
		lamp.position.y = .48
		lamp.light_color = Color(.13,.52,1)
		lamp.omni_range = 2.3
		add_child(lamp)
	else:
		lamp.free()
	visibility_changed.connect(reset)

func reset():
	wait = 0.

func stroke(a,b,width,color):
	var n = (b-a).cross(Vector3(0,1,.8)).normalized()*width
	mesh.surface_set_color(color)
	for p in [a-n,a+n,b+n,b+n,b-n,a-n]:
		mesh.surface_add_vertex(p)

func jitter(r):
	return Vector3(rng.randf_range(-r,r),rng.randf_range(-r,r),rng.randf_range(-r,r))

func _process(delta):
	if not is_visible_in_tree():
		return
	wait -= delta
	if wait>0:
		return
	wait = .075 if low else .038
	var power = rng.randf_range(.65,1.4)
	if not low:
		lamp.light_energy = power*4.
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,ink)
	var tip = Vector3(rng.randf_range(-.5,.5),.055,rng.randf_range(-.45,.45))
	var start = Vector3(-tip.x,1.42,-tip.z)+jitter(.23)
	var a = start
	var count = 10 if low else 17
	for i in range(1,count+1):
		var b = tip if i==count else start.lerp(tip,float(i)/count)+jitter(.13)
		stroke(a,b,.051,Color(.04,.31,1,.44*power))
		stroke(a,b,.015,Color(.82,1,1,power))
		if i<count-2 and rng.randf()<(.11 if low else .24):
			var c = b
			var axis = jitter(.16)
			axis.y = -.09
			for j in 3:
				var d = c+axis+jitter(.07)
				d.y = maxf(.04,d.y)
				stroke(c,d,.008-j*.002,Color(.38,.75,1,.94))
				c = d
		a = b
	for i in (3 if low else 8):
		var v = jitter(.24)
		v.y = absf(v.y)
		stroke(tip+v*.56,tip+v,.009,Color(1,.87,.54))
	mesh.surface_end()
