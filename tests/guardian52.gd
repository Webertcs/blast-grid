extends SceneTree
const P = preload("res://scripts/components/game_progress.gd")
const OUT = "res://.godot/qa/reactor52/"
func _initialize():
	run.call_deferred()

func run():
	if not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(ProjectSettings.globalize_path(OUT)):
		quit(2)
		return
	seed(52)
	for k in ["music","sfx"]:
		P.save_setting(k,false)
	P.save_setting("low_fx",true)
	change_scene_to_file("res://scenes/levels/hexapod_duel.tscn")
	await scene_changed
	var g = current_scene
	var s = g.systems
	var b = s.boss
	s.invulnerable_until = 99999999
	g.ash.set_physics_process(false)
	g.ash.position = Vector3(-8,0,-4.65)
	b.position = Vector3(6,.55,-4.65)
	var previous = 0
	for i in 1440:
		await physics_frame
		var goal = Vector3(-10.+20.*absf(fmod(i/300.,2.)-1.),0,-4.65)
		g.ash.move_and_collide((goal-g.ash.position).limit_length(.08))
		if previous!=b.history.size():
			previous = b.history.size()
			print("CAST ",snappedf(s.gameplay_clock,.01)," ",b.history.back()," d=",snappedf(b.gap().length(),.1))
	print("DONE ",b.history)
	quit()
