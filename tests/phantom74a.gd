extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.godot/qa/"):
		quit(2)
		return
	seed(74)
	change_scene_to_file("res://scenes/levels/phantom_complex_07.tscn")
	await scene_changed
	var g = current_scene.systems
	assert(g.lives==3 and g.capacity==1 and g.reach==2)
	assert(g.loot.values().count("VITAL CORE")<=1)
	for key in ["LIFE","VITAL CORE","VITAL CORE","BOMB","RANGE"]:
		var c = g.here
		g.loot[c] = key
		g.drops[c] = Node3D.new()
		g.add_child(g.drops[c])
		var count = g.stats.pickups
		if key in ["LIFE","VITAL CORE"]:
			g.lives = 3
			g.collect()
			assert(c in g.drops and c in g.loot and g.stats.pickups==count)
			g.lives = 2 if count==2 else 1
		g.collect()
		assert(g.lives==(2 if key=="LIFE" else 3) and not c in g.drops)
	assert(g.capacity==2 and g.reach==3)
	print("PASS official stats, recovery and upgrades")
	change_scene_to_file("res://scenes/debug/phantom_arena.tscn")
	await scene_changed
	g = current_scene.systems
	await physics_frame
	var start = g.here
	g.plant(start)
	assert(g.blocked(start) and g.capacity==2 and g.reach==3)
	g.ash.touch_direction = Vector2.RIGHT
	for i in 36:
		await physics_frame
	assert(g.here.x>start.x)
	g.plant(g.here)
	g.ash.touch_direction = Vector2.LEFT
	for i in 36:
		await physics_frame
	g.ash.touch_direction = Vector2.ZERO
	assert(g.here==start and g.bombs.size()==2)
	for i in 82:
		await physics_frame
	assert(g.bombs.is_empty())
	print("PASS bomb exit, return, fuse and chain")
	change_scene_to_file("res://scenes/debug/phantom_arena.tscn")
	await scene_changed
	g = current_scene.systems
	assert(g.spawn(2,Vector3i(4,0,8)))
	var e = g.enemies[0]
	e.hit(1,e.position+e.global_basis.z)
	assert(e.armor==1 and e.has_node("BodyContact"))
	e.position = g.ash.position+Vector3.RIGHT*1.5
	e.at = g.cell(e.position)
	e.prepare("IMPACT",.58,e.melee_range())
	e.execute()
	current_scene.get_child(-1).activate()
	assert(e.stunned>e.clock and e.pushing)
	e.hit(1,e.position-e.global_basis.z)
	assert(e.armor==0)
	print("PASS heavy guard frontal damage, impact and repulsor")
	assert(g.spawn(4,Vector3i(4,0,8)))
	var prime = g.boss
	var b = Vector3i(3,0,8)
	var dest = Vector3i(2,0,8)
	g.plant(b)
	var deadline = g.bombs[b][1]
	prime.prepare("BOMB KICK",.82,2.4)
	prime.execute()
	assert(not b in g.bombs and g.bombs[dest][1]==deadline)
	print("PASS kick preserves fuse")
	await process_frame
	unload_current_scene()
	for i in 10:
		await process_frame
		OS.delay_msec(15)
	quit()
