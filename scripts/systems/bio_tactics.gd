extends "res://scripts/systems/bomb_tactics.gd"

var reinforcement := false
var role
var review := 0.
var step := Vector3.INF
var version := -1
var memory := Vector3.INF
var expires := 0.

func _init(code):
	super(code)
	role = code
	profile[0] += .08
	profile[1] *= .84
	profile[2] *= .86
	profile[5] *= .85

func tick(bot,delta) -> bool:
	if super.tick(bot,delta):
		return true
	var game = bot.get_parent()
	review -= delta
	if review<=0 or version!=game.revision:
		version = game.revision
		review = randf_range(.21,.36)
		step = Vector3.INF
		var here = game.motion.cell(bot.position)
		if not Grid.REGION.has_point(here):
			return false
		var goal = here
		var team = bot.get_instance_id()%3
		var now = game.gameplay_clock
		var gap = game.flat(bot.position,game.ash.position)
		if reinforcement:
			bot.chasing = true
			memory = game.ash.position
			expires = now+1.
		elif gap<7.8:
			var ray = PhysicsRayQueryParameters3D.create(bot.position,game.ash.position+Vector3.UP*.55,1,[game.ash.get_rid()])
			if game.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				memory = game.ash.position
				expires = now+2.8
				game.last_contact[team] = [memory,now]
		if game.unsafe(bot.position):
			for offset in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.UP]:
				var cell = here+offset
				var p = Vector3(cell.x*Grid.STEP,.55,cell.y*Grid.STEP)
				if Grid.REGION.has_point(cell) and not game.lanes.is_point_solid(cell) and not game.unsafe(p):
					goal = cell
					break
		elif role in ["K","H"]:
			var report = game.last_contact.get(team,[Vector3.ZERO,-20.])
			if expires<now and now-report[1]<1.6 and game.flat(bot.position,report[0])<9:
				memory = report[0]
				expires = now+1.
			if expires>now:
				goal = game.motion.cell(memory)
				if gap>3.4 and role=="K":
					var flank = goal+([Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP][team])
					if Grid.REGION.has_point(flank) and not game.lanes.is_point_solid(flank):
						goal = flank
			else:
				bot.chasing = false
				bot.waypoint = Vector3.INF
				bot.patrol(delta,profile[8]*.7)
				return true
		if goal!=here and Grid.REGION.has_point(goal):
			var route = game.lanes.get_id_path(here,goal,true)
			if route.size()>1:
				var next = route[1]
				step = Vector3(next.x*Grid.STEP,.55,next.y*Grid.STEP)
				if game.unsafe(step):
					step = Vector3.INF
	if step==Vector3.INF:
		if role in ["K","H"] and expires<game.gameplay_clock:
			bot.patrol(delta,profile[8]*.7)
			return true
		return false
	var d = step-bot.position
	if d.length()<.06:
		step = Vector3.INF
		return false
	bot.direction = d.normalized()
	bot.velocity = bot.direction*minf(profile[8],d.length()/delta)
	if not bot.yield_to_robot(delta):
		bot.move_and_slide()
		bot.face_patrol(delta)
		if bot.track_progress(delta,bot.direction):
			step = Vector3.INF
	return true
