extends SceneTree

const Progress = preload("res://scripts/components/game_progress.gd")
const Grid = preload("res://scripts/systems/arena_grid.gd")

func _initialize():
	run.call_deferred()

func run():
	if not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(ProjectSettings.globalize_path("res://.godot/qa/").replace("\\","/")):
		quit(2)
		return
	var failures = 0
	var vulnerable = "--vulnerable" in OS.get_cmdline_user_args()
	for n in [42,81,456,789,137,231,321,882]:
		seed(n)
		change_scene_to_file(Progress.CARGO)
		await scene_changed
		var g = current_scene.systems
		for r in g.sentinels:
			r.queue_free()
		g.sentinels.clear()
		g.check_level_victory()
		g.max_bombs = 3
		g.blast_range = 4
		if not vulnerable:
			g.invulnerable_until = 99999999
		var placed = 0
		var step = Vector3.INF
		var elapsed = 0
		for frame in 21600:
			await physics_frame
			elapsed = frame
			if g.level_completed or g.game_over:
				break
			var ash = g.ash
			var goal = Vector3(Grid.EDGE,0,-Grid.EDGE)
			var best = INF
			for r in g.sentinels:
				var d = ash.position.distance_to(r.position)
				if d<best:
					best = d
					goal = r.position
			if frame%66==0 and best<4.7:
				var before = g.active_bombs
				g.place_bomb()
				placed += g.active_bombs-before
			if frame%10==0:
				var here = g.motion.cell(ash.position)
				var dest = g.motion.cell(goal)
				var route = g.lanes.get_id_path(here,dest,true)
				if not route.is_empty():
					var tile = route[mini(1,route.size()-1)]
					step = Vector3(tile.x,0,tile.y)*Grid.STEP
				if best<(3.65 if n in [137,231,321,882] else 1.98) or (frame%300<80 and not g.exit_unlocked):
					var choices = []
					for axis in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
						var tile = here+axis
						if Grid.REGION.has_point(tile) and not g.lanes.is_point_solid(tile):
							choices.append(Vector3(tile.x,0,tile.y)*Grid.STEP)
					if not choices.is_empty():
						step = choices.pick_random()
			if step!=Vector3.INF:
				var offset = step-ash.position
				ash.touch_direction = Vector2(offset.x,offset.z).limit_length(1.)*minf(1.,offset.length()*4.)
		print("DUEL ",n," time ",snappedf(elapsed/60.,.1)," bombs ",placed," pack ",g.pack.spawned," kills ",g.stats.robots," extracted ",g.level_completed," counts ",g.combat_counts)
		if not g.level_completed and not (vulnerable and g.game_over):
			failures += 1
	print("SIM COMPLETE failures ",failures)
	quit(1 if failures else 0)
