extends "res://scripts/enemies/gridstalker.gd"

# Reuse the Overload ray sweep, charge, contact resolution and HUD.
const PLASMA = "PLASMA CANNON"
const TESLA = "TESLA STORM"
const MINES = "MINEFIELD"
const STOMP = "SEISMIC STOMP"
const SHIELD = "ENERGY SHIELD"
const SWARM = "DRONE SWARM"
const MELT = "REACTOR MELTDOWN"
const SKY = "SKY STRIKE"
const ORB = "PLASMA ORB"
const RAIL = "RAILGUN"
const Flux = preload("res://scripts/environment/reactor_flux.gd")
const Cargo = preload("res://scripts/components/cargo_fx.gd")
var audio = preload("res://scripts/environment/reactor_audio.gd").new()
var projectile
var orb_query = PhysicsShapeQueryParameters3D.new()
var travel := Vector3.ZERO
var joint_index := 0
const PERIOD = {SKY:8.,ORB:6.,RAIL:16.,PLASMA:8.,TESLA:5.8,MINES:6.5,STOMP:3.9}
var barrier := MeshInstance3D.new()
var shield_left := 0.
var recharge := 8.5
var kick_left := 0.
var kicks := 0
var heat := 0.
var alarm := 0.
var steps := 0
var used := {}
var stride_goal := Vector3.INF

func create_robot() -> void:
	visual_model = preload("res://scripts/enemies/hexapod_rig.gd").new(false)
	add_child(visual_model)

func _ready():
	armor = 30
	super._ready()
	remove_from_group("gridstalker")
	add_to_group("hexapod")
	set_meta("callsign","HEXAPOD")
	set_meta("reward",7200)
	grid.region = game.bomb_region
	grid.update()
	hp.max_value = 30
	barrier.mesh = SphereMesh.new()
	barrier.scale = Vector3(2.4,1.35,2.4)
	var mat = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(.08,.73,1,.28)
	mat.rim_enabled = true
	barrier.material_override = mat
	add_child(barrier)
	barrier.hide()
	add_child(audio)
	audio.setup(game.presentation)
	if audio.samples.has("cannon"):
		# The inherited laser emits a second generic shot after beam_effect.
		game.presentation.clips.erase("LASER IMPACT")
	timer = 1.65
	display("")

func energy():
	return [Color("#27cfff"),Color("#ffac18"),Color("#ff2414")][stage()-1]

func stage():
	return 3 if armor<=10 else (2 if armor<=20 else 1)

func display(message):
	hp.value = armor
	var state = "SHIELDED" if shield_left>0 else "EXPOSED"
	caption.text = "HEXAPOD   /   %s   /   %02d / 30\n%s   %s" % [["GUARDIAN","OVERLOAD","MELTDOWN"][stage()-1],armor,state,message]

func receive_blast(id):
	if hits.has(id):
		return armor<=0
	hits[id] = true
	return apply_damage(1)

func apply_damage(amount):
	if armor<=0:
		return true
	if shield_left>0:
		game.presentation.cue("voltage")
		return false
	var previous_stage = stage()
	armor = maxi(0,armor-amount)
	visual_model.hit = .25
	game.presentation.cue("boss_hit")
	if stage()!=previous_stage:
		audio.sound("overload",global_position)
		alarm = 0.
	if previous_stage==1 and stage()==2:
		game.presentation.cue("boss_stage")
	if previous_stage<3 and stage()==3 and not game.called:
		game.called = true
		game.pending = 3
		history.append_array([MELT,SWARM])
		game.presentation.cue("meltdown")
		game.tactical_hud.notice("REACTOR MELTDOWN   /   DRONE SWARM",2.)
		game.reinforce()
	display(attack)
	if armor==0:
		clear_attack()
		if is_instance_valid(projectile):
			projectile.queue_free()
		visual_model.destroyed()
		game.presentation.cue("boss_destroy")
	return armor==0

func harm():
	game.receive_damage()

func update_cover():
	pass

func unlocked(skill):
	if skill==RAIL:
		return stage()==3
	return stage()>1 or skill not in [SKY,ORB]

func pick_attack():
	var distance = gap().length()
	var best = ""
	var score = -INF
	for skill in PERIOD:
		if reloads.get(skill,0.)>0 or skill==recent:
			continue
		if not unlocked(skill):
			continue
		if skill==ORB and (distance<2.5 or is_instance_valid(projectile)):
			continue
		if skill==RAIL and (distance<3.2 or shield_left>1.52):
			continue
		if skill in [RAIL,ORB,PLASMA] and (distance<1. or laser_length(gap().normalized(),distance)<distance-.01):
			continue
		if skill==STOMP and (distance>3.43 or laser_length(gap().normalized(),distance)<distance-.01):
			continue
		# Prefer unused options early, then reward the longest wait in casts.
		var priority = {SKY:2.9,ORB:2.6,RAIL:3.3,STOMP:3.6,PLASMA:1.5,TESLA:2.7,MINES:2.2}[skill]+steps-used.get(skill,-4)
		if skill==PLASMA and distance>8.:
			priority += .5
		if priority>score:
			best = skill
			score = priority
	return best

