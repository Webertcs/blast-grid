extends SceneTree
const P = preload("res://scripts/components/game_progress.gd")
var g
var b
var lab
var m

func _initialize():
	run.call_deferred()

func arena():
	change_scene_to_file("res://scenes/debug/phantom_prime.tscn")
	await scene_changed
	m = current_scene
	lab = m.get_node("PrimeLab")
	g = m.systems
	b = g.boss
	assert(b.armor==50)
	await process_frame
	assert(b.at==Vector3i(0,0,6))
	lab.select_move(-1)
	b.next = 1000.
	assert(g.clear_ray(b.position,g.ash.position))

func run():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.godot/qa/"):
		quit(2)
		return
	seed(747)
	P.save_setting("low_fx",OS.has_environment("TEST_LOW_FX"))
	await arena()
	assert(not b.drive.reachable(Vector3i(3,0,4)))
	assert(not b.drive.reachable(Vector3i(4,5,-2)))
	for i in 4:
		g.lives = 3
		g.immune = 0.
		lab.select_move(i)
		await create_timer(.95).timeout
		assert(g.lives==3 and b.attack==b.MOVES[i])
		await create_timer(.32).timeout
		assert(b.drive.sequence==b.MOVES[i])
		if i==2:
			assert(b.drive.shots.size()==2)
		if i==0:
			var stamp = g.gameplay_clock
			paused = true
			for frame in 5:
				await process_frame
			assert(g.gameplay_clock==stamp)
			paused = false
		await create_timer(2.95).timeout
		print(b.MOVES[i]," lives ",g.lives," here ",g.here)
		assert(g.lives==2 and b.drive.burns.is_empty() and b.drive.shots.is_empty())
		print("PASS ",b.MOVES[i])
	g.lives = 3
	g.immune = 0.
	lab.select_move(0)
	await create_timer(1.2).timeout
	m.ash.touch_direction = Vector2.LEFT
	for i in 60:
		await physics_frame
		if m.ash.position.x<=-2.28:
			break
	m.ash.touch_direction = Vector2.ZERO
	await create_timer(1.9).timeout
	assert(g.here==Vector3i(-1,0,8) and g.lives==3)
	print("PASS sweep escape by movement")
	await arena()
	g.immune = 0.
	lab.select_move(2)
	await create_timer(1.25).timeout
	assert(b.drive.shots.size()==2)
	g.plant(Vector3i(0,0,7))
	await create_timer(1.8).timeout
	assert(g.lives==3 and b.drive.shots.is_empty())
	print("PASS plasma intercepted by obstacle")
	var reset = InputEventKey.new()
	reset.keycode = KEY_R
	reset.pressed = true
	lab._input(reset)
	await scene_changed
	await process_frame
	assert(current_scene.systems.boss.armor==50 and current_scene.systems.bombs.is_empty())
	print("PASS debug reset")
	await arena()
	g.immune = 1000.
	lab.select_move(5)
	await create_timer(1.2).timeout
	assert(b.hidden_until>b.clock)
	for i in 3:
		lab.select_move(6)
		await create_timer(1.2).timeout
	assert(b.calls==2 and g.enemies.size()<=5)
	for e in g.enemies.duplicate():
		if e!=b:
			g.killed(e)
	print("PASS cloak and finite reinforcements")
	lab.select_stage(1)
	b.hit(14,b.position)
	assert(b.stage==1 and b.armor==36)
	b.hit(1,b.position)
	assert(b.stage==2 and b.armor==35)
	b.hit(19,b.position)
	assert(b.stage==2 and b.armor==16)
	b.hit(1,b.position)
	assert(b.stage==3 and b.drive.pending_drive)
	var seen = []
	for i in 1550:
		await physics_frame
		if b.drive.sequence!="" and not b.drive.sequence in seen:
			seen.append(b.drive.sequence)
		if b.open_until>b.clock:
			break
	print("combo ",seen)
	assert(seen.size()==5 and b.open_until>b.clock)
	b.hit(2,b.position)
	assert(b.armor==11)
	print("PASS thresholds, combo and double damage")
	lab.select_stage(2)
	assert(b.armor==35)
	lab.select_stage(3)
	assert(b.armor==15)
	lab.select_move(2)
	await create_timer(1.25).timeout
	m.get_child(-1).activate()
	assert(b.stunned>b.clock and b.drive.shots.is_empty() and b.drive.events.is_empty())
	print("PASS stage controls and REPULSOR")
	await arena()
	g.immune = 1000.
	for i in 17:
		var c = Vector3i(0,0,7)
		g.plant(c)
		g.detonate(c)
	assert(g.boss==null)
	print("PASS bombs only, 50 armor")
	unload_current_scene()
	for i in 10:
		await process_frame
		OS.delay_msec(15)
	quit()
