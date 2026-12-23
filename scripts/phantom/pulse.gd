extends "res://scripts/systems/repulsor.gd"
func activate():
	if game.game_over or get_tree().paused or game.gameplay_clock<ready_at:
		return
	ready_at = game.gameplay_clock+COOLDOWN
	for unit in game.enemies:
		if ash.position.distance_to(unit.position)<=level.S*2.5 and game.clear_ray(ash.position,unit.position):
			unit.interrupt()
	flash()
