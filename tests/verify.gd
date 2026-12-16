extends SceneTree
# Windows: set APPDATA and LOCALAPPDATA to a disposable directory under .godot/qa.
# Run Godot --headless --fixed-fps 60 --quit-after 1400 --script res://tests/verify.gd
const Progress = preload("res://scripts/components/game_progress.gd")
const Boost = preload("res://scripts/systems/boosts.gd")
const Stats = preload("res://scripts/systems/mission_stats.gd")
const Grid = preload("res://scripts/systems/arena_grid.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()
	create_timer(19.0).timeout.connect(func():
		push_error("Timed out before QA COMPLETE")
		quit(3)
	)

func check(ok: bool, title: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAILED: " + title)

func session():
	for node in current_scene.get_children():
		if node.has_method("place_bomb"):
			return node
	return null

func click(text: String) -> void:
	for node in current_scene.find_children("*", "Button", true, false):
		if node.text == text and node.is_visible_in_tree():
			node.pressed.emit()
			return
	check(false, "Missing button " + text)

func space_event(down: bool) -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	key.physical_keycode = KEY_SPACE
	key.pressed = down
	root.push_input(key)

func run() -> void:
	var folder := ProjectSettings.globalize_path("res://.godot/qa/").replace("\\", "/")
	var save := ProjectSettings.globalize_path(Progress.SAVE_PATH).replace("\\", "/")
	if not save.begins_with(folder) or FileAccess.file_exists(save):
		push_error("Use a fresh, isolated APPDATA under .godot/qa. Refusing save: " + save)
		quit(2)
		return
	var stats = Stats.new()
	check(stats.finish(240,3,240,500,200) == 3 and stats.bonus == 1100, "target boundary")
	check(stats.finish(240.01,3,240,500,200) == 2, "over target")
	check(stats.finish(119.1,1,240,500,200) == 1 and stats.bonus == 1300, "rounded time")
	var effects = Boost.new()
	check(effects.roll(0,0) == Boost.Kind.SHIELD and effects.roll(0.9,0) == -1, "drop rules")
	effects.activate(Boost.Kind.SPEED)
	check(effects.speed_factor() > 1.0, "speed boost")
	effects.tick(6.01)
	check(effects.speed_factor() == 1.0, "boost expiration")
	effects.activate(Boost.Kind.RECHARGE)
	check(is_equal_approx(effects.recharge(2.0),8.0), "recharge")
	Progress.save_setting("touch", true)
	change_scene_to_file(Progress.MENU)
	await scene_changed
	var menu = current_scene
	check(menu.current_page == "home", "home")
	menu.show_settings()
	await process_frame
	check(menu.find_children("*", "HSlider", true, false).size() == 4, "audio controls")
	var sliders = menu.find_children("*", "HSlider", true, false)
	sliders[1].value = 37
	check(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("MUSIC"))),0.37), "music level")
	menu.show_home()
	check(is_equal_approx(Progress.setting("volume_MUSIC",0.0),0.37), "volume persists on immediate exit")
	for i in 6:
		menu.show_tutorial(i)
		await process_frame
		var demo = null
		for node in menu.content.get_children():
			if node.has_method("set_touch"):
				demo = node
		if i == 2:
			var focused: Button
			var bomb_button: Button
			for button in menu.find_children("*","Button",true,false):
				if button.text == "BACK":
					focused = button
				if button.text == "BOMB":
					bomb_button = button
			focused.grab_focus()
			space_event(true)
			space_event(false)
			await process_frame
			check(menu.current_page == "tutorial" and is_instance_valid(demo) and demo.fuse > 0, "SPACE with BACK focused")
			if not is_instance_valid(demo):
				continue
			demo.replay()
			bomb_button.button_down.emit()
			bomb_button.button_up.emit()
			await process_frame
			check(demo.fuse > 0 and demo.bomb.visible, "tutorial BOMB tap")
		demo.set_touch("right",true)
		demo.set_touch("run",i == 1)
		demo.set_touch("nitro",i == 3)
		for tick in 130:
			demo._process(1.0/60.0)
			if demo.completed:
				break
		check(demo.completed, "tutorial completion %d" % i)
	menu.show_levels()
	check(not Progress.load_data().get_value("factory","completed",false), "first run")
	menu.start_factory()
	await scene_changed
	await physics_frame
	var game = session()
	var ash = game.ash
	check(game.sentinels.size() == 6 and get_nodes_in_group("destructible").size() == 27, "factory layout")
	for level in range(2,7):
		game.tactical_hud.set_snapshot(3,1,level,6,0,0.0)
		check(game.tactical_hud.values[2] == "%02d" % level and is_equal_approx(Grid.reach(level),level+0.45), "RANGE and reach")
	check(not game.ash.marker.rim.visible, "ASH has no permanent ring")
	for enemy in game.sentinels:
		check(not enemy.marker.rim.visible, "no permanent robot ring")
		enemy.set_physics_process(false)
	var touch = game.presentation.touch
	for screen in [Vector2(568,320),Vector2(844,390),Vector2(1024,768),Vector2(1366,768)]:
		root.content_scale_size = Vector2i(screen)
		root.size = Vector2i(screen)
		await process_frame
		await process_frame
		touch.size = screen
		check(touch.run_button().y - 0.6*touch.radius() > game.pause_menu.pause_button.get_global_rect().end.y, "pause clear of run")
		check(game.tactical_hud.size.x >= screen.x - 1, "hud width")
		check(touch.press_at(1,touch.pad()+Vector2.RIGHT*touch.radius()), "direction")
		check(touch.press_at(2,touch.run_button()) and ash.touch_run, "multitouch run")
		check(touch.press_at(3,touch.nitro_button()) and ash.touch_nitro_requested, "multitouch nitro")
		check(touch.press_at(4,touch.bomb_button()) and game.bomb_requested, "multitouch bomb")
		touch.reset_input()
		game.bomb_requested = false
		ash.touch_nitro_requested = false
	await physics_frame
	ash.touch_nitro_requested = true
	ash.touch_direction = Vector2.RIGHT
	await physics_frame
	check(ash.nitro_remaining > 0, "nitro active")
	game.pause_menu.toggle_pause()
	var before = ash.nitro_remaining
	await process_frame
	check(paused and ash.nitro_remaining == before, "pause freezes nitro")
	game.pause_menu.resume_run()
	check(not paused, "resume")
	ash.position = Vector3(-Grid.EDGE,0,Grid.EDGE)
	game.max_bombs = 2
	game.place_bomb()
	game.place_bomb()
	check(game.active_bombs == 1 and game.tactical_hud.values[1] == "1/2", "duplicate and HUD")
	ash.position.x += Grid.STEP
	game.place_bomb()
	check(game.active_bombs == 2 and game.tactical_hud.values[1] == "0/2", "second bomb")
	game.placed_bombs[game.placed_bombs.keys()[0]] = 0.1
	ash.position.x += 3 * Grid.STEP
	for i in 10:
		await physics_frame
	check(game.active_bombs == 0 and game.tactical_hud.values[1] == "2/2", "chain")
	var hit = game.find_blast_obstacle(Vector3(-Grid.STEP,0.32,0), Vector3.RIGHT, 2.45)
	check(is_equal_approx(hit.reach, 0.625), "pillar edge")
	var crate = get_nodes_in_group("destructible")[0]
	var origin = crate.global_position + Vector3(-Grid.STEP,-0.33,0)
	hit = game.find_blast_obstacle(origin, Vector3.RIGHT, 2.45)
	check(hit.obstacle == crate and is_equal_approx(hit.reach,0.625), "crate edge")
	game.explode(origin)
	var count = game.stats.crates
	game.explode(origin)
	check(count > 0 and game.stats.crates == count, "no double crate score")
	game.damage_zones.clear()
	game.next_upgrade = 0
	game.spawn_upgrade(ash.position, -1)
	var item = game.pickups.back()
	item.set_meta("available_at", 0)
	game.max_bombs = 5
	game.update_pickups(0.01)
	check(game.pickups.has(item), "max capacity preserves drop")
	game.max_bombs = 4
	game.update_pickups(0.01)
	check(game.max_bombs == 5 and not game.pickups.has(item), "collect")
	game.spawn_upgrade(ash.position, -2)
	var range_item = game.pickups.back()
	range_item.set_meta("available_at", 0)
	game.blast_range = 6
	game.update_pickups(0.01)
	check(game.pickups.has(range_item), "max range preserves drop")
	game.blast_range = 5
	game.update_pickups(0.01)
	check(game.blast_range == 6 and game.tactical_hud.values[2] == "06", "range upgrade level")
	ash.boosts.activate(Boost.Kind.FIRE)
	game.receive_damage(true)
	check(game.lives == 3, "fire resistance")
	ash.boosts.activate(Boost.Kind.SHIELD)
	game.receive_damage()
	check(game.lives == 3 and ash.boosts.current == -1, "shield")
	game.invulnerable_until = 0
	game.receive_damage()
	game.receive_damage()
	check(game.lives == 2, "damage cooldown")
	for id in range(1,4):
		for enemy in game.sentinels:
			game.register_fire(enemy.global_position, Vector3.ONE, id)
		game.update_sentinels()
		if id == 1:
			game.update_sentinels()
			check(game.sentinels.size() == 2 and game.sentinels[0].armor == 2, "titan deduplication")
	game.damage_zones.clear()
	game.check_level_victory()
	check(game.boss_spawned and game.stats.robots == 6, "boss spawn")
	var boss = game.sentinels[0]
	boss.set_physics_process(false)
	for kind in [1, 3, 2]:
		boss.begin_attack(kind, Vector3.RIGHT)
		check(boss.attack_left > 0 and boss.attack_kind == kind, "boss windup")
		boss._physics_process(1.3)
		if kind == 3:
			check(boss.inferno_left > 0, "inferno")
			boss._physics_process(2.2)
		else:
			check(boss.flash_left > 0, "attack flash")
		boss._physics_process(0.31)
	for id in range(1,13):
		game.register_fire(boss.global_position, Vector3.ONE, id)
		game.update_sentinels()
		if id == 4 or id == 8:
			check(boss.combat_stage() == (2 if id == 4 else 3), "boss transition")
	game.damage_zones.clear()
	game.check_level_victory()
	check(game.exit_unlocked and game.stats.robots == 7, "exit open")
	ash.position = Vector3(Grid.EDGE,0,-Grid.EDGE)
	game.check_level_victory()
	await create_timer(1.2).timeout
	var cfg = Progress.load_data()
	check(cfg.get_value("factory","completed",false) and cfg.get_value("factory","total_robots",0) == 7, "saved win")
	check(cfg.get_value("settings","touch",false) and cfg.get_value("factory","stars",0) == 2, "preserve settings")
	Progress.save_result(1,1,300,"factory")
	cfg = Progress.load_data()
	check(cfg.get_value("factory","score",0) == game.score and cfg.get_value("factory","time",300) < 300, "keep personal best")
	Progress.save_setting("low_fx", true)
	click("NEXT MISSION")
	await scene_changed
	await physics_frame
	game = session()
	check(game.is_laboratory() and game.sentinels.size() == 9 and get_nodes_in_group("destructible").size() == 29, "lab layout")
	check(game.presentation.low_fx, "reduced effects")
	current_scene.hazard_clock = 5.9
	game.ash.position = current_scene.hazards[0]
	await physics_frame
	check(game.lives == 2, "hazard")
	for i in 2:
		game.invulnerable_until = 0
		game.receive_damage()
	await create_timer(1.25).timeout
	check(game.game_over and not game.level_completed, "defeat")
	click("REPLAY MISSION")
	await scene_changed
	check(session().is_laboratory() and session().lives == 3, "lab replay")
	await create_timer(2.3).timeout
	game = session()
	game.ash.position = Vector3(-Grid.EDGE,0,Grid.EDGE)
	game.place_bomb()
	await create_timer(1.8).timeout
	check(game.active_bombs == 1, "fuse warning")
	await create_timer(0.35).timeout
	check(game.active_bombs == 0, "fuse completed")
	game.ash.boosts.activate(Boost.Kind.FIRE)
	game.damage_zones.clear()
	for enemy in game.sentinels:
		enemy.set_physics_process(false)
		for id in range(100,103):
			game.register_fire(enemy.global_position, Vector3.ONE, id)
	game.update_sentinels()
	game.check_level_victory()
	check(game.boss_spawned and game.stats.robots == 9, "lab boss")
	var lab_boss = game.sentinels[0]
	for id in range(200,212):
		game.register_fire(lab_boss.global_position, Vector3.ONE, id)
	game.update_sentinels()
	game.ash.position = Vector3(Grid.EDGE,0,-Grid.EDGE)
	game.check_level_victory()
	await create_timer(1.15).timeout
	cfg = Progress.load_data()
	check(game.level_completed and cfg.get_value("laboratory","total_robots",0) == 10, "lab win")
	check(cfg.get_value("factory","total_robots",0) == 7, "separate records")
	click("MAIN MENU")
	await scene_changed
	current_scene.show_levels()
	await process_frame
	current_scene.launch_laboratory()
	await scene_changed
	check(session().is_laboratory(), "lab from menu")
	click_pause_return(session())
	await scene_changed
	check(current_scene.scene_file_path == Progress.MENU, "return to menu")
	current_scene.queue_free()
	# Fixed FPS can outpace the audio mixer. Allow it to release queued streams.
	for i in 15:
		OS.delay_msec(10)
		await process_frame
	print("QA COMPLETE: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func click_pause_return(game: Node) -> void:
	game.pause_menu.toggle_pause()
	game.pause_menu.leave_run(false)
