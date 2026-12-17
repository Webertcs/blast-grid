extends Node3D

const FIRE = "HELLFIRE"
const BURST = "PLASMA BURST"
const WIDTH = 1.1
const DURATION = 1.8
const WARNING = 1.3
const BURST_DELAY = .29
const SPREAD = [0.,-.052,.052]
var guides := []
const SPEED = 9.4
const FX = preload("res://scripts/components/cargo_fx.gd")
var boss
var game
var kind := ""
var phase := ""
var reach := 0.
var extent := 0.
var heading := Vector3.ZERO
var origin := Vector3.ZERO
var timer := 0.
var fire_cd := 0.
var burst_cd := 0.
var recoil := 0.
var targets := {}
var boxes := []
var shots := []
var remaining := 0
var strip: MeshInstance3D
var crest: MeshInstance3D
var light: OmniLight3D
var muzzle: MeshInstance3D
var jet: MeshInstance3D
var source := 0

func _ready():
	boss = get_parent()
	game = boss.get_parent()

# Sweep the same 1.10 m strip used for the warning, flame and contacts.
# Keep destructibles as ordered events, not as permanent ray stops.
func trace(axis):
	var limit = 25.
	boxes.clear()
	for body in game.get_parent().get_children():
		if not body is StaticBody3D or body.is_queued_for_deletion() or (body.collision_layer&1)==0:
			continue
		for shape in body.get_children():
			if not shape is CollisionShape3D or shape.disabled or not shape.shape is BoxShape3D:
				continue
			var size = shape.shape.size
			var bounds = shape.global_transform*AABB(-size*.5,size)
			if bounds.end.y<.45 or bounds.position.y>.45:
				continue
			var diff = bounds.get_center()-boss.position
			var half = bounds.size*.5
			var forward = half.x if axis.x else half.z
			var side = half.z if axis.x else half.x
			if absf(diff.cross(axis).y)>=side+WIDTH*.5 or diff.dot(axis)+forward<=0:
				continue
			var at = maxf(0,diff.dot(axis)-forward)
			if body.is_in_group("destructible"):
				boxes.append([at,body])
			else:
				limit = minf(limit,at)
	boxes.sort_custom(func(a,b):return a[0]<b[0])
	return limit

func in_warning(point):
	return kind==FIRE and phase!="" and inside(point,reach)

func inside(point,length):
	var offset = point-origin
	return offset.dot(heading)>=0 and offset.dot(heading)<=length and absf(offset.cross(heading).y)<=WIDTH*.5

func aim_at(action,axis):
	kind = action
	phase = "warning"
	heading = axis.normalized()
	origin = boss.position
	origin.y = .45
	boss.aim = heading
	timer = WARNING if kind==FIRE else .94
	reach = trace(heading) if kind==FIRE else plasma_reach(heading)
	targets.clear()
	extent = 0
	strip = ribbon(false)
	source = strip.get_instance_id()
	update_strip(strip,reach,0.)
	if kind==BURST:
		for i in range(1,SPREAD.size()):
			var direction = shot_axis(i)
			var guide = ribbon(false)
			guide.rotation.y = atan2(direction.x,direction.z)
			var distance = plasma_reach(direction)
			update_strip(guide,distance,0.)
			guide.position = direction*distance*.5+Vector3.UP*(-.417+i*.002)
			guides.append(guide)
	game.presentation.cue("ignition" if kind==FIRE else "boss_charge")
	muzzle = MeshInstance3D.new()
	var sphere = SphereMesh.new()
	sphere.radius = .112
	sphere.height = .224
	sphere.radial_segments = 12
	sphere.rings = 5
	sphere.material = game.presentation.fx_material(Color("#FF8A27") if kind==FIRE else Color("#63DAFF"))
	muzzle.mesh = sphere
	add_child(muzzle)
	jet = MeshInstance3D.new()
	var conduit = CylinderMesh.new()
	conduit.top_radius = .065
	conduit.bottom_radius = .14
	conduit.height = 1.
	conduit.radial_segments = 8
	conduit.rings = 0
	conduit.material = sphere.material
	jet.mesh = conduit
	jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(jet)
	jet.hide()
	if not game.presentation.low_fx:
		light = OmniLight3D.new()
		light.light_color = Color("#FF7426") if kind==FIRE else Color("#4FAFFF")
		light.omni_range = 3.7
		add_child(light)
		FX.sparks(muzzle,Vector3.ZERO)

func shot_axis(index):
	return heading.rotated(Vector3.UP,SPREAD[index])

func plasma_reach(axis):
	var ray = PhysicsRayQueryParameters3D.create(origin,origin+axis*13.,1,[game.ash.get_rid()])
	var hit = game.get_world_3d().direct_space_state.intersect_ray(ray)
	return origin.distance_to(hit.position) if not hit.is_empty() else 13.

func ribbon(vertical):
	var node = MeshInstance3D.new()
	var mesh = PlaneMesh.new()
	mesh.size = Vector2(WIDTH if kind==FIRE else .34,1.)
	node.mesh = mesh
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://scripts/enemies/hellfire.gdshader")
	mat.set_shader_parameter("plasma",kind==BURST)
	mat.set_shader_parameter("upright",vertical)
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	node.rotation.y = atan2(heading.x,heading.z)
	if vertical:
		node.rotate_object_local(Vector3.BACK,PI*.5)
	return node

