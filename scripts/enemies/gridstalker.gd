extends "res://scripts/enemies/hunter.gd"

const FX = preload("res://scripts/enemies/predator_fx.gd")
const Rig = preload("res://scripts/enemies/predator_rig.gd")
const CLAW = "ENERGY CLAWS"
const DASH = "PHANTOM DASH"
const LEAP = "PREDATOR LEAP"
const CLOAK = "SHADOW CLOAK"
const LEGION = "PHANTOM LEGION"
const LASER = "LASER STRIKE"
const LASER_RANGE = 16.
const RAGE = "BERSERK MODE"
const NAMES = ["THE HUNTER","THE PHANTOM","THE NIGHTMARE"]
const SPEEDS = [1.96,2.27,2.72]
const DELAY = [1.55,1.12,.78]
const REST = [1.1,1.25,1.48]
const WARN = {CLAW:.83,DASH:1.12,LEAP:1.24,CLOAK:.69,LEGION:.92,LASER:1.12,RAGE:1.64}
const RELOAD = {CLAW:2.,DASH:10.5,LEAP:10.8,LASER:7.6,CLOAK:10.,LEGION:9.5,RAGE:INF}
const REACH = [2.23,2.55,2.94]
const LUNGE = 8.2
const FLIGHT = .72
const IMPACT = 2.14
const PACK_TIME = 7.65
const ARMOR = 26
var charge_id := 0
var charge_core
var history := []
var shots := 0
var laser_hits := 0
var armor := ARMOR
var game
var hits := {}
var mode := "hunt"
var attack := ""
var recent := ""
var timer := 2.5
var reloads := {}
var landing := Vector3.INF
var origin := Vector3.ZERO
var aim := Vector3.ZERO
var span := 0.
var radius := 0.
var mark
var furious := false
var exhausted := false
var combo := 0
var clones := []
var caption := Label.new()
var hp := ProgressBar.new()
var chain := false
var last_lunge := Vector3.ZERO
var follow := ""
var flank := Vector3.INF
var flank_left := 0.
var watch := .48
var stride_time := 0.
var fx_left := 0.
var mark_version := -1
var reroute := 0.
var node_goal := Vector3.INF
var last_version := -1
var sidestep := Vector3.INF

func create_robot() -> void:
	visual_model = Rig.new(false)
	add_child(visual_model)

func customize_hunter() -> void:
	pass

func _ready():
	game = get_parent()
	super._ready()
	remove_from_group("hunters")
	add_to_group("titans")
	add_to_group("gridstalker")
	set_meta("callsign","GRIDSTALKER")
	set_meta("reward",5500)
	for c in get_children():
		if c is CollisionShape3D:
			c.shape.radius = .48
	var layer = CanvasLayer.new()
	layer.layer = 12
	add_child(layer)
	var panel = VBoxContainer.new()
	layer.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	panel.offset_left = -151
	panel.offset_right = 151
	panel.offset_top = -67
	panel.offset_bottom = -11
	panel.add_child(caption)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size",12)
	caption.add_theme_constant_override("outline_size",5)
	hp.max_value = ARMOR
	hp.show_percentage = false
	hp.custom_minimum_size.y = 10
	var fill = StyleBoxFlat.new()
	fill.bg_color = Color("#fa5349")
	hp.add_theme_stylebox_override("fill",fill)
	panel.add_child(hp)
	display("")

func stage():
	return 3 if armor<=9 else (2 if armor<=18 else 1)

func display(message):
	hp.value = armor
	caption.text = "GRIDSTALKER   /   %s   /   %d  •  %d\n%s" % [NAMES[stage()-1],armor,ARMOR,message]

func receive_blast(id):
	if hits.has(id):
		return armor<=0
	hits[id] = true
	armor = maxi(0,armor-(2 if exhausted else 1))
	if stage()==3 and not game.pack.called:
		game.pack.summon(game,2)
	visual_model.hit = .24
	game.presentation.cue("boss_hit")
	display("EXHAUSTED" if exhausted else attack)
	if armor<=0:
		clear_attack()
		visual_model.destroyed()
		game.presentation.cue("boss_destroy")
	return armor<=0

func clear_attack():
	unmark()
	for clone in clones:
		clone.node.queue_free()
	clones.clear()
	landing = Vector3.INF
	mode = "off"
	velocity = Vector3.ZERO

func unmark():
	if is_instance_valid(charge_core):
		charge_core.queue_free()
	charge_core = null
	if is_instance_valid(mark):
		mark.queue_free()
	mark = null

