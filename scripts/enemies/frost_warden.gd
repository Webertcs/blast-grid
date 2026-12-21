extends "res://scripts/enemies/frost_drone.gd"

enum Flight { LOW, HIGH, COOLING }
const BEAM = "CRYO BEAM"
const BARRAGE = "ICE BARRAGE"
const FIELD = "FROST FIELD"
const SLAM = "GRAVITY SLAM"
const SWARM = "DRONE SWARM"
const HEAT = "THERMAL OVERLOAD"
var state := Flight.LOW
var remaining := 7.8
var shield_left := 0.
var attack := ""
var history := []
var turn := 0
var marks := []
var axis := Vector3.ZERO
var radius := 0.
var end := Vector3.ZERO
var caption := Label.new()
var hp := ProgressBar.new()
var audio
var barrier
var cycle := 0
var turbines := AudioStreamPlayer3D.new()

func _ready():
	heavy = true
	armor = 40
	super._ready()
	set_meta("reward",9600)
	set_meta("callsign","FROST WARDEN X-06")
	audio = game.audio
	if audio.samples.has("hum"):
		add_child(turbines)
		turbines.stream = audio.samples.hum
		turbines.bus = "SFX"
		turbines.unit_size = 18.
		turbines.volume_db = -17.
		turbines.play()
	for jet in jets:
		var nozzle = MeshInstance3D.new()
		nozzle.mesh = TorusMesh.new()
		nozzle.mesh.inner_radius = .23
		nozzle.mesh.outer_radius = .31
		nozzle.material_override = vault.blue
		jet.add_child(nozzle)
		nozzle.position.y = .13
		if not vault.reduced:
			var plume = OmniLight3D.new()
			plume.light_color = Color("#59cbff")
			plume.light_energy = 2.6
			plume.omni_range = 2.55
			jet.add_child(plume)
			plume.position.y = -.32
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
	hp.max_value = 40
	hp.show_percentage = false
	hp.custom_minimum_size.y = 10
	hp.add_theme_stylebox_override("fill",StyleBoxFlat.new())
	panel.add_child(hp)
	barrier = MeshInstance3D.new()
	barrier.mesh = SphereMesh.new()
	barrier.scale = Vector3(3.5,1.9,3.5)
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(.15,.8,1,.24)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	barrier.material_override = mat
	add_child(barrier)
	barrier.hide()
	display()

func stage():
	return 3 if armor<=13 else (2 if armor<=26 else 1)

func display():
	var nameplate = ["GUARDIAN","OVERLOAD","MELTDOWN"][stage()-1]
	var status = ["LOW FLIGHT","HIGH  /  BOMB IMMUNE","COOLING  /  BOMB x2"][state]
	if shield_left>0:
		status += "  /  SHIELD"
	caption.text = "FROST WARDEN X-06    %s    %02d/40\n%s    %s" % [nameplate,armor,status,attack]
	hp.value = armor
	hp.get_theme_stylebox("fill").bg_color = [Color.SKY_BLUE,Color.ORANGE,Color.TOMATO][stage()-1]

func receive_blast(id):
	if not hits.has(id):
		hits[id] = true
		if state!=Flight.HIGH:
			damage(2 if state==Flight.COOLING else 1)
	return armor<=0

func apply_damage(amount):
	if shield_left<=0:
		damage(amount)
	else:
		audio.sound("shield",position,"boss_charge")

func damage(amount):
	if armor<=0:
		return
	var previous = stage()
	armor = maxi(0,armor-amount)
	Cold.burst(game,position)
	audio.sound("impact",position,"boss_hit")
	if previous!=stage():
		audio.sound("overload",position,"boss_stage")
	display()
	if armor==0:
		destroy()

func _physics_process(delta):
	if game.game_over or armor<=0 or get_meta("stunned",false):
		return
	if turbines.playing:
		var pitch = [.94,1.45,.62][state]+velocity.length()*.055
		turbines.pitch_scale = lerpf(turbines.pitch_scale,pitch,minf(1.,delta*4.))
	phase += delta
	remaining -= delta
	cooldown -= delta
	if shield_left>0:
		shield_left = maxf(0.,shield_left-delta)
		if shield_left<=0:
			barrier.hide()
			display()
	if attack!="":
		windup -= delta
		for mark in marks:
			mark.visible = windup<.3 or fmod(windup,.24)<.19
		if windup<=0:
			resolve()
		return
	if remaining<=0:
		match state:
			Flight.LOW:
				state = Flight.HIGH
				audio.sound("servo",position,"boss_charge")
				for jet in jets:
					Cold.burst(game,jet.global_position,true)
				flight_height = 3.45
				remaining = 3.75
				cooldown = .8
				if stage()>=2:
					shield_left = 1.25
					barrier.show()
					audio.sound("shield",position,"boss_charge")
			Flight.HIGH:
				arm(SLAM)
				return
			Flight.COOLING:
				state = Flight.LOW
				flight_height = 1.04
				remaining = 7.8
				cycle += 1
				cooldown = .72
		display()
	var speed = 2.32+.29*stage() if state==Flight.LOW else 4.35
	if state==Flight.COOLING or flat_distance(target.position)<1.65:
		speed = 0.
	fly(delta,speed)
	if cooldown<=0 and state!=Flight.COOLING and remaining>1.42:
		var options = [BEAM,BARRAGE,FIELD,SWARM,HEAT,BARRAGE]
		var skill = options[turn%options.size()]
		turn += 1
		if skill==BEAM and (not clear_to(target.position+Vector3.UP*.58) or flat_distance(target.position)<1.2):
			skill = FIELD
		if skill==SWARM and game.sentinels.size()>=3:
			skill = HEAT
		arm(skill)

