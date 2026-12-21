extends SceneTree
const Progress = preload("res://scripts/components/game_progress.gd")
func _initialize():
	run.call_deferred()

func run():
	if not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(ProjectSettings.globalize_path("res://.godot/qa/")):
		quit(2)
		return
	Progress.save_setting("low_fx",true)
	for mode in ["full","repeat","button","escape","touch"]:
		if mode!="repeat":
			Progress.save_setting("seen_reactor_cryo",false)
		change_scene_to_file(Progress.REACTOR)
		await scene_changed
		await physics_frame
		current_scene.systems.finish_level()
		await create_timer(1.4).timeout
		var button: Button
		for b in current_scene.find_children("*","Button",true,false):
			if b.text=="NEXT MISSION":
				button = b
		assert(button)
		button.pressed.emit()
		button.pressed.emit()
		await scene_changed
		if mode!="repeat":
			var clip = current_scene
			assert(clip.campaign)
			await process_frame
			if mode=="button":
				clip.skip.pressed.emit()
				clip.finish()
			if mode=="escape":
				var key = InputEventKey.new()
				key.keycode = KEY_ESCAPE
				key.pressed = true
				root.push_input(key)
			if mode=="touch":
				var tap = InputEventScreenTouch.new()
				tap.position = clip.skip.get_global_rect().get_center()
				tap.pressed = true
				root.push_input(tap,true)
			if mode!="full":
				assert(clip.ending)
			await scene_changed
		assert(current_scene.scene_file_path==Progress.CRYO)
		var pulse = current_scene.get_node("Repulsor")
		assert(pulse.ready_at==0.)
		pulse.activate()
		assert(pulse.discharge.playing and pulse.ready_at>=45.)
		assert(Progress.setting("seen_reactor_cryo",false))
		assert(Progress.load_data().has_section("reactor"))
		print("PASS arrival ",mode)
		await process_frame
	# Simulate a PackedScene that loads but never acknowledges initialization.
	var placeholder = PackedScene.new()
	var blank = Node.new()
	placeholder.pack(blank)
	blank.free()
	set_meta("campaign_arrival",true)
	change_scene_to_packed(placeholder)
	load("res://scripts/ui/mission_result.gd").verify_arrival(self)
	await scene_changed
	await scene_changed
	assert(current_scene.scene_file_path==Progress.CRYO)
	print("PASS fallback")
	quit()
