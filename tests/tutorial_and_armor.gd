extends SceneTree

const Progress = preload("res://scripts/components/game_progress.gd")
var checks := 0
var failures := 0
var menu
var demo

func _initialize() -> void:
	run.call_deferred()
	create_timer(26.0).timeout.connect(func(): quit(3))

func check(ok: bool, title: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAILED: " + title)

func key(code: Key, down: bool, logical_only := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_NONE if logical_only else code
	event.keycode = code
	event.pressed = down
	event.shift_pressed = down if code == KEY_SHIFT else Input.is_key_pressed(KEY_SHIFT)
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func button(title: String) -> Button:
	for node in menu.find_children("*","Button",true,false):
		if node.text == title and node.is_visible_in_tree():
			return node
	return null

func find_demo():
	for node in menu.content.get_children():
		if node.has_method("complete_lesson"):
			return node
	return null

func lesson(index: int) -> void:
	menu.show_tutorial(index)
	await process_frame
	demo = find_demo()

func filled_pixels(strip: Image) -> int:
	var count := 0
	for x in range(3,strip.get_width()-3):
		if strip.get_pixel(x,5).r > 0.8:
			count += 1
	return count

func armor_test() -> void:
	var titan = load("res://scripts/enemies/titan.gd").new()
	current_scene.add_child(titan)
	var bar: Sprite3D = titan.armor_bar
	check(titan.armor == 3 and not bar.visible,"hidden before damage")
	titan.receive_blast(101)
	check(titan.armor == 2 and bar.visible and bar.modulate.a == 1.0,"bar on first hit")
	check(filled_pixels(titan.armor_strip()) == 60, "two thirds filled")
	var first = titan.armor_fade
	titan.receive_blast(101)
	check(titan.armor == 2 and titan.armor_fade == first,"duplicate hit ignored")
	await create_timer(2.15).timeout
	check(bar.modulate.a < 1.0 and bar.modulate.a > 0.0,"fade after two seconds")
	titan.receive_blast(102)
	check(filled_pixels(titan.armor_strip()) == 30, "one third filled")
	check(titan.armor == 1 and bar.visible and bar.modulate.a == 1.0,"second hit resets fade")
	await create_timer(1.9).timeout
	check(bar.visible and bar.modulate.a == 1.0,"full hold renewed")
	await create_timer(0.55).timeout
	check(not bar.visible and bar.modulate.a == 0.0,"hidden after fade")
	check(titan.receive_blast(103) and titan.armor == 0,"third hit defeats Titan")

func run() -> void:
	change_scene_to_file(Progress.MENU)
	await scene_changed
	menu = current_scene
	await lesson(0)
	for focus in ["BACK", "PLAY", ""]:
		if focus.is_empty():
			root.gui_release_focus()
		else:
			button(focus).grab_focus()
		var owner = root.gui_get_focus_owner()
		for code in [KEY_W,KEY_S,KEY_A,KEY_D,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
			var axis: Vector3 = {KEY_W:Vector3.FORWARD,KEY_S:Vector3.BACK,KEY_A:Vector3.LEFT,KEY_D:Vector3.RIGHT,KEY_UP:Vector3.FORWARD,KEY_DOWN:Vector3.BACK,KEY_LEFT:Vector3.LEFT,KEY_RIGHT:Vector3.RIGHT}[code]
			var start: Vector3 = demo.actor.position
			key(code,true)
			await process_frame
			await process_frame
			key(code,false)
			var motion: Vector3 = demo.actor.position - start
			check(motion.dot(axis) > 0.05 and root.gui_get_focus_owner() == owner, "%s / %s" % [focus, OS.get_keycode_string(code)])
			await process_frame
	for i in 6:
		await lesson(i)
		button("BACK").grab_focus()
		if i == 1:
			key(KEY_SHIFT,true)
		if i == 2:
			key(KEY_SPACE,true)
			key(KEY_SPACE,false)
		key(KEY_D,true)
		if i == 3:
			key(KEY_Q,true)
			key(KEY_Q,false)
		await process_frame
		await process_frame
		if i == 1:
			check(demo.actor.position.x > -2.34, "SHIFT increases displacement")
		if i == 3:
			check(demo.nitro_left > 0.0, "quick Q tap")
		await create_timer(2.65 if i in [2,3] else 1.6).timeout
		await process_frame
		key(KEY_D,false)
		key(KEY_SHIFT,false)
		check(demo.completed, "keyboard completion %d" % i)
		if i == 2:
			key(KEY_SPACE,true)
			key(KEY_SPACE,false)
			await process_frame
			check(demo.fuse > 0.0 and demo.bomb.visible, "second SPACE after success")
		if i == 3:
			key(KEY_A,true)
			key(KEY_Q,true)
			await process_frame
			check(demo.nitro_left > 0 and demo.trail.visible, "repeat Nitro after success")
			key(KEY_Q,false)
			key(KEY_A,false)
		button("RETRY").pressed.emit()
		await process_frame
		demo = find_demo()
		check(demo.step == i and not demo.completed and demo.actor.position == Vector3(-2.5,0,0) and demo.fuse < 0 and not demo.bomb.visible and demo.nitro_left == 0 and button("NEXT").disabled, "retry %d" % i)
	await lesson(0)
	button("BACK").grab_focus()
	key(KEY_SPACE,true)
	key(KEY_SPACE,false)
	await process_frame
	check(menu.current_page == "tutorial" and is_instance_valid(demo) and demo.bomb.visible, "practice SPACE with BACK focused outside Bombs")
	await lesson(3)
	button("PLAY").grab_focus()
	key(KEY_RIGHT,true,true)
	key(KEY_Q,true,true)
	key(KEY_Q,false,true)
	await process_frame
	check(demo.nitro_left > 0 and root.gui_get_focus_owner() == button("PLAY"), "logical keys with PLAY focused")
	key(KEY_RIGHT,false,true)
	key(KEY_SPACE,true)
	key(KEY_SPACE,false)
	await process_frame
	check(menu.current_page == "tutorial" and demo.bomb.visible, "SPACE with PLAY focused")
	demo.replay()
	key(KEY_W,true)
	await process_frame
	demo.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	var stopped: Vector3 = demo.actor.position
	await process_frame
	key(KEY_W,false)
	check(demo.actor.position == stopped, "release commands on focus loss")
	button("RUN").button_pressed = true
	button("NITRO").button_pressed = true
	button("BOMB").button_down.emit()
	button("BOMB").button_up.emit()
	key(KEY_RIGHT,true)
	await process_frame
	key(KEY_RIGHT,false)
	check(demo.nitro_left > 0 and demo.bomb.visible, "keyboard and virtual controls together")
	button("RETRY").pressed.emit()
	await process_frame
	demo = find_demo()
	check(not button("RUN").button_pressed and not button("NITRO").button_pressed and demo.touch_keys.is_empty() and demo.fuse < 0 and demo.nitro_left == 0, "retry clears virtual controls")
	await armor_test()
	current_scene.queue_free()
	for i in 15:
		OS.delay_msec(10)
		await process_frame
	print("HOTFIX COMPLETE: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
