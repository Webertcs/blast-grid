extends SceneTree
const P = preload("res://scripts/components/game_progress.gd")

func _initialize():
	run.call_deferred()

func sample(g,explode):
	var times = []
	var peak = 0
	var start = Time.get_ticks_usec()
	if explode:
		g.detonate(Vector3i(-1,0,8))
		assert(g.bombs.is_empty())
	for i in 90:
		await RenderingServer.frame_post_draw
		var stop = Time.get_ticks_usec()
		times.append((stop-start)*.001)
		start = stop
		peak = maxf(peak,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	times.sort()
	print("BENCH low=",g.arena.reduced," chain=",explode," median_ms=",times[45]," p95_ms=",times[85]," max_ms=",times.back()," peak_draws=",peak)

func shot(tag):
	await RenderingServer.frame_post_draw
	var pic = root.get_texture().get_image()
	pic.resize(800,450)
	pic.save_png("res://.godot/qa/"+tag+"74e.png")

func run():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.godot/qa/"):
		quit(2)
		return
	for low in [false,true]:
		P.save_setting("low_fx",low)
		change_scene_to_file("res://scenes/debug/phantom_arena.tscn")
		await scene_changed
		var g = current_scene.systems
		g.immune = 999.
		g.pressure.next_event = 999.
		g.capacity = 4
		g.reach = 5
		for i in 45:
			await process_frame
		for x in [-1,0,1,2]:
			g.plant(Vector3i(x,0,8))
		await sample(g,false)
		await sample(g,true)
		await create_timer(1.3).timeout
		for x in [-1,0,1,2]:
			g.plant(Vector3i(x,0,8))
		await sample(g,true)
		await create_timer(1.3).timeout
		assert(g.spawn(3,Vector3i(4,0,8)))
		var e = g.enemies[0]
		e.next = 0.
		for i in 220:
			await physics_frame
			if e.attack=="CHARGE" and e.until-e.clock<.27:
				break
		assert(e.attack=="CHARGE")
		await shot("low" if low else "elite")
		await create_timer(1.).timeout
	print("PASS rendered chain and charge")
	unload_current_scene()
	await create_timer(.32).timeout
	quit()
