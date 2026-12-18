extends SceneTree

const P = preload("res://scripts/components/game_progress.gd")
const Grid = preload("res://scripts/systems/arena_grid.gd")
var checks := 0
var failures := 0
var game
var boss
var capture = "capture" in OS.get_cmdline_user_args()

func _initialize():
	run.call_deferred()

func check(ok,label):
	checks += 1
	if not ok:
		failures += 1
		push_error("FAILED "+label)

func tile(x,z):
	return Vector3(x*Grid.STEP,0,z*Grid.STEP)

func snapshot(tag):
	var image = root.get_texture().get_image()
	image.save_png("user://"+tag+".png")
	image.resize(640,360,Image.INTERPOLATE_LANCZOS)
	image.save_png("user://"+tag+"_preview.png")

func scenario(low):
	P.save_setting("low_fx",low)
	change_scene_to_file(P.BIO)
	await scene_changed
	await physics_frame
	game = current_scene.systems
	game.set_physics_process(false)
	for unit in game.sentinels:
		unit.queue_free()
	game.sentinels.clear()
	game.check_level_victory()
	boss = game.boss
	boss.set_physics_process(false)
	var ash = game.ash
	ash.set_physics_process(false)
	boss.position = tile(5,-7)+Vector3.UP*.55
	game.max_bombs = 3
	for point in [tile(2,-7),tile(-4,-7),tile(0,-4)]:
		ash.position = point
		game.place_bomb()
	ash.position = tile(-6,-7)
	await physics_frame
	check(game.active_bombs==3,"fixture")
	if capture:
		current_scene.set_process(false)
		var cam = current_scene.camera
		var at = tile(-1,-7)
		cam.position = at+Vector3(0,18,13.5)
		cam.look_at(at)
		cam.size = 13.
		game.tactical_hud.banner.hide()
		for i in 150:
			await RenderingServer.frame_post_draw
	check(boss.can_fire() == false,"target acquisition limited to 16 m")
	ash.position = tile(-5,-7)
	check(boss.can_fire(),"acquisition through crate")
	check(boss.begin(boss.LASER) and boss.span>18.,"full corridor")
	var initial = game.score
	game.invulnerable_until = 0
	for i in 94:
		game.gameplay_clock += 1./60.
		boss._physics_process(1./60.)
		if i==63:
			check(game.stats.crates==0 and game.active_bombs==3 and game.lives==3,"no early effects")
		if i==69:
			check(game.stats.crates==1 and game.score==initial+game.SCORE_CRATE and game.pickups.size()==1,"single reward")
			check(game.active_bombs==1 and game.pending_explosions.size()==2,"bombs on both sides of crate")
			check(game.flat(game.placed_bombs.keys()[0].position,tile(0,-4))<.01,"off-axis bomb safe")
			await physics_frame
			game._physics_process(1./60.)
		if capture:
			await RenderingServer.frame_post_draw
			if i in [60,68,82]:
				snapshot({60:"charge",68:"beam",82:"impact"}[i]+("_low" if low else ""))
	check(game.lives==2 and boss.laser_hits==1,"single hit beyond crate")
	check(game.pending_explosions.is_empty() and not game.damage_zones.is_empty(),"queued bombs explode")
	check(game.lives==2 and game.stats.crates==1 and game.score==initial+game.SCORE_CRATE and game.pickups.is_empty(),"adjacent blast consumes pickup without duplicate rewards or damage")
	game.invulnerable_until = game.clock_msec()+5000
	game.grace = 0.
	ash.position = tile(-5,-7)
	boss.begin(boss.LASER)
	boss._physics_process(1.13)
	check(game.lives==2 and boss.laser_hits==1,"temporary immunity")
	boss.rest()
	boss.position = tile(0,-6)+Vector3.UP*.55
	ash.position = tile(4,-6)
	game.place_bomb()
	var bombs = game.active_bombs
	ash.position = tile(1,-6)
	check(boss.begin(boss.LASER) and boss.span<3.1,"wall clips warning")
	ash.position = tile(4,-6)
	game.invulnerable_until = 0
	boss._physics_process(1.13)
	check(bombs==2 and game.active_bombs==bombs and game.lives==2 and game.stats.crates==1,"wall protects bomb, crate and ASH")
	check(boss.visual_model.reduced==low,"quality")

func run():
	var qa = ProjectSettings.globalize_path("res://.godot/qa/").replace("\\","/")
	if not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(qa):
		quit(2)
		return
	seed(43)
	await scenario(false)
	await scenario(true)
	print("OVERLOAD CHECKS ",checks," FAILURES ",failures)
	quit(1 if failures else 0)
