extends SceneTree
const Progress = preload("res://scripts/components/game_progress.gd")
func _initialize():
	run.call_deferred()

func snap(key):
	if DisplayServer.get_name()=="headless":
		return
	await RenderingServer.frame_post_draw
	var img = root.get_texture().get_image()
	img.save_png("res://.godot/qa/"+key+".png")
	img.resize(480,270)
	img.save_png("res://.godot/qa/small"+key+".png")

func run():
	if not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(ProjectSettings.globalize_path("res://.godot/qa/")):
		quit(2)
		return
	for low in [false,true]:
		Progress.save_setting("low_fx",low)
		change_scene_to_file("res://scenes/debug/repulsor.tscn")
		await scene_changed
		var l = current_scene
		var g = l.systems
		var pulse = l.get_node("Repulsor")
		for i in 4:
			await physics_frame
		var drone = g.sentinels.back()
		drone.warning = Node3D.new()
		drone.add_child(drone.warning)
		drone.windup = 1.
		var before = drone.position
		l.ash.touch_nitro_requested = true
		l.ash.touch_direction = Vector2.RIGHT
		var start = Time.get_ticks_msec()
		if low:
			var tap = InputEventScreenTouch.new()
			tap.position = pulse.button.get_global_rect().get_center()
			tap.pressed = true
			root.push_input(tap,true)
		else:
			var key = InputEventKey.new()
			key.keycode = KEY_R
			key.pressed = true
			root.push_input(key)
		print("hits ",pulse.targets.size())
		assert(pulse.targets.size()==12 and not drone.warning and g.sentinels.size()==12)
		var deadline = pulse.ready_at
		assert(is_equal_approx(deadline-g.gameplay_clock,45.))
		pulse.activate()
		assert(deadline==pulse.ready_at)
		for i in 12:
			await physics_frame
		assert(l.ash.nitro_remaining>0.)
		l.ash.touch_direction = Vector2.ZERO
		await snap("shock_low" if low else "shock")
		for i in 11:
			await physics_frame
		print("PERF 23 ticks ms ",Time.get_ticks_msec()-start," low ",low)
		assert(before.distance_to(drone.position)<=2*l.S+.02 and drone.position.distance_to(before)>.5)
		var lives = g.lives
		g.invulnerable_until = 0
		g.receive_damage()
		assert(g.lives==lives-1 and deadline==pulse.ready_at)
		var saved = g.gameplay_clock
		paused = true
		for i in 6:
			await physics_frame
		assert(saved==g.gameplay_clock)
		paused = false
		for i in 72:
			await physics_frame
		assert(not drone.has_meta("stunned"))
		assert(not pulse.clear_path(l.world(Vector2i(9,0)),Vector3.RIGHT*l.S,.44))
		assert(not pulse.clear_path(l.world(Vector2i(0,0)),Vector3.BACK*l.S,.44))
		assert(pulse.clear_path(l.world(Vector2i(-3,-5)),Vector3.FORWARD*l.S,.44))
		assert(not pulse.clear_path(l.world(Vector2i(-2,-5)),Vector3.RIGHT*l.S,.44))
		# Advance real physics ticks through the remaining cooldown in headless QA.
		if DisplayServer.get_name()=="headless":
			g.invulnerable_until = 999999
			while g.gameplay_clock < deadline-.03:
				await physics_frame
			assert(pulse.ready_at==deadline)
		g.gameplay_clock = deadline-.01
		pulse.activate()
		assert(pulse.ready_at==deadline)
		g.gameplay_clock = deadline
		pulse.activate()
		assert(is_equal_approx(pulse.ready_at,deadline+45.))
		print("PASS shock ",low)
	quit()
