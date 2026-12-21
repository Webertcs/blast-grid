extends Node3D

const Flux = preload("res://scripts/environment/reactor_flux.gd")
const Guard = preload("res://scripts/enemies/vault_guard.gd")
const Drone = preload("res://scripts/enemies/frost_drone.gd")
const COOLDOWN = 45.
const STUN = 1.5
@onready var level = get_parent()
@onready var game = level.systems
@onready var ash = level.ash
var ready_at := 0.
var button := Button.new()
var targets := []
var last_second := -1
var discharge := AudioStreamPlayer.new()
var ring := false
var waiting := false

func _ready():
	# Load optional presets and compile materials below the arena, before input.
	visual_wave(Vector3(0,-80,0),level.reduced)
	discharge.bus = "SFX"
	discharge.stream = preload("res://assets/audio/repulsor.res")
	discharge.volume_db = -4.
	add_child(discharge)
	ring = level.get_meta("lab","")=="ring"
	var hud = CanvasLayer.new()
	hud.layer = 9
	add_child(hud)
	hud.add_child(button)
	button.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	button.offset_left = -214
	button.offset_right = -74
	button.offset_top = -31
	button.offset_bottom = 23
	button.focus_mode = Control.FOCUS_NONE
	button.button_down.connect(activate)
	if ring:
		var reset = Button.new()
		hud.add_child(reset)
		reset.position = Vector2(16,130)
		reset.size = Vector2(135,48)
		reset.text = "F5  /  RESET"
		reset.focus_mode = Control.FOCUS_NONE
		reset.pressed.connect(restart)
		ash.position = level.world(Vector2i(0,7))
		for c in level.boxes.keys():
			if level.world(c).distance_to(ash.position)<4.:
				level.boxes[c].queue_free()
				level.boxes.erase(c)
		game.drone(Vector2i.ZERO)
		game.drone(Vector2i.ZERO)
		waiting = true
		for i in game.sentinels.size():
			var bot = game.sentinels[i]
			bot.position = ash.position+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/12.)*2.14
			bot.position.y += 1. if bot is Drone else .43
			bot.goal = Vector2i.MAX
			bot.set_physics_process(false)
		level.update_camera(1.)
		game.tactical_hud.notice("SHOCKWAVE   /   R   •   F5 RESET",2.)
	_process(0.)

func restart():
	get_tree().reload_current_scene()

func _input(event):
	if game.game_over or game.crossing or get_tree().paused:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if ring and event.keycode==KEY_F5:
			restart()
		elif event.keycode==KEY_R or event.physical_keycode==KEY_R:
			activate()
	if event is InputEventScreenTouch and event.pressed and button.get_global_rect().has_point(event.position):
		get_viewport().set_input_as_handled()
		activate()

func _process(_delta):
	button.visible = not game.game_over and not game.crossing
	var left = maxi(0,ceili(ready_at-game.gameplay_clock))
	if left==last_second:
		return
	if left==0 and last_second>0:
		game.presentation.cue("pickup")
		game.tactical_hud.notice("REPULSOR READY",1.)
	button.modulate = Color("#75eaff") if left==0 else Color("#b4bdce")
	button.text = "R   REPULSOR" if left==0 else "REPULSOR  %ds"%left
	last_second = left

func activate():
	if game.game_over or game.crossing or get_tree().paused or game.gameplay_clock<ready_at:
		return
	if waiting:
		waiting = false
		for enemy in game.sentinels:
			enemy.set_physics_process(true)
	ready_at = game.gameplay_clock+COOLDOWN
	_process(0.)
	for bot in game.sentinels:
		var diff = bot.position-ash.position
		diff.y = 0.
		if diff.length()>2.5*level.S or not clear_path(ash.position,diff,0.):
			continue
		if bot==game.boss:
			if bot.attack!="":
				bot.clear_marks()
				bot.attack = ""
				bot.windup = 0.
				bot.cooldown = STUN
				bot.display()
			bot.set_meta("stunned",true)
			bot.velocity = Vector3.ZERO
			targets.append([bot,Vector3.ZERO,bot.chassis,bot.chassis.rotation.z,0.])
			continue
		if bot is Drone:
			if bot.warning and not bot.missile:
				bot.warning.queue_free()
				bot.warning = null
				bot.windup = 0.
		elif bot is Guard:
			if bot.stalker:
				bot.tactics.cancel()
		else:
			continue
		bot.set_meta("stunned",true)
		bot.goal = Vector2i.MAX
		bot.velocity = Vector3.ZERO
		var visual = bot.chassis if bot is Drone else bot.visual_model
		targets.append([bot,diff.normalized(),visual,visual.rotation.z,bot.position.y-level.elevation(bot.position)])
	flash()

