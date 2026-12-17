extends "res://scripts/enemies/hunter.gd"

const MAX_ARMOR = 16
const STAGES = [10,5]
const INTERVAL = [1.95,1.5,1.1]
const SPEEDS = [1.42,1.65,1.86]
const RECOVERY = [1.25,1.4,1.95]
const WINDUP = 1.15
const RADIUS = 2.65
const PULSE_RADIUS = 4.3
const TITLES = ["HEAVY ASSAULT","TACTICAL OFFENSIVE","OVERDRIVE"]
var armor := MAX_ARMOR
var hits := {}
var core := StandardMaterial3D.new()
var hp := ProgressBar.new()
var caption := Label.new()
var attack := ""
var marker_fx: MeshInstance3D
var cooldown := 2.3
var recovery := 0.0
var warning := 0.0
var travel := 0.0
var aim := Vector3.ZERO
var cycle := 1
var status := ""
var overload: MultiMeshInstance3D
var stripes
var rifle = preload("res://scripts/enemies/juggernaut_rifle.gd").new()
var pulse_delay := 0.0
var kick_followthrough := 0.0

func create_robot() -> void:
	visual_model = preload("res://scripts/enemies/meshy_rig.gd").new(false)
	add_child(visual_model)
	stripes = preload("res://scripts/environment/perimeter.gd").new(true)

func customize_hunter() -> void:
	pass

