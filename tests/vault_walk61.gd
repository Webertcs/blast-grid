extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	change_scene_to_file("res://scenes/levels/cryogenic_vault_06.tscn")
	await scene_changed
	await physics_frame
	var level = current_scene
	var ash = level.ash
	var g = level.systems
	g.set_physics_process(false)
	for enemy in g.sentinels:
		enemy.set_physics_process(false)
		enemy.collision_layer=0
		enemy.collision_mask=0
	for stair in level.STEPS:
		var d = Vector2i(signi(stair.x),0) if absi(stair.x)==5 else Vector2i(0,signi(stair.y))
		for side in [1,-1]:
			var start = stair-2*d if side==1 else stair+d
			var finish = start+d*3*side
			ash.position = level.world(start)+Vector3.UP*.05
			g.ice_velocity = Vector3.ZERO
			ash.velocity = Vector3.ZERO
			ash.touch_direction = Vector2(d)*side
			var crossed = false
			for tick in 160:
				await physics_frame
				level.update_camera(1.)
				assert(root.get_visible_rect().has_point(level.camera.unproject_position(ash.position)))
				if ash.position.distance_to(level.world(finish))<.28:
					crossed = true
					break
			print(start," -> ",finish," ",ash.position)
			assert(crossed)
	print("PASS traversal")
	quit()
