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
	g.immune = 1000.
	assert(g.chambers.size()==2)

func clear_wave():
	for e in g.enemies.duplicate():
		g.killed(e)

func run():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.godot/qa/"):
		quit(2)
		return
	seed(74)
	P.save_result(12345,2,90,"cryo")
	P.save_setting("seen_cryo_phantom",true)
	P.save_setting("low_fx",false)
	await load_map("res://scenes/debug/phantom_arena.tscn")
	var a = g.chambers.values()[0]
	var b = g.chambers.values()[1]
	for d in [a,b]:
		assert(g.blocked(d.base) and d.outlet in g.paths and not g.blocked(d.outlet))
		assert(g.spawn(2,d.outlet))
		g.enemies.back().stunned = 100.
	var e = g.enemies[0]
	var other = g.enemies[1]
	assert(g.spawn(1,Vector3i(4,0,8)))
	var far = g.enemies.back()
	g.gameplay_clock = 14.95
	await create_timer(.12).timeout
	assert(e.chamber_source==a and other.chamber_source==b and far.chamber_source==null)
	assert(e.surfaces[0].material_override.shader==e.skin)
	e.hit(1,m.ash.position)
	assert(e.armor==1)
	g.gameplay_clock = 20.1
	await physics_frame
	await physics_frame
	assert(e.chamber_source==null and e.surfaces[0].material_override==null)
	print("PASS both pulses, range, vulnerability, visibility")
	e.armor = 2
	g.gameplay_clock = 30.2
	await physics_frame
	await physics_frame
	g.plant(a.outlet)
	g.detonate(a.outlet)
	assert(a.offline_until>60. and e.chamber_source==null and other.chamber_source==b)
	assert(g.blocked(a.base) and a.base not in g.hazard)
	paused = true
	var stamp = g.gameplay_clock
	for i in 5:
		await process_frame
	assert(stamp==g.gameplay_clock)
	paused = false
	g.gameplay_clock = a.offline_until-.1
	await physics_frame
	assert(not a.core.visible)
	await create_timer(.2).timeout
	assert(a.core.visible and a.offline_until==0. and e.chamber_source==a)
	print("PASS explosion, independent shutdown, pause, recovery")
	clear_wave()
	await physics_frame
	g.here = a.outlet
	m.ash.position = m.world(g.here)
	g.refresh()
	m.ash.touch_direction = Vector2.UP
	for i in 25:
		await physics_frame
	assert(g.here==a.outlet)
	m.ash.touch_direction = Vector2.DOWN
	for i in 36:
		await physics_frame
	assert(g.here.z>a.outlet.z)
	m.ash.touch_direction = Vector2.ZERO
	print("PASS solid chamber, exit by movement")
	P.save_setting("low_fx",true)
	await load_map(P.PHANTOM)
	assert(m.reduced)
	a = g.chambers.values()[0]
	b = g.chambers.values()[1]
	clear_wave()
	await create_timer(.12).timeout
	assert(a.charging and b.charging)
	g.plant(a.outlet)
	g.detonate(a.outlet)
	await create_timer(3.05).timeout
	assert(g.wave==2 and g.enemies.size()==16)
	assert(g.enemies.any(func(u): return u.at==b.outlet))
	assert(not g.enemies.any(func(u): return u.at==a.outlet))
	print("PASS reduced effects, charging, safe fallback, finite roster")
	clear_wave()
	await create_timer(3.25).timeout
	assert(g.boss and g.enemies.size()==1)
	g.gameplay_clock = 45.
	await physics_frame
	await physics_frame
	assert(g.boss.chamber_source==null)
	clear_wave()
	await create_timer(3.5).timeout
	assert(g.gate.phase==g.gate.Phase.OPEN)
	g.here = Vector3i(0,5,-2)
	m.ash.position = m.world(g.here)
	g.refresh()
	m.ash.touch_run = true
	m.ash.touch_direction = Vector2.UP
	for i in 220:
		await physics_frame
		if g.crossing:
			break
	m.ash.touch_direction = Vector2.ZERO
	await create_timer(1.6).timeout
	assert(g.crossing and P.load_data().get_value("phantom","completed",false))
	change_scene_to_file(P.MENU)
	await scene_changed
	current_scene.show_levels()
	await process_frame
	var buttons = current_scene.find_children("*","Button",true,false).filter(func(btn): return btn.text=="REPLAY MISSION")
	buttons.back().pressed.emit()
	await scene_changed
	assert(current_scene.scene_file_path==P.PHANTOM)
	for device in current_scene.systems.chambers.values():
		assert(device.offline_until==0. and device.next_pulse==15.)
	print("PASS extraction, save, replay, fresh chambers")
	g = current_scene.systems
	clear_wave()
	await create_timer(3.1).timeout
	assert(g.enemies.size()==16)
	for device in g.chambers.values():
		assert(g.enemies.any(func(u): return u.at==device.outlet))
	print("PASS both arrivals within existing roster")
	if is_instance_valid(g.presentation.music):
		g.presentation.music.stop()
	unload_current_scene()
	for i in 10:
		await process_frame
		OS.delay_msec(15)
	quit()