func zone(p,r,length=0.):
	unmark()
	mark = MeshInstance3D.new()
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://scripts/enemies/predator_warning.gdshader")
	mat.set_shader_parameter("corridor",length>0)
	mat.set_shader_parameter("radius",maxf(.01,r))
	if length>0:
		mark.mesh = BoxMesh.new()
		mark.mesh.size = Vector3(1.18,.025,length)
		mark.rotation.y = atan2(aim.x,aim.z)
	else:
		mark.mesh = CylinderMesh.new()
		mark.mesh.top_radius = r
		mark.mesh.bottom_radius = r
		mark.mesh.height = .02
	mark.material_override = mat
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.position = Vector3(p.x,.098,p.z)
	game.add_child(mark)
	update_cover()

func update_cover():
	mark_version = game.revision
	if attack not in [CLAW,LEAP]:
		return
	var boxes = PackedVector4Array()
	var r = IMPACT if attack==LEAP else radius
	for body in game.get_parent().get_children():
		if not body is StaticBody3D or (body.collision_layer & 1)==0 or body.is_queued_for_deletion():
			continue
		var delta = body.position-mark.position
		if body.position.y<=0 or absf(delta.x)>r+1.24 or absf(delta.z)>r+1.24:
			continue
		var half = body.get_child(1).shape.size*.5
		boxes.append(Vector4(delta.x-half.x,delta.z-half.z,delta.x+half.x,delta.z+half.z))
		if boxes.size()==24:
			break
	mark.material_override.set_shader_parameter("cover_count",boxes.size())
	boxes.resize(24)
	mark.material_override.set_shader_parameter("cover",boxes)

func valid(p):
	var cell = game.motion.cell(p)
	return Grid.REGION.has_point(cell) and not game.lanes.is_point_solid(cell) and not game.motion.occupied(p) and not game.fire_touches_position(p) and not game.unsafe(p)

