extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var level = load("res://scenes/levels/cryogenic_vault_06.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	await process_frame
	var game = level.systems
	game.invulnerable_until = 0
	game.lives = 2
	game.place_bomb()
	assert(game.active_bombs == 1)
	for i in 5:
		game.explode(level.ash.position)
	game.trigger_bombs_in_fire()
	assert(game.pending_explosions.size()==1)
	game.explode(game.pending_explosions.pop_back())
	game.check_fire_damage()
	game.check_fire_damage()
	assert(game.lives==1 and game.damage_zones.size()>=18)
	game.invulnerable_until = 0
	game.check_fire_damage()
	assert(game.game_over and game.lives==0 and game.damage_zones.is_empty())
	print("PASS stability")
	level.free()
	level = load("res://scenes/levels/cryogenic_vault_06.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	game = level.systems
	game.blast_range = 4
	for stair in level.STEPS:
		var d = Vector2i(signi(stair.x),0) if absi(stair.x)==5 else Vector2i(0,signi(stair.y))
		for side in [1,-1]:
			var start = stair-2*d if side==1 else stair+d
			var end = start+d*3*side
			game.damage_zones.clear()
			game.explode(level.world(start))
			assert(game.fire_touches_position(level.world(end)),str(start,end))
			assert(not game.fire_touches_position(level.world(end+d*side)))
			game.damage_zones.clear()
			level.ash.position = level.world(start)
			game.place_bomb()
			var b = game.placed_bombs.keys()[0]
			assert(game.motion.start(b,Vector3(d.x,0,d.y)*side))
			for tick in 48:
				game.motion.advance(.016)
				assert(is_equal_approx(b.position.y,level.elevation(b.position)+.32))
			assert(level.cell(b.position)==end)
			game.queue_bomb_explosion(b)
	game.explode(level.world(Vector2i(0,5)))
	assert(not game.fire_touches_position(level.world(Vector2i(0,6))))
	game.damage_zones.clear()
	level.ash.position = level.world(Vector2i(0,5))
	game.place_bomb()
	var edge = game.placed_bombs.keys()[0]
	assert(not game.motion.start(edge,Vector3.BACK))
	game.queue_bomb_explosion(edge)
	for stair in level.STEPS:
		level.ash.position = level.world(stair)
		game.place_bomb()
		var bomb = game.placed_bombs.keys()[0]
		assert(bomb.position.is_equal_approx(level.world(stair)+Vector3.UP*.32))
		assert(bomb.get_node("FuseRing").basis.y.y<.99)
		game.queue_bomb_explosion(bomb)
	game.pending_explosions.clear()
	game.damage_zones.clear()
	game.explode(level.world(Vector2i(-2,-1)))
	assert(not game.fire_touches_position(level.world(Vector2i(-1,-1))))
	assert(not game.fire_touches_position(level.world(Vector2i(1,-1))))
	game.damage_zones.clear()
	game.max_bombs = 3
	for x in [-9,-8,-7]:
		level.ash.position = level.world(Vector2i(x,9))
		game.place_bomb()
	assert(game.placed_bombs.size()==3)
	game.queue_bomb_explosion(game.placed_bombs.keys()[0])
	level.ash.position = level.world(Vector2i(0,3))
	game._physics_process(.016)
	assert(game.placed_bombs.is_empty() and game.pending_explosions.is_empty())
	print("PASS stairs, wall and chain")
	quit()
