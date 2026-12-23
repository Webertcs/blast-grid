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

func shot(key):
	await RenderingServer.frame_post_draw
	var image = root.get_texture().get_image()
	image.save_png("res://.godot/qa/v73_"+key+".png")
	image.resize(640,360)
	image.save_png("res://.godot/qa/small73_"+key+".png")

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

func run():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.godot/qa/"):
		quit(2)
		return
	seed(73)
	await lab()
	await walk("z",-16.8)
	ash.touch_direction = Vector2.UP
	await frames(30)
	assert(g.here==Vector3i(0,5,-7) and g.gate.phase==0)
	await shot("gate")
	await walk("x",-20.)
	await walk("x",20.)
	await walk("x",0.)
	print("PASS locked gate both ways ",ash.position)
	await walk("z",12.)
	for side in [-1,1]:
		await walk("x",19.2*side)
		await walk("z",-.2)
		assert(g.here.y==5)
		await walk("z",12.1)
		assert(g.here.y==0)
	print("PASS all stairs by input")
	for kind in [0,3,2,1]:
		await lab()
		assert(g.spawn(kind,Vector3i(4,0,8)))
		var e = g.enemies[0]
		e.stunned = 30.
		ash.touch_direction = Vector2.RIGHT
		ash.touch_nitro_requested = true
		for angle in [-PI/2,0.,PI/2]:
			e.rotation.y = angle
			await frames(66)
			var gap = ash.position.distance_to(e.position)
			print("contact ",kind," angle ",angle," gap ",gap)
			assert(gap>=e.RADII[kind]+.34 and gap<e.RADII[kind]+.54)
			assert(ash.test_move(ash.global_transform,Vector3.RIGHT*.24))
			assert(g.lives==3)
			if angle>0.:
				break
			ash.touch_direction = Vector2.LEFT
			await frames(18)
			ash.touch_direction = Vector2.RIGHT
		ash.touch_direction = Vector2.ZERO
		e.stunned = 0.
		e.next = 0.
		await frames(57)
		assert(g.lives==2,str(kind,g.lives,e.attack))
		print("PASS attack ",kind)
		if kind==2:
			var armor = e.armor
			e.hit(1,ash.position)
			assert(e.armor==armor-1)
			print("PASS heavy guard frontal damage")
		if kind==3:
			var before = e.position.x
			m.get_child(-1).activate()
			await frames(22)
			assert(e.stunned>g.gameplay_clock and e.position.x>before+.5 and e.charge==0.)
			print("PASS repulsion and stun")
	await lab()
	assert(g.spawn(3,Vector3i(4,0,8)))
	var elite = g.enemies[0]
	elite.next = 3.3
	await frames(210)
	assert(elite.attack=="CHARGE",str(elite.position,elite.attack))
	ash.touch_direction = Vector2.UP
	await frames(60)
	assert(g.lives==3)
	print("PASS evaded charge")
	for kind in [0,1,2,3]:
		await lab()
		assert(g.spawn(kind,Vector3i(0,5,-4)))
		var last = g.enemies[0]
		var start_dash = Vector3.ZERO
		for frame in 1150:
			if last.charge>g.gameplay_clock and start_dash==Vector3.ZERO:
				start_dash = last.position
			if g.lives<3:
				break
			await physics_frame
		assert(g.lives<3,str(kind,last.position,last.at,last.goal))
		if kind==3:
			assert(start_dash!=Vector3.ZERO and start_dash.distance_to(last.position)>1.,str(start_dash,last.position))
		print("PASS lone attacker crosses stairs ",kind," position ",last.position)
	change_scene_to_file("res://scenes/debug/phantom_enemies.tscn")
	await scene_changed
	g = current_scene.systems
	await frames(165)
	assert(g.enemies.any(func(e):return e.kind!=1 and e.alert>g.gameplay_clock))
	await shot("squad")
	await frames(200)
	assert(g.lives<3)
	print("PASS squad alarm and combat")
	quit()
