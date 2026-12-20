extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var sandbox = ProjectSettings.globalize_path("res://.godot/qa/").replace("\\","/")
	if ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(sandbox):
		var progress = preload("res://scripts/components/game_progress.gd")
		progress.save_setting("low_fx",OS.has_environment("BG_LOW"))
		progress.save_setting("sfx",true)
		progress.save_setting("music",false)
	change_scene_to_file("res://scenes/levels/hexapod_duel.tscn")
	await scene_changed
	await physics_frame
	await physics_frame
	var g = current_scene
	var s = g.systems
	var b = s.boss
	if OS.has_environment("BG_LOW"):
		assert(b.visual_model.reduced and s.presentation.low_fx)
	s.set_physics_process(false)
	b.set_physics_process(false)
	g.ash.set_physics_process(false)
	b.position = Vector3(-6.2,.55,-4.65)
	var start = Vector3(0,0,-4.65)
	g.ash.position = start
	s.lives = 12
	print("Samples ",b.audio.samples.size())
	if OS.has_environment("BLAST_GRID_NO_REACTOR_AUDIO"):
		assert(b.audio.samples.is_empty())
	else:
		assert(b.audio.samples.size()==14 and b.audio.voices[0].playing)
		assert(b.audio.samples.hum.loop_end>0)
	b.recharge = 0.
	b.advance_guard(.01)
	assert(b.shield_left>0)
	b.advance_guard(2.5)
	for hp in [30,20,10]:
		b.armor = hp
		var seen = []
		for i in 14:
			b.reloads.clear()
			var skill = b.pick_attack()
			assert(skill!=b.recent and skill!="")
			b.recent = skill
			b.steps += 1
			b.used[skill] = b.steps
			if not seen.has(skill):
				seen.append(skill)
		print(hp," ",seen)
		assert(seen.has(b.RAIL)==(hp==10))
		assert(seen.has(b.SKY)==(hp<=20) and seen.has(b.ORB)==(hp<=20))
	b.armor = 20
	b.arm(b.SKY)
	var strikes = g.hazards.filter(func(h):return h.kind=="sky")
	assert(strikes.size()==4)
	g.advance_hazards(1.)
	assert(strikes[0].warning.visible and not strikes[0].effect.visible)
	assert(s.lives==12)
	g.advance_hazards(.26)
	assert(s.lives==11)
	g.advance_hazards(.7)
	s.invulnerable_until = 0
	g.ash.position = start
	b.arm(b.ORB)
	b._physics_process(.97)
	assert(b.projectile and s.lives==11)
	b.advance_orb(.2)
	assert(b.projectile.position.x>b.position.x)
	await process_frame
	b.advance_orb(.8)
	assert(b.projectile==null and s.lives==10)
	s.invulnerable_until = 0
	g.ash.position = start
	b.armor = 10
	b.alarm = 0.
	b.arm(b.RAIL)
	b._physics_process(1.)
	assert(b.mark and s.lives==10)
	g.ash.position.z += 1.55
	b._physics_process(.53)
	assert(s.lives==10 and b.timer>1.5)
	g.ash.position = start
	b.arm(b.RAIL)
	b._physics_process(1.53)
	assert(s.lives==9)
	s.invulnerable_until = 0
	g.ash.position = start
	b.arm(b.ORB)
	b._physics_process(.97)
	g.ash.position.z += 1.55
	b.advance_orb(3.)
	assert(b.projectile==null and s.lives==9)
	b.arm(b.SKY)
	strikes = g.hazards.filter(func(h):return h.kind=="sky")
	assert(strikes.size()==6)
	var escape = g.ash.position+Vector3.RIGHT*1.55
	g.ash.position = escape
	g.advance_hazards(1.26)
	assert(s.lives==9)
	g.advance_hazards(.65)
	g.ash.position = start
	var wall = g.solid(Vector3(-3.1,.55,-4.65),Vector3(.5,1.1,1.),g.iron)
	await physics_frame
	b.arm(b.ORB)
	assert(b.span<3.)
	b._physics_process(.97)
	var orb = b.projectile
	b.advance_orb(1.)
	assert(b.projectile==null and orb.position.x<-3.1 and s.lives==9)
	b.arm(b.RAIL)
	b._physics_process(1.53)
	assert(s.lives==9 and b.span<3.)
	wall.queue_free()
	await physics_frame
	await physics_frame
	b.arm(b.PLASMA)
	b._physics_process(1.17)
	assert(b.shots==1 and s.lives==8)
	var pack = ResourceLoader.exists("res://addons/arcflux_fx/presets/3d/energy_beam_blue.tscn")
	assert(s.has_node("ReactorBeam")== (pack and not OS.has_environment("BLAST_GRID_NO_ARCFLUX")))
	await process_frame
	change_scene_to_file("res://scenes/levels/reactor_core_05.tscn")
	await scene_changed
	await physics_frame
	assert(current_scene.systems.sentinels.size()>0)
	current_scene.systems.spawn_boss()
	assert(current_scene.systems.boss.armor==30)
	await create_timer(.12).timeout
	current_scene.queue_free()
	await create_timer(.15).timeout
	print("FURY PASS")
	quit()
