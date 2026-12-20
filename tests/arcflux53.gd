extends SceneTree
const OUT = "res://.godot/qa/reactor53/"
const P = preload("res://scripts/components/game_progress.gd")
var low = OS.has_environment("BG_LOW")
var fallback = OS.has_environment("BLAST_GRID_NO_ARCFLUX")

func _initialize():
	run.call_deferred()

func shot(label):
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	var img = root.get_texture().get_image()
	img.save_png(OUT+label+("_low" if low else "")+("_fallback" if fallback else "")+".png")
	print(label," calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))

func run():
	if not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(ProjectSettings.globalize_path(OUT)):
		quit(2)
		return
	seed(53)
	P.save_setting("low_fx",low)
	for k in ["music","sfx"]:
		P.save_setting(k,false)
	change_scene_to_file("res://scenes/levels/hexapod_duel.tscn")
	await scene_changed
	var g = current_scene
	var s = g.systems
	var b = s.boss
	await physics_frame
	await physics_frame
	s.set_physics_process(false)
	b.set_physics_process(false)
	g.ash.set_physics_process(false)
	s.tactical_hud.banner.hide()
	b.position = Vector3(-10.85,.55,-4.65)
	g.ash.position = Vector3(9.3,0,-4.65)
	g.update_camera(1.)
	await shot("idle")
	b.arm(b.PLASMA)
	await create_timer(.72).timeout
	await shot("warning")
	b._physics_process(1.17)
	await shot("beam")
	var beam = s.get_node_or_null("ReactorBeam")
	assert(fallback == (beam==null))
	if beam:
		var error = beam.get_end_point().distance_to(b.global_position+b.aim*b.span)
		print("END ERROR ",error)
		assert(error<.001)
	assert(s.lives==2)
	await create_timer(.86).timeout
	assert(not s.has_node("ReactorBeam"))
	b.position = Vector3(-1.55,.55,1.55)
	g.ash.position = Vector3(0,0,1.55)
	g.update_camera(1.)
	s.invulnerable_until = 0
	s.lives = 3
	b.arm(b.TESLA)
	g.advance_hazards(.5)
	assert(s.lives==3)
	g.advance_hazards(.83)
	assert(s.lives==2)
	await shot("tesla")
	g.advance_hazards(1.)
	s.invulnerable_until = 0
	b.arm(b.STOMP)
	b._physics_process(1.1)
	assert(s.lives==1)
	await create_timer(.09).timeout
	await shot("emp")
	await create_timer(.85).timeout
	print("ARC OK")
	quit()
