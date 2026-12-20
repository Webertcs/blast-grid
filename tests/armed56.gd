extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	if not OS.is_debug_build():
		quit(2)
		return
	set_meta("debug_force_vital_core",true)
	for level in ["hexapod_duel","reactor_core_05"]:
		change_scene_to_file("res://scenes/levels/"+level+".tscn")
		await scene_changed
		await physics_frame
		await physics_frame
		var g = current_scene
		var s = g.systems
		var ash = g.ash
		s.set_physics_process(false)
		ash.set_physics_process(false)
		for robot in s.sentinels:
			robot.set_physics_process(false)
		ash.position = Vector3(0,0,-4.65)
		var at = ash.position
		assert(not s.vital_spawned and s.vital_cell!=Vector2i.MAX)
		for crate in get_nodes_in_group("destructible"):
			var cell = s.motion.cell(crate.position)
			if cell!=s.vital_cell:
				continue
			at = crate.position
			s.burn_crate(crate,888)
			break
		assert(s.vital_spawned and s.pickups.size()==1)
		ash.position = Vector3(at.x,0,at.z)
		var core = s.vital
		s.register_fire(at,Vector3.ONE,888)
		core.advance(.12)
		assert(not core.is_queued_for_deletion() and core.body.rotation.y>0)
		s.gameplay_clock += .6
		core.advance(.12)
		assert(s.lives==3 and not core.is_queued_for_deletion())
		s.lives = 1 if s.duel else 2
		core.advance(.1)
		assert(s.lives==3 and core.is_queued_for_deletion())
		s.spawn_upgrade(at,889)
		assert(s.vital==core)
		s.spawn_upgrade(g.world(s.rifle_cell),1001)
		var gun = s.rifle
		ash.position = g.world(s.rifle_cell)
		s.gameplay_clock += 1.
		gun.advance(.1)
		await process_frame
		ash.position = Vector3(0,0,-4.65)
		var layer = gun.layer
		assert(gun.state==gun.State.STOWED and gun.ammo==5)
		var touch = InputEventScreenTouch.new()
		touch.index = 2
		touch.pressed = true
		touch.position = gun.toggle.get_global_rect().get_center()
		root.push_input(touch,true)
		assert(gun.state==gun.State.DRAWING)
		gun.request_fire()
		assert(not gun.requested)
		for i in 24:
			gun.advance(1./24.)
			await process_frame
		assert(gun.state==gun.State.READY)
		for gait in ["Idle","walking_2_inplace","Running"]:
			ash.animation.play(gait)
			ash.velocity = Vector3.ZERO if gait=="Idle" else Vector3.RIGHT*(6. if gait=="Running" else 3.5)
			var worst = 0.
			for i in 24:
				ash.animation.seek(ash.animation.current_animation_length*i/24.,true)
				gun.advance(1./24.)
				await process_frame
				if i>5:
					worst = maxf(worst,layer.wrist_error)
			print("GRIP ",gait," ",worst," muzzle ",gun.muzzle.global_position)
			assert(worst<.01)
		if not s.duel:
			s.spawn_boss()
		s.boss.set_physics_process(false)
		s.boss.position = Vector3(-6.2,.55,-4.65)
		ash.velocity = Vector3.ZERO
		ash.animation.play("Idle")
		for i in 12:
			gun.advance(.06)
			await process_frame
		var origin = gun.muzzle.global_position
		var forward = gun.socket.global_basis.z.normalized()
		print("AIM ",forward.dot(origin.direction_to(s.boss.global_position))," grip ",layer.wrist_error)
		assert(forward.dot(origin.direction_to(s.boss.global_position))>.99)
		touch.position = gun.trigger.get_global_rect().get_center()
		root.push_input(touch,true)
		gun.advance(.01)
		assert(gun.last_origin.distance_to(origin)<.001 and gun.ammo==4 and s.boss.armor==28)
		assert(layer.recoil==0.)
		for i in 9:
			gun.advance(.04)
			await process_frame
		gun.toggle.pressed.emit()
		for i in 21:
			gun.advance(.04)
			await process_frame
		gun.request_fire()
		gun.advance(.01)
		assert(gun.state==gun.State.STOWED and gun.ammo==4 and not gun.requested)
		gun.toggle.pressed.emit()
		gun.advance(.95)
		assert(gun.state==gun.State.READY and gun.ammo==4)
		# Run the unmodified movement controller with a held direction.
		var before = ash.position.x
		ash.touch_direction = Vector2.RIGHT
		for running in [false,true]:
			ash.touch_run = running
			ash._physics_process(1./60.)
			gun.advance(1./60.)
			assert(ash.velocity.x==(6. if running else 3.5))
			await physics_frame
		assert(ash.position.x>before)
		print("ARMED PASS ",level)
		await create_timer(.2).timeout
	current_scene.queue_free()
	await create_timer(.25).timeout
	quit()
