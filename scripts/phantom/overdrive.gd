extends Node3D

const Flux = preload("res://scripts/environment/reactor_flux.gd")
const FX = preload("res://scripts/environment/vault_fx.gd")
const Flame = preload("res://scripts/components/blast_flame.gd")
const FIRE = "HELLFIRE SWEEP"
const STORM = "TESLA STORM"
const PLASMA = "DUAL PLASMA BARRAGE"
const QUAKE = "TITAN EARTHQUAKE"
const DRIVE = "REACTOR OVERDRIVE"
const MOVES = [FIRE,STORM,PLASMA,QUAKE,DRIVE]
# Applied after the imported walk animation, without modifying its tracks.
class WeaponPose extends SkeletonModifier3D:
	var pitch = 0.
	func _process_modification():
		if is_zero_approx(pitch):
			return
		var rig = get_skeleton()
		for bone in ["ArmL","ArmR"]:
			var index = rig.find_bone(bone)
			if index>=0:
				var rotation_offset = Quaternion(Vector3.RIGHT,pitch)
				rig.set_bone_pose_rotation(index,rotation_offset*rig.get_bone_pose_rotation(index))

var pose
var motion
var boss
var g
var map
var events = []
var burns = {}
var shots = []
var busy_until = 0.
var pending_drive = false
var sequence = ""
var heat_at = 0.
var manual = false
var sweeps = 0
var rotation_stage = 0
var previous_ranged = ""
var last_cooling = -100.
const RECOVERY = [0.,1.65,1.06,.72]
const COOLING = [0.,2.,1.75,1.45]

func _ready():
	boss = get_parent()
	g = boss.g
	map = boss.map
	top_level = true
	global_transform = Transform3D.IDENTITY

func schedule(delay,action):
	events.append([g.gameplay_clock+delay,action])

func bind_weapons(rig):
	pose = WeaponPose.new()
	rig.add_child(pose)

func animate_strike(angle,windup,impact):
	if motion and motion.is_valid():
		motion.kill()
	motion = create_tween()
	motion.tween_property(boss.body,"rotation:x",angle,windup)
	if pose:
		motion.parallel().tween_property(pose,"pitch",-1.15 if impact else -.48,windup)
	if impact:
		motion.tween_property(boss.body,"rotation:x",.57,.16)
		if pose:
			motion.parallel().tween_property(pose,"pitch",.28,.16)
	motion.tween_property(boss.body,"rotation:x",0.,.42 if impact else .21)
	if pose:
		motion.parallel().tween_property(pose,"pitch",0.,.38)

func clear():
	if motion and motion.is_valid():
		motion.kill()
	if pose:
		pose.pitch = 0.
	events.clear()
	burns.clear()
	shots.clear()
	for node in get_children():
		node.queue_free()
	busy_until = 0.
	sequence = ""
	boss.body.rotation.x = 0.

func reachable(c):
	return c in map.cells and not g.blocked(c) and g.clear_ray(boss.position,map.world(c))

func paint(c,tint):
	return preload("res://scripts/phantom/telegraph.gd").floor_mark(self,map.world(c),2,map.S*.5,tint)

func sweep():
	var center = g.here
	# Alternate axes and reverse the pass on the next visit to each axis.
	var forward = [Vector3i.BACK,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.LEFT][sweeps%4]
	var side = Vector3i(forward.z,0,-forward.x)
	sweeps+=1
	var exits = []
	for step in [-side,side,-forward,forward]:
		var n = map.link(center,step)
		if not g.terrain_blocked(n) and n not in g.hazard and n not in g.reserved:
			exits.append(step)
	if exits.is_empty():
		return
	var escape = exits.front()
	if escape==forward or escape==-forward:
		# Rotate the curtain to keep a continuous lane through a narrow passage.
		var temp = forward
		forward = side
		side = temp
	var gap = 1 if escape==side else -1
	for row in 7:
		for lane in range(-4,5):
			var c = center+forward*(row-3)+side*lane
			if lane==gap or c in g.drops or not reachable(c):
				continue
			schedule(.18*row,prime_fire.bind(c))
	busy_until = g.gameplay_clock+2.76

func prime_fire(c):
	if reachable(c):
		var mark = paint(c,Color("#ff9d35"))
		schedule(.82,ignite.bind(c,mark))

func ignite(c,mark):
	mark.queue_free()
	if not reachable(c) or c in g.drops:
		return
	if burns.is_empty():
		g.audio.sound("overload",map.world(c),"blast")
	burns[c] = g.gameplay_clock+.82
	flame(c)
	schedule(.36,flame.bind(c))

func flame(c):
	Flame.create(self,map.world(c)+Vector3.UP*.43,Vector3(2.25,1.65,2.25),map.reduced)


