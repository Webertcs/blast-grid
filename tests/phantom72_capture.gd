extends SceneTree
const P = preload("res://scripts/components/game_progress.gd")
func _initialize():
	run.call_deferred()

func shot(key):
	await RenderingServer.frame_post_draw
	var image = root.get_texture().get_image()
	image.save_png("res://.godot/qa/v72_"+key+".png")
	image.resize(640,360)
	image.save_png("res://.godot/qa/small72_"+key+".png")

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
		seed(71)
		P.save_setting("low_fx",low)
		P.save_setting("touch",false)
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
		g.plant(Vector3i(1,0,8))
		await shot("bomb")
		for key in ["stairs","research","bridge","gate"]:
			g.here = {"stairs":Vector3i(0,2,3),"research":Vector3i(-7,5,-3),"bridge":Vector3i(3,5,-4),"gate":Vector3i(0,5,-7)}[key]
			m.ash.position = m.world(g.here)
			g.refresh()
			m._process(1.)
			await process_frame
			await shot(key)
		m.set_process(false)
		m.camera.size = 33.
		m.camera.position = Vector3(4,38,45)
		m.camera.look_at(Vector3(0,2,-1))
		await shot("overview")
		change_scene_to_file("res://scenes/debug/phantom_enemies.tscn")
		await scene_changed
		m = current_scene
		g = m.systems
		g.immune = 999.
		await create_timer(2.2).timeout
		await shot("units")
		change_scene_to_file("res://scenes/debug/phantom_prime.tscn")
		await scene_changed
		m = current_scene
		g = m.systems
		g.immune = 999.
		g.here = Vector3i(1,0,5)
		g.boss.at = Vector3i(4,0,5)
		g.boss.position = m.world(g.boss.at)
		g.boss.goal = Vector3i.MAX
		g.refresh()
		m.ash.position = m.world(g.here)
		m.focus = m.ash.position
		m.camera.size = 12.8
		g.boss.prepare("DUAL PLASMA",1.35,1.45)
		await create_timer(.3).timeout
		await shot("prime")
		while g.boss.attack=="DUAL PLASMA":
			await process_frame
		await shot("plasma")
		# Exercise the actual pickup, weapon controls and damage path.
		for c in g.loot.keys():
			if g.loot[c] in ["ARC-X","+3","BOMB","RANGE","LIFE"]:
				g.destroy(c)
				g.here = c
				g.collect()
		g.here = Vector3i(1,0,5)
		g.refresh()
		assert(g.rifle.ammo==14)
		g.rifle.toggle_weapon()
		g.rifle.advance(2.)
		g.rifle.request_fire()
		g.rifle.advance(.02)
		print("ARC ammo ",g.rifle.ammo," armor ",g.boss.armor)
		assert(g.rifle.ammo==13 and g.boss.armor==48)
		print("PASS pickups and ARC-X")
	print("PASS captures")
	quit()
