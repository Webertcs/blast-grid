extends "res://tests/shock63.gd"

func run():
	if not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(ProjectSettings.globalize_path("res://.godot/qa/")):
		quit(2)
		return
	for lab in ["extraction_gate","vault_shockwave"]:
		change_scene_to_file("res://scenes/debug/"+lab+".tscn")
		await scene_changed
		var level = current_scene
		var g = level.systems
		var gate = g.gate
		var point = level.world(Vector2i(9,-9))
		if lab=="vault_shockwave":
			for bot in g.sentinels:
				bot.queue_free()
			g.sentinels.clear()
			g.wave = 2
			g.spawn_boss()
			var boss = g.boss
			boss.position = level.ash.position+Vector3.RIGHT*level.S+Vector3.UP
			boss.arm(boss.BEAM)
			var old = boss.position
			level.get_node("Repulsor").activate()
			assert(boss.position==old and boss.attack=="" and boss.armor==40)
			level.ash.position = point
			g.check_level_victory()
			assert(not g.crossing and not g.exit_unlocked)
			boss.queue_free()
			g.sentinels.clear()
			g.warden_down = true
			level.ash.position = point+Vector3.BACK*2.
			g.check_level_victory()
		else:
			await create_timer(.42).timeout
			assert(gate.phase==gate.Phase.LOCKED)
			await snap("locked")
			await create_timer(3.15).timeout
			assert(gate.phase==gate.Phase.UNLOCKING)
			await snap("unlock")
		await create_timer(1.35).timeout
		assert(gate.phase==gate.Phase.OPEN and not g.level_completed)
		await snap("open" if lab=="extraction_gate" else "combined")
		if lab=="extraction_gate":
			level.ash.touch_direction = Vector2.UP
			for i in 130:
				await physics_frame
				if g.crossing:
					break
			assert(g.crossing)
		else:
			level.ash.position = point+Vector3.BACK*.78
		g.check_level_victory()
		g.check_level_victory()
		assert(g.level_completed and gate.phase==gate.Phase.CROSSING)
		await create_timer(.47).timeout
		await snap("cross" if lab=="extraction_gate" else "walk")
		await create_timer(.93).timeout
		assert(g.find_children("*","Button",true,false).filter(func(b): return b.text=="REPLAY MISSION").size()==1)
		assert(not FileAccess.file_exists(Progress.SAVE_PATH))
		print("PASS ",lab)
	quit()