func storm():
	var targets = []
	var center = g.here
	for offset in [Vector3i.ZERO,Vector3i.LEFT,Vector3i.BACK,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i(2,0,0),Vector3i(-2,0,0)]:
		var c = center+offset
		if reachable(c):
			schedule(.38*targets.size(),energize.bind(c))
			targets.append(c)
			if targets.size()>=3+boss.stage:
				break
	busy_until = g.gameplay_clock+1.35+.38*targets.size()

func energize(c):
	var mark = paint(c,Color("#51eaff"))
	var p = map.world(c)+Vector3.UP*.18
	Flux.bolt(self,p-Vector3.RIGHT*.8,p+Vector3.RIGHT*.8,map.reduced,true)
	schedule(.86,discharge.bind(c,mark))

func discharge(c,mark):
	mark.queue_free()
	if not reachable(c):
		return
	var p = map.world(c)+Vector3.UP*.1
	var high = p+Vector3.UP*5.
	Flux.bolt(self,high,p,map.reduced)
	# A broken, bright channel remains visible with the optional presets off.
	var previous = high
	for i in range(1,8):
		var point = high.lerp(p,i/7.)
		if i<7:
			point += Vector3(.29*sin(i*7.9),0,.22*cos(i*4.3))
		Flux.streak(self,previous,point,Color(1.4,2.2,3.),.105)
		previous = point
	Flux.impact(self,p,Vector3.UP,map.reduced)
	FX.burst(g,p)
	g.audio.sound("tesla",p,"prime_arc")
	if g.here==c:
		g.damage()


func barrage():
	for volley in 1+boss.stage:
		schedule(.67*volley,fire_pair)
	busy_until = g.gameplay_clock+.67*boss.stage+1.15

func fire_pair():
	var lead = (g.ash.velocity*Vector3(1,0,1)*.36).limit_length(map.S)
	var target = g.ash.position+lead
	if not g.clear_ray(boss.position,target):
		target = g.ash.position
	if not g.clear_ray(boss.position,target):
		return
	var facing = (target-boss.position)*Vector3(1,0,1)
	if facing.length()>.1:
		boss.rotation.y = atan2(facing.x,facing.z)
	for i in 2:
		var side = boss.global_basis.x*(1 if i else -1)
		var start = boss.position+side*.8+Vector3.UP*1.45
		if boss.arms.size()==2:
			start = boss.arms[i].global_position
		var end = target+side*.53
		if not g.clear_ray(boss.position,end):
			end = target
		var ball = MeshInstance3D.new()
		ball.mesh = SphereMesh.new()
		ball.scale = Vector3.ONE*.48
		ball.material_override = map.material("70eaff",5.)
		add_child(ball)
		ball.position = start
		var mark = FX.mark(self,end,1.03,Color("#71dbff"))
		var flight = clampf(start.distance_to(end)/14.,.62,1.)
		shots.append({"ball":ball,"mark":mark,"from":start,"to":end,"origin":boss.position,"time":g.gameplay_clock,"flight":flight})
		Flux.impact(self,start,boss.global_basis.z,true)
	animate_strike(-.15,.08,false)
	g.audio.sound("cannon",boss.position,"boss_cannon")

func fly(now):
	for shot in shots.duplicate():
		var t = minf(1.,(now-shot.time)/shot.flight)
		var p = shot.origin.lerp(shot.to,t)
		var blocked = not g.clear_ray(shot.origin,p)
		if not blocked:
			shot.ball.position = shot.from.lerp(shot.to+Vector3.UP*.45,t)
		if not blocked and t<1.:
			continue
		var point = shot.ball.position
		Flux.impact(self,point,Vector3.UP,map.reduced)
		Flame.create(self,point,Vector3(1.25,1.15,1.25),map.reduced)
		FX.burst(g,point)
		if not map.reduced:
			var light = OmniLight3D.new()
			add_child(light)
			light.position = point
			light.light_color = Color.SKY_BLUE
			light.light_energy = 5.
			light.omni_range = 3.
			Flux.expire(light,.2)
		g.audio.sound("impact",point,"blast")
		if not blocked and g.ash.position.distance_to(shot.to)<=1.03 and g.clear_ray(shot.to,g.ash.position):
			g.damage()
		shot.ball.queue_free()
		shot.mark.queue_free()
		shots.erase(shot)


func quake():
	animate_strike(-.32,.38,true)
	schedule(.54,slam_floor)
	for wave in (2 if boss.stage>=2 else 1):
		for radius in range(1,4):
			schedule(wave*1.55+(radius-1)*.38,quake_band.bind(radius))
	busy_until = g.gameplay_clock+(3.45 if boss.stage>=2 else 1.95)

func slam_floor():
	g.presentation.shake_camera(.22,.35)
	g.audio.sound("impact",boss.position,"blast")
	FX.burst(g,boss.position)
	Flux.impact(self,boss.position,Vector3.UP,map.reduced)

