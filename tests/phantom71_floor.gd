extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.godot/qa/"):
		quit(2)
		return
	change_scene_to_file("res://scenes/debug/phantom_arena.tscn")
	await scene_changed
	var m = current_scene
	await create_timer(.5).timeout
	m.set_process(false)
	var cam = m.camera
	var origin = cam.position
	await RenderingServer.frame_post_draw
	var image_size = root.get_texture().get_image().get_size()
	var right = cam.global_basis.x
	var ref = m.ash.position
	var scale_x = float(image_size.x)/root.get_visible_rect().size.x
	var pixel = right/((cam.unproject_position(ref+right)-cam.unproject_position(ref)).x*scale_x)
	print("camera ",cam.size," height ",root.get_texture().get_height()," scale ",scale_x)
	var initial
	var unstable = 0
	var total = 0
	# Track the same patch of floor as the camera pans one screen pixel/frame.
	for i in 32:
		cam.position = origin+pixel*i
		await RenderingServer.frame_post_draw
		var frame = root.get_texture().get_image()
		if not i:
			initial = frame
			print(frame.get_size(),root.get_visible_rect(),pixel)
			continue
		for y in range(402,468,2):
			for x in range(475,578,2):
				var prev = initial.get_pixel(x,y).get_luminance()
				var now = frame.get_pixel(x-i,y).get_luminance()
				if absf(prev-now)>.12:
					unstable+=1
				total+=1
	print("FLOOR delta > 0.12: ",unstable," / ",total)
	quit()