func destination(center):
	var here = game.motion.cell(center)
	var options = [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
	options.shuffle()
	for side in options:
		var cell = here+side
		var p = Vector3(cell.x*Grid.STEP,.55,cell.y*Grid.STEP)
		if valid(p) and game.flat(p,target.position)>1. and game.flat(position,p)>1.:
			return p
	return Vector3.INF

func gap():
	var d = target.position-position
	d.y = 0
	return d

func stalk(delta):
	flank_left -= delta
	stride_time += delta
	if watch>0:
		watch -= delta
		velocity = Vector3.ZERO
		visual_model.rotation.y = lerp_angle(visual_model.rotation.y,atan2(gap().x,gap().z),delta*7.)
		return
	if stride_time>2.4 and not game.unsafe(position) and sidestep==Vector3.INF:
		watch = .38 if furious else .61
		stride_time = 0.
		return
	if gap().length()<=REACH[stage()-1] and clear_strike() and ready_skill(CLAW):
		timer = 0.
		velocity = Vector3.ZERO
		return
	pursue(delta)

func after_rest():
	display("")
	timer = DELAY[stage()-1]
	watch = .24 if furious else .38
	flank_left = 0.
	reroute = 0.
	var previous = follow
	follow = ""
	if stage()==3 and not furious:
		return
	if previous=="" and recent==CLAW and gap().length()<4.:
		flank = destination(position)
		flank_left = .94
	elif previous==LEGION:
		flank = destination(target.position)
		flank_left = 2.
		reroute = 0.
		timer = 1.55
	elif previous in [DASH,LEAP] and game.gameplay_clock>=game.grace:
		if gap().length()<=REACH[stage()-1] and clear_strike() and ready_skill(CLAW):
			chain = true
			begin(CLAW)
		elif furious and can_fire() and begin(LASER):
			chain = true
		elif furious and previous==LEAP and gap().length()>3. and ready_skill(CLOAK):
			begin(CLOAK)
		else:
			timer = .44

# A strike needs an unobstructed center ray. Only a running charge
# needs the full three-lane clearance inherited from Hunter.
func clear_strike():
	var end = Vector3(target.global_position.x,global_position.y,target.global_position.z)
	if global_position.distance_squared_to(end)<.0001:
		return true
	var query = PhysicsRayQueryParameters3D.create(global_position,end,1,[get_rid(),target.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func ready_skill(skill):
	if game.gameplay_clock<reloads.get(skill,0.):
		return false
	if skill==LEAP and history.slice(-2).has(LEAP):
		return false
	if skill==recent and skill!=CLAW:
		return false
	return skill!=CLAW or history.slice(-2)!=[CLAW,CLAW]

func can_fire():
	var d = gap().length()
	return ready_skill(LASER) and d>=3.1 and d<=LASER_RANGE and (stage()>1 or d>=5.4) and laser_length(gap().normalized(),d)>=d

# Target selection keeps its original range. A locked beam crosses the arena.
func laser_length(axis,limit,contacts=null):
	if axis==Vector3.ZERO:
		return 0.
	var edge = game.bomb_region.end.x*Grid.STEP-Grid.STEP*.5
	var length = limit
	for dim in [0,2]:
		if absf(axis[dim])>.00001:
			length = minf(length,(signf(axis[dim])*edge-position[dim])/axis[dim])
	var space = get_world_3d().direct_space_state
	var side = Vector3(-axis.z,0,axis.x)
	for offset in [0.,-.24,.24]:
		var start = global_position+side*offset
		var excluded: Array[RID] = [get_rid(),target.get_rid()]
		var query = PhysicsRayQueryParameters3D.create(start,start+axis*length,1)
		while true:
			query.exclude = excluded
			var hit = space.intersect_ray(query)
			if hit.is_empty():
				break
			var body = hit.collider
			var distance = start.distance_to(hit.position)
			if not body.is_in_group("destructible"):
				length = minf(length,distance)
				break
			if contacts!=null and not body.is_queued_for_deletion():
				contacts[body] = minf(distance,contacts.get(body,INF))
			excluded.append(hit.rid)
	return length

func in_beam(point):
	var offset = point-position
	var forward = offset.dot(aim)
	return forward>=0. and forward<=span and absf(offset.cross(aim).y)<=.59

func beam_effect():
	FX.laser(self)

func fire_laser():
	# Resolve once, before removing any cover. A closing gate can shorten the shot.
	var contacts = {}
	span = laser_length(aim,span,contacts)
	shots += 1
	mode = "beam"
	timer = .26
	beam_effect()
	game.presentation.cue("LASER IMPACT")
	var effects = 0
	for crate in contacts:
		if contacts[crate]>=span:
			continue
		if effects<2 and not visual_model.reduced:
			FX.impact(self,position+aim*contacts[crate])
			effects += 1
		game.burn_crate(crate,charge_id)
	for bomb in game.placed_bombs.keys():
		if in_beam(bomb.position):
			game.queue_bomb_explosion(bomb)
	if in_beam(target.position) and laser_length(gap().normalized(),gap().length())>=gap().length():
		var before = game.lives
		harm()
		if game.lives<before:
			laser_hits += 1

func choose():
	var d = gap().length()
	var open = clear_strike()
	var options = {}
	if open and d<=REACH[stage()-1] and ready_skill(CLAW):
		begin(CLAW)
		return
	if can_fire():
		options[LASER] = 5. if stage()>1 or d>8. else 3.1
	var aligned = minf(absf(gap().x),absf(gap().z))<.56
	if d>3.4 and d<8. and aligned and open and has_clear_path() and (recent!=DASH or position.distance_to(last_lunge)>2.4):
		options[DASH] = 3.6
	if d<12. and (not open or (d>3. and (stage()>1 or stride_time>1.9))):
		options[LEAP] = 4.6 if not open else 2.1
	if clones.is_empty() and d<13. and (d>1.85 or history.slice(-2)==[CLAW,CLAW]) and (stage()>1 or stride_time>2.2 or not ready_skill(CLAW)):
		options[LEGION] = 4.2 if stage()>1 else 2.
	if d>3. and d<14. and (not aligned or d>=8. or stage()>1 or stride_time>1.6):
		options[CLOAK] = 3.5 if d>6. else 2.4
	for skill in options.keys():
		if not ready_skill(skill):
			options.erase(skill)
		else:
			options[skill] *= randf_range(.85,1.15) * (.6 if history.has(skill) else 1.)
	while not options.is_empty():
		var choice = ""
		for skill in options:
			if choice=="" or options[skill]>options[choice]:
				choice = skill
		if begin(choice):
			return
		options.erase(choice)
	# Reposition to open a new sight line when every useful attack is blocked.
	if stride_time>1.8 and flank_left<=0. and (not open or d<3.1):
		flank = destination(position)
		flank_left = .86
		reroute = 0.
	timer = .16

func begin(skill):
	var axis = gap().normalized()
	if skill==LASER:
		span = laser_length(axis,INF)
		if span<gap().length() or axis==Vector3.ZERO:
			return false
	if skill==LEGION and (not clones.is_empty() or destination(position)==Vector3.INF):
		return false
	if skill==LEAP:
		landing = destination(target.position)
		if landing==Vector3.INF:
			return false
	if skill==DASH:
		axis = Vector3(signf(axis.x),0,0) if absf(axis.x)>absf(axis.z) else Vector3(0,0,signf(axis.z))
		if axis==Vector3.ZERO:
			return false
		var wall = game.find_blast_obstacle(position,axis,8.48)
		span = maxf(0.,wall.reach-.48)
		if span<.06 or (span<1.35 and not (wall.obstacle and wall.obstacle.is_in_group("destructible"))):
			return false
	if skill==DASH:
		last_lunge = position
	watch = 0.
	stride_time = 0.
	velocity = Vector3.ZERO
	flank_left = 0.
	aim = axis
	origin = position
	attack = skill
	recent = skill
	history.append(skill)
	if history.size()>3:
		history.pop_front()
	mode = "warn"
	timer = WARN[skill]
	reloads[skill] = game.gameplay_clock+RELOAD[skill]
	game.record(skill)
	game.presentation.cue(skill)
	display(skill)
	visual_model.crouch = 1.
	visual_model.rotation.y = atan2(aim.x,aim.z)
	if skill==RAGE:
		furious = true
		if not game.pack.called:
			game.pack.summon(game,2)
		game.presentation.bio_mix.transition(game.presentation,2)
		visual_model.rage = 1.
	if skill==CLAW:
		combo = stage()
		claw_zone()
	elif skill in [DASH,LASER]:
		zone(position+aim*span*.5,0.,span)
		if skill==LASER:
			mark.material_override.set_shader_parameter("tint",Color(1.,.015,.12))
			charge_core = FX.laser_charge(self)
			charge_id = charge_core.get_instance_id()
	elif skill==LEAP:
		zone(landing,IMPACT)
	else:
		zone(position,1.15)
		mark.material_override.set_shader_parameter("tint",Color(.17,.89,.85) if skill!=RAGE else Color(1.,.04,.04))
	return true

func claw_zone():
	radius = REACH[stage()-1]
	zone(position,radius)

func harm():
	if game.gameplay_clock>=game.grace:
		game.receive_damage()

func impact(r):
	if gap().length()<=r and clear_strike():
		harm()
	if not game.game_over:
		game.presentation.cue("boss_impact")
		game.presentation.energy_ring(self,Color.ORANGE_RED,r/1.274)

func execute():
	if attack not in [LEAP,DASH]:
		unmark()
	visual_model.crouch = 0.
	match attack:
		LASER:
			fire_laser()
		CLAW:
			visual_model.slash = .36
			visual_model.hand *= -1
			mode = "slash"
			timer = .15
			claw_zone()
		DASH:
			mode = "dash"
			game.presentation.cue("boss_charge")
		LEAP:
			if not valid(landing):
				rest()
				return
			mode = "air"
			timer = FLIGHT
			collision_layer = 0
			collision_mask = 0
		CLOAK:
			visual_model.veil = 1.
			mode = "hidden"
			timer = 2.15
			display("SHADOW CLOAK")
		LEGION:
			summon()
			rest()
		RAGE:
			game.presentation.cue("boss_stage")
			rest()

func rest():
	if game.game_over:
		return
	unmark()
	landing = Vector3.INF
	visual_model.crouch = 0.
	visual_model.veil = 0.
	visual_model.airborne = 0.
	velocity = Vector3.ZERO
	follow = attack if attack in [DASH,LEAP,LEGION] else ""
	exhausted = furious and (chain or attack in [CLAW,LEAP,DASH,LASER])
	timer = REST[stage()-1]+(.62 if exhausted else 0.)
	chain = false
	mode = "rest"
	attack = ""
	display("EXHAUSTED" if exhausted else "RECOVERING")

func rush(delta):
	fx_left -= delta
	if fx_left<=0 and not visual_model.reduced:
		FX.wake(self)
		fx_left = .064
	var travel = minf(span,LUNGE*delta)
	var hit = game.find_blast_obstacle(position,aim,travel+.53).obstacle
	if hit:
		if hit.is_in_group("destructible"):
			game.burn_crate(hit,get_instance_id())
		rest()
		return
	var along = (position-origin).dot(aim)
	var cross = absf(gap().cross(aim).y)
	var forward = gap().dot(aim)
	if cross<=.59 and forward>=-minf(along,.56) and forward<=minf(span,travel+.81):
		harm()
		if game.game_over:
			return
	if move_and_collide(aim*travel):
		rest()
		return
	span -= travel
	if span<.01:
		rest()

func pursue(delta):
	reroute -= delta
	if reroute<=0 or game.revision!=last_version:
		last_version = game.revision
		reroute = .23
		var here = game.motion.cell(position)
		var goal = game.motion.cell(flank if flank_left>0 and flank!=Vector3.INF else target.position)
		sidestep = Vector3.INF
		var danger = game.unsafe(position)
		for bomb in game.placed_bombs:
			if position.distance_to(bomb.position)<3.6 and game.threatened(bomb,position) and randf()<.32:
				danger = true
		if danger:
			sidestep = destination(position)
			if sidestep!=Vector3.INF:
				goal = game.motion.cell(sidestep)
		var path = game.lanes.get_id_path(here,goal,true)
		node_goal = target.position
		if path.size()>1:
			var cell = path[1]
			node_goal = Vector3(cell.x*Grid.STEP,.55,cell.y*Grid.STEP)
			if game.unsafe(node_goal) and not danger:
				node_goal = position
	var d = node_goal-position
	d.y = 0
	if d.length()<.04:
		reroute = 0.
		return
	var speed = SPEEDS[stage()-1]*(1.09 if mode=="hidden" else 1.)
	velocity = d.normalized()*minf(speed,d.length()/delta)
	visual_model.rotation.y = lerp_angle(visual_model.rotation.y,atan2(d.x,d.z),minf(1.,delta*10))
	if not recover_motion(delta,speed):
		move_and_slide()
		track_progress(delta,d.normalized())

func summon():
	for side in [1,-1]:
		if clones.size()>=2:
			break
		var p = destination(position)
		if p==Vector3.INF or clones.any(func(c):return c.node.position==p):
			continue
		var node = Node3D.new()
		node.position = p
		game.add_child(node)
		var rig = Rig.new(false)
		rig.echo = true
		node.add_child(rig)
		clones.append({"node":node,"life":PACK_TIME,"goal":p,"scan":0.})

func echoes(delta):
	for c in clones.duplicate():
		c.life -= delta
		var n = c.node
		if c.life<=0 or game.fire_touches_position(n.position):
			n.queue_free()
			clones.erase(c)
			continue
		c.scan -= delta
		if c.scan<=0:
			c.scan = .3
			var path = game.lanes.get_id_path(game.motion.cell(n.position),game.motion.cell(target.position),true)
			if path.size()>1:
				var tile = path[1]
				c.goal = Vector3(tile.x*Grid.STEP,.55,tile.y*Grid.STEP)
			elif game.flat(n.position,target.position)<1.8:
				n.get_child(0).slash = .36
		if valid(c.goal):
			var d = c.goal-n.position
			if d.length()>.01:
				n.rotation.y = atan2(d.x,d.z)
			n.position = n.position.move_toward(c.goal,delta*2.42)

func _physics_process(delta:float) -> void:
	if mode=="off" or game.game_over:
		return
	echoes(delta)
	timer -= delta
	if is_instance_valid(mark):
		if mark_version!=game.revision:
			update_cover()
		mark.material_override.set_shader_parameter("pulse",.5+.5*sin(timer*18.))
	match mode:
		"hunt":
			if stage()==3 and not furious:
				begin(RAGE)
			elif timer<=0 and game.gameplay_clock>=game.grace:
				choose()
			else:
				stalk(delta)
		"warn":
			if timer<=0:
				execute()
		"slash":
			if timer<=0:
				FX.cut(self)
				impact(radius)
				if game.game_over:
					return
				combo -= 1
				if combo>0 and gap().length()<radius+1.:
					mode = "warn"
					timer = .66
					game.presentation.cue(CLAW)
				else:
					rest()
		"beam":
			if timer<=0:
				rest()
		"dash":
			rush(delta)
		"air":
			var t = clampf(1.-timer/FLIGHT,0,1)
			var height = sin(PI*t)
			position = origin.lerp(landing,t)+Vector3.UP*height*2.82
			visual_model.airborne = height
			if timer<=0:
				collision_layer = 2
				collision_mask = 3
				position = landing
				FX.land(self)
				impact(IMPACT)
				rest()
		"hidden":
			pursue(delta)
			if timer<=0 or (gap().length()<1.75 and clear_strike()):
				velocity = Vector3.ZERO
				mode = "reveal"
				timer = .76
				game.presentation.cue("boss_charge")
				display("REVEAL")
		"reveal":
			visual_model.veil = maxf(0.,timer/.76)
			if timer<=0:
				if gap().length()<=REACH[stage()-1] and clear_strike() and game.gameplay_clock>=game.grace and ready_skill(CLAW):
					begin(CLAW)
				elif stage()>1 and game.gameplay_clock>=game.grace and can_fire() and begin(LASER):
					chain = true
				else:
					rest()
		"rest":
			if timer<=0:
				mode = "hunt"
				exhausted = false
				after_rest()
