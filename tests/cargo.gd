extends SceneTree
const Progress = preload("res://scripts/components/game_progress.gd")
const Grid = preload("res://scripts/systems/arena_grid.gd")
var checks := 0
var failures := 0
var g

func _initialize():
	run.call_deferred()

func check(ok,title):
	checks += 1
	if not ok:
		failures += 1
		push_error("FAILED "+title)

func accessible(expected):
	g.refresh_obstacles()
	var reached = 0
	for x in range(-7,8):
		for y in range(-7,8):
			var cell = Vector2i(x,y)
			if not g.lanes.is_point_solid(cell) and g.lanes.get_id_path(Vector2i(-7,7),cell).size()>0:
				reached += 1
	check(reached==expected,"reachable cells %d"%expected)

func place(x,z):
	g.ash.position = Vector3(x*Grid.STEP,0,z*Grid.STEP)
	g.place_bomb()
	return g.placed_bombs.keys().back()

func run():
	var path = ProjectSettings.globalize_path(Progress.SAVE_PATH).replace("\\","/")
	if not path.begins_with(ProjectSettings.globalize_path("res://.godot/qa/").replace("\\","/")) or FileAccess.file_exists(path):
		quit(2)
		return
	seed(42)
	Progress.save_result(900,3,135,"factory")
	change_scene_to_file(Progress.MENU)
	await scene_changed
	current_scene.show_levels()
	await process_frame
	check(current_scene.find_children("*","Label",true,false).any(func(l):return l.text.contains("COMPLETE SECTOR 02")),"locked")
	Progress.save_result(9800,2,258,"laboratory")
	current_scene.show_levels()
	await process_frame
	check(current_scene.find_children("*","Label",true,false).any(func(l):return l.text.contains("DEFEAT JUGGERNAUT")),"legacy unlock")
	current_scene.launch_cargo()
	await scene_changed
	await physics_frame
	g = current_scene.systems
	check(g.sentinels.size()==12 and g.mission_key()=="cargo","mission")
	accessible(176)
	g.set_physics_process(false)
	g.ash.set_physics_process(false)
	g.max_bombs = 5
	for robot in g.sentinels:
		robot.set_physics_process(false)
		check(not g.lanes.is_point_solid(g.motion.cell(robot.position)),"spawn")
	var k = get_first_node_in_group("stalkers")
	check(k.armor==2 and k.get_meta("reward")==700,"stalker")
	k.receive_blast(1)
	k.receive_blast(1)
	check(k.armor==1,"one hit per blast")
	var b = place(-2,0)
	g.ash.position = Vector3(5,0,0)
	await physics_frame
	var ai = k.tactics
	k.position = Vector3(10,0.55,10)
	ai.scan = 0
	ai.tick(k,0.01)
	check(ai.seen.is_empty(),"range")
	k.position = Vector3(-4.55,0.55,0)
	await physics_frame
	ai.profile[0] = 1
	ai.scan = 0
	ai.tick(k,0.01)
	check(ai.seen[b]>0 and not is_instance_valid(ai.kicking),"reaction")
	ai.seen[b] = 0
	var route = ai.escape_route(k,g)
	check(route.size()>0 and not g.threatened(b,route.back()),"shelter")
	ai.profile[3] = 1
	check(ai.try_kick(k,g,b),"kick warning")
	check(not ai.try_kick(k,g,b),"exclusive warning")
	for f in 27:
		g.gameplay_clock += 1.0/60
		if is_instance_valid(ai.kicking):
			ai.approach(k,g,1.0/60)
	check(b.has_meta("destination") and not g.motion.start(b,Vector3.LEFT),"exclusive motion")
	for i in 45:
		g.motion.advance(1.0/60)
	check(is_equal_approx(b.position.x,Grid.STEP) and g.placed_bombs[b]==2 and g.active_bombs==1,"range fuse capacity")
	check(not g.motion.start(b,Vector3.RIGHT),"no second kick")
	var other = place(2,0)
	check(not g.motion.start(other,Vector3.LEFT),"bomb collision")
	g.register_fire(other.position,Vector3.ONE,444)
	check(not g.motion.start(other,Vector3.RIGHT),"burning bomb")
	g.damage_zones.clear()
	g.queue_bomb_explosion(b)
	g.explode(g.pending_explosions.pop_front())
	g.trigger_bombs_in_fire()
	check(g.active_bombs==0 and g.pending_explosions.size()==1,"chain")
	g.pending_explosions.clear()
	g.damage_zones.clear()
	await physics_frame
	b = place(-7,-6)
	check(not g.motion.start(b,Vector3.RIGHT) and not g.motion.start(b,Vector3.LEFT),"wall and freight")
	g.blast_range = 6
	check(not g.threatened(b,b.position+Vector3.RIGHT*4.65),"cover")
	other = place(-7,-4)
	check(not g.motion.start(other,Vector3.RIGHT),"crate")
	var sliding = place(-1,0)
	g.placed_bombs[sliding] = 0.12
	check(g.motion.start(sliding,Vector3.RIGHT),"slide")
	g.motion.advance(0.2)
	g.update_bomb_fuses(0.2)
	check(g.pending_explosions[0].is_equal_approx(Vector3(-0.65,0.32,0)),"mid-slide explosion")
	var belt = place(3,6)
	var before = g.ash.position
	preload("res://scripts/systems/conveyors.gd").advance(g,0.1)
	g.motion.advance(0.1)
	check(belt.position.x<before.x and g.ash.position.x<before.x,"belt")
	g.ash.touch_direction = Vector2.RIGHT
	g.ash.set_physics_process(true)
	for frame in 12:
		preload("res://scripts/systems/conveyors.gd").advance(g,1.0/60)
		await physics_frame
	check(g.ash.position.x>before.x,"walk upstream")
	g.ash.set_physics_process(false)
	k.start_escape(Vector3.LEFT)
	check(k.recovery_goal!=Vector3.INF and k.recover_motion(0.016,3.0),"recovery")
	for bomb in g.placed_bombs.keys():
		g.queue_bomb_explosion(bomb)
	g.pending_explosions.clear()
	for crate in get_nodes_in_group("destructible"):
		crate.queue_free()
	await physics_frame
	accessible(198)
	for id in [71,72,73]:
		g.register_fire(Vector3.ZERO,Vector3(30,1,30),id)
	g.invulnerable_until = 999999
	g.update_sentinels()
	g.damage_zones.clear()
	check(g.sentinels.is_empty() and g.stats.robots==12,"all hostiles")
	g.check_level_victory()
	var boss = g.sentinels[0]
	boss.set_physics_process(false)
	boss.position = Vector3(0,0.55,0)
	g.ash.position = Vector3(1.8,0,0)
	await physics_frame
	check(boss.stage()==1 and boss.armor==16 and not g.exit_unlocked,"heavy assault")
	g.invulnerable_until = 0
	boss.begin("GROUND SHOCK")
	check(g.lives==3 and boss.warning>1,"telegraph")
	boss._physics_process(1.2)
	check(g.lives==2 and boss.recovery>0,"shock and rest")
	for i in 6:
		boss.receive_blast(100+i)
	check(boss.stage()==2,"tactical")
	boss.recovery = 0
	boss.aim = Vector3.BACK
	boss.begin("BERSERKER CHARGE")
	boss._physics_process(1.2)
	for i in 60:
		boss._physics_process(1.0/60)
	check(boss.position.z>0 and boss.position.z<0.8 and boss.recovery>0,"charge stops at freight")
	boss.position = Vector3(0,0.55,0)
	b = place(-2,0)
	boss.begin("MAGNETIC PULSE")
	boss._physics_process(1.2)
	check(b.has_meta("destination") and g.placed_bombs[b]==2,"pulse")
	boss.recovery = 0
	for i in 6:
		boss.receive_blast(200+i)
	check(boss.stage()==3,"overdrive")
	boss.rest()
	boss.receive_blast(300)
	check(boss.armor==2 and boss.status=="OVERHEATED","double damage")
	var previous = g.score
	g.register_fire(boss.position,Vector3.ONE,301)
	g.update_sentinels()
	g.check_level_victory()
	check(not g.exit_unlocked and g.score==previous+4000 and g.pack.pending==2,"boss reward and pending pack")
	g.pack.tick(g,2.)
	g.damage_zones.clear()
	for source in [302,303]:
		g.register_fire(Vector3.ZERO,Vector3(30,1,30),source)
	g.update_sentinels()
	g.check_level_victory()
	g.ash.position = Vector3(Grid.EDGE,0,-Grid.EDGE)
	g.check_level_victory()
	var cfg = Progress.load_data()
	check(g.level_completed and cfg.get_value("cargo","score",0)==g.score and cfg.get_value("cargo","stars",0)==2,"extract and save")
	check(cfg.get_value("factory","stars")==3 and cfg.get_value("laboratory","score")==9800,"preserved records")
	print("CARGO TEST ",checks," checks ",failures," failures")
	current_scene.queue_free()
	for i in 20:
		OS.delay_msec(10)
		await process_frame
	quit(1 if failures else 0)
