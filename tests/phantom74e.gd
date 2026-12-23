extends SceneTree
const P = preload("res://scripts/components/game_progress.gd")
var g
var m

func _initialize():
	run.call_deferred()

func load_map(path):
	change_scene_to_file(path)
	await scene_changed
	m = current_scene
	g = m.systems
	await physics_frame

func frames(n):
	for i in n:
		await physics_frame

func take(key):
	g.here = g.loot.find_key(key)
	g.destroy(g.here)
	g.collect()

func remove_wave():
	for e in g.enemies.duplicate():
		g.killed(e)

func run():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.godot/qa/"):
		quit(2)
		return
	P.save_setting("low_fx",false)
	seed(7405)
	await load_map(P.PHANTOM)
	assert(g.lives==3 and g.capacity==1 and g.reach==2)
	var layouts = {}
	for i in 20:
		seed(740500+i)
		g.distribute_loot()
		var values = g.loot.values()
		assert(values.count("BOMB")==3 and values.count("RANGE")==3 and values.count("ARC-X")==1 and values.count("+3")==1)
		assert(values.count("LIFE")==3 and values.count("VITAL CORE")<=1)
		for c in g.loot:
			assert(c in m.boxes and m.DIR.any(func(d): return m.link(c,d) in g.paths))
		layouts[str(g.loot)] = true
	assert(layouts.size()==20)
	print("PASS 20 distinct distributions, accessible rewards")
	assert(g.enemies.size()==12 and g.enemies.filter(func(e): return e.armed).size()==2)
	for i in 3:
		take("BOMB")
		take("RANGE")
	take("+3")
	take("ARC-X")
	assert(g.capacity==4 and g.reach==5 and g.rifle.ammo==8 and g.rifle.capacity==8)
	g.here = m.START
	g.refresh()
	print("PASS upgrades, cartridge first, 4/5/8")
	remove_wave()
	await frames(195)
	assert(g.enemies.size()==16 and g.enemies.filter(func(e): return e.armed).size()==2)
	print("PASS waves 12 and 16, two payloads each")
	await load_map("res://scenes/debug/phantom_arena.tscn")
	var h = g.pressure
	print("SITES ",h.sites)
	assert(h.sites.size()>=6 and h.sites.any(func(c): return c.y==5))
	for c in h.sites:
		assert(h.alternate(c) and h.escape(c))
	for mode in [true,false]:
		g.gameplay_clock = h.next_event+.01
		await frames(2)
		var c = h.hot
		assert(c!=Vector3i.MAX and h.electric==mode)
		g.plant(c)
		var deadline = g.bombs[c][1]
		m.ash.position = m.world(c)
		g.here = c
		g.lives = 3
		g.immune = 0.
		await frames(85)
		assert(g.lives==3)
		await frames(24)
		assert(g.lives==2 and g.bombs[c][1]==deadline)
		g.detonate(c)
		assert(c in g.hazard and g.lives==2)
		await frames(82)
		assert(h.hot==Vector3i.MAX and c not in g.hazard)
		m.ash.position = m.world(m.START)
		g.here = m.START
	print("PASS alternate routes, warning, electricity, fire, fuse, overlapping damage and recovery")
	await load_map("res://scenes/debug/phantom_arena.tscn")
	assert(g.spawn(1,Vector3i(4,0,8)))
	var drone = g.enemies[0]
	g.gameplay_clock = 4.2
	drone.next = 0.
	await frames(49)
	assert(g.pressure.mine and not drone.armed)
	m.ash.touch_direction = Vector2.LEFT
	m.ash.touch_nitro_requested = true
	await frames(18)
	assert(m.ash.nitro_remaining>0. and m.ash.position.x < -1.6)
	m.ash.touch_direction = Vector2.ZERO
	await frames(64)
	assert(not g.pressure.mine and g.lives==3)
	print("PASS drone charge and NITRO escape")
	await load_map("res://scenes/debug/phantom_arena.tscn")
	assert(g.spawn(3,Vector3i(4,0,8)))
	var elite = g.enemies[0]
	elite.next = 0.
	for i in 160:
		await physics_frame
		if elite.attack=="CHARGE":
			break
	assert(elite.warning is MeshInstance3D)
	await frames(16)
	assert(elite.sensors.emission_energy_multiplier>1.)
	m.get_child(-1).activate()
	assert(elite.stunned>g.gameplay_clock and elite.attack=="" and not elite.warning)
	await frames(110)
	for i in 180:
		await physics_frame
		if elite.attack=="CHARGE":
			break
	assert(elite.attack=="CHARGE")
	m.ash.touch_direction = Vector2.UP
	await frames(58)
	m.ash.touch_direction = Vector2.ZERO
	await frames(42)
	assert(g.lives==3 and elite.charge==0.)
	print("PASS Elite warning, REPULSOR and normal sidestep")
	await load_map(P.PHANTOM)
	take("ARC-X")
	assert(g.rifle.ammo==5)
	take("+3")
	assert(g.rifle.ammo==8)
	g.here = m.START
	g.refresh()
	g.immune = 1000.
	remove_wave()
	await frames(195)
	remove_wave()
	await frames(195)
	var b = g.boss
	assert(b.armor==50 and b.MOVES.size()==9)
	var c = b.at
	g.plant(c)
	g.detonate(c)
	assert(b.armor==47)
	b.open_until = b.clock+.5
	g.plant(c)
	g.detonate(c)
	assert(b.armor==41)
	b.open_until = 0.
	for i in 14:
		g.plant(c)
		g.detonate(c)
	assert(not g.boss)
	print("PASS ARC-X first, nine moves, 3/6 damage and bombs-only victory")
	await frames(215)
	assert(g.gate.phase==g.gate.Phase.OPEN)
	g.here = Vector3i(0,5,-2)
	m.ash.position = m.world(g.here)
	g.refresh()
	m.ash.touch_run = true
	m.ash.touch_direction = Vector2.UP
	for i in 210:
		await physics_frame
		if g.crossing:
			break
	assert(g.crossing and P.load_data().get_value("phantom","completed",false))
	print("PASS extraction and saving")
	await frames(100)
	unload_current_scene()
	for i in 10:
		await process_frame
		OS.delay_msec(15)
	quit()