func field(kind,count):
	var center = game.motion.cell(target.position)
	var candidates = []
	var occupied = []
	for hazard in game.get_parent().hazards:
		if hazard.period==0:
			occupied.append(game.motion.cell(hazard.root.position))
	game.Grid.refresh(game.lanes,get_tree())
	for x in range(-3,4):
		for z in range(-3,4):
			var c = center+Vector2i(x,z)
			if not grid.region.has_point(c) or game.lanes.is_point_solid(c):
				continue
			if kind=="sky" and c!=center and abs(x)+abs(z)<2:
				continue
			if kind=="mine" and (c in occupied or abs(x)+abs(z)<2 or game.motion.occupied(game.get_parent().world(c))):
				continue
			if not game.lanes.get_id_path(center,c).is_empty():
				candidates.append(c)
	candidates.sort_custom(func(a,b):return a.distance_squared_to(center)<b.distance_squared_to(center))
	var chosen = []
	for cell in candidates:
		if chosen.any(func(other):return other.distance_to(cell)<1.95):
			continue
		game.get_parent().hazard(game.get_parent().world(cell),kind,0.,0.,kind in ["sky","arc"] and chosen.is_empty(),stage())
		chosen.append(cell)
		if chosen.size()>=count:
			break

func arm(skill):
	if not unlocked(skill):
		return
	attack = skill
	recent = skill
	steps += 1
	used[skill] = steps
	history.append(skill)
	reloads[skill] = PERIOD[skill]*(1.-.09*(stage()-1)-heat*.12)
	mode = "warning"
	timer = 1.16 if skill==PLASMA else 1.05
	aim = gap().normalized()
	match skill:
		SKY:
			timer = 1.25
			field("sky",4 if stage()==2 else 6)
			audio.sound("charge",global_position,"boss_charge")
		RAIL,ORB:
			timer = 1.52 if skill==RAIL else .96
			span = shot_length()
			zone(position+aim*span*.5,0.,span)
			mark.material_override.set_shader_parameter("tint",energy())
			charge_core = FX.laser_charge(self)
			audio.sound("charge" if skill==RAIL else "servo",global_position,"boss_charge")
		PLASMA:
			span = laser_length(aim,INF)
			zone(position+aim*span*.5,0.,span)
			mark.material_override.set_shader_parameter("tint",Color(1.,.55,.03))
			charge_core = FX.laser_charge(self)
			charge_core.position = Vector3.UP*.52
			charge_core.scale = Vector3.ONE*1.45
			charge_id = charge_core.get_instance_id()
			audio.sound("charge",global_position,"boss_charge")
		STOMP:
			radius = 3.45
			zone(position,radius)
			audio.sound("hiss",global_position,"boss_ignite")
		TESLA:
			audio.sound("tesla",global_position,"voltage")
			field("arc",4+stage())
		MINES:
			audio.sound("mine",global_position,"fuse")
			field("mine",2+stage())
	if stage()==3 and skill in [TESLA,SKY] and steps%2==0:
		field("mine",2)
		game.presentation.cue("meltdown")
	display(skill)

func beam_effect():
	if not preload("res://scripts/environment/reactor_flux.gd").beam(self):
		preload("res://scripts/enemies/plasma52.gd").fire(self)
	audio.sound("cannon",global_position,"boss_impact")

func stomp_wave():
	FX.land(self)
	audio.sound("impact",global_position,"boss_impact")
	if gap().length()<=radius and laser_length(gap().normalized(),gap().length())>=gap().length()-.01:
		harm()
	if preload("res://scripts/environment/reactor_flux.gd").emp(self):
		return
	var wave = MeshInstance3D.new()
	var ring = TorusMesh.new()
	ring.inner_radius = .93
	ring.outer_radius = 1.
	ring.material = game.get_parent().amber
	wave.mesh = ring
	wave.position = position*Vector3(1,0,1)+Vector3.UP*.11
	game.add_child(wave)
	var tw = wave.create_tween()
	tw.tween_property(wave,"scale",Vector3(radius,1,radius),.31)
	tw.tween_callback(wave.queue_free)

func try_kick():
	if kick_left>0:
		return
	for bomb in game.placed_bombs:
		var d = bomb.position-position
		d.y = 0
		if d.length()>1.62 or d.length()<.12:
			continue
		var axis = Vector3(signf(d.x),0,0) if absf(d.x)>absf(d.z) else Vector3(0,0,signf(d.z))
		game.Grid.refresh(game.lanes,get_tree())
		if game.motion.start(bomb,axis):
			kick_left = 4.
			kicks += 1
			visual_model.hit = .1
			return

