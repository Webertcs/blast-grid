extends SceneTree
const OUT = "res://.godot/qa/reactor50/"
func _initialize():
	run.call_deferred()

func run():
	if not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(ProjectSettings.globalize_path(OUT)):
		quit(2)
		return
	seed(50)
	var shots = DisplayServer.get_name()!="headless"
	preload("res://scripts/components/game_progress.gd").save_setting("low_fx",not shots)
	for key in ["music","sfx"]:
		preload("res://scripts/components/game_progress.gd").save_setting(key,shots)
	change_scene_to_file("res://scenes/levels/reactor_core_05.tscn")
	await scene_changed
	var g = current_scene
	var s = g.systems
	await physics_frame
	await physics_frame
	print("COUNT ",s.sentinels.size()," BOMB ",s.find_bomb_cell())
	assert(s.sentinels.size()==16)
	assert(s.find_bomb_cell().distance_to(g.ash.position)<.5)
	var grid = AStarGrid2D.new()
	grid.region = g.REGION
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	g.Grid.refresh(grid,self)
	for x in range(-8,9):
		for z in range(-8,9):
			var c = Vector2i(x,z)
			if not grid.is_point_solid(c):
				assert(grid.get_id_path(Vector2i(-8,8),c).size()>0,str(c))
	print("ROUTES OK")
	if shots:
		for i in 5:
			await process_frame
		s.tactical_hud.banner.hide()
		g.advance_hazards(1.26)
		s.place_bomb()
		g.ash.position.x += g.Grid.STEP
		for label in ["gameplay","arena","4x3","wide"]:
			g.overview = label=="arena"
			s.tactical_hud.visible = not g.overview
			root.canvas_cull_mask = 0 if g.overview else 0xfffff
			if label=="4x3":
				root.size = Vector2i(1024,768)
			if label=="wide":
				root.size = Vector2i(1680,720)
			for i in 4:
				await process_frame
				g.update_camera(1.)
			await RenderingServer.frame_post_draw
			var img = root.get_texture().get_image()
			print(label," ",img.get_size()," ASH ",g.camera.unproject_position(g.ash.position))
			img.save_png(OUT+label+".png")
	s.set_physics_process(false)
	var active = []
	for item in g.hazards:
		item.phase = 0.
	g.advance_hazards(.3)
	for item in g.hazards:
		assert(item.warning.visible and not item.effect.visible)
	g.advance_hazards(1.)
	for item in g.hazards:
		assert(item.effect.visible)
		active.append(item.kind)
	assert("steam" in active and "arc" in active)
	print("PERIODIC OK")
	var before = g.hazards.size()
	s.explode(g.world(Vector2i(-5,-3))+Vector3.UP*.32)
	assert(g.hazards.size()>before)
	var h = g.hazards.back()
	g.ash.position = h.root.position
	var lives = s.lives
	g.advance_hazards(.3)
	assert(h.warning.visible and lives==s.lives)
	g.advance_hazards(1.)
	assert(h.effect.visible and lives==s.lives+1)
	await create_timer(1.2).timeout
	g.queue_free()
	await process_frame
	await process_frame
	print("REACTOR OK")
	quit()