# Sweep a footprint along the same walkable cells as Vault AI. Check both
# cardinal crossings at a diagonal corner, including the narrow stair rails.
func clear_path(origin, motion, radius):
	var steps = maxi(1,ceili(motion.length()/.09))
	for offset in ([Vector3.ZERO] if radius==0 else [Vector3.ZERO,Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK,Vector3(1,0,1),Vector3(-1,0,1),Vector3(1,0,-1),Vector3(-1,0,-1)]):
		var start = origin+offset.normalized()*radius
		var prev = level.cell(start)
		for i in range(1,steps+1):
			var p = start+motion*(float(i)/steps)
			var c = level.cell(p)
			if c!=prev:
				if not level.traversable(prev,c):
					return false
				if c.x!=prev.x and c.y!=prev.y:
					for corner in [Vector2i(c.x,prev.y),Vector2i(prev.x,c.y)]:
						if not level.traversable(prev,corner) or not level.traversable(corner,c):
							return false
				prev = c
			if radius>0:
				for bomb in game.placed_bombs:
					if level.cell(bomb.position)==c:
						return false
	return true

func _physics_process(delta):
	if targets.is_empty():
		return
	var age = game.gameplay_clock-ready_at+COOLDOWN
	var step = 2.*level.S*(smoothstep(0,.32,age)-smoothstep(0,.32,age-delta))
	for entry in targets:
		var bot = entry[0]
		if not is_instance_valid(bot) or bot.is_queued_for_deletion():
			continue
		var motion = entry[1]*step
		if step>0 and bot!=game.boss and clear_path(bot.position,motion,.44):
			bot.position += motion
			bot.position.y = level.elevation(bot.position)+entry[4]
		var roll = 0. if bot==game.boss else .42*sin(age*19.) if bot is Drone else .38*sin(minf(PI,age*8.))
		entry[2].rotation.z = entry[3]+roll*maxf(0.,1.-age/STUN)
		if age>=STUN:
			bot.remove_meta("stunned")
	if age>=STUN:
		targets.clear()

func flash():
	var low = level.reduced
	var center = ash.position+Vector3.UP*.55
	visual_wave(center,low)
	play_feedback(center,low)

func visual_wave(center,low):
	var wave = Flux.make("emp",low)
	if wave:
		wave.radius = 2.5*level.S
		wave.duration = .5
		wave.dome = not low
		wave.ring_arcs = 4 if low else 10
		wave.sparks = 9 if low else 34
		wave.position = center
		add_child(wave)
		wave.pulse()
		Flux.expire(wave,1.)
	for i in (3 if low else 8):
		Flux.bolt(self,center,center+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/(3 if low else 8))*level.S*2.2,low)
	if not wave:
		var ring_fx = MeshInstance3D.new()
		ring_fx.mesh = TorusMesh.new()
		ring_fx.material_override = level.blue
		ring_fx.position = center
		add_child(ring_fx)
		var spread = ring_fx.create_tween()
		spread.tween_property(ring_fx,"scale",Vector3(2.5*level.S,.1,2.5*level.S),.42)
		spread.tween_callback(ring_fx.queue_free)
	if not low:
		distort(center)

func play_feedback(center,low):
	if game.presentation.clips.has("blast"):
		discharge.play()
		game.audio.sound("impact",center)
		game.audio.sound("tesla",center)
	var light = OmniLight3D.new()
	add_child(light)
	light.position = center+Vector3.UP
	light.light_color = Color("#62dbff")
	light.omni_range = 6.
	light.light_energy = 10.
	preload("res://scripts/environment/vault_fx.gd").burst(game,center)
	var glow = light.create_tween()
	glow.tween_property(light,"light_energy",0.,.48)
	glow.tween_callback(light.queue_free)
	var pose = ash.model.create_tween()
	pose.tween_property(ash.model,"rotation:x",-.23,.07)
	pose.tween_property(ash.model,"rotation:x",.12,.13)
	pose.tween_property(ash.model,"rotation:x",0.,.18)
	if not low:
		var shake = level.camera.create_tween()
		for amount in [.105,-.08,.05,-.025,0.]:
			shake.tween_property(level.camera,"h_offset",amount,.035)

func distort(center):
	var shell = MeshInstance3D.new()
	shell.mesh = SphereMesh.new()
	var shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, depth_draw_never;
uniform sampler2D screen : hint_screen_texture, filter_linear;
void fragment(){
 float rim=pow(1.0-abs(dot(NORMAL,VIEW)),3.0);
 ALBEDO=texture(screen,SCREEN_UV+NORMAL.xy*rim*.014).rgb+vec3(.14,.7,1.)*rim;
 ALPHA=rim*.73;
}"""
	shell.material_override = ShaderMaterial.new()
	shell.material_override.shader = shader
	add_child(shell)
	shell.position = center
	var swell = shell.create_tween()
	swell.tween_property(shell,"scale",Vector3.ONE*5.*level.S,.39)
	swell.tween_property(shell,"transparency",1.,.13)
	swell.tween_callback(shell.queue_free)
