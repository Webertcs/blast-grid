extends RefCounted

static func install(level):
	var game = level.systems
	for bot in game.sentinels:
		bot.queue_free()
	game.sentinels.clear()
	game.wave = 2
	game.boss_spawned = true
	level.ash.position = level.world(Vector2i(9,-6))
	level.set_process(false)
	level.camera.size = 8.
	level.camera.position = level.world(Vector2i(9,-9))+Vector3(-.8,2.2,1)+level.camera.basis.z*30.
	game.tactical_hud.notice("GATE TEST   /   WALK NORTH AFTER GREEN",3.)
	level.get_tree().create_timer(3.,false).timeout.connect(func():
		if is_instance_valid(game):
			game.warden_down = true
	)
