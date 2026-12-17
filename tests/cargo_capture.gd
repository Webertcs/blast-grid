extends SceneTree

const Progress = preload("res://scripts/components/game_progress.gd")
var game
var cam
var prefix = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "cargo03"

func layout_hash():
	var signatures = PackedStringArray()
	for body in current_scene.find_children("*","StaticBody3D",true,false):
		for shape in body.get_children():
			if shape is CollisionShape3D:
				signatures.append(str([shape.global_transform,shape.shape.size,body.collision_layer,body.collision_mask,body.is_in_group("destructible")]))
	signatures.sort()
	print("LAYOUT ",("\n".join(signatures)+str(current_scene.belts)).sha256_text())

func _initialize():
	run.call_deferred()

func shot(tag, focus, zoom):
	cam.position = focus+Vector3(0,12,9)
	cam.size = zoom
	var times = []
	for i in 60:
		if tag=="combat" and i==48:
			game.sentinels[0].execute()
		await RenderingServer.frame_post_draw
		if i>=30:
			times.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
	times.sort()
	var img = root.get_texture().get_image()
	var result = img.save_png("res://.godot/qa/"+prefix+"_"+tag+".png")
	print("SHOT ",tag," ",result," GPU ms ",times[15]," calls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," VRAM ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)," primitives ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	img.resize(568,320)
	img.save_png("user://"+tag+".png")

func run():
	if not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(ProjectSettings.globalize_path("res://.godot/qa/").replace("\\","/")):
		quit(2)
		return
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	for low in [false,true]:
		Progress.save_setting("low_fx",low)
		seed(42)
		change_scene_to_file(Progress.CARGO)
		await scene_changed
		await physics_frame
		layout_hash()
		game = current_scene.systems
		cam = current_scene.camera
		current_scene.set_process(false)
		game.tactical_hud.notice("",0)
		game.set_physics_process(false)
		game.ash.set_physics_process(false)
		for r in game.sentinels:
			r.set_physics_process(false)
		await shot("low" if low else "gameplay",current_scene.camera_target()-Vector3(0,12,9),11)
		if low:
			break
		await shot("overview",Vector3.ZERO,22.8)
		var k = get_first_node_in_group("stalkers")
		await shot("stalker",k.position,4.6)
		game.ash.position = Vector3(-3.1,0,0)
		await shot("conveyor",Vector3.ZERO,7)
		game.place_bomb()
		game.ash.position.x = 0
		k.position = Vector3(-4.55,0.55,0)
		k.tactics.profile[3] = 1
		await physics_frame
		await physics_frame
		if not k.tactics.try_kick(k,game,game.placed_bombs.keys()[0]):
			push_error("Kick unavailable")
			quit(1)
			return
		for i in 14:
			k.tactics.approach(k,game,1.0/60.0)
		await shot("bomb_kick",Vector3(-2.4,0,0),5.9)
		k.tactics.cancel()
		for r in game.sentinels:
			r.queue_free()
		game.sentinels.clear()
		game.ash.position.x = 0
		game.spawn_boss()
		var boss = game.sentinels[0]
		boss.set_physics_process(false)
		boss.position = Vector3(-3.1,0.55,0)
		game.placed_bombs.keys()[0].position.x = -6.2
		await shot("juggernaut",boss.position+Vector3(0,0,-1.3),5.6)
		game.get_node("CargoAlert").queue_free()
		boss.begin("GROUND SHOCK")
		await shot("boss_phase1",Vector3(-3.1,0,0),8)
		if prefix=="cargo03":
			boss.execute()
		else:
			await shot("combat",current_scene.camera_target()-Vector3(0,12,9),11)
		boss.armor = 10
		boss.aim = Vector3.RIGHT
		boss.begin("BERSERKER CHARGE")
		await shot("boss_phase2",Vector3(-2.1,0,0),8)
		boss.clear_attack()
		boss.hp.show()
		boss.caption.show()
		boss.armor = 4
		boss.begin("MAGNETIC PULSE")
		await shot("boss_phase3",Vector3(-3.1,0,0),9.8)
	quit()
