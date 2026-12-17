extends RefCounted

static func sparks(parent,at,continuous=false):
	# Fixed trajectories keep decorative randomness out of gameplay.
	var fx = MultiMeshInstance3D.new()
	var data = MultiMesh.new()
	data.transform_format = MultiMesh.TRANSFORM_3D
	var shard = BoxMesh.new()
	shard.size = Vector3(.024,.084,.024)
	var glow = StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("#FFD169")
	shard.material = glow
	data.mesh = shard
	data.instance_count = 8 if continuous else 12
	fx.multimesh = data
	fx.position = at
	fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(fx)
	var tween = fx.create_tween()
	if continuous:
		tween.set_loops()
	tween.tween_method(func(t:float):
		for i in data.instance_count:
			var age = fposmod(t+i*.125,1.0) if continuous else t
			var v = Vector3(cos(i*2.4),1.6+float(i%4)*.42,sin(i*2.4))
			var seconds = age*.42
			var pos = (v-Vector3.UP*seconds*4.7)*seconds
			var rot = Basis(Quaternion(Vector3.UP,(v-Vector3.UP*seconds*9.4).normalized()))
			data.set_instance_transform(i,Transform3D(rot.scaled(Vector3.ONE*(1.-age)),pos))
	,0.,1.,.42)
	if not continuous:
		tween.tween_callback(fx.queue_free)
	return fx

static func telegraph(bomb,axis):
	var node = Node3D.new()
	node.name = "KickWarning"
	bomb.add_child(node)
	node.rotation.y = atan2(axis.x,axis.z)
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color("#FFB32B")
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 2:
		for side in [-1,1]:
			var arrow = MeshInstance3D.new()
			var mesh = BoxMesh.new()
			mesh.size = Vector3(.35,.045,.088)
			mesh.material = mat
			arrow.mesh = mesh
			arrow.rotation.y = side*.62
			arrow.position = Vector3(side*.127,.51,.29+i*.23)
			arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(arrow)
	var pulse = node.create_tween().set_loops()
	pulse.tween_property(node,"position",axis*.19,.16)
	pulse.tween_property(node,"position",Vector3.ZERO,.09)

static func kick(bot,bomb,axis):
	var model = bot.visual_model
	var hit = model.create_tween()
	var rest = model.position
	hit.tween_property(model,"position",rest+axis*.17,.055)
	hit.tween_property(model,"position",rest,.155)
	if not bot.get_parent().presentation.low_fx:
		sparks(bot.get_parent(),bomb.position-axis*.24)
