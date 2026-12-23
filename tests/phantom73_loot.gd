extends SceneTree
var m
var g
var ash

func _initialize():
	run.call_deferred()

func frames(count):
	for i in count:
		await physics_frame

func lab():
	change_scene_to_file("res://scenes/debug/phantom_arena.tscn")
	await scene_changed
	m = current_scene
	g = m.systems
	ash = m.ash
	ash.touch_run = true
	await frames(3)

func walk(axis,target):
	var index = 0 if axis=="x" else 2
	var signum = signf(target-ash.position[index])
	ash.touch_direction = (Vector2.RIGHT if index==0 else Vector2.DOWN)*signum
	for i in 500:
		if (target-ash.position[index])*signum<.052:
			break
		await physics_frame
	ash.touch_direction = Vector2.ZERO
	await frames(2)
	assert(absf(ash.position[index]-target)<.12,str(axis,target,ash.position))

func travel(target):
	var path = []
	var cursor = target
	while cursor!=g.here:
		assert(cursor in g.paths,str(target,cursor))
		path.push_front(cursor)
		cursor = g.paths[cursor]
	for c in path:
		if c.x!=g.here.x:
			await walk("x",m.world(c).x)
		else:
			await walk("z",m.world(c).z)
		assert(g.here==c,str(g.here,c))

func run():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.godot/qa/"):
		quit(2)
		return
	seed(73)
	await lab()
	g.immune = 1000.
	var total = g.loot.size()
	while not m.boxes.is_empty():
		var nearest = Vector3i.MAX
		var best = INF
		for c in m.boxes:
			for d in m.DIR:
				var n = m.link(c,d)
				if n in g.paths and n!=m.EXIT:
					var cost = m.world(n).distance_squared_to(ash.position)
					if cost<best:
						best = cost
						nearest = n
		assert(nearest!=Vector3i.MAX)
		await travel(nearest)
		var before = m.boxes.size()
		g.bomb_requested = true
		await frames(178)
		assert(m.boxes.size()<before)
		for key in g.drops.keys():
			if key in g.drops:
				await travel(key)
				assert(not key in g.drops)
		print("remaining boxes ",m.boxes.size()," loot ",g.loot.size())
	assert(g.loot.is_empty() and g.stats.crates==36 and g.rifle.ammo==14)
	print("PASS 36 crates and ",total," pickups via physical movement")
	quit()
