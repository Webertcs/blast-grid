extends SceneTree
const P = preload("res://scripts/components/game_progress.gd")

var m
var g
func _initialize():
	run.call_deferred()

func place(c):
	g.here = c
	m.ash.position = m.world(c)
	g.refresh()

func run():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.godot/qa/"):
		quit(2)
		return
	seed(700)
	P.save_setting("touch",true)
	P.save_result(12345,2,90,"cryo")
	load("res://scripts/ui/mission_result.gd").enter_phantom(self)
	await scene_changed
	assert(current_scene.campaign)
	current_scene.skip.pressed.emit()
	await scene_changed
	assert(current_scene.scene_file_path==P.PHANTOM and P.setting("seen_cryo_phantom",false))
	m = current_scene
	g = m.systems
	g.immune = 1000.
	print("PASS skip and campaign, routes ",g.paths.size()," nodes ",m.cells.size()," crates ",m.boxes.size()," walls ",m.walls.size())
	var footprint = {}
	assert(m.EXIT in g.paths and m.boxes.size()==36)
	for c in m.cells:
		var key = Vector2i(c.x,c.z)
		assert(not footprint.has(key))
		footprint[key] = true
		if c in m.walls:
			continue
		if c in m.boxes:
			assert(m.DIR.any(func(d): return m.link(c,d) in g.paths),str(c))
		else:
			assert(c in g.paths,str(c))
		for d in m.DIR:
			var n = m.link(c,d)
			if n!=Vector3i.MAX:
				assert(m.link(n,-d)==c,str(c,d,n))
	assert(g.enemies.size()==12 and g.loot.values().count("+3")==3 and g.loot.values().count("ARC-X")==1)
	for c in g.loot:
		assert(c in m.boxes)
	for x in [-8,0,8]:
		for z in range(6):
			assert(Vector3i(x,5-z,z) in g.paths)
	for side in [-1,1]:
		var bridge = Vector3i(3*side,5,-4)
		assert(bridge in g.paths and m.link(bridge,Vector3i.FORWARD)==Vector3i.MAX)
		g.plant(bridge)
		assert(g.bombs[bridge][0].find_child("BombWarningLight",true,false)!=null)
		g.detonate(bridge)
		assert(Vector3i(3*side,5,-7) not in g.hazard)
		assert(Vector3i(4*side,5,-4) in g.hazard)
		g.hazard.clear()
	print("PASS single footprint, connectivity, loot, bridges and pits")
	var traversed = 0
	var stopped = 0
	var rect = root.get_visible_rect()
	for c in g.paths.keys():
		m.ash.position = m.world(c)
		m._process(2.)
		for h in [0.,1.8]:
			var uv = m.camera.unproject_position(m.ash.position+Vector3.UP*h)/rect.size
			assert(uv.x>.02 and uv.x<.98 and uv.y>.08 and uv.y<.97,str(c,uv))
		for d in m.DIR:
			var n = m.link(c,d)
			g.here = c
			m.ash.position = m.world(c)
			for step in 24:
				m.ash.position += g.motion_step(Vector3(d)*6.,1./60.)/60.
			if g.blocked(n):
				assert(g.here==c,str(c,d))
				stopped+=1
			else:
				assert(g.here==n and m.ash.position.distance_to(m.world(n))<.002,str(c,d,n,m.ash.position))
				traversed+=1
	print("PASS physical edges ",traversed," blocked ",stopped," camera framing")
	place(m.START)
	var low = Vector3i(1,0,1)
	var high = Vector3i(1,5,0)
	g.plant(low)
	g.plant(high)
	g.detonate(low)
	assert(high in g.bombs and not high in g.hazard)
	g.detonate(high)
	g.hazard.clear()
	var bottom = Vector3i(0,0,5)
	var top = Vector3i(0,5,0)
	g.plant(bottom)
	g.plant(Vector3i(0,3,2))
	g.detonate(bottom)
	assert(g.bombs.is_empty() and top in g.hazard)
	g.hazard.clear()
	g.plant(top)
	g.detonate(top)
	assert(Vector3i(0,2,3) in g.hazard)
	assert(not g.clear_ray(m.world(low),m.world(high)))
	assert(not g.clear_ray(m.world(Vector3i(2,0,4)),m.world(Vector3i(4,0,4))))
	print("PASS separate decks, chains, stairs, blocked ARC")
	g.hazard.clear()
	place(bottom)
	var pad = g.presentation.touch
	pad.press_at(3,pad.pad()+Vector2.UP*pad.radius())
	pad.press_at(4,pad.nitro_button())
	for i in 82:
		await physics_frame
	pad.reset_input()
	print("UP ",g.here," ",m.ash.position)
	assert(g.here.y==5)
	m.ash.touch_direction = Vector2.DOWN
	for i in 201:
		await physics_frame
	m.ash.touch_direction = Vector2.ZERO
	assert(g.here.y==0)
	print("PASS touch, nitro and stairs")
	place(low)
	var drone = g.enemies[6]
	drone.at = high
	drone.position = m.world(high)
	var guard = g.enemies[10]
	guard.at = Vector3i(2,0,1)
	guard.position = m.world(guard.at)
	var pulse = m.get_child(-1)
	pulse.activate()
	assert(drone.stunned==0 and guard.stunned>0 and not guard.shield.visible)
	assert(is_equal_approx(pulse.ready_at-g.gameplay_clock,45.))
	print("PASS pulse filter")
	for e in g.enemies.duplicate():
		g.killed(e)
	await create_timer(3.25).timeout
	assert(g.wave==2 and g.enemies.size()==12)
	for e in g.enemies.duplicate():
		g.killed(e)
	await create_timer(3.25).timeout
	assert(g.boss and g.boss.armor==50)
	print("PASS waves and Prime")
	place(Vector3i(0,5,-2))
	var prime = g.boss
	prime.at = Vector3i(0,5,-4)
	prime.position = m.world(prime.at)
	prime.goal = Vector3i.MAX
	for move in prime.MOVES:
		prime.prepare(move,.8,2.)
		prime.execute()
	prime.interrupt()
	assert(prime.hidden_until==0 and prime.goal==Vector3i.MAX)
	prime.open_until = 0.
	for i in 10:
		g.plant(Vector3i(0,5,-3))
		g.detonate(Vector3i(0,5,-3))
	assert(g.boss==null and g.gate.phase==0)
	print("PASS Prime bomb-only damage, remaining ",g.enemies.size())
	for e in g.enemies.duplicate():
		g.killed(e)
	await create_timer(3.).timeout
	assert(g.gate.phase==g.gate.Phase.OPEN)
	place(m.EXIT)
	await create_timer(1.5).timeout
	var cfg = P.load_data()
	assert(cfg.get_value("cryo","score")==12345 and cfg.get_value("phantom","completed",false))
	print("PASS extraction save")
	change_scene_to_file(P.MENU)
	await scene_changed
	current_scene.show_levels()
	await process_frame
	var buttons = current_scene.find_children("*","Button",true,false).filter(func(b): return b.text=="REPLAY MISSION")
	buttons.back().pressed.emit()
	await scene_changed
	assert(current_scene.scene_file_path==P.PHANTOM)
	print("PASS replay")
	quit()
