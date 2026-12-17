extends SceneTree
const P = preload("res://scripts/components/game_progress.gd")
var g
var j
var cam
var movie = "--demo" in OS.get_cmdline_user_args()

func _initialize():
	run.call_deferred()

func view(focus,zoom):
	cam.position = focus+Vector3(0,12,9)
	cam.look_at(focus)
	cam.size = zoom

func frame(tag=""):
	await RenderingServer.frame_post_draw
	if tag!="" and not movie:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.godot/qa/v33_final"))
		var img = root.get_texture().get_image()
		img.save_png("res://.godot/qa/v33_final/juggernaut33_"+tag+".png")
		img.resize(640,360)
		img.save_png("user://"+tag+".png")
		print("SHOT ",tag)

func run():
	if not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(ProjectSettings.globalize_path("res://.godot/qa/").replace("\\","/")):
		quit(2)
		return
	P.save_setting("low_fx","--low" in OS.get_cmdline_user_args())
	seed(42)
	change_scene_to_file(P.CARGO)
	await scene_changed
	g = current_scene.systems
	cam = current_scene.camera
	current_scene.set_process(false)
	g.set_physics_process(false)
	g.ash.set_physics_process(false)
	g.tactical_hud.notice("",0)
	for r in g.sentinels:
		r.queue_free()
	g.sentinels.clear()
	g.check_level_victory()
	j = g.sentinels[0]
	j.set_physics_process(false)
	j.position=Vector3(-10.85,.55,10.85)
	g.ash.position=Vector3(4.65,0,10.85)
	view(Vector3(-6,0,9.4),9)
	for i in 143:
		await frame()
	view(Vector3(0,0,8.4),14.65)
	j.begin_rifle("HELLFIRE",Vector3.RIGHT)
	for i in 195:
		j._physics_process(1./60)
		if i==63:
			await frame("warning")
		elif i==93:
			await frame("crates")
		elif i==118:
			await frame("hellfire")
		else:
			await frame()
	j.position=Vector3(-6.2,.55,0)
	g.ash.position=Vector3(6.2,0,0)
	view(Vector3.ZERO,9.6)
	j.recovery=0
	j.begin_rifle("PLASMA BURST",Vector3.RIGHT)
	for i in 182:
		j._physics_process(1./60)
		await frame("plasma_warning" if i==36 else ("plasma" if i==123 else ""))
	j.position=Vector3(-7.75,.55,-10.85)
	g.ash.position=Vector3(-6.2,0,-10.85)
	g.place_bomb()
	g.ash.position=Vector3(-.38,0,-10.85)
	var bomb=g.placed_bombs.keys()[0]
	j.recovery=0
	j.display("")
	j.cooldown=6
	j.tactics.scan=0
	j.waypoint=Vector3.INF
	view(Vector3(-4.35,0,-10.3),6.45)
	await physics_frame
	await physics_frame
	seed(0)
	for i in 113:
		g.gameplay_clock+=1./60
		j._physics_process(1./60)
		g.motion.advance(1./60)
		g.update_bomb_fuses(1./60)
		await frame("kick" if i==36 else ("slide" if i==64 else ""))
	print("KICK ",g.combat_counts)
	if not bomb.has_meta("redirected"):
		push_error("Controlled kick failed")
		quit(1)
		return
	g.queue_bomb_explosion(bomb)
	g.explode(g.pending_explosions.pop_front())
	for i in 40:
		await frame()
	j.display("")
	j.position=Vector3(0,.55,0)
	g.ash.position=Vector3(6.2,0,0)
	view(Vector3(0,0,-3),19)
	for i in 11:
		j.receive_blast(500+i)
	for i in 130:
		g.pack.tick(g,1./60)
		await frame("incoming" if i==67 else ("pack" if i==108 else ""))
	g.invulnerable_until=999999
	j.cooldown=0
	j.waypoint=Vector3.INF
	j.recovery_goal=Vector3.INF
	g.set_physics_process(true)
	j.set_physics_process(true)
	for i in 390:
		if i==120:
			g.ash.position=Vector3(6.2,0,-3.1)
		view(Vector3(1.9,0,-3.6),12.7)
		await frame("overdrive" if i==282 else "")
	print("DEMO COMPLETE ",g.combat_counts)
	quit()
