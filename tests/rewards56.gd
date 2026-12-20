extends SceneTree

const P = preload("res://scripts/components/game_progress.gd")
const Grid = preload("res://scripts/systems/arena_grid.gd")

func _initialize():
	run.call_deferred()

func run():
	var qa = ProjectSettings.globalize_path("res://.godot/qa/").replace("\\","/")
	var path = ProjectSettings.globalize_path(P.SAVE_PATH).replace("\\","/")
	if not path.begins_with(qa) or FileAccess.file_exists(path) or not OS.is_debug_build():
		quit(2)
		return
	# A pre-existing campaign, including an unknown field, must survive unchanged.
	var save = ConfigFile.new()
	save.set_value("factory","completed",true)
	save.set_value("factory","stars",3)
	save.set_value("bio","wins",7)
	save.set_value("settings","music",false)
	save.set_value("settings","legacy","preserve")
	assert(save.save(path)==OK)
	var before = FileAccess.get_sha256(path)
	for scene in [P.FACTORY,P.LABORATORY,P.CARGO,P.BIO,P.REACTOR,"res://scenes/levels/hexapod_duel.tscn"]:
		set_meta("debug_force_vital_core",true)
		change_scene_to_file(scene)
		await scene_changed
		await physics_frame
		var level = current_scene
		var s = level.get_children().filter(func(n):return n.has_method("plan_rewards"))[0]
		s.set_physics_process(false)
		s.ash.set_physics_process(false)
		var grid = AStarGrid2D.new()
		grid.region = s.bomb_region
		grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
		grid.update()
		Grid.refresh(grid,self)
		var start = s.reward_cell(s.ash.global_position)
		var roster = s.chicken_positions.duplicate()
		assert(roster.size()==(4 if scene==P.CARGO else 2))
		var layout = s.crate_bonuses.duplicate()
		var state = s.reward_rng.state
		for crate in get_nodes_in_group("destructible"):
			var pos = crate.global_position
			var cell = s.reward_cell(pos)
			grid.set_point_solid(cell,false)
			var path_open = not grid.get_id_path(start,cell).is_empty()
			grid.set_point_solid(cell,true)
			assert(path_open==(pos in s.reachable_crates))
			if not path_open:
				assert(layout[cell]==-1 and pos not in roster)
		for pos in roster:
			assert(pos in s.reachable_crates)
		var addresses = [roster[0]]
		if s.mission_key()=="reactor":
			for cell in s.LIFE_CELLS+[s.rifle_cell,s.vital_cell]:
				var matches = s.reachable_crates.filter(func(p):return s.reward_cell(p)==cell)
				assert(matches.size()==1 and matches[0] not in roster and matches[0] not in addresses)
				addresses.append(matches[0])
		s.pause_menu.toggle_pause()
		assert(paused)
		s.spawn_upgrade(addresses[0],987)
		assert(s.pickups.is_empty())
		s.pause_menu.resume_run()
		for pos in addresses:
			s.spawn_upgrade(pos,100)
		var count = s.pickups.size()
		var issued = s.opened_crates.duplicate()
		assert(issued.size()==addresses.size())
		for i in 2:
			s.pause_menu.toggle_pause()
			await process_frame
			s.pause_menu.resume_run()
			s.invulnerable_until = 0
			s.receive_damage()
			s.plan_rewards()
			for pos in addresses:
				s.spawn_upgrade(pos,200+i)
			assert(s.pickups.size()==count and s.opened_crates==issued)
			assert(s.reward_rng.state==state and s.crate_bonuses==layout)
		assert(s.lives==1)
		s.gameplay_clock += 1.
		s.ash.position = addresses[0]
		s.update_pickups(.02)
		assert(s.lives==2)
		s.spawn_upgrade(addresses[0],999)
		s.update_pickups(.02)
		assert(s.lives==2 and s.reward_rng.state==state)
		assert(FileAccess.get_sha256(path)==before)
		print("REWARDS PASS ",scene," eligible ",s.reachable_crates.size(),"/",layout.size())
	print("SAVE PASS")
	quit()
