extends SceneTree

const Progress = preload("res://scripts/components/game_progress.gd")
const Grid = preload("res://scripts/systems/arena_grid.gd")

func _initialize():
	run.call_deferred()

func run():
	if not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(ProjectSettings.globalize_path("res://.godot/qa/").replace("\\","/")):
		quit(2)
		return
	var kicks = 0
	var dodges = 0
	for n in 9:
		seed(42+n)
		change_scene_to_file(Progress.CARGO)
		await scene_changed
		var g = current_scene.systems
		for r in g.sentinels:
			r.queue_free()
		g.sentinels.clear()
		g.check_level_victory()
		var j = g.sentinels[0]
		# Fixed opening positions only. From here on use the touch controls.
		j.position = Vector3(-6*Grid.STEP,.55,-Grid.EDGE)
		g.ash.position = Vector3((4 if n==0 else -3)*Grid.STEP,0,-Grid.EDGE)
		var planted = false
		var lives = g.lives
		for frame in (350 if n==0 else 245):
			await physics_frame
			if n==0:
				if j.rifle.phase=="warning" and j.rifle.kind=="HELLFIRE":
					g.ash.touch_direction = Vector2.DOWN
				if g.ash.position.z>-Grid.EDGE+1.25:
					g.ash.touch_direction = Vector2.ZERO
			elif not planted and absf(j.position.x-g.ash.position.x)<2.25:
				g.bomb_requested = true
				planted = true
			elif planted:
				g.ash.touch_direction = Vector2.RIGHT
		if n==0 and g.combat_counts.get("HELLFIRE",0)==1 and g.lives==lives and g.ash.position.z>-Grid.EDGE+1.:
			dodges += 1
		kicks += g.combat_counts.get("kick",0)
		print("FIELD ",n," ",g.combat_counts," lives ",g.lives)
	print("FIELD COMPLETE kicks ",kicks," dodges ",dodges)
	quit(0 if kicks>0 and dodges==1 else 1)
