extends RefCounted

const Grid = preload("res://scripts/systems/arena_grid.gd")
const SLIDE_SPEED = 7.5
var session

static func cell(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x/Grid.STEP),roundi(p.z/Grid.STEP))

func occupied(p, except = null):
	for other in session.placed_bombs:
		if other == except:
			continue
		if cell(other.position)==cell(p) or cell(other.get_meta("destination",other.position))==cell(p):
			return true
	return false

func valid(bomb,axis):
	if not session.placed_bombs.has(bomb) or bomb.has_meta("destination"):
		return false
	if axis not in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		return false
	var next = bomb.position+axis*Grid.STEP
	return session.lanes.region.has_point(cell(next)) and not session.lanes.is_point_solid(cell(next)) and not occupied(next,bomb)

func start(bomb,axis,belt=false):
	if not valid(bomb,axis) or session.fire_touches_position(bomb.position):
		return false
	if not belt:
		if bomb.has_meta("redirected") or session.placed_bombs[bomb]<0.09:
			return false
		bomb.set_meta("redirected",true)
		session.presentation.cue("kick")
	bomb.set_meta("destination",bomb.position+axis*Grid.STEP)
	bomb.set_meta("heading",axis)
	bomb.set_meta("steps",1 if belt else 3)
	bomb.set_meta("speed",1.15 if belt else SLIDE_SPEED)
	return true

func advance(delta):
	for bomb in session.placed_bombs:
		if not bomb.has_meta("destination") or session.fire_touches_position(bomb.position):
			continue
		var goal = bomb.get_meta("destination")
		bomb.position = bomb.position.move_toward(goal,bomb.get_meta("speed")*minf(delta,session.placed_bombs[bomb]))
		if bomb.position == goal:
			bomb.remove_meta("destination")
			var left = bomb.get_meta("steps")-1
			var axis = bomb.get_meta("heading")
			if left>0 and valid(bomb,axis):
				bomb.set_meta("steps",left)
				bomb.set_meta("destination",goal+axis*Grid.STEP)
