extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	for scene in ["hexapod_duel","reactor_core_05"]:
		change_scene_to_file("res://scenes/levels/"+scene+".tscn")
		await scene_changed
		await physics_frame
		await physics_frame
		var g = current_scene
		var s = g.systems
		s.set_physics_process(false)
		g.ash.set_physics_process(false)
		for robot in s.sentinels:
			robot.set_physics_process(false)
		assert(s.rifle==null and s.lives==3 and s.chicken_positions.size()==2)
		var start = s.motion.cell(g.ash.position)
		s.Grid.refresh(s.lanes,self)
		for cell in s.LIFE_CELLS+[s.rifle_cell]:
			assert(s.lanes.is_point_solid(cell))
			assert(not s.lanes.get_id_path(start,s.planting_cells[cell]).is_empty())
			for pos in s.chicken_positions:
				assert(s.motion.cell(pos)!=cell)
		for cell in s.LIFE_CELLS+[s.rifle_cell]:
			var pos = g.world(cell)
			var neighbor = s.planting_cells[cell] if cell==s.rifle_cell else cell+Vector2i.RIGHT
			s.explode(g.world(neighbor)+Vector3.UP*.32)
			s.Grid.refresh(s.lanes,self)
			assert(not s.lanes.get_id_path(start,cell).is_empty())
			var ordinary = s.pickups.filter(func(p):return s.motion.cell(p.position)==neighbor)
			assert(ordinary.size()==1 and ordinary[0].get_meta("kind")<2)
			assert(ordinary[0].find_children("*","Label3D",true,false).size()==1)
			s.update_pickups(.05)
			if cell==s.rifle_cell:
				assert(is_instance_valid(s.rifle))
				s.rifle.advance(.05)
				assert(not s.rifle.is_queued_for_deletion() and not s.rifle.equipped)
				s.gameplay_clock += .6
				g.ash.position = pos
				s.rifle.advance(.05)
				assert(s.rifle.equipped and s.rifle.ammo==5)
			else:
				var life = s.pickups.filter(func(p):return s.motion.cell(p.position)==cell)
				assert(life.size()==1 and life[0].get_meta("kind")==2)
				assert(life[0].get_child_count()==1 and life[0].has_node("PickupVisual"))
				assert(life[0].rotation.y>0.)
				g.ash.position = pos
				s.gameplay_clock += .6
				s.update_pickups(.05)
				assert(s.lives==3 and life[0] in s.pickups)
				s.lives = 2
				s.update_pickups(.05)
				assert(s.lives==3 and life[0] not in s.pickups)
			await physics_frame
		var gun = s.rifle
		if not s.duel:
			gun.request_fire()
			gun.advance(.01)
			assert(gun.ammo==5)
			for enemy in s.sentinels:
				enemy.queue_free()
			s.sentinels.clear()
			s.check_level_victory()
		var b = s.boss
		b.set_physics_process(false)
		b.position = Vector3(-6.2,.55,-4.65)
		g.ash.position = Vector3(0,0,-4.65)
		await physics_frame
		var key = InputEventKey.new()
		key.pressed = true
		key.physical_keycode = KEY_F
		root.push_input(key)
		gun.advance(.02)
		assert(gun.ammo==5 and gun.trigger.disabled)
		key.physical_keycode = KEY_E
		root.push_input(key)
		for tick in 12:
			gun.advance(.085)
			await process_frame
		assert(gun.state==gun.State.READY)
		key.physical_keycode = KEY_F
		if not s.duel:
			for shot in 5:
				await physics_frame
				root.push_input(key)
				gun.advance(.01)
				assert(b.armor==30-2*(shot+1) and not s.bomb_requested)
			assert(gun.ammo==0 and b.stage()==2)
			root.push_input(key)
			gun.advance(.01)
			assert(b.armor==20 and gun.trigger.disabled)
			print("SECRET PASS ",scene)
			await create_timer(.25).timeout
			continue
		s.explode(b.position)
		for i in 3:
			s.update_sentinels()
		assert(b.armor==29)
		s.explode(b.position)
		s.update_sentinels()
		assert(b.armor==28)
		b.shield_left = .1
		s.explode(b.position)
		s.update_sentinels()
		gun.trigger.pressed.emit()
		gun.advance(.01)
		assert(gun.ammo==4 and b.armor==28)
		b.advance_guard(.11)
		s.update_sentinels()
		assert(b.armor==28)
		var wall = g.solid(Vector3(-3.1,.55,-4.65),Vector3(.5,1.1,1.),g.iron)
		await physics_frame
		gun.request_fire()
		gun.advance(.01)
		assert(gun.ammo==3 and b.armor==28)
		wall.queue_free()
		await physics_frame
		await physics_frame
		for hp in [21,11,2]:
			b.armor = hp
			gun._unhandled_key_input(key)
			gun.advance(.01)
			assert(b.armor==hp-2 and not s.bomb_requested)
			if hp==11:
				assert(s.called and b.SWARM in b.history)
		assert(gun.ammo==0 and gun.trigger.disabled)
		gun.request_fire()
		assert(not gun.requested)
		s.update_sentinels()
		assert(b not in s.sentinels and b.is_queued_for_deletion())
		print("SECRET PASS ",scene)
		await create_timer(.25).timeout
	current_scene.queue_free()
	await create_timer(.25).timeout
	quit()
