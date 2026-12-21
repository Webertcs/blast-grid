extends SceneTree
const Progress = preload("res://scripts/components/game_progress.gd")
func _initialize():
	run.call_deferred()

func run():
	assert(ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(ProjectSettings.globalize_path("res://.godot/qa/")))
	change_scene_to_file("res://scenes/cinematics/cryo_arrival.tscn")
	await scene_changed
	for second in [2,3.9,6,7.8,8.2,10,11.5,14]:
		while current_scene.elapsed<second:
			await process_frame
		await RenderingServer.frame_post_draw
		var img = root.get_texture().get_image()
		img.save_png("res://.godot/qa/shot%s.png"%second)
		img.resize(400,225)
		img.save_png("res://.godot/qa/small%s.png"%second)
	assert(not FileAccess.file_exists(Progress.SAVE_PATH))
	print("PASS capture, clean profile")
