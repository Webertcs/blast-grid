extends CharacterBody3D
const Telegraph = preload("res://scripts/phantom/telegraph.gd")
const FX = preload("res://scripts/environment/vault_fx.gd")
const Flux = preload("res://scripts/environment/reactor_flux.gd")
const MODELS = [null,preload("res://assets/phantom/recon_drone.glb"),preload("res://assets/phantom/shield_guard.glb"),preload("res://assets/phantom/phantom_elite.glb"),preload("res://assets/phantom/phantom_prime.glb")]
const Drive = preload("res://scripts/phantom/overdrive.gd")
const MOVES = Drive.MOVES + ["PHANTOM CLOAK","REINFORCEMENT","CORE OVERLOAD","BOMB KICK"]
var drive
@onready var g = get_parent()
@onready var map = g.arena
@onready var audio = g.audio
var kind = 0
var armed = false
var payload
var sensors
var braking = 0.
var trail_at = 0.
var armor = 1
var at
var goal = Vector3i.MAX
var body
var attack = ""
var until = 0.
var stunned = 0.
var hidden_until = 0.
var chamber_source = null
var open_until = 0.
var alert = 0.
var next = 0.
var clock = 0.
var step = 0.
var cycle = 0
var calls = 0
var aim = Vector3.ZERO
var warning
var chasing = false
var tactics = {"kicking":null,"path":[]}
var charge = 0.
var pushing = false
var scan
var surfaces = []
var marker
var stage = 1
var arm_light
var last_kick = -10.
var arms = []
var skin = preload("res://scripts/phantom/cloak.gdshader")

var hp = ProgressBar.new()
var caption = Label.new()
var stride = ShaderMaterial.new()
var jets = []
var core
var flash = 0.
var player

func scan_field():
	var panel = MeshInstance3D.new()
	panel.mesh = PlaneMesh.new()
	panel.material_override = ShaderMaterial.new()
	panel.material_override.shader = preload("res://scripts/phantom/field.gdshader")
	add_child(panel)
	return panel

func glow(p,size,mat):
	var lamp = MeshInstance3D.new()
	lamp.mesh = SphereMesh.new()
	lamp.position = p
	lamp.scale = size
	lamp.material_override = mat
	body.add_child(lamp)
	return lamp

const RADII = [.58,.48,.68,.68,.92]
var stalled = 0.
var alarm_at = 0.
var dash_direction = Vector3.ZERO
var dash_left = 0.
var facing = Vector3.ZERO

