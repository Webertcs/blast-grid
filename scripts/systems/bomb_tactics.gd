extends RefCounted

const Grid = preload("res://scripts/systems/arena_grid.gd")
# detection, reaction min/max, kick, metres, scan interval, mistake, escape cooldown, speed
const PROFILES = {
	"S":[0.30,0.8,1.2,0.0,3.6,0.32,0.26,2.5,2.0],
	"H":[0.55,0.5,0.9,0.0,5.0,0.24,0.17,2.0,3.0],
	"T":[0.40,0.7,1.1,0.25,4.2,0.29,0.22,2.4,1.3],
	"K":[0.65,0.35,0.7,0.35,5.6,0.2,0.13,1.8,3.1],
	"J":[0.72,0.22,0.4,0.58,4.8,0.14,0.2,2.6,1.55]
}
var profile
var heavy := false
var attempted := {}
var scan := 0.0
var seen := {}
var next_escape := 0.0
var next_kick := 0.0
var kicking
var axis := Vector3.ZERO
var launch := 0.0
var path := []
var shelter_until := 0.0

func _init(code):
	heavy = code=="J"
	profile = PROFILES[code].duplicate()
	scan = randf()*profile[5]

# A short sensor-only pass at the end of recovery cannot move the boss.
func observe(bot,delta):
	scan -= delta
	if scan>0:
		return
	scan = profile[5]
	var game = bot.get_parent()
	for b in game.placed_bombs:
		if not seen.has(b) and bot.position.distance_to(b.position)<=profile[4]:
			seen[b] = game.gameplay_clock+randf_range(profile[1],profile[2]) if randf()<profile[0] else INF

func tick(bot,delta) -> bool:
	var game = bot.get_parent()
	var now = game.gameplay_clock
	if is_instance_valid(kicking):
		return approach(bot,game,delta)
	scan -= delta
	if scan<=0:
		scan = profile[5]
		for b in seen.keys():
			if not game.placed_bombs.has(b):
				seen.erase(b)
				attempted.erase(b)
		if seen.is_empty():
			path.clear()
			shelter_until = 0
		for b in game.placed_bombs:
			if bot.position.distance_to(b.position)>profile[4]:
				continue
			if not seen.has(b):
				seen[b] = now+randf_range(profile[1],profile[2]) if randf()<profile[0] else INF
			if now<seen[b]:
				continue
			if game.get_parent().kicks and now>=next_kick and profile[3]>0 and try_kick(bot,game,b):
				return true
			if heavy and bot.can_pulse(b):
				bot.begin("MAGNETIC PULSE")
				return true
			if game.get_parent().evasion and (now>=next_escape or not path.is_empty()) and game.threatened(b,bot.position):
				if path.is_empty():
					next_escape = now+profile[7]
					if randf()<profile[6]:
						continue
				path = escape_route(bot,game)
				shelter_until = now+minf(0.85,game.placed_bombs[b]+0.2)
				break
	if path.is_empty():
		return now<shelter_until
	var offset = path[0]-bot.position
	if offset.length()<0.06:
		path.pop_front()
		return true
	bot.direction = offset.normalized()
	bot.velocity = bot.direction*minf(profile[8],offset.length()/delta)
	bot.move_and_slide()
	bot.face_patrol(delta)
	if bot.track_progress(delta,bot.direction):
		path.clear()
		shelter_until = 0
	return true

func escape_route(bot,game) -> Array:
	var start = game.motion.cell(bot.position)
	var frontier = [start]
	var routes = {start:[]}
	for tile in frontier:
		if routes[tile].size()>=3:
			continue
		for step in [Vector2i.LEFT,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN]:
			var next = tile+step
			if routes.has(next) or not Grid.REGION.has_point(next) or game.lanes.is_point_solid(next):
				continue
			var point = Vector3(next.x*Grid.STEP,bot.position.y,next.y*Grid.STEP)
			if game.fire_touches_position(point):
				continue
			routes[next] = routes[tile]+[point]
			var safe = true
			for b in seen:
				if seen[b]<=game.gameplay_clock and bot.position.distance_to(b.position)<=profile[4] and game.threatened(b,point):
					safe = false
			if safe:
				return routes[next]
			frontier.append(next)
	return []

func try_kick(bot,game,b) -> bool:
	if b.has_meta("warning") or b.has_meta("redirected") or game.placed_bombs[b]<0.56:
		return false
	var gap = b.position-bot.position
	gap.y = 0
	if gap.length()>(1.94 if heavy else 1.68) or gap.length()<0.25 or minf(absf(gap.x),absf(gap.z))>(0.5 if heavy else 0.4):
		return false
	axis = Vector3(signf(gap.x),0,0) if absf(gap.x)>absf(gap.z) else Vector3(0,0,signf(gap.z))
	if not game.motion.valid(b,axis) or bot.test_move(bot.global_transform,axis*maxf(0,gap.length()-0.55)):
		return false
	if heavy:
		if b in attempted or game.placed_bombs[b]<.67 or game.fire_touches_position(b.position):
			return false
		attempted[b] = true
		game.record("kick_opportunity")
		if randf()>=[.58,.7,.78][bot.stage()-1]:
			return false
		game.presentation.cue("kick_ready")
		bot.display("BOMB KICK")
		game.record("kick_warning")
	next_kick = game.gameplay_clock+4
	if not heavy and randf()>=profile[3]:
		return false
	kicking = b
	launch = game.gameplay_clock+(.5 if heavy else .42)
	b.set_meta("warning",true)
	bot.marker.highlight(Color.ORANGE,0.45,3)
	preload("res://scripts/components/cargo_fx.gd").telegraph(b,axis)
	path.clear()
	return true

func approach(bot,game,delta):
	var gap = kicking.position-bot.position
	gap.y = 0
	bot.direction = axis
	bot.face_patrol(delta)
	if gap.length()>0.55:
		bot.move_and_collide(gap.limit_length(delta*2.9))
	if game.gameplay_clock>=launch:
		if gap.length()<0.83:
			if game.motion.start(kicking,axis):
				if heavy:
					game.record("kick")
					bot.kick_followthrough = .19
					bot.waypoint = Vector3.INF
				preload("res://scripts/components/cargo_fx.gd").kick(bot,kicking,axis)
		cancel()
		if heavy:
			bot.display("")
			bot.cooldown = maxf(bot.cooldown,.55)
	return true

func cancel():
	if is_instance_valid(kicking):
		kicking.remove_meta("warning")
		kicking.get_node("KickWarning").queue_free()
	kicking = null