func _ready():
	super._ready()
	add_child(rifle)
	remove_from_group("hunters")
	add_to_group("juggernaut")
	add_to_group("titans")
	set_meta("callsign","JUGGERNAUT")
	set_meta("reward",4000)
	for c in get_children():
		if c is CollisionShape3D:
			c.shape.radius = 0.54
	chasing = true
	var layer = CanvasLayer.new()
	layer.layer = 12
	add_child(layer)
	var panel = VBoxContainer.new()
	layer.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	panel.offset_left = -147
	panel.offset_right = 147
	panel.offset_top = -66
	panel.offset_bottom = -12
	panel.add_child(caption)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size",12)
	caption.add_theme_constant_override("outline_size",5)
	hp.max_value = MAX_ARMOR
	hp.show_percentage = false
	hp.custom_minimum_size.y = 10
	var fill = StyleBoxFlat.new()
	fill.bg_color = Color("#FF813C")
	hp.add_theme_stylebox_override("fill",fill)
	panel.add_child(hp)
	display("")
	visual_model.position.y = 4
	create_tween().tween_property(visual_model,"position:y",0,0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func stage():
	return 3 if armor<=STAGES[1] else (2 if armor<=STAGES[0] else 1)

func display(message):
	status = message
	hp.value = armor
	caption.text = "JUGGERNAUT X-02   /   STAGE %d   /   %d/16\n%s" % [stage(),armor,message if message else TITLES[stage()-1]]
	core.albedo_color = Color.CYAN if message=="OVERHEATED" else [Color.GOLD,Color.ORANGE_RED,Color.RED][stage()-1]
	core.emission = core.albedo_color
	core.emission_energy_multiplier = [.65,1.45,2.1][stage()-1]
	if stage()==3 and not get_parent().presentation.low_fx:
		if not is_instance_valid(overload):
			overload = preload("res://scripts/components/cargo_fx.gd").sparks(visual_model,Vector3(.13,1.06,.125),true)
		overload.visible = message!="OVERHEATED"

func receive_blast(id):
	if hits.has(id):
		return false
	hits[id] = true
	var old = stage()
	armor = maxi(0,armor-(2 if recovery>0 and stage()==3 else 1))
	marker.highlight(Color.WHITE,0.32,3)
	if old!=stage():
		if stage()==3:
			get_parent().pack.summon(get_parent(),get_parent().reinforcement_count)
			get_parent().record("OVERDRIVE")
		get_parent().presentation.cue("overdrive" if stage()==3 else "boss_stage")
	else:
		get_parent().presentation.cue("boss_hit")
	visual_model.hit = .22
	display(status)
	if armor==0:
		visual_model.destroyed()
	return armor==0

func _physics_process(delta):
	pulse_delay = maxf(0,pulse_delay-delta)
	if rifle.tick(delta):
		return
	if kick_followthrough>0:
		kick_followthrough -= delta
		return
	if warning>0:
		warning = maxf(0,warning-delta)
		marker_fx.material_override.albedo_color.a = 0.45+0.3*absf(sin(warning*10))
		if warning==0:
			execute()
		return
	if travel>0:
		var step = minf(travel,delta*8)
		var hit = move_and_collide(aim*step)
		travel -= step
		if hit and hit.get_collider()==target:
			get_parent().receive_damage()
		if hit or travel<=0:
			rest()
		return
	if recovery>0:
		if recovery<.46:
			tactics.observe(self,delta)
		recovery = maxf(0,recovery-delta)
		if recovery==0:
			display("")
		return
	cooldown -= delta
	if status=="BOMB KICK" and not is_instance_valid(tactics.kicking):
		display("")
	if tactics.tick(self,delta):
		return
	var gap = target.position-position
	gap.y = 0
	if cooldown<=0:
		if select_attack(gap):
			return
		cooldown = .17
	var speed = SPEEDS[stage()-1]
	blocked_left -= delta
	if recover_motion(delta,speed):
		return
	if waypoint==Vector3.INF or position.distance_to(waypoint)<0.07:
		waypoint = Vector3.INF
		choose_waypoint()
	if waypoint==Vector3.INF:
		track_progress(delta,direction)
		return
	direction = position.direction_to(waypoint)
	velocity = direction*minf(speed,position.distance_to(waypoint)/delta)
	move_and_slide()
	face_patrol(delta)
	waypoint = track_route(delta,direction,waypoint)

func can_pulse(b):
	if stage()<2 or pulse_delay>0 or cooldown>0 or b.has_meta("redirected") or b.has_meta("destination"):
		return false
	var distance = position.distance_to(b.position)
	var game = get_parent()
	return distance>=1.95 and distance<=PULSE_RADIUS and game.placed_bombs[b]>WINDUP+.11 and tactics.seen.get(b,INF)<=game.gameplay_clock

func select_attack(gap):
	var game = get_parent()
	var distance = gap.length()
	var aligned = minf(absf(gap.x),absf(gap.z))<.52
	var axis = Vector3(signf(gap.x),0,0) if absf(gap.x)>absf(gap.z) else Vector3(0,0,signf(gap.z))
	# Let the perception timer finish on adjacent threats before committing the rifle.
	for b in nearby_bombs():
		var d = b.position.distance_to(position)
		if game.get_parent().kicks and d<2.12 and game.gameplay_clock>=tactics.next_kick and game.placed_bombs[b]>.76 and not b.has_meta("destination") and not b.has_meta("redirected"):
			var reaction = tactics.seen.get(b,0.)
			if not tactics.seen.has(b) or (reaction!=INF and reaction>game.gameplay_clock):
				return false
		if can_pulse(b):
			begin("MAGNETIC PULSE")
			return true
	var clear = has_clear_path()
	var side_exit = can_dodge(axis)
	if stage()>=2 and distance>=2. and distance<7.5 and side_exit and minf(absf(gap.x),absf(gap.z))<.86 and not test_move(global_transform,axis*1.0) and clear and attack!="BERSERKER CHARGE" and (distance<5.4 or rifle.fire_cd>0):
		aim = axis
		begin("BERSERKER CHARGE")
		return true
	if aligned and distance>=1.58 and side_exit and rifle.fire_cd<=0 and rifle.trace(axis)>=distance:
		begin_rifle(rifle.FIRE,axis)
		return true
	if distance<2.95 and clear and (distance<1.85 or attack!="GROUND SHOCK" or rifle.burst_cd>0):
		begin("GROUND SHOCK")
		return true
	if distance>=1.85 and distance<12.6 and rifle.burst_cd<=0 and clear and side_exit:
		begin_rifle(rifle.BURST,gap.normalized())
		return true
	return false

func can_dodge(axis):
	var game = get_parent()
	var here = game.motion.cell(target.position)
	var side = Vector2i(int(axis.z),-int(axis.x))
	for shift in [0,1,-1]:
		var near = here+Vector2i(int(axis.x),int(axis.z))*shift
		if not Grid.REGION.has_point(near) or game.lanes.is_point_solid(near):
			continue
		for sign_side in [-1,1]:
			var cell = near+side*sign_side
			if not Grid.REGION.has_point(cell) or game.lanes.is_point_solid(cell):
				continue
			var p = Vector3(cell.x*Grid.STEP,.55,cell.y*Grid.STEP)
			if not game.fire_touches_position(p) and not game.sentinels.any(func(r):return r.position.distance_to(p)<1.05):
				return true
	return false

func begin_rifle(kind,axis):
	attack = kind
	cycle += 1
	display(kind)
	rifle.aim_at(kind,axis)

func nearby_bombs():
	var result = []
	for b in get_parent().placed_bombs:
		if position.distance_to(b.position)<=PULSE_RADIUS:
			result.append(b)
	return result

func begin(kind):
	attack = kind
	cycle += 1
	display(kind)
	warning = WINDUP
	get_parent().presentation.cue("boss_charge")
	marker_fx = MeshInstance3D.new()
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color.CYAN if kind=="MAGNETIC PULSE" else Color.ORANGE_RED
	marker_fx.material_override = mat
	marker_fx.position.y = -0.42
	add_child(marker_fx)
	if kind=="BERSERKER CHARGE":
		var reach = get_parent().find_blast_obstacle(position,aim,7.5).reach
		var box = BoxMesh.new()
		box.size = Vector3(reach,0.04,1.24) if aim.x else Vector3(1.24,0.04,reach)
		marker_fx.mesh = box
		for i in range(1,int(reach*1.45)):
			for side in [-1,1]:
				stripes.box(Vector3(side*.16,.033,i*.64),Vector3(.419,.022,.073),stripes.AMBER,stripes.LAMP,.64*side)
		if stripes.vertex_count>0:
			var stripe_model = MeshInstance3D.new()
			stripe_model.mesh = stripes.finish()
			marker_fx.add_child(stripe_model)
			stripe_model.rotation.y = atan2(aim.x,aim.z)
			stripe_model.position = -aim*reach/2
		marker_fx.position += aim*reach/2
	else:
		var ring = TorusMesh.new()
		ring.outer_radius = RADIUS if kind=="GROUND SHOCK" else PULSE_RADIUS
		ring.inner_radius = ring.outer_radius-0.16
		ring.rings = 40
		ring.ring_segments = 6
		marker_fx.mesh = ring
		var echo = MeshInstance3D.new()
		echo.mesh = ring
		echo.material_override = mat
		marker_fx.add_child(echo)
		var pulse = echo.create_tween().set_loops()
		var inward = kind=="MAGNETIC PULSE"
		pulse.tween_property(echo,"scale",Vector3.ONE*(1 if inward else .32),0)
		pulse.tween_property(echo,"scale",Vector3.ONE*(.32 if inward else 1),.55)

func execute():
	var game = get_parent()
	game.record(attack)
	if attack=="BERSERKER CHARGE":
		game.presentation.cue("charge")
		travel = 7.5
		marker_fx.queue_free()
		return
	var wave = marker_fx
	marker_fx = null
	wave.scale = Vector3.ONE*0.1
	var tween = wave.create_tween()
	tween.tween_property(wave,"scale",Vector3.ONE,0.24)
	tween.tween_callback(wave.queue_free)
	if attack=="GROUND SHOCK":
		game.presentation.cue("shock")
		if not game.presentation.low_fx:
			preload("res://scripts/components/cargo_fx.gd").sparks(game,position)
		game.presentation.shake_camera(0.09,0.25)
		visual_model.slam = .34
		var gap = target.position-position
		gap.y = 0
		for r in game.sentinels:
			if r!=self and r.position.distance_to(position)<=RADIUS:
				var ray = PhysicsRayQueryParameters3D.create(position,r.position,1,[target.get_rid()])
				if game.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
					game.friendly_fire(r,wave.get_instance_id())
		if gap.length()<=RADIUS and has_clear_path():
			game.receive_damage()
	else:
		pulse_delay = 5.4
		game.presentation.cue("pulse")
		var moved = 0
		for b in nearby_bombs():
			var d = b.position-position
			var axis = Vector3(signf(d.x),0,0) if absf(d.x)>absf(d.z) else Vector3(0,0,signf(d.z))
			if game.motion.start(b,axis):
				moved += 1
			if moved==2:
				break
	rest()

func rest():
	recovery = RECOVERY[stage()-1]
	cooldown = INTERVAL[stage()-1]
	waypoint = Vector3.INF
	recovery_goal = Vector3.INF
	display("OVERHEATED" if stage()==3 else "RECOVERING")

func clear_attack():
	rifle.clear()
	tactics.cancel()
	if is_instance_valid(marker_fx):
		marker_fx.queue_free()
	warning = 0
	travel = 0
	hp.hide()
	caption.hide()