func _ready():
	collision_layer = 128
	collision_mask = 64 | 128
	motion_mode = MOTION_MODE_FLOATING
	var collider = CollisionShape3D.new()
	collider.name = "BodyContact"
	var hull = CylinderShape3D.new()
	hull.radius = RADII[kind]
	hull.height = [1.04,.68,1.98,1.22,2.72][kind]
	collider.position.y = 1.62 if kind==1 else hull.height*.5
	collider.shape = hull
	add_child(collider)
	armor = [2,1,2,4,50][kind]
	next = randf_range(1.6,3.5)
	if kind==0:
		body = preload("res://scripts/enemies/meshy_rig.gd").new(true)
		add_child(body)
		body.position.y = .58
		body.finish.set_shader_parameter("energy",Color("#ff9d23"))
		body.finish.set_shader_parameter("lift",.72)
	else:
		body = MODELS[kind].instantiate()
		add_child(body)
		var players = body.find_children("*","AnimationPlayer",true,false)
		if players and players[0].get_animation_list().size():
			var key = players[0].get_animation_list()[0]
			players[0].get_animation(key).loop_mode = Animation.LOOP_LINEAR
			players[0].play(key)
			player = players[0]
	surfaces = body.find_children("*","MeshInstance3D",true,false)
	if kind==2:
		body.scale *= 1.08
		body.rotation.x = .042
	if kind==1:
		scan = scan_field()
		if armed:
			payload = glow(Vector3(0,-.19,.22),Vector3(.34,.21,.34),map.amber)
		for s in [-1,1]:
			jets.append(glow(Vector3(.54*s,.04,0),Vector3(.13,.28,.13),map.amber))
	if kind==3:
		body.scale *= Vector3(1.08,1.2,1.08)
		sensors = map.amber.duplicate()
		for side in [-1,1]:
			glow(Vector3(side*.14,.63,.735),Vector3(.102,.075,.1),sensors)
		var source = surfaces[0].get_active_material(0)
		stride.shader = preload("res://scripts/phantom/stride.gdshader")
		stride.set_shader_parameter("paint",source.albedo_texture)
		stride.set_shader_parameter("detail",source.normal_texture)
		surfaces[0].material_override = stride
	if kind==4:
		drive = Drive.new()
		add_child(drive)
		body.scale *= Vector3(.93,1.27,.94)
		core = glow(Vector3(0,1.4,.58),Vector3(.32,.32,.2),map.amber.duplicate())
		var layer = CanvasLayer.new()
		layer.layer = 12
		add_child(layer)
		var panel = VBoxContainer.new()
		layer.add_child(panel)
		panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		panel.offset_left = -195
		panel.offset_right = 195
		panel.offset_top = -68
		panel.offset_bottom = -10
		panel.add_child(caption)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.add_theme_font_size_override("font_size",12)
		caption.add_theme_constant_override("outline_size",4)
		hp.max_value = 50
		hp.show_percentage = false
		hp.custom_minimum_size.y = 10
		hp.add_theme_stylebox_override("fill",StyleBoxFlat.new())
		panel.add_child(hp)
		update_bar()
		var rigs = body.find_children("*","Skeleton3D",true,false)
		if rigs:
			drive.bind_weapons(rigs[0])
			for name_ in ["ArmL","ArmR"]:
				var socket = BoneAttachment3D.new()
				rigs[0].add_child(socket)
				socket.bone_name = name_
				arms.append(socket)
		arm_light = OmniLight3D.new()
		add_child(arm_light)
		arm_light.position = Vector3(0,1.6,1.)
		arm_light.omni_range = 3.
		arm_light.light_color = Color.CYAN
		if g.presentation.clips.has("blast"):
			g.presentation.clips["prime_step"] = g.presentation.synth_effect(.34,125.,32.,.34)
			g.presentation.clips["prime_arc"] = g.presentation.synth_effect(.69,1380.,48.,.31)

func _exit_tree():
	if kind!=4:
		hp.free()
		caption.free()
	for node in [scan,warning]:
		if is_instance_valid(node):
			node.queue_free()

func update_bar():
	hp.value = armor
	caption.text = "PHANTOM PRIME X-07    /    %02d  /  50" % maxi(armor,0)
	hp.get_theme_stylebox("fill").bg_color = [Color.SKY_BLUE,Color.ORANGE,Color.TOMATO][stage-1]

func hit(value,_origin):
	flash = 1.
	if kind==4 and open_until>clock:
		value*=2
	armor-=value
	if kind==4:
		if armor<=15 and stage<3 and armor>0:
			drive.pending_drive = true
		stage = 3 if armor<=15 else 2 if armor<=35 else 1
		update_bar()
		arm_light.light_color = [Color.CYAN,Color.ORANGE,Color.RED][stage-1]
		Flux.bolt(g,position+Vector3.UP,position+Vector3(1,2,0),map.reduced)
	if armor<=0:
		g.killed(self)
	elif kind==0:
		body.hit = .22

func cloak(value):
	if chamber_source and not value:
		return
	for mesh in surfaces:
		if value:
			var mat = ShaderMaterial.new()
			mat.shader = skin
			mesh.material_override = mat
		else:
			mesh.material_override = body.finish if kind==0 else stride if kind==3 else null

func interrupt():
	if drive:
		drive.clear()
		drive.combo.clear()
	stunned = clock+1.5
	hidden_until = 0.
	charge = 0.
	attack = ""
	cloak(false)
	if warning:
		warning.queue_free()
		warning = null
	if kind==4:
		return
	var diff = position-g.ash.position
	var dir = Vector3i(signi(roundi(diff.x)),0,0) if abs(diff.x)>abs(diff.z) else Vector3i(0,0,signi(roundi(diff.z)))
	var end = at
	for i in 2:
		var n = map.link(end,dir)
		if g.blocked(n) or n in g.reserved:
			break
		end = n
	goal = end
	pushing = true

