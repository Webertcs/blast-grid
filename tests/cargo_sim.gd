extends SceneTree
const Progress = preload("res://scripts/components/game_progress.gd")

func _initialize():
	run.call_deferred()

func run():
	if not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(ProjectSettings.globalize_path("res://.godot/qa/").replace("\\","/")):
		quit(2)
		return
	for n in [42,81,456,789]:
		seed(n)
		change_scene_to_file(Progress.CARGO)
		await scene_changed
		await physics_frame
		var g = current_scene.systems
		var robots = g.sentinels.duplicate()
		var start = Time.get_ticks_msec()
		var anchor = {}
		var quiet = {}
		var longest = 0
		for r in robots:
			anchor[r] = r.position
			quiet[r] = 0
		g.set_physics_process(false)
		g.ash.set_physics_process(false)
		g.ash.position = Vector3(30,0,30)
		for frame in 10800:
			await physics_frame
			for r in robots:
				if r.position.distance_to(anchor[r])>0.22:
					anchor[r] = r.position
					quiet[r] = 0
				else:
					quiet[r] += 1
					longest = maxi(longest,quiet[r])
		print("NAV ",n," max idle frames ",longest," ms ",Time.get_ticks_msec()-start)
		if longest>=90:
			push_error("Stall on seed %d"%n)
		g.ash.position = Vector3(-10.85,0,10.85)
		g.ash.set_physics_process(true)
		g.set_physics_process(true)
		g.invulnerable_until = 9999999
		var placements = 0
		for frame in 10800:
			await physics_frame
			if frame%90==0:
				g.ash.touch_direction = [Vector2.RIGHT,Vector2.UP,Vector2.LEFT,Vector2.DOWN].pick_random()
			if frame%145==0:
				g.place_bomb()
				placements += g.active_bombs
		print("PLAY ",n," bombs ",placements," destroyed ",g.stats.robots," score ",g.score," crates ",g.stats.crates)
		# Isolate the boss after the live sample and run each stage with active ASH.
		for r in g.sentinels:
			r.queue_free()
		g.sentinels.clear()
		g.boss_spawned = false
		g.check_level_victory()
		var boss = g.sentinels[0]
		var stages = []
		for armor in [16,10,4]:
			boss.armor = armor
			var cycles = boss.cycle
			for frame in 1800:
				await physics_frame
				if frame%120==0:
					g.ash.touch_direction = [Vector2.RIGHT,Vector2.UP,Vector2.LEFT,Vector2.DOWN].pick_random()
			stages.append(boss.cycle-cycles)
		print("BOSS ",n," attacks ",stages)
	print("SIM COMPLETE")
	quit()