func quake_band(radius):
	var band = []
	for x in range(-radius,radius+1):
		for z in range(-radius,radius+1):
			if roundi(Vector2(x,z).length())!=radius or (x==0 and z<0):
				continue
			var c = boss.at+Vector3i(x,0,z)
			if reachable(c):
				band.append([c,paint(c,Color("#ffc565"))])
	schedule(.67,break_floor.bind(band))

func break_floor(band):
	for pair in band:
		var c = pair[0]
		pair[1].queue_free()
		if not reachable(c):
			continue
		var p = map.world(c)+Vector3.UP*.15
		var ripple = FX.mark(self,p,.96,Color("#ffb455"))
		ripple.scale = Vector3.ONE*.32
		ripple.create_tween().tween_property(ripple,"scale",Vector3.ONE*1.3,.22)
		Flux.expire(ripple,.23)
		if not map.reduced or c==g.here:
			FX.burst(g,p)
		if c==g.here:
			g.damage()


var combo = []
var last_move = ""

func launch(move):
	sequence = move
	last_move = move
	match move:
		FIRE: sweep()
		STORM: storm()
		PLASMA: barrage()
		QUAKE: quake()
		DRIVE:
			pending_drive = false
			combo = [FIRE,STORM,PLASMA,"CORE OVERLOAD"]
			if boss.position.distance_to(g.ash.position)<=8. and boss.at.y==g.here.y:
				combo.insert(2,QUAKE)
			busy_until = g.gameplay_clock+.21
			g.audio.sound("overload",boss.position,"boss_charge")
			Flux.impact(self,boss.core.global_position,Vector3.UP,map.reduced)

func advance():
	var now = g.gameplay_clock
	if boss.stage==3 and boss.open_until<=now:
		boss.core.material_override.emission = Color("#ff5524")
		boss.core.material_override.emission_energy_multiplier = 4.+2.*sin(now*12.)
		if now>=heat_at and boss.hidden_until<=now:
			heat_at = now+(1.5 if map.reduced else .75)
			Flux.smoke(self,boss.core.global_position,map.reduced)
	elif boss.open_until>now:
		boss.core.material_override.emission = Color.CYAN
	for ev in events.duplicate():
		if ev[0]<=now:
			events.erase(ev)
			ev[1].call()
	for c in burns.keys():
		if burns[c]<=now:
			burns.erase(c)
		elif c==g.here:
			g.damage()
	fly(now)
	if busy_until>now or events or shots or burns:
		return true
	if sequence!="":
		sequence = ""
		boss.next = now+RECOVERY[boss.stage]
	if boss.open_until>now:
		return true
	return false

func prepare_combo():
	while combo:
		var move = combo.pop_front()
		if move==QUAKE and not close_target():
			continue
		if move==FIRE and not can_sweep():
			move = PLASMA if last_move!=PLASMA else STORM
		if move==last_move:
			continue
		if move=="CORE OVERLOAD" and not manual and g.gameplay_clock-last_cooling<14.:
			continue
		if not manual and move!="CORE OVERLOAD" and not g.clear_ray(boss.position,g.ash.position):
			combo.push_front(move)
			boss.next = g.gameplay_clock
			return false
		boss.prepare(move,.69 if move!="CORE OVERLOAD" else 1.48,1.35)
		return true
	return false

func close_target():
	return boss.at.y==g.here.y and boss.position.distance_to(g.ash.position)<=8.

func can_sweep():
	return g.here.y==boss.at.y and not g.here in map.ramps and reachable(g.here)

func choose():
	if rotation_stage!=boss.stage:
		boss.cycle = 0
		rotation_stage = boss.stage
	var moving = g.ash.velocity.length_squared()>5.
	var first = PLASMA if moving else STORM
	if first==previous_ranged:
		first = STORM if first==PLASMA else PLASMA
	var order = [first,FIRE,QUAKE,"PHANTOM CLOAK",first,"REINFORCEMENT","CORE OVERLOAD"]
	if boss.stage>=2:
		order = [FIRE,first,QUAKE,FIRE,first,"REINFORCEMENT",FIRE,"PHANTOM CLOAK","CORE OVERLOAD"]
	if boss.stage==3:
		order = [FIRE,first,QUAKE,first,DRIVE]
	for i in order.size():
		var candidate = order[boss.cycle%order.size()]
		boss.cycle+=1
		if candidate==FIRE and not can_sweep():
			continue
		if candidate==QUAKE and not close_target():
			continue
		if candidate=="CORE OVERLOAD" and (not close_target() or g.gameplay_clock-last_cooling<14.):
			continue
		if candidate==last_move or (candidate=="REINFORCEMENT" and boss.calls>=2):
			continue
		if candidate in [PLASMA,STORM]:
			previous_ranged = candidate
		last_move = candidate
		return candidate
	return STORM if last_move!=STORM else PLASMA
