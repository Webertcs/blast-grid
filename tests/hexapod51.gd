extends SceneTree
const OUT = "res://.godot/qa/reactor51/"
const Progress = preload("res://scripts/components/game_progress.gd")

var shots = DisplayServer.get_name()!="headless"
var g
var s
var b

func _initialize():
	run.call_deferred()

func shot(label):
	if not shots:
		return
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT+label+".png")

func at(x,z):
	return g.world(Vector2i(x,z))+Vector3.UP*.55

func run():
	if not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(ProjectSettings.globalize_path(OUT)):
		quit(2)
		return
	assert(load("res://scripts/ui/blast_menu.gd").can_instantiate())
	seed(51)
	Progress.save_setting("low_fx",not shots)
	for key in ["music","sfx"]:
		Progress.save_setting(key,shots)
	change_scene_to_file("res://scenes/levels/hexapod_duel.tscn")
	await scene_changed
	g = current_scene
	s = g.systems
	b = s.boss
	await physics_frame
	await physics_frame
	assert(b.armor==30 and s.sentinels.size()==1)
	s.set_physics_process(false)
	b.set_physics_process(false)
	g.ash.set_physics_process(false)
	s.tactical_hud.banner.hide()
	var rig = b.visual_model
	assert(rig.skeleton.get_bone_count()==13)
	var drift = 0.
	var lifted = {}
	for i in 40:
		var previous = rig.supports.duplicate()
		b.position.x += .04
		rig._process(.016)
		for leg in 6:
			if rig.supports[leg].y>.09:
				lifted[leg] = true
			if i>8 and previous[leg].y==0 and rig.supports[leg].y==0:
				var displacement = Vector3.RIGHT*.04+(rig.supports[leg]-previous[leg])*rig.factor
				drift = maxf(drift,displacement.length())
		for j in range(1,13):
			var t = rig.skeleton.get_bone_pose(j)
			assert(t.is_finite() and absf(t.basis.determinant()-1)<.001 and t.origin.length()<.65)
	print("RIG legs ",lifted.size()," stance drift ",drift)
	assert(lifted.size()==6 and drift<.001)
	b.position = at(-7,-3)
	g.ash.position = at(-6,-3)-Vector3.UP*.55
	s.max_bombs = 4
	s.place_bomb()
	b.position.x += .18
	b.try_kick()
	assert(b.kicks==1)
	for i in 45:
		s.motion.advance(1./60)
	assert(s.placed_bombs.keys()[0].position.x>at(-4,-3).x)
	print("KICK OK")
	g.ash.position = at(6,-4)-Vector3.UP*.55
	s.place_bomb()
	g.ash.position = at(6,-3)-Vector3.UP*.55
	s.place_bomb()
	g.update_camera(1.)
	b.arm(b.PLASMA)
	assert(b.span>21.)
	b._physics_process(1.17)
	assert(s.lives==2 and s.pending_explosions.size()==2 and b.laser_hits==1)
	await shot("plasma")
	print("PLASMA ",b.span," queued ",s.pending_explosions.size())
	assert(s.placed_bombs.size()==1)
	s.explode(s.pending_explosions.pop_back())
	s.trigger_bombs_in_fire()
	assert(s.placed_bombs.is_empty() and s.pending_explosions.size()==2)
	print("CHAIN OK")
	b.position = at(-8,-2)
	assert(b.laser_length(Vector3.RIGHT,30.)<1.)
	var crates = s.stats.crates
	b.position = at(-8,-4)
	g.ash.position = at(7,-4)-Vector3.UP*.55
	b.arm(b.PLASMA)
	b._physics_process(1.17)
	assert(s.stats.crates-crates>=3)
	print("COVER AND CRATES ",s.stats.crates)
	b.position = at(-1,1)
	g.ash.position = at(0,1)-Vector3.UP*.55
	b.recharge = 0.
	b.advance_guard(.01)
	b.receive_blast(101)
	assert(b.armor==30)
	b.advance_guard(2.6)
	b.receive_blast(102)
	b.receive_blast(102)
	assert(b.armor==29)
	s.invulnerable_until = 0
	b.arm(b.STOMP)
	b._physics_process(1.1)
	assert(s.lives==1)
	print("SHIELD STOMP OK")
	s.lives = 3
	s.invulnerable_until = 0
	if shots:
		await create_timer(.73).timeout
	b.arm(b.TESLA)
	g.advance_hazards(1.31)
	assert(s.lives==2)
	g.update_camera(1.)
	await shot("tesla")
	g.advance_hazards(1.)
	b.arm(b.MINES)
	var mine = g.hazards.back()
	assert(mine.kind=="mine")
	g.ash.position = mine.root.position
	s.invulnerable_until = 0
	g.advance_hazards(.35)
	assert(s.lives==2)
	g.advance_hazards(1.)
	assert(s.lives==1)
	print("TESLA MINE OK")
	for i in 20:
		b.receive_blast(200+i)
		if i==8:
			assert(b.stage()==2)
	assert(b.stage()==3 and s.sentinels.size()==4 and s.pending==0)
	s.check_level_victory()
	assert(not s.exit_unlocked)
	s.lives = 3
	s.invulnerable_until = 999999999
	b.reloads.clear()
	b.mode = "hunt"
	b.timer = 0.
	b.recent = ""
	b.history.clear()
	b.used.clear()
	g.ash.position = at(2,-3)-Vector3.UP*.55
	b.position = at(0,-3)
	g.update_camera(1.)
	if shots:
		await create_timer(.35).timeout
	b.recharge = 0.
	b.advance_guard(.01)
	b.display(b.MELT)
	await shot("meltdown")
	for i in 180:
		b._physics_process(.1)
		if i%30==0:
			g.ash.position = b.position+Vector3.RIGHT*(1.7 if i%60==0 else 4.)
	var actions = b.history.filter(func(k):return k!=b.SHIELD)
	print("ROTATION ",b.history)
	for k in [b.PLASMA,b.TESLA,b.MINES,b.STOMP]:
		assert(k in actions)
	for i in range(1,actions.size()):
		assert(actions[i]!=actions[i-1])
	assert(s.sentinels.size()==4)
	g.ash.position = at(8,8)-Vector3.UP*.55
	for drone in s.sentinels:
		if drone!=b:
			drone._physics_process(.016)
			assert(drone.chasing)
	b.shield_left = 0.
	for i in 9:
		b.receive_blast(500+i)
	s.register_fire(b.position,Vector3.ONE*1.2,600)
	s.update_sentinels()
	s.check_level_victory()
	assert(not s.exit_unlocked and s.sentinels.size()==3)
	for drone in s.sentinels:
		s.register_fire(drone.position,Vector3.ONE*1.2,700)
	s.update_sentinels()
	s.check_level_victory()
	assert(s.exit_unlocked)
	print("EXTRACTION OK")
	g.ash.position = at(8,-8)-Vector3.UP*.55
	s.check_level_victory()
	assert(s.level_completed)
	await create_timer(1.3).timeout
	assert(not Progress.load_data().get_value("reactor","completed",false))
	change_scene_to_file(Progress.REACTOR)
	await scene_changed
	g = current_scene
	s = g.systems
	assert(s.sentinels.size()==16 and not s.boss_spawned)
	for robot in s.sentinels:
		robot.queue_free()
	s.sentinels.clear()
	s.check_level_victory()
	assert(s.boss_spawned and s.boss.armor==30 and not s.exit_unlocked)
	print("CAMPAIGN SPAWN OK")
	change_scene_to_file(Progress.MENU)
	await scene_changed
	Progress.save_result(4100,2,400.,"bio")
	current_scene.show_levels()
	await process_frame
	print("HEXAPOD OK")
	quit()