func prepare(name_,duration,radius):
	attack = name_
	if drive:
		g.tactical_hud.notice(name_,duration)
		if name_=="CORE OVERLOAD":
			radius = 5.5
	if kind==2:
		g.tactical_hud.notice("HEAVY GUARD   /   IMPACT",duration)
	if name_=="CHARGE":
		g.tactical_hud.notice("ELITE   /   CHARGE",.7)
	until = clock+duration
	aim = g.ash.position
	if name_=="CHARGE":
		var lead = g.ash.velocity * .22
		lead.y = 0.
		lead = lead.limit_length(1.1)
		if g.clear_ray(position,aim+lead):
			aim += lead
		dash_direction = (aim-position).normalized()
		dash_left = minf(position.distance_to(aim)+.85,7.)
		# Stop the advertised path at terrain, including the extra braking distance.
		var sample = .12
		while sample<=dash_left+.12:
			if not g.clear_ray(position,position+dash_direction*minf(sample,dash_left)):
				dash_left = maxf(0.,sample-.12)
				break
			sample+=.12
	var face = aim-position
	facing = Vector3(face.x,0,face.z).normalized()
	if face.length()>.12:
		rotation.y = atan2(face.x,face.z)
	hidden_until = 0.
	cloak(false)
	if name_=="CHARGE":
		warning = Telegraph.charge_warning(self)
		return
	if name_=="DROP":
		warning = FX.mark(g,aim,g.pressure.BLAST_RADIUS,Color("#ff883c"))
	elif name_=="IMPACT":
		warning = Telegraph.floor_mark(g,position,1,radius,Color("#ff8042"),rotation.y)
	elif name_=="CORE OVERLOAD":
		warning = FX.mark(g,position,radius,Color("#ff6127"))
	else:
		# The attack controller paints each damaging tile at its actual location.
		warning = FX.mark(g,position,.8,Color("#5bdcff"))
	audio.sound("charge" if kind==4 else "servo",position,"boss_charge")

func kick_path(windup):
	for dir in map.DIR:
		var c = map.link(at,dir)
		if c not in g.bombs or g.bombs[c][1]<=clock+windup:
			continue
		var dest = map.link(c,dir)
		if not g.blocked(dest) and dest!=g.here and not dest in g.reserved:
			return [c,dest]
	return []

func execute():
	warning.queue_free()
	warning = null
	var range_hit = melee_range()
	match attack:
		"DROP":
			g.pressure.drop(aim)
			armed = false
			if payload:
				payload.hide()
		"PHANTOM CLOAK":
			hidden_until = clock+2.7
			cloak(true)
		Drive.FIRE,Drive.STORM,Drive.PLASMA,Drive.QUAKE,Drive.DRIVE:
			drive.launch(attack)
		"REINFORCEMENT":
			if calls<2:
				calls+=1
				for c in [Vector3i(-7,5,-4),Vector3i(7,5,-4)]:
					g.spawn(0,c)
		"BOMB KICK":
			var path = kick_path(0.)
			if path:
				g.bombs[path[1]] = g.bombs[path[0]]
				g.bombs.erase(path[0])
				g.bombs[path[1]][0].position = map.world(path[1])
		"CHARGE":
			charge = clock+.84
			goal = Vector3i.MAX
		_:
			if kind==4:
				range_hit = 5.5
				if attack=="CORE OVERLOAD":
					drive.last_cooling = clock
					open_until = clock+Drive.COOLING[stage]
					g.tactical_hud.notice("COOLING   /   CORE EXPOSED",Drive.COOLING[stage])
				g.presentation.cue("prime_arc")
				g.presentation.shake_camera(.19,.32)
				for i in (4 if map.reduced else 12):
					Flux.bolt(g,position+Vector3.UP,position+Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*5.,map.reduced)
			var diff = g.ash.position-position
			var in_arc = kind==4 or facing.dot(Vector3(diff.x,0,diff.z).normalized())>.32
			if in_arc and diff.length()<=range_hit and g.clear_ray(position,g.ash.position):
				g.damage()
			if kind==2:
				g.presentation.shake_camera(.075,.14)
				var strike = body.create_tween()
				strike.tween_property(body,"rotation:x",.29,.065)
				strike.tween_property(body,"rotation:x",.042,.22)
			audio.sound("impact",position,"blast")
	attack = ""
	next = maxf(open_until,clock+(Drive.RECOVERY[stage] if kind==4 else 1.68))

