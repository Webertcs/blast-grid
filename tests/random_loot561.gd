extends SceneTree

const Weapon = preload("res://scripts/components/arc_x.gd")
const RUNS = 20

func _initialize():
	run.call_deferred()

func run():
	for scene in ["hexapod_duel","reactor_core_05"]:
		change_scene_to_file("res://scenes/levels/"+scene+".tscn")
		var seen = {}
		for attempt in range(1,RUNS+2):
			await scene_changed
			await physics_frame
			await physics_frame
			var g = current_scene
			var s = g.systems
			s.set_physics_process(false)
			g.ash.set_physics_process(false)
			for robot in s.sentinels:
				robot.set_physics_process(false)
			var cell = s.rifle_cell
			var tile = s.planting_cells[cell]
			var start = s.reward_cell(g.ash.position)
			var state = s.reward_rng.state
			s.Grid.refresh(s.lanes,self)
			assert(s.rifle==null and s.rifle_candidates==24)
			assert(cell not in s.LIFE_CELLS and cell!=s.vital_cell)
			assert(not s.chicken_positions.any(func(p):return s.reward_cell(p)==cell))
			assert(s.lanes.is_point_solid(cell) and cell.distance_to(tile)==1.)
			assert(not s.lanes.get_id_path(start,tile).is_empty())
			s.pause_menu.toggle_pause()
			await process_frame
			s.pause_menu.resume_run()
			for i in 2:
				s.invulnerable_until = 0
				s.receive_damage()
				s.plan_rewards()
				assert(s.rifle_cell==cell and s.reward_rng.state==state)
			assert(s.lives==1)
			s.explode(g.world(tile)+Vector3.UP*.32)
			assert(is_instance_valid(s.rifle) and s.reward_cell(s.rifle.position)==cell)
			s.Grid.refresh(s.lanes,self)
			assert(not s.lanes.get_id_path(start,cell).is_empty())
			s.rifle.advance(.01)
			assert(not s.rifle.is_queued_for_deletion())
			# Exercise every other box and a repeated notification for the same box.
			for crate in get_nodes_in_group("destructible"):
				s.spawn_upgrade(crate.global_position,777)
			assert(s.opened_crates.size()==28)
			var weapons = s.get_children().filter(func(n):return n is Weapon)
			assert(weapons.size()==1 and s.reward_rng.state==state)
			assert(s.vital_spawned==(s.vital_cell!=Vector2i.MAX))
			if attempt>1:
				seen[cell] = true
				print("ARC_X_REPLAY ",scene," ",attempt-1," ",s.rifle_candidates," ",cell)
			if attempt<=RUNS:
				s.invulnerable_until = 0
				s.receive_damage()
				assert(s.game_over)
				await create_timer(1.10).timeout
				var buttons = s.find_children("*","Button",true,false).filter(func(b):return b.text=="REPLAY MISSION")
				assert(buttons.size()==1)
				buttons[0].pressed.emit()
		assert(seen.size()>1)
		print("REPLAY PASS ",scene," unique ",seen.size())
	current_scene.queue_free()
	await create_timer(.3).timeout
	quit()
