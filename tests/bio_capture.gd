extends SceneTree

const P = preload("res://scripts/components/game_progress.gd")
const ROOT = "res://.godot/qa/biogenesis43/"
var movie = "--demo" in OS.get_cmdline_user_args()
var low = "--low" in OS.get_cmdline_user_args()
var cam
var g
var j

func _initialize():
	run.call_deferred()

func view(at,size):
	cam.position = at+Vector3(0,18,13.5)
	cam.look_at(at)
	cam.size = size

func frame(tag=""):
	await RenderingServer.frame_post_draw
	if not movie and tag!="":
		var img = root.get_texture().get_image()
		img.save_png(ROOT+tag+".png")
		img.resize(640,roundi(640.*img.get_height()/img.get_width()))
		img.save_png(ROOT+tag+"_preview.png")
		print("SHOT ",tag," calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," triangles ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," memory ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED))

func run():
	if not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(ProjectSettings.globalize_path(ROOT)):
		quit(2)
		return
	seed(137)
	P.save_setting("low_fx",low)
	change_scene_to_file(P.BIO)
	await scene_changed
	g = current_scene.systems
	cam = current_scene.camera
	for i in 20:
		await frame()
	await frame("low" if low else "play")
	current_scene.set_process(false)
	g.tactical_hud.banner.hide()
	if not movie:
		view(Vector3.ZERO,22.)
		await frame("overview_low" if low else "overview")
		view(get_first_node_in_group("rupture").position,5.6)
		await frame("capsules")
		g.hint = true
		g.gameplay_clock = 13.
		g.switch_gate(current_scene.gates[1],true)
		view(Vector3(1.55,0,0),7.)
		await frame()
		await frame("gates_toxin")
	for r in g.sentinels:
		r.queue_free()
	g.sentinels.clear()
	g.check_level_victory()
	j = g.boss
	g.invulnerable_until = 99999999
	j.set_physics_process(false)
	g.set_physics_process(false)
	j.position = Vector3(0,.55,0)
	g.ash.position = Vector3(-4.65,0,0)
	j.visual_model.rotation.y = 0
	view(Vector3.ZERO,4.65)
	g.tactical_hud.banner.hide()
	for pool in current_scene.pools:
		pool.surface.set_shader_parameter("phase",0.)
		if pool.has("glow"):
			pool.glow.light_energy = 0.
	for i in 170:
		await frame()
	g.tactical_hud.hide()
	j.caption.get_parent().hide()
	await frame("grid_low" if low else "gridstalker")
	g.tactical_hud.show()
	j.caption.get_parent().show()
	if not low:
		view(Vector3(-2.,0,0),11.)
		await frame("boss_gameplay")
	if low:
		quit()
		return
	for skill in [j.LASER,j.DASH,j.CLAW,j.CLOAK,j.LEGION,j.LEAP,j.RAGE,j.CLAW]:
		j.position = Vector3(0,.55,0)
		g.ash.position = Vector3(-4.65 if skill!=j.CLAW else -1.55,0,0)
		if skill==j.CLOAK:
			j.armor = 14
		if skill==j.RAGE:
			j.armor = 7
		view(Vector3(-2.2,0,-.72),9.2)
		j.visual_model.veil = 0.
		j.visual_model.airborne = 0.
		j.mode = "hunt"
		j.begin(skill)
		var tag = skill.to_lower().replace(" ","_")
		for i in (215 if skill==j.LEAP or skill==j.CLOAK else 166):
			g.gameplay_clock += 1./60.
			j._physics_process(1./60.)
			if i==26:
				await frame(tag+"_warning")
			elif i==int(j.WARN[skill]*60)+(6 if skill==j.LASER else (21 if skill!=j.CLAW else 11)):
				await frame("nightmare" if skill==j.CLAW and j.furious else tag)
			else:
				await frame()
	print("BIO DEMO ",g.combat_counts)
	quit()