func melee_range():
	return [1.54,1.58,1.84,1.68,5.5][kind]

func stop_dash(collision):
	charge = 0.
	braking = clock+.28
	Telegraph.brake(self,collision)

func dash(dt):
	# Sweep toward the telegraphed point. No steering or proximity damage.
	var delta = dash_direction*minf(dt*9.8,dash_left)
	var dest = position+delta
	var n = g.next_cell(at,dest)
	if (n!=at and g.blocked(n)) or not g.clear_ray(position,dest):
		stop_dash(true)
		return
	if clock>=trail_at:
		trail_at = clock+(.13 if map.reduced else .055)
		var rear = position+Vector3.UP*.46-global_basis.z*.53
		for side in [-1,1]:
			var p = rear+global_basis.x*side*.36
			Flux.streak(g,p,p-dash_direction*.78,Color(2.,.86,.22),.105)
	var contact = move_and_collide(delta)
	at = map.cell(position)
	dash_left -= delta.length()
	if contact or dash_left<=.001:
		stop_dash(contact!=null)
		if contact and contact.get_collider()==g.ash and g.clear_ray(position,g.ash.position):
			g.damage()

func tick(dt):
	clock = g.gameplay_clock
	var distance = position.distance_to(g.ash.position)
	flash = maxf(0.,flash-dt*4.)
	var moving = (goal!=Vector3i.MAX or charge>clock) and stunned<=clock
	if player:
		player.speed_scale = (1.12 if kind==2 else .78) if moving else 0.
	if kind==3:
		var windup = clampf(1.-(until-clock)/.76,0.,1.) if attack=="CHARGE" else 0.
		var brake = clampf((braking-clock)/.28,0.,1.)
		body.rotation.x = .17*windup-.15*brake
		body.position.y = .025*windup
		sensors.emission_energy_multiplier = 1.+windup*6.+(3. if charge>clock else 0.)
		stride.set_shader_parameter("stride",sin(clock*14.) if moving and windup==0. else 0.)
		stride.set_shader_parameter("charge",windup)
		if windup>0. and warning:
			warning.material_override.set_shader_parameter("progress",windup)
	if kind==4:
		body.rotation.z = flash*.095+(.029*sin(clock*8.) if moving else 0.)
		body.position.y = .048*absf(sin(clock*4.)) if moving else 0.
		core.visible = hidden_until<=clock
		core.material_override.emission_energy_multiplier = 4. if attack!="" or open_until>clock else 1.6+.6*sin(clock*4.)
	if kind==1:
		body.position.y = 1.55+.17*sin(clock*4.)
		scan.position = Vector3(0,.065,1.+.44*sin(clock*2.))
		body.rotation.x = lerpf(body.rotation.x,.16 if moving else 0.,minf(1.,dt*6.))
		body.rotation.z = .068*sin(clock*3.)
		for jet in jets:
			jet.scale.y = .26+.09*sin(clock*39.)
	if stunned>clock:
		if pushing:
			move(dt,16.)
		return
	if kind==3 and braking>clock:
		return
	if kind==3 and charge>clock:
		dash(dt)
		return
	if hidden_until>0 and clock>=hidden_until:
		hidden_until = 0.
		cloak(false)
	if drive and drive.advance():
		return
	if attack!="":
		if clock>=until:
			execute()
		return
	if kind==4:
		if drive.manual:
			drive.prepare_combo()
			return
		if clock-last_kick>3.2 and kick_path(.62):
			last_kick = clock
			prepare("BOMB KICK",.59,2.4)
			return
		if drive.prepare_combo():
			return
		if drive.pending_drive and g.clear_ray(position,g.ash.position):
			prepare(Drive.DRIVE,.94,1.65)
			return
		arm_light.light_energy = 2.+sin(clock*stage*5.)
		if moving and clock>step:
			step = clock+.72
			g.presentation.cue("prime_step")
			if distance<8.:
				g.presentation.shake_camera(.04,.14)
		if not drive.combo and next<=clock and distance<16. and g.clear_ray(position,g.ash.position):
			var ability = drive.choose()
			prepare(ability,1.38-stage*.16,1.45)
			return
	if kind==1 and distance<8. and g.clear_ray(position,g.ash.position) and clock>alarm_at:
		alarm_at = clock+5.
		audio.sound("alarm",position,"robot")
		for other in g.enemies:
			if position.distance_to(other.position)<11.:
				other.alert = clock+5.
	if kind==0 and distance>4. and distance<10. and clock>next and hidden_until==0. and not chamber_source:
		hidden_until = clock+2.
		next = clock+3.
		cloak(true)
		audio.sound("hiss",position,"robot")
	if kind==0 and hidden_until>clock and distance<2.:
		next = clock
	var trigger = 6. if kind==3 else melee_range()
	if armed and clock>=next and clock>=g.next_strike and distance>2. and distance<10. and g.pressure.can_drop() and g.clear_ray(position,g.ash.position):
		g.next_strike = clock+.85
		prepare("DROP",.72,1.55)
		return
	if kind<4 and clock>=next and clock>=g.next_strike and distance<=trigger and g.clear_ray(position,g.ash.position):
		g.next_strike = clock+.42
		for ally in g.enemies:
			if ally!=self and ally.position.distance_to(position)<9.:
				ally.alert = clock+3.
		prepare("CHARGE" if kind==3 else "IMPACT",.76 if kind==3 else .58,1.04 if kind==3 else trigger)
		return
	chasing = distance<17. or alert>clock or kind==4 or g.enemies.size()<=4
	if kind<4 and goal==g.retreat and goal!=Vector3i.MAX and at!=goal:
		goal = at
	if goal==Vector3i.MAX:
		var best = g.paths.get(at,at)
		if best==at and at==g.here:
			var gap = g.ash.position-position
			if gap.length()>.01:
				rotation.y = atan2(gap.x,gap.z)
			if distance>RADII[kind]+.4:
				move_and_collide(gap.limit_length(dt*2.8))
			return
		if not chasing or (kind<4 and best==g.retreat) or g.blocked(best) or best in g.reserved or stalled>.34:
			var options = []
			for d in map.DIR:
				var n = map.link(at,d)
				if (kind==4 or n!=g.retreat) and not g.blocked(n) and not n in g.reserved and not n in g.hazard and (stalled<=.34 or n!=best):
					options.append(n)
			if options.is_empty():
				stalled = 0.
				return
			if chasing:
				var predicted = g.ash.position+g.ash.velocity.limit_length(6.)*.32
				options.sort_custom(func(u,v): return map.world(u).distance_squared_to(predicted)<map.world(v).distance_squared_to(predicted))
				best = options.front()
			else:
				best = options.pick_random()
			stalled = 0.
		goal = best
		g.reserved[goal] = self
	var speed = [2.95,3.35,2.12,3.4,2.+stage*.28][kind]
	if kind==4 and (distance>13. or at.y!=g.here.y):
		speed *= 1.38
	move(dt,speed*(1.2 if alert>clock else 1.))

func move(dt,speed):
	if goal==Vector3i.MAX:
		return
	if g.blocked(goal) and goal!=at:
		goal = at
	var p = map.world(goal)
	if kind==3:
		body.rotation.x = .05*sin(clock*15.)
		body.position.y = .06*absf(sin(clock*15.))
	var dir = p-position
	if dir.length()>.05 and not pushing:
		rotation.y = lerp_angle(rotation.y,atan2(dir.x,dir.z),minf(1.,dt*10.))
	var contact = move_and_collide(dir.limit_length(speed*dt))
	if contact:
		if pushing:
			pushing = false
		if contact.get_collider()!=g.ash:
			stalled += dt
		else:
			stalled = 0.
		goal = Vector3i.MAX
	else:
		stalled = 0.
	at = map.cell(position)
	if not contact and position.is_equal_approx(p):
		at = goal
		goal = Vector3i.MAX
		pushing = false
