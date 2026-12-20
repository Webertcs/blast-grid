extends SceneTree
const OUT = "res://.godot/qa/reactor52/"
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
	assert(is_equal_approx(rig.factor,1.4))
	g.ash.position = Vector3(0,5,0)
	await physics_frame
	g.Grid.refresh(s.lanes,self)
	var links = 0
	for x in range(-8,9):
		for z in range(-8,9):
			var c = Vector2i(x,z)
			if s.lanes.is_point_solid(c):
				continue
			for offset in [Vector2i.RIGHT,Vector2i.DOWN]:
				if not g.REGION.has_point(c+offset) or s.lanes.is_point_solid(c+offset):
					continue
				assert(not b.test_move(Transform3D(Basis.IDENTITY,at(x,z)),g.world(offset)),str(c))
				links += 1
	print("CLEAR LINKS ",links)
	b.position = at(-8,-2)
	rig._physics_process(.2)
	assert(rig.tuck[3]>.15)
	b.position = at(-3,-3)
	rig._physics_process(.2)
	rig.last = b.position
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
	assert(s.max_bombs==5 and s.blast_range==6)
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
	if shots:
		await create_timer(.75).timeout
		await shot("charge")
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
	await create_timer(1.25).timeout
	b.position = at(-6,-3)
	g.ash.position = at(0,-3)-Vector3.UP*.55
	s.invulnerable_until = 0
	var lives = s.lives
	b.arm(b.PLASMA)
	assert(b.mark.visible and b.timer>1.)
	for frame in 70:
		if frame>=24 and frame<39:
			g.ash.move_and_collide(Vector3.BACK*.065)
		b._physics_process(1./60.)
	assert(b.shots==3 and s.lives==lives)
	print("EVADE OK ",g.ash.position.z-b.position.z)
	await create_timer(.9).timeout
	change_scene_to_file(Progress.REACTOR)
	await scene_changed
	g = current_scene
	s = g.systems
	assert(s.max_bombs==1 and s.blast_range==2)
	assert(s.sentinels.size()==16 and not s.boss_spawned)
	print("CAMPAIGN DEFAULTS ",s.max_bombs," ",s.blast_range)
	print("HEXAPOD OK")
	quit()