func update_strip(node,length,mode):
	node.scale.z = maxf(.001,length)
	node.position = heading*length*.5+Vector3.UP*(.11 if node==crest else -.417)
	node.material_override.set_shader_parameter("length_m",length)
	node.material_override.set_shader_parameter("mode",mode)

func tick(delta):
	fire_cd = maxf(0,fire_cd-delta)
	burst_cd = maxf(0,burst_cd-delta)
	recoil = maxf(0,recoil-delta)
	if phase=="":
		return false
	timer -= delta
	var rig = boss.visual_model
	var grip = rig.skeleton.get_bone_global_pose(8)
	muzzle.global_position = rig.skeleton.to_global(grip*Vector3(-.85,-.56,.45))
	muzzle.scale = Vector3.ONE*(.85+.19*sin(game.gameplay_clock*32)+recoil*3.)
	jet.visible = phase=="active" and (kind==FIRE or recoil>.08)
	if jet.visible:
		var end = origin+heading*minf(reach,1.34)
		var span = muzzle.global_position-end
		if span.length()>.001:
			jet.global_transform = Transform3D(Basis(Quaternion(Vector3.UP,span.normalized()))*Basis.from_scale(Vector3(1,span.length(),1)),end+span*.5)
	if is_instance_valid(light):
		light.position = muzzle.position+heading*.57
		light.light_energy = 1.7 if phase=="active" else .72
	if phase=="warning":
		if timer>0:
			return true
		phase = "active"
		game.record(kind)
		recoil = .16
		if kind==FIRE:
			timer = DURATION
			fire_cd = 8.
			crest = ribbon(true)
			game.presentation.cue("hellfire")
		else:
			strip.hide()
			for guide in guides:
				guide.hide()
			burst_cd = 4.6
			remaining = 3
	if kind==FIRE:
		burn(delta)
		if timer<=0 and phase!="":
			finish()
	else:
		burst(delta)
	return true

func burn(delta):
	extent = minf(reach,extent+delta*51.)
	while not boxes.is_empty() and boxes[0][0]<=extent and boxes[0][0]<reach:
		var event = boxes.pop_front()
		if is_instance_valid(event[1]):
			game.burn_crate(event[1],source)
	update_strip(strip,extent,1.)
	update_strip(crest,extent,1.)
	for b in game.placed_bombs.keys():
		if inside(b.position,extent):
			game.queue_bomb_explosion(b)
	for r in game.sentinels:
		if r!=boss and not targets.has(r) and inside(r.position,extent):
			targets[r] = true
			game.friendly_fire(r,source)
	if not targets.has(game.ash) and inside(game.ash.position,extent):
		targets[game.ash] = true
		game.receive_damage(true)

func burst(delta):
	if remaining>0 and timer<=0:
		remaining -= 1
		timer = BURST_DELAY
		game.record("plasma_shot")
		recoil = .155
		game.presentation.cue("plasma")
		var orb = MeshInstance3D.new()
		var mesh = SphereMesh.new()
		mesh.radius = .136
		mesh.height = .272
		mesh.radial_segments = 12
		mesh.rings = 6
		mesh.material = game.presentation.fx_material(Color("#55DFFF"))
		orb.mesh = mesh
		add_child(orb)
		var trail = MeshInstance3D.new()
		var tail = CylinderMesh.new()
		tail.top_radius = .094
		tail.bottom_radius = .009
		tail.height = .64
		tail.radial_segments = 8
		tail.rings = 0
		tail.material = game.presentation.fx_material(Color(.19,.64,1.,.78))
		trail.mesh = tail
		trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		orb.add_child(trail)
		orb.global_position = origin
		# A shallow fan, fixed per shot. Never steer after launch.
		var axis = shot_axis(2-remaining)
		trail.basis = Basis(Quaternion(Vector3.UP,axis))
		trail.position = -axis*.33
		shots.append([orb,axis,13.])
	for i in range(shots.size()-1,-1,-1):
		var data = shots[i]
		var orb = data[0]
		var step = minf(data[2],delta*SPEED)
		var end = orb.global_position+data[1]*step
		var hit = game.sentinel_ray(orb.global_position,end)
		data[2] -= step
		if not hit.is_empty() or data[2]<=0:
			orb.queue_free()
			shots.remove_at(i)
			if hit.get("collider")==game.ash:
				game.receive_damage()
				if game.game_over:
					return
		else:
			orb.global_position = end
	if remaining==0 and shots.is_empty():
		finish()

func finish():
	if kind==FIRE and is_instance_valid(crest):
		var smoke = crest
		crest = null
		var mat = smoke.material_override
		mat.set_shader_parameter("mode",2.)
		var fade = smoke.create_tween().set_parallel()
		fade.tween_property(smoke,"position:y",.98,.63)
		fade.tween_method(func(value):mat.set_shader_parameter("fade",value),1.,0.,.63)
		fade.chain().tween_callback(smoke.queue_free)
	game.presentation.cue("vent")
	clear()
	boss.rest()

func clear():
	for guide in guides:
		guide.queue_free()
	guides.clear()
	for node in [strip,crest,muzzle,light,jet]:
		if is_instance_valid(node):
			node.queue_free()
	for shot in shots:
		shot[0].queue_free()
	shots.clear()
	targets.clear()
	boxes.clear()
	strip = null
	crest = null
	light = null
	muzzle = null
	jet = null
	phase = ""
	kind = ""
