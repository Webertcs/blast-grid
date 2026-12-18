extends SceneTree

const P = preload("res://scripts/components/game_progress.gd")
const QA = "res://.godot/qa/biogenesis41/"

func _initialize():
	run.call_deferred()

func run():
	if not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(ProjectSettings.globalize_path(QA)):
		quit(2)
		return
	var version = OS.get_cmdline_user_args()[0]
	for low in [false,true]:
		P.save_setting("low_fx",low)
		seed(137)
		change_scene_to_file(P.BIO)
		await scene_changed
		var g = current_scene.systems
		var cam = current_scene.camera
		var prefix = version+("_low_" if low else "_")
		var vp = root.get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(vp,true)
		var stamps = []
		for i in 100:
			await RenderingServer.frame_post_draw
			if i>=40:
				stamps.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		stamps.sort()
		print("BENCH ",prefix," GPU ",stamps[30]," calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," memory ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED))
		current_scene.set_process(false)
		g.tactical_hud.banner.hide()
		g.hint = true
		g.gameplay_clock = 13.
		g.switch_gate(current_scene.gates[1],true)
		for spec in [["overview",Vector3.ZERO,22.],["textures",Vector3(-6,0,5),5.6],["capsules",get_first_node_in_group("rupture").position,4.6],["gate",Vector3(1.55,0,0),6.7]]:
			cam.position = spec[1]+Vector3(0,18,13.5)
			cam.look_at(spec[1])
			cam.size = spec[2]
			for i in 3:
				await RenderingServer.frame_post_draw
			var img = root.get_texture().get_image()
			img.save_png(QA+prefix+spec[0]+".png")
			img.resize(640,360)
			img.save_png(QA+prefix+spec[0]+"_small.png")
	quit()
