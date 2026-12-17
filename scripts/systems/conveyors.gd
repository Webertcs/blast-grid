extends RefCounted

static func advance(game,delta):
	var belts = game.get_parent().belts
	for actor in [game.ash]+game.sentinels:
		var axis = belts.get(game.motion.cell(actor.position),Vector3.ZERO)
		if axis != Vector3.ZERO and not actor.is_in_group("juggernaut"):
			actor.move_and_collide(axis*delta*(0.86 if actor==game.ash else 0.38))
	for bomb in game.placed_bombs:
		var tile = game.motion.cell(bomb.position)
		if belts.has(tile) and not bomb.has_meta("warning"):
			game.motion.start(bomb,belts[tile],true)
