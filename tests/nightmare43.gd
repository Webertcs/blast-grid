extends SceneTree

const P = preload("res://scripts/components/game_progress.gd")
var checks := 0
var failures := 0
var game
var boss

func _initialize():
	run.call_deferred()

func check(ok,label):
	checks += 1
	if not ok:
		failures += 1
		push_error("FAILED "+label)

func advance(frames):
	for frame in frames:
		game.gameplay_clock += 1./60.
		boss._physics_process(1./60.)

func run():
	var qa = ProjectSettings.globalize_path("res://.godot/qa/").replace("\\","/")
	if not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(qa):
		quit(2)
		return
	seed(43)
	change_scene_to_file(P.BIO)
	await scene_changed
	await physics_frame
	game = current_scene.systems
	for unit in game.sentinels:
		unit.queue_free()
	game.sentinels.clear()
	game.check_level_victory()
	boss = game.boss
	if "manual" in OS.get_cmdline_user_args():
		game.pause_menu.toggle_pause()
		print("MANUAL GRIDSTALKER ",boss.armor," paused ",paused)
		return
	game.set_physics_process(false)
	boss.set_physics_process(false)
	var ash = game.ash
	ash.set_physics_process(false)
	boss.position = Vector3(0,.55,0)
	ash.position = Vector3(6.2,0,0)
	var gate = current_scene.gates[1]
	var mix = game.presentation
	check(boss.armor==26 and boss.hp.max_value==26 and boss.stage()==1,"26 armor")
	for id in 8:
		boss.receive_blast(id)
	check(boss.stage()==2 and not game.pack.called,"phantom")
	check(boss.begin(boss.LASER),"corridor")
	check(mix.voices.any(func(v):return v.playing and v.stream==mix.clips.charge and v.bus=="SFX"),"charge sound")
	var axis = boss.aim
	advance(54)
	check(boss.mark.visible and boss.charge_core.visible and game.lives==3,"telegraph before damage")
	ash.position.z += 1.55
	advance(15)
	check(boss.aim==axis and boss.mode=="beam" and game.lives==3,"locked dodge")
	advance(17)
	check(boss.mode=="rest" and boss.timer>1. and not boss.ready_skill(boss.LASER),"recovery")
	boss.receive_blast(20)
	check(boss.armor==17,"counterattack")
	ash.position.z = 0.
	boss.begin(boss.LASER)
	check(game.switch_gate(gate,true),"gate shuts")
	await physics_frame
	await physics_frame
	advance(69)
	check(boss.span<3.1 and game.lives==3,"new cover stops beam")
	check(not boss.begin(boss.LASER),"blocked shot rejected")
	game.switch_gate(gate,false)
	await physics_frame
	await physics_frame
	check(boss.begin(boss.LASER),"reopened corridor")
	game.invulnerable_until = 0
	advance(69)
	check(game.lives==2 and boss.laser_hits==1 and boss.shots==3,"real laser damage")
	advance(17)
	check(game.lives==2,"single impact")
	boss.history = [boss.LEAP,boss.CLAW]
	check(not boss.ready_skill(boss.LEAP),"leap needs two intervening moves")
	boss.history.append(boss.DASH)
	check(boss.ready_skill(boss.LEAP),"leap available again")
	for id in range(30,38):
		boss.receive_blast(id)
	check(boss.stage()==3 and game.pack.pending==2 and game.pack.markers.size()==2,"nightmare reserves pair")
	var reserved = game.pack.markers[0].position+Vector3.UP*.44
	game.register_fire(reserved,Vector3.ONE,500)
	game.pack.tick(game,2.)
	check(game.pack.spawned==1 and game.pack.pending==1,"unsafe arrival retried")
	game.pack.tick(game,2.)
	check(game.pack.spawned==2 and game.pack.pending==0 and game.tactical_hud.values[3]=="03","HUD includes both")
	boss.receive_blast(40)
	game.pack.tick(game,3.)
	check(game.pack.spawned==2 and game.sentinels.size()==3,"summon once")
	for bot in game.sentinels.duplicate():
		if bot==boss:
			continue
		check(bot.is_in_group("stalkers") and bot.target==ash and not game.unsafe(bot.position) and not game.fire_touches_position(bot.position),"safe Stalker")
		bot.tactics.tick(bot,.016)
		check(bot.chasing and bot.tactics.memory==ash.position,"active pursuit")
		game.register_fire(bot.position,Vector3.ONE,501)
		game.register_fire(bot.position,Vector3.ONE,502)
		game.update_sentinels()
	game.check_level_victory()
	check(game.sentinels==[boss] and not game.exit_unlocked and game.tactical_hud.values[3]=="01","boss still locks exit")
	print("NIGHTMARE CHECKS ",checks," FAILURES ",failures)
	quit(1 if failures else 0)
