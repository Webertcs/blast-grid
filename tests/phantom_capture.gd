extends SceneTree
const P = preload("res://scripts/components/game_progress.gd")
func _initialize():
	run.call_deferred()

func shot(key):
	await RenderingServer.frame_post_draw
	var image = root.get_texture().get_image()
	image.save_png("res://.godot/qa/phantom_"+key+".png")
	image.resize(512,288)
	image.save_png("res://.godot/qa/preview_"+key+".png")

func run():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.godot/qa/"):
		quit(2)
		return
	seed(72)
	change_scene_to_file("res://scenes/cinematics/phantom_arrival.tscn")
	await scene_changed
	for t in [1.5,5.,8.85,10.2,13.]:
		current_scene.elapsed = t
		await process_frame
		await shot(str(t))
	for low in [false,true]:
		P.save_setting("low_fx",low)
		P.save_setting("touch",low)
		change_scene_to_file(P.PHANTOM)
		await scene_changed
		var m = current_scene
		var g = m.systems
		g.immune = 999.
		await create_timer(.35).timeout
		await shot("mobile" if low else "spawn")
		var start = Time.get_ticks_msec()
		for i in 90:
			await process_frame
		print("BENCH low=",low," ms 90 frames ",Time.get_ticks_msec()-start," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		if low:
			continue
		g.here = Vector3i(-7,5,-2)
		m.ash.position = m.world(g.here)
		m.focus = m.ash.position
		await create_timer(.18).timeout
		await shot("research")
		g.here = Vector3i(1,0,-1)
		m.ash.position = m.world(g.here)
		m.focus = m.ash.position
		await create_timer(.18).timeout
		await shot("below")
		m.set_process(false)
		m.camera.size = 33.
		m.camera.position = Vector3(4,38,45)
		m.camera.look_at(Vector3(0,2,-1))
		for item in m.fading:
			item.material_override = item.get_meta("opaque")
		await shot("overview")
		change_scene_to_file("res://scenes/debug/phantom_prime.tscn")
		await scene_changed
		m = current_scene
		g = m.systems
		g.here = Vector3i(0,0,-2)
		m.ash.position = m.world(g.here)
		m.focus = m.ash.position
		m.camera.size = 14.
		await create_timer(.3).timeout
		await shot("prime")
	print("PASS captures")
	quit()
