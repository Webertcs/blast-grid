extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var level = load("res://scenes/levels/cryogenic_vault_06.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	for m in level.get_child(4).find_children("*","MeshInstance3D",true,false):
		var mat = m.get_active_material(0)
		print(m.name," ",mat.albedo_color," ",mat.metallic," ",mat.emission_enabled)
	var g = level.systems
	g.invulnerable_until = 999999
	g.tactical_hud.banner.hide()
	for shot in ["overview","stairs","core","blast","warden"]:
		root.canvas_cull_mask = 0 if shot=="overview" else 0xfffff
		level.overview = shot=="overview"
		level.ash.position = level.world(Vector2i(-3,-4) if shot=="stairs" else Vector2i(-2,-9))
		if shot=="blast":
			level.ash.position = level.world(Vector2i(-2,-3))
			g.blast_range = 5
			g.explode(level.world(Vector2i(-3,-4)))
		if shot=="warden":
			for bot in g.sentinels:
				bot.queue_free()
			g.sentinels.clear()
			g.wave = 2
			level.ash.position = level.world(Vector2i(-3,0))
			g.spawn_boss()
			g.boss.arm(g.boss.BARRAGE)
		level.update_camera(1.)
		for i in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/qa/evolution61/"+shot+".png")
	quit()