func arm(skill):
	attack = skill
	history.append(skill)
	windup = 1.48-.11*stage()
	if skill in [SLAM,HEAT]:
		windup = 1.85
	game.drone_slot = maxf(game.drone_slot,windup+.45)
	locked = target.position
	var tint = Color.ORANGE_RED if skill in [SLAM,HEAT] else Color("#ffc34a")
	audio.sound("alarm" if skill in [HEAT,SWARM] else "charge",position,"boss_charge")
	match skill:
		BEAM:
			axis = (locked-position)*Vector3(1,0,1)
			end = locked+Vector3.UP*.58
			var strip = Node3D.new()
			game.add_child(strip)
			strip.position = (locked+position)*.5
			strip.position.y = locked.y+.11
			strip.rotation.y = atan2(axis.x,axis.z)
			var mat = vault.lamp("#ffa137")
			vault.visual(strip,Vector3.ZERO,Vector3(.94,.03,axis.length()),mat)
			marks.append(strip)
		BARRAGE,FIELD:
			var offsets = [Vector2i.ZERO,Vector2i(2,0),Vector2i(-2,0),Vector2i(0,2),Vector2i(0,-2)]
			for d in offsets.slice(0,stage()+2):
				var c = vault.cell(locked)+d
				if vault.REGION.has_point(c) and c not in vault.blocks and not vault.boxes.has(c):
					marks.append(Cold.mark(game,vault.world(c),.91,tint))
		SLAM,HEAT:
			locked = position
			locked.y = vault.elevation(position)
			radius = 3.1+stage()*.28 if skill==SLAM else 4.4
			marks.append(Cold.mark(game,locked,radius,tint))
		SWARM:
			game.tactical_hud.notice("INCOMING   /   FROST DRONES",1.)
	display()

func resolve():
	match attack:
		BEAM:
			Flux.rail_shot(game,position,end,vault.reduced,1)
			audio.sound("cannon",position,"boss_impact")
			var point = Geometry3D.get_closest_point_to_segment(target.position+Vector3.UP*.58,position,end)
			if point.distance_to(target.position+Vector3.UP*.58)<.55 and clear_to(target.position+Vector3.UP*.58):
				game.freeze()
				game.receive_damage()
		BARRAGE,FIELD:
			for mark in marks:
				if attack==FIELD:
					game.vents.append({"at":mark.position-Vector3.UP*.09,"left":0.,"warning":mark,"live":false,"once":true})
					mark.visible = true
				else:
					Flux.bolt(game,position,mark.position,vault.reduced)
					Cold.burst(game,mark.position)
					if mark.position.distance_to(target.position)<.92:
						game.freeze()
						game.receive_damage()
			if attack==FIELD:
				marks.clear()
		SLAM,HEAT:
			if attack==SLAM:
				state = Flight.COOLING
				audio.sound("hiss",position,"boss_charge")
				remaining = 4.9
				flight_height = .59
				position.y = locked.y+.59
				Cold.burst(game,position,true)
			game.presentation.shake_camera(.095,.29)
			audio.sound("impact",position,"boss_impact")
			Flux.impact(game,locked,Vector3.UP,vault.reduced)
			if flat_distance(target.position)<radius and absf(locked.y-target.position.y)<.75 and clear_to(target.position+Vector3.UP*.54):
				game.receive_damage()
		SWARM:
			game.reinforce()
	clear_marks()
	attack = ""
	cooldown = 1.76-.23*stage()
	display()

func clear_marks():
	for mark in marks:
		mark.queue_free()
	marks.clear()

func destroy():
	clear_marks()
	game.presentation.shake_camera(.13,.48)
	game.presentation.cue("boss_destroy")
	game.warden_down = true
	var point = position
	chassis.reparent(game)
	var tw = chassis.create_tween()
	tw.set_parallel()
	tw.tween_property(chassis,"rotation:z",PI*2.3,1.15)
	tw.tween_property(chassis,"position:y",vault.elevation(position)+.32,1.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for i in 5:
		var p = point+Vector3(cos(i*2.4),0,sin(i*2.4))*.8
		tw.tween_callback(Cold.burst.bind(game,p,i%2==0)).set_delay(i*.2)
	tw.chain().tween_callback(Flux.impact.bind(game,point,Vector3.UP,vault.reduced))
	tw.chain().tween_callback(chassis.queue_free)
