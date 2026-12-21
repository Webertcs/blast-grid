extends SceneTree
const Progress = preload("res://scripts/components/game_progress.gd")
func _initialize():
	run.call_deferred()

func run():
	if not OS.get_user_data_dir().replace(String.chr(92),"/").contains("/.godot/qa/"):
		quit(2)
		return
	Progress.save_result(5555,3,112,"reactor")
	change_scene_to_file(Progress.CRYO)
	await scene_changed
	await physics_frame
	var level = current_scene
	var g = level.systems
	g.invulnerable_until = 999999
	var pulse = level.get_node("Repulsor")
	await create_timer(2.85).timeout
	assert(g.tactical_hud.banner.text.contains("NEW ABILITY UNLOCKED"))
	pulse.activate()
	assert(pulse.discharge.playing and pulse.discharge.stream.get_length()>1.)
	print("PASS official Repulsor")
	assert(g.sentinels.size()==10 and g.wave==1)
	for enemy in g.sentinels:
		assert(level.routes.has(level.cell(enemy.position)),str(enemy.position))
	assert(g.ammo_cells.size()==2 and g.chicken_positions.size()==4)
	assert(g.rifle_cell not in g.ammo_cells)
	for c in g.ammo_cells+[g.rifle_cell]:
		g.reveal_upgrade(level.boxes[c].position,5)
		g.gameplay_clock += .7
		level.ash.position = level.world(c)
		g.arsenal(.016)
	assert(g.rifle.equipped and g.rifle.ammo==11)
	level.ash.position = level.world(Vector2i(-9,9))
	g.rifle.toggle_weapon()
	for i in 120:
		g.rifle.advance(.016)
	g.rifle.request_fire()
	g.rifle.advance(.016)
	assert(g.rifle.ammo==11)
	g.rifle.toggle_weapon()
	for i in 120:
		g.rifle.advance(.016)
	assert(g.rifle.state==g.rifle.State.STOWED)
	print("PASS arsenal")
	for wave in [1,2]:
		for i in 65:
			await physics_frame
		for bot in g.sentinels.duplicate():
			for hit in 2:
				if bot in g.sentinels:
					g.explode(bot.position)
					g.update_sentinels()
		assert(g.sentinels.is_empty())
		g.check_level_victory()
		if wave==1:
			assert(g.wave==1 and not g.boss_spawned)
			g.gameplay_clock += 3.
			g.check_level_victory()
			assert(g.wave==2 and g.sentinels.size()==10)
			assert(g.sentinels.filter(func(b): return b.is_in_group("stalkers")).size()==2)
			for bot in g.sentinels:
				assert(bot.position.distance_to(level.ash.position)>=5.)
				assert(level.routes.has(level.cell(bot.position)))
		print("PASS wave ",wave)
	var boss = g.boss
	assert(boss.armor==40)
	assert(g.audio.samples.has("hum"))
	for tick in 1500:
		await physics_frame
		if boss.cycle>0:
			break
	assert(boss.cycle>0)
	boss.clear_marks()
	boss.attack = ""
	print("PASS natural flight cycle")
	for s in [boss.BEAM,boss.FIELD,boss.BARRAGE,boss.HEAT,boss.SWARM,boss.SLAM]:
		boss.arm(s)
		boss.resolve()
	assert(g.sentinels.size()==3)
	boss.state = boss.Flight.HIGH
	g.explode(boss.position)
	g.update_sentinels()
	assert(boss.armor==40)
	boss.state = boss.Flight.COOLING
	for i in 20:
		g.explode(boss.position)
		g.update_sentinels()
		assert(boss.armor==38-i*2)
	g.check_level_victory()
	assert(g.warden_down and not g.exit_unlocked)
	for bot in g.sentinels.duplicate():
		for i in 2:
			g.explode(bot.position)
			g.update_sentinels()
	g.check_level_victory()
	assert(g.exit_unlocked and not g.level_completed)
	level.ash.position = level.world(Vector2i(9,-9))
	g.check_level_victory()
	assert(g.crossing and not g.level_completed)
	await create_timer(1.35).timeout
	assert(g.level_completed)
	var cfg = Progress.load_data()
	assert(cfg.get_value("cryo","completed",false))
	assert(cfg.get_value("cryo","score",0)==g.score)
	assert(cfg.get_value("cryo","stars",-1)==g.stars)
	assert(cfg.get_value("reactor","score",0)==5555)
	print("PASS warden, extraction, save")
	await create_timer(1.15).timeout
	var buttons = g.find_children("*","Button",true,false).filter(func(b): return b.text=="REPLAY MISSION")
	assert(buttons.size()==1)
	buttons[0].pressed.emit()
	await scene_changed
	assert(current_scene.systems.wave==1 and current_scene.systems.sentinels.size()==10)
	var replay_game = current_scene.systems
	replay_game.invulnerable_until = 999999
	replay_game.reveal_upgrade(current_scene.boxes[replay_game.rifle_cell].position,42)
	current_scene.ash.position = current_scene.world(Vector2i(-9,4))
	replay_game.rifle.equip()
	replay_game.spawn_boss()
	replay_game.boss.position = current_scene.world(Vector2i(-9,6))+Vector3.UP*1.1
	replay_game.rifle.toggle_weapon()
	for tick in 120:
		await physics_frame
	replay_game.rifle.request_fire()
	replay_game.rifle.advance(.016)
	print("SHOT ",replay_game.rifle.state," ",replay_game.rifle.ammo," ",replay_game.boss.armor," ",replay_game.rifle.muzzle.global_position," ",replay_game.boss.position," ",replay_game.rifle.last_hit)
	assert(replay_game.rifle.ammo==4 and replay_game.boss.armor==38)
	print("PASS ARC-X fire")
	assert(Progress.load_data().get_value("cryo","score",0)==cfg.get_value("cryo","score"))
	print("PASS replay")
	change_scene_to_file(Progress.MENU)
	await scene_changed
	current_scene.show_levels()
	await process_frame
	var replay = current_scene.find_children("*","Button",true,false).filter(func(b): return b.text.contains("REPLAY MISSION"))
	assert(not replay.is_empty())
	replay.back().pressed.emit()
	await scene_changed
	assert(current_scene.scene_file_path==Progress.CRYO)
	print("PASS menu")
	quit()
