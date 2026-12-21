extends SceneTree
const Progress = preload("res://scripts/components/game_progress.gd")
func _initialize():
	run.call_deferred()

func run():
	if not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(ProjectSettings.globalize_path("res://.godot/qa/")):
		quit(2)
		return
	for low in [false,true]:
		Progress.save_setting("low_fx",low)
		change_scene_to_file("res://scenes/debug/repulsor.tscn")
		await scene_changed
		var pulse = current_scene.get_node("Repulsor")
		await create_timer(1.).timeout
		var t = Time.get_ticks_usec()
		pulse.activate()
		var activation = Time.get_ticks_usec()-t
		var frames = 0
		var worst = 0
		var last = t
		while Time.get_ticks_usec()-t<1500000:
			await process_frame
			frames += 1
			var now = Time.get_ticks_usec()
			worst = maxi(worst,now-last)
			last = now
		print("PERF low=",low," dispatch us=",activation," fps=",frames*1e6/(last-t)," max ms=",worst*.001)
		pulse.restart()
		await scene_changed
		assert(current_scene.systems.sentinels.size()==12 and current_scene.get_node("Repulsor").ready_at==0.)
		print("PASS reset")
	quit()
