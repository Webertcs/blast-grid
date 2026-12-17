extends SceneTree

const Progress = preload("res://scripts/components/game_progress.gd")
var g
var cam
var movie = "--demo" in OS.get_cmdline_user_args()

func _initialize():
	run.call_deferred()

func view(focus,offset,zoom):
	cam.position = focus+offset
	cam.look_at(focus)
	cam.size = zoom

func play_view():
	view(current_scene.camera_target()-Vector3(0,12,9),Vector3(0,12,9),11)

func snap(tag):
	await RenderingServer.frame_post_draw
	if movie:
		return
	var image = root.get_texture().get_image()
	image.save_png("res://.godot/qa/"+tag+".png")
	image.resize(640,360)
	image.save_png("user://"+tag+".png")
	print("SHOT ",tag)

func frames(n):
	for i in n:
		await process_frame

func studio(enabled):
	for n in current_scene.get_children():
		if n is StaticBody3D and n.position.y>0:
			n.visible = not enabled
		if n is Node3D and n.get_script() and n.get_script().resource_path.ends_with("cargo_art.gd"):
			n.visible = not enabled
	for layer in g.find_children("*","CanvasLayer",true,false):
		layer.visible = not enabled
	g.ash.visible = not enabled
	for b in g.placed_bombs:
		b.visible = not enabled

func run():
	if not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(ProjectSettings.globalize_path("res://.godot/qa/").replace("\\","/")):
		quit(2)
		return
	Progress.save_setting("low_fx",false)
	seed(42)
	change_scene_to_file(Progress.CARGO)
	await scene_changed
	await physics_frame
	g = current_scene.systems
	cam = current_scene.camera
	current_scene.set_process(false)
	g.tactical_hud.notice("",0)
	g.set_physics_process(false)
	g.ash.set_physics_process(false)
	for r in g.sentinels:
		r.set_physics_process(false)
	var k = get_first_node_in_group("stalkers")
	k.position = Vector3(-3.1,.55,0)
	g.ash.position = Vector3(1.55,0,0)
	studio(true)
	view(k.position-Vector3.UP*.19,Vector3(3,1.9,3.3),1.47)
	await frames(36)
	await snap("stalker32_model")
	studio(false)
	play_view()
	await snap("stalker32_gameplay")
	k.position = Vector3(-6.2,.55,0)
	k.visual_model.rotation.y = PI/2
	g.ash.position.x = 3.1
	k.waypoint = Vector3.INF
	studio(true)
	for frame in 96:
		k._physics_process(1./60)
		view(k.position-Vector3.UP*.16,Vector3(2,2.1,4),2.45)
		if frame==53:
			await snap("stalker32_run")
		else:
			await process_frame
	studio(false)
	g.ash.position.x = -3.1
	g.place_bomb()
	g.ash.position.x = 0
	k.position = Vector3(-4.55,.55,0)
	k.tactics.profile[3] = 1
	await frames(4)
	var b = g.placed_bombs.keys()[0]
	if not k.tactics.try_kick(k,g,b):
		push_error("kick not available")
		quit(1)
		return
	view(Vector3(-3,.46,0),Vector3(0,6,5),3.2)
	for i in 64:
		g.gameplay_clock += 1./60
		if is_instance_valid(k.tactics.kicking):
			k.tactics.approach(k,g,1./60)
		g.motion.advance(1./60)
		g.update_bomb_fuses(1./60)
		if i==28:
			await snap("stalker32_kick")
		else:
			await process_frame
	k.receive_blast(101)
	await frames(15)
	k.receive_blast(102)
	await frames(32)
	for r in g.sentinels:
		r.queue_free()
	g.sentinels.clear()
	g.spawn_boss()
	var boss = g.sentinels[0]
	boss.set_physics_process(false)
	boss.position = Vector3(-3.1,.55,0)
	g.ash.position = Vector3(1.55,0,0)
	b.position = Vector3(-6.2,.32,0)
	play_view()
	await frames(67)
	await snap("juggernaut32_gameplay")
	await frames(76)
	studio(true)
	view(boss.position+Vector3.UP*.31,Vector3(-1.65,1.65,5),2.45)
	await snap("juggernaut32_model")
	await frames(38)
	if movie:
		boss.cooldown = 10
		for frame in 108:
			boss._physics_process(1./60)
			view(boss.position+Vector3.UP*.31,Vector3(2.8,1.95,5),2.48)
			await process_frame
		boss.position = Vector3(-3.1,.55,0)
		boss.visual_model.rotation.y = 0
	studio(false)
	boss.begin("GROUND SHOCK")
	view(boss.position,Vector3(0,8,6),6.8)
	for i in 88:
		boss._physics_process(1./60)
		if i==81:
			await snap("juggernaut32_ground_shock")
		else:
			await process_frame
	boss.armor = 10
	boss.recovery = 0
	boss.visual_model.rotation.y = PI/2
	boss.aim = Vector3.RIGHT
	boss.begin("BERSERKER CHARGE")
	view(Vector3(0,.45,0),Vector3(0,8,6),5.6)
	for i in 110:
		boss._physics_process(1./60)
		if i==54:
			await snap("juggernaut32_charge")
		elif i==83:
			await snap("juggernaut32_dash")
		else:
			await process_frame
	boss.position = Vector3(-3.1,.55,0)
	boss.visual_model.rotation.y = 0
	boss.recovery = 0
	boss.begin("MAGNETIC PULSE")
	view(boss.position,Vector3(0,8,6),8.9)
	for i in 88:
		boss._physics_process(1./60)
		g.motion.advance(1./60)
		if i==51:
			await snap("juggernaut32_magnetic_pulse")
		else:
			await process_frame
	studio(true)
	boss.armor = 4
	boss.recovery = 0
	boss.display("")
	view(boss.position+Vector3.UP*.32,Vector3(1.7,2,5),2.8)
	await frames(38)
	await snap("juggernaut32_overdrive")
	boss.rest()
	await frames(36)
	boss.receive_blast(103)
	await frames(18)
	boss.receive_blast(104)
	await frames(34)
	print("COMPLETE 32")
	quit()
