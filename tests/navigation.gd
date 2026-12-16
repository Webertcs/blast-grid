extends SceneTree
const Progress = preload("res://scripts/components/game_progress.gd")
var failures := 0
var checks := 0

func _initialize():
	run.call_deferred()

func check(ok: bool, title: String):
	checks += 1
	if not ok:
		failures += 1
		push_error("FAILED " + title)

func run():
	var args := OS.get_cmdline_user_args()
	var frames := 3600 if args.is_empty() else int(args[0])
	var rng_seed := 42 if args.size() < 2 else int(args[1])
	for path in [Progress.FACTORY, Progress.LABORATORY]:
		seed(rng_seed)
		change_scene_to_file(path)
		await scene_changed
		await physics_frame
		var game = get_first_node_in_group("enemies").get_parent()
		# No attacks or death during a navigation sample. Keep all robot collisions.
		game.set_physics_process(false)
		current_scene.set_physics_process(false)
		var ash = game.ash
		ash.set_physics_process(false)
		ash.collision_layer = 0
		ash.position = Vector3(30,0,30)
		var anchors := {}
		var quiet := {}
		var longest := {}
		for robot in game.sentinels:
			anchors[robot] = robot.position
			quiet[robot] = 0
			longest[robot] = 0
		for frame in frames:
			await physics_frame
			for robot in game.sentinels:
				if robot.position.distance_to(anchors[robot]) > 0.22:
					anchors[robot] = robot.position
					quiet[robot] = 0
				else:
					quiet[robot] += 1
					longest[robot] = maxi(longest[robot], quiet[robot])
					if quiet[robot] == 90:
						for axis in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
							var probe := KinematicCollision3D.new()
							if robot.test_move(robot.global_transform,axis * 0.55,probe):
								print("BLOCK probe ",axis," ",probe.get_travel()," ",probe.get_normal()," ", probe.get_collider().position)
						var hit = robot.get_last_slide_collision()
						print("BLOCK ", robot.get_script().resource_path, " ",robot.position," velocity ",robot.velocity," hit ",hit.get_collider() if hit else null," wanted ",robot.get("waypoint"))
		print("SUMMARY ", path, " max frames inside 0.22 ",longest.values())
		for robot in game.sentinels:
			check(longest[robot] < 90, "no extended standstill")
		await corridors(game)
	current_scene.queue_free()
	for i in 15:
		OS.delay_msec(10)
		await process_frame
	print("CHECKS ", checks," FAILURES ", failures)
	quit(1 if failures else 0)

func corridors(game):
	# Test fixtures position actors once. Only their own physics moves them afterwards.
	for robot in game.sentinels:
		robot.queue_free()
	game.sentinels.clear()
	await physics_frame
	var titan = preload("res://scripts/enemies/titan.gd").new()
	titan.position = Vector3(1.55,0.55,0)
	game.add_child(titan)
	titan.direction = Vector3.RIGHT
	titan.turn_timer = 4
	check(titan.test_move(titan.global_transform,Vector3.RIGHT*0.5), "pillar remains solid")
	check(titan.test_move(titan.global_transform,Vector3.LEFT*0.5), "opposite pillar solid")
	var bounded := true
	for i in 48:
		var before: Vector3 = titan.position
		await physics_frame
		bounded = bounded and titan.position.distance_to(before) <= 1.3/60.0 + 0.002
	check(bounded and absf(titan.position.z)>0.85, "Titan turns along narrow corridor at regular speed")
	titan.queue_free()
	await physics_frame
	var guard = preload("res://scripts/enemies/sentinel.gd").new()
	guard.position = Vector3(-4.65,0.55,1.55)
	game.add_child(guard)
	guard.direction = Vector3.RIGHT
	guard.turn_timer = 4
	for i in 60:
		await physics_frame
	check(guard.position.x > -2.8, "free passage")
	var incoming = preload("res://scripts/enemies/titan.gd").new()
	incoming.position = Vector3(0,0.55,1.55)
	game.add_child(incoming)
	incoming.direction = Vector3.LEFT
	incoming.turn_timer = 4
	var separation := INF
	for i in 110:
		await physics_frame
		separation = minf(separation, guard.position.distance_to(incoming.position))
	print("SUMMARY head-on min ",separation, " end ",guard.position," ",incoming.position)
	check(separation >= 0.92 and guard.position.distance_to(incoming.position)>1.45, "head-on patrols separate without crossing")
	incoming.queue_free()
	guard.set_physics_process(false)
	guard.position = Vector3(-1.55,0.55,1.55)
	var stuck = preload("res://scripts/enemies/hunter.gd").new()
	stuck.position = Vector3(-2.41,0.55,1.55)
	stuck.target = game.ash
	game.add_child(stuck)
	stuck.waypoint = guard.position
	var escaped := false
	for i in 75:
		await physics_frame
		escaped = escaped or stuck.recovery_goal != Vector3.INF
	check(escaped and stuck.position.distance_to(guard.position)>1.5, "occupied waypoint recovery")
	guard.queue_free()
	stuck.queue_free()
	await physics_frame
	# Force a stale waypoint into a pillar. The reactive watchdog, rather
	# than the advance robot-to-robot probe, must break this deadlock.
	var stale = preload("res://scripts/enemies/hunter.gd").new()
	stale.position = Vector3(-1.55,0.55,0)
	stale.target = game.ash
	game.add_child(stale)
	stale.waypoint = Vector3(0,0.55,0)
	var recovered := false
	var respected_wall := true
	for i in 75:
		await physics_frame
		recovered = recovered or stale.recovery_goal != Vector3.INF
		if absf(stale.position.z) < 0.92 and stale.position.x > -1.33:
			respected_wall = false
	check(recovered and absf(stale.position.z) > 0.65, "stale path abandoned")
	check(respected_wall, "recovery respects pillar boundary")
	stale.queue_free()
	await physics_frame
	var hunter = preload("res://scripts/enemies/hunter.gd").new()
	hunter.position = Vector3(-1.55,0.55,-1.55)
	hunter.target = game.ash
	game.ash.position = Vector3(3.1,0,-1.55)
	game.add_child(hunter)
	game.sentinels.append(hunter)
	hunter.set_physics_process(false)
	hunter.refresh_obstacles()
	var cell := Vector2i(0,-1)
	check(hunter.grid.is_point_solid(cell), "crate blocks A*")
	check(hunter.test_move(hunter.global_transform, Vector3.RIGHT*1.55), "crate blocks body")
	game.explode(Vector3(-1.55,0.32,-1.55))
	await physics_frame
	await physics_frame
	check(not hunter.grid.is_point_solid(cell), "destroyed crate opens A*")
	check(not hunter.test_move(hunter.global_transform, Vector3.RIGHT*1.55), "no residual collision")
	hunter.set_physics_process(true)
	for i in 55:
		await physics_frame
	check(hunter.position.x > 0.6, "hunter crosses cleared cell")
	hunter.queue_free()
	game.sentinels.clear()
	await physics_frame
	game.spawn_colossus()
	var boss = game.sentinels[0]
	boss.position = Vector3(-1.55,0.55,-1.55)
	boss.cooldown = 10.0
	for i in 55:
		await physics_frame
	check(boss.position.x > 0.45, "Colossus crosses cleared cell")
