extends Node3D

enum State { STOWED, DRAWING, READY, STORING }
var state := State.STOWED
var session
var source_id: int
var available_at: int
var ammo := 0
var equipped := false
var requested := false
var trigger: Button
var toggle: Button
var socket := Node3D.new()
var layer
var tag := Label3D.new()
var weapon_name: String
var capacity: int
var yaw := 0.

func setup(title,rounds):
	session = get_parent()
	weapon_name = title
	capacity = rounds
	add_child(socket)
	tag.text = title
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.modulate = Color("#63edff")
	tag.position.y = 1.82
	add_child(tag)
	available_at = session.clock_msec()+500

func control(x,action):
	var button = Button.new()
	session.tactical_hud.add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	button.offset_left = x-68
	button.offset_right = x+68
	button.offset_top = -116
	button.offset_bottom = -73
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_color_override("font_color",Color("#69efff"))
	button.pressed.connect(action)
	return button

func equip():
	equipped = true
	ammo = capacity
	tag.queue_free()
	var ash = session.ash
	socket.reparent(ash.model,false)
	socket.transform = Transform3D.IDENTITY
	var sk = ash.model.find_children("*","Skeleton3D",true,false)[0]
	layer = preload("res://scripts/components/armed_pose.gd").new()
	sk.add_child(layer)
	layer.bind(self)
	session.presentation.cue("pickup")
	session.stats.pickups += 1
	toggle = control(-71,toggle_weapon)
	trigger = control(71,request_fire)
	update_counter()

func update_counter():
	toggle.text = ("DRAW" if state==State.STOWED else "STORE")+"  [E]"
	toggle.disabled = state in [State.DRAWING,State.STORING]
	trigger.text = "%s  [F]  %d/%d" % [weapon_name,ammo,capacity]
	trigger.disabled = state!=State.READY or ammo==0

func toggle_weapon():
	if not equipped or session.game_over or toggle.disabled:
		return
	requested = false
	state = State.DRAWING if state==State.STOWED else State.STORING
	layer.clip = "draw" if state==State.DRAWING else "store"
	layer.transition = 0.
	yaw = session.ash.model.rotation.y
	if has_target():
		session.boss.audio.sound("servo",global_position)
	update_counter()

func request_fire():
	if equipped and state==State.READY and ammo>0 and not session.game_over:
		requested = true

# ScreenTouch also works when another finger owns the virtual movement pad.
func _input(event):
	if not equipped or not event is InputEventScreenTouch or not event.pressed:
		return
	for button in [toggle,trigger]:
		if not button.disabled and button.is_visible_in_tree() and button.get_global_rect().has_point(event.position):
			button.pressed.emit()
			get_viewport().set_input_as_handled()
			return

func _unhandled_key_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_E: toggle_weapon()
			KEY_F: request_fire()

func has_target():
	var boss = session.boss
	return is_instance_valid(boss) and not boss.is_queued_for_deletion() and boss.armor>0

func advance(delta):
	var ash = session.ash
	if not equipped:
		socket.rotate_y(delta*2.)
		socket.position.y = 1.04+.14*sin(session.gameplay_clock*6.)
		if session.fire_touches_position(global_position,source_id):
			queue_free()
			return
		var offset = ash.global_position-global_position
		offset.y = 0.
		if session.clock_msec()<available_at or offset.length()>=.8:
			return
		equip()
	global_position = ash.global_position
	if state in [State.DRAWING,State.STORING]:
		layer.transition = minf(1.,layer.transition+delta/layer.POSES.get_animation(layer.clip).length)
		if layer.transition>=1.:
			state = State.READY if state==State.DRAWING else State.STOWED
			layer.clip = "combat"
			update_counter()
	var aiming = state in [State.READY,State.DRAWING] and has_target()
	layer.tick(delta,ash,aiming)
	if aiming:
		var d = session.boss.global_position-ash.global_position
		yaw = rotate_toward(yaw,atan2(d.x,d.z),delta*12.)
		ash.model.rotation.y = yaw
	else:
		yaw = ash.model.rotation.y
	if not requested:
		return
	requested = false
	if not aiming:
		session.tactical_hud.notice(weapon_name+("   /   WAITING FOR FROST WARDEN" if session.get_parent().get_meta("mission_id","")=="cryo" else "   /   WAITING FOR HEXAPOD"),1.)
		return
	if fire(session.boss):
		ammo -= 1
		layer.recoil = 0.
		update_counter()

func fire(_boss):
	return false