func advance_guard(delta):
	recharge -= delta
	if recharge<=0 and not (attack==RAIL or (mode=="rest" and recent==RAIL)):
		shield_left = 2.45
		recharge = 15.-stage()
		barrier.show()
		Flux.aura(self)
		history.append(SHIELD)
		audio.sound("shield",global_position,"boss_ignite")
		display(attack)
	if shield_left>0:
		shield_left = maxf(0,shield_left-delta)
		barrier.material_override.albedo_color = Color(energy(),.28)
		barrier.scale.y = 1.35+.09*sin(shield_left*16)
		if shield_left==0:
			barrier.hide()
			display(attack)

func march(delta):
	if stride_goal==Vector3.INF or position.distance_to(stride_goal)<.06 or is_on_wall():
		refresh_obstacles()
		var start = game.motion.cell(position)
		var path = grid.get_id_path(start,game.motion.cell(target.position),true)
		if path.size()<2:
			return
		stride_goal = game.get_parent().world(path[1])+Vector3.UP*.55
	var speed_limit = 2.18+.28*stage()+heat*.34
	velocity = (stride_goal-position).limit_length(speed_limit*delta)/delta
	move_and_slide()

func _physics_process(delta:float) -> void:
	if game.game_over or armor<=0:
		return
	if stage()==3:
		heat = minf(1.,heat+delta/35.)
	if is_instance_valid(projectile):
		advance_orb(delta)
	if stage()>=2:
		alarm -= delta
		if alarm<=0:
			alarm = 2.8-heat*1.6
			var joint = visual_model.leg_axis(joint_index)*.88+Vector3.UP*.16
			joint_index = (joint_index+1)%6
			Cargo.sparks(self,joint)
			Flux.fault(self,joint)
			if stage()==3:
				Flux.smoke(self,global_position+Vector3.UP*.48,visual_model.reduced)
				audio.sound("alarm",global_position,"meltdown")
	for key in reloads:
		reloads[key] -= delta
	kick_left -= delta
	advance_guard(delta)
	try_kick()
	timer -= delta
	if mode=="warning":
		if attack==STOMP:
			visual_model.stomp = sin(PI*clampf(timer/1.05,0.,1.))
		if mark:
			mark.material_override.set_shader_parameter("pulse",absf(sin(timer*13)))
		if timer<=0:
			unmark()
			if attack==SKY:
				audio.stop_charge()
			elif attack==PLASMA:
				audio.stop_charge()
				fire_laser()
			elif attack==RAIL:
				audio.stop_charge()
				fire_rail()
			elif attack==ORB:
				launch_orb()
			elif attack==STOMP:
				stomp_wave()
			mode = "rest"
			timer = 1.65 if attack==RAIL else .77
			attack = ""
			display("")
		return
	if mode=="rest":
		if timer>0:
			return
		mode = "hunt"
		timer = 1.45-.29*stage()-heat*.24
	if timer<=0:
		var skill = pick_attack()
		if skill!="":
			arm(skill)
			return
	march(delta)

func shot_length():
	var crates = {}
	var length = laser_length(aim,INF,crates)
	for distance in crates.values():
		length = minf(length,distance)
	return length

func discharge(point,axis):
	Flux.impact(game,point,-axis,visual_model.reduced)
	Cargo.sparks(game,game.to_local(point))
	audio.sound("impact",point,"boss_impact")

func fire_rail():
	span = minf(span,shot_length())
	var point = global_position+aim*span
	audio.sound("rail",global_position,"boss_cannon")
	Flux.rail(self,point)
	discharge(point,aim)
	if in_beam(target.position):
		harm()

func launch_orb():
	orb_query.shape = SphereShape3D.new()
	orb_query.shape.radius = .3
	orb_query.collision_mask = 1
	orb_query.exclude = [get_rid(),target.get_rid()]
	projectile = Node3D.new()
	game.add_child(projectile)
	projectile.global_position = global_position
	travel = aim*(7. if stage()==2 else 9.)
	Flux.orb(projectile,visual_model.reduced,stage(),aim)
	audio.sound("orb",global_position,"shot")

func advance_orb(delta):
	var query = orb_query
	query.transform = projectile.global_transform
	query.motion = travel*delta
	var fraction = get_world_3d().direct_space_state.cast_motion(query)[0]
	var origin = projectile.global_position
	var endpoint = origin+query.motion*fraction
	var center = target.global_position
	center.y = origin.y
	var nearest = Geometry3D.get_closest_point_to_segment(center,origin,endpoint)
	var struck = nearest.distance_to(center)<=.59 and (center-origin).dot(travel)>=0.
	projectile.global_position = nearest if struck else endpoint
	if struck or fraction<1. or not grid.region.has_point(game.motion.cell(projectile.position)):
		discharge(projectile.global_position,travel.normalized())
		projectile.queue_free()
		projectile = null
		if struck:
			harm()
