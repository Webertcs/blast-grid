extends SceneTree

const P = preload("res://scripts/components/game_progress.gd")
const Grid = preload("res://scripts/systems/arena_grid.gd")
var g
var j
var gun
var checks = 0
var failures = 0

func _initialize():
	run.call_deferred()

func check(ok,title):
	checks+=1
	if not ok:
		failures+=1
		push_error("FAILED "+title)

func tile(x,z):
	return Vector3(x*Grid.STEP,.55,z*Grid.STEP)

func bomb(x,z):
	g.ash.position = tile(x,z)-Vector3.UP*.55
	g.place_bomb()
	return g.placed_bombs.keys().back()

func load_duel():
	change_scene_to_file(P.CARGO)
	await scene_changed
	g = current_scene.systems
	g.set_physics_process(false)
	g.ash.set_physics_process(false)
	for r in g.sentinels:
		r.queue_free()
	g.sentinels.clear()
	g.check_level_victory()
	j = g.sentinels[0]
	gun = j.rifle
	j.set_physics_process(false)
	g.max_bombs = 5
	await physics_frame

func run():
	if not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(ProjectSettings.globalize_path("res://.godot/qa/").replace("\\","/")):
		quit(2)
		return
	seed(123)
	await load_duel()
	j.position = tile(-7,0)
	g.ash.position = tile(1,0)-Vector3.UP*.55
	check(j.can_dodge(Vector3.RIGHT),"side exit")
	for x in [0,1,2]:
		for z in [-1,1]:
			g.lanes.set_point_solid(Vector2i(x,z))
	check(not j.can_dodge(Vector3.RIGHT) and not j.select_attack(Vector3.RIGHT*12.4),"withhold rifle without exit")
	g.refresh_obstacles()
	check(j.select_attack(Vector3.RIGHT*12.4) and gun.kind==gun.FIRE,"select rifle")
	check(is_equal_approx(gun.reach,22.45),"wall to wall")
	check(gun.in_warning(tile(7,0)) and not gun.in_warning(tile(7,1)),"warning footprint")
	gun.tick(1.29)
	check(g.lives==3 and gun.phase=="warning","windup")
	g.ash.position.z = Grid.STEP
	gun.tick(.02)
	check(gun.heading==Vector3.RIGHT and g.lives==3,"locked axis")
	for i in 30:
		gun.tick(1./60)
	check(is_equal_approx(gun.extent,gun.reach) and g.lives==3,"safe dodge")
	g.ash.position.z = 0
	gun.tick(.02)
	check(g.lives==2,"fire damage")
	g.invulnerable_until = 0
	gun.tick(.03)
	check(g.lives==2,"one hit only")
	gun.tick(1.8)
	check(gun.phase=="" and j.recovery>0 and gun.fire_cd>0,"respite")
	j.position = tile(-7,-4)
	check(is_equal_approx(gun.trace(Vector3.RIGHT),4.65-.75),"fixed stop")
	var crates = get_nodes_in_group("destructible").size()
	j.begin_rifle(gun.FIRE,Vector3.RIGHT)
	gun.tick(1.31)
	check(g.stats.crates==1 and not g.lanes.is_point_solid(Vector2i(-6,-4)),"burn first crate")
	check(not gun.inside(tile(-1,-4),gun.reach),"beyond wall")
	gun.clear()
	await physics_frame
	check(get_nodes_in_group("destructible").size()==crates-1,"only reachable crate")
	j.position = tile(-7,7)
	j.begin_rifle(gun.FIRE,Vector3.RIGHT)
	for i in 115:
		gun.tick(1./60)
	check(g.stats.crates==4,"three successive crates")
	check(g.pickups.size()==4 and g.score==4*g.SCORE_CRATE,"drops and crate credit")
	gun.clear()
	await physics_frame
	j.position = tile(-7,0)
	var b = bomb(-2,0)
	var c = bomb(-2,1)
	g.ash.position = tile(3,0)-Vector3.UP*.55
	g.ash.boosts.activate(3)
	var ally = g.deploy("K",tile(1,0))
	ally.set_physics_process(false)
	j.begin_rifle(gun.FIRE,Vector3.RIGHT)
	for i in 111:
		gun.tick(1./60)
	check(g.lives==2,"fire resistance")
	check(not g.placed_bombs.has(b) and g.placed_bombs.has(c),"ignite only intersecting bomb")
	g.update_sentinels()
	check(ally.armor==1,"ally hit once")
	gun.tick(.03)
	g.update_sentinels()
	check(ally.armor==1,"no repeat")
	g.explode(g.pending_explosions.pop_front())
	g.trigger_bombs_in_fire()
	check(g.active_bombs==0 and g.pending_explosions.size()==1,"chain to adjacent lane")
	gun.clear()
	g.ash.boosts.tick(7.)
	g.invulnerable_until = 50000
	j.begin_rifle(gun.FIRE,Vector3.RIGHT)
	gun.tick(1.31)
	for i in 35:
		gun.tick(1./60)
	check(gun.targets.has(g.ash) and g.lives==2,"invulnerability")
	gun.clear()
	g.invulnerable_until = 0
	g.ash.boosts.activate(0)
	j.begin_rifle(gun.FIRE,Vector3.RIGHT)
	for i in 150:
		gun.tick(1./60)
	check(g.lives==2 and g.ash.boosts.current<0,"shield absorbed once")
	gun.clear()
	check(gun.phase=="" and gun.shots.is_empty() and gun.strip==null,"rifle cleanup")
	await load_duel()
	j.position = tile(-3,0)
	g.ash.position = tile(2,0)-Vector3.UP*.55
	await physics_frame
	await physics_frame
	j.begin_rifle(gun.BURST,Vector3.RIGHT)
	gun.tick(.93)
	check(gun.shots.is_empty(),"plasma wait")
	check(gun.guides.size()==2 and gun.guides[0].visible and gun.guides[1].visible,"fan warned")
	gun.tick(.02)
	check(gun.shots.size()==1 and gun.shots[0][1]==Vector3.RIGHT,"first shot")
	for i in 42:
		gun.tick(1./60)
	check(gun.shots.size()==3 and g.combat_counts.plasma_shot==3,"burst size")
	for i in 2:
		check(not gun.guides[i].visible and gun.guides[i].basis.z.normalized().is_equal_approx(gun.shots[i+1][1]),"shot follows warning")
	for i in 90:
		gun.tick(1./60)
	check(g.lives==2 and gun.phase=="" and j.recovery>0,"hit and recovery")
	j.position = tile(-5,-4)
	g.ash.position = tile(-2,-4)-Vector3.UP*.55
	g.invulnerable_until = 0
	await physics_frame
	await physics_frame
	j.begin_rifle(gun.BURST,Vector3.RIGHT)
	check(gun.guides.all(func(line): return line.scale.z<4.65),"fan clipped by wall")
	for i in 160:
		gun.tick(1./60)
	check(g.lives==2 and gun.shots.is_empty(),"wall intercepts plasma")
	await load_duel()
	# Actual evaluations with natural RNG, including misses and reaction time.
	var successes = 0
	for trial in 20:
		j.position = tile(-6,-7)
		j.cooldown = 10.
		j.waypoint = Vector3.INF
		j.tactics.path.clear()
		j.recovery_goal = Vector3.INF
		b = bomb(-5,-7)
		g.ash.position = tile(4,-7)-Vector3.UP*.55
		g.gameplay_clock += 5.
		await physics_frame
		await physics_frame
		var start = b.position
		for i in 80:
			g.gameplay_clock+=1./60
			j._physics_process(1./60)
			g.motion.advance(1./60)
			g.update_bomb_fuses(1./60)
		if b.has_meta("redirected"):
			successes += 1
		check((not b.has_meta("redirected") or b.position.x>start.x) and is_equal_approx(g.placed_bombs[b],2.-80./60),"natural kick direction and fuse")
		j.tactics.cancel()
		g.queue_bomb_explosion(b)
		g.pending_explosions.clear()
	check(successes>0 and successes<20,"imperfect kick")
	print("KICKS ",successes,"/20 ",g.combat_counts)
	await load_duel()
	g.reinforcement_count = 3
	for i in 10:
		j.receive_blast(i+1)
	check(j.armor==6 and j.stage()==2 and not g.pack.called,"6 HP")
	j.receive_blast(11)
	check(j.stage()==3 and g.pack.pending==3,"5 HP")
	g.pack.summon(g,3)
	check(g.pack.markers.size()==3,"one alert")
	var occupied = g.pack.markers[1].position
	g.ash.position = occupied
	g.place_bomb()
	g.ash.position = g.pack.markers[0].position
	check(not g.pack.free_space(g,occupied),"bomb blocks arrival")
	for placed in g.placed_bombs.keys():
		g.queue_bomb_explosion(placed)
	g.pending_explosions.clear()
	check(not g.pack.free_space(g,tile(-6,-6)),"fixed obstacle blocks arrival")
	g.ash.position = g.pack.markers[0].position
	g.pack.tick(g,2.)
	check(g.pack.spawned<3 and g.pack.pending>0,"recheck occupied site")
	g.pack.tick(g,2.)
	check(g.pack.spawned==3 and g.sentinels.size()==4,"replacement spaces")
	var start_positions = {}
	for r in g.sentinels:
		if r!=j:
			start_positions[r]=r.position
			check(r.position.distance_to(g.ash.position)>6 and not g.lanes.is_point_solid(g.motion.cell(r.position)),"safe deployment")
	for i in 80:
		await physics_frame
	for r in start_positions:
		check(r.position.distance_to(start_positions[r])>.24,"reinforcement movement")
	g.invulnerable_until=999999
	g.register_fire(j.position,Vector3.ONE,101)
	for i in 5:
		g.register_fire(j.position,Vector3.ONE,102+i)
	g.update_sentinels()
	g.check_level_victory()
	check(g.score==4000 and not g.exit_unlocked,"survivors block extraction")
	g.damage_zones.clear()
	for i in 2:
		g.register_fire(Vector3.ZERO,Vector3(30,1,30),210+i)
	g.update_sentinels()
	g.check_level_victory()
	g.check_level_victory()
	check(g.score==6100 and g.stats.robots==4 and g.exit_unlocked,"single credit")
	check(g.sentinels.is_empty() and g.pack.spawned==3,"no respawn")
	print("OVERDRIVE COMPLETE ",checks," checks ",failures," failures")
	current_scene.queue_free()
	for i in 20:
		OS.delay_msec(10)
		await process_frame
	quit(1 if failures else 0)
