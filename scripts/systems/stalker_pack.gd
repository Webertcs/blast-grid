extends RefCounted

const Grid = preload("res://scripts/systems/arena_grid.gd")
const DELAY = 1.65
var called := false
var pending := 0
var wait := 0.0
var markers := []
var spawned := 0

func summon(game,count):
	if called:
		return
	called = true
	pending = clampi(count,2,3)
	game.tactical_hud.notice("WARNING \u2014 REINFORCEMENTS INCOMING",2.0)
	game.presentation.cue("pack")
	reserve(game)

func free_space(game,p):
	var cell = game.motion.cell(p)
	if not Grid.REGION.has_point(cell) or game.lanes.is_point_solid(cell) or cell in game.get_parent().belts:
		return false
	if game.ash.position.distance_to(p)<6.5 or game.bomb_reserved(p) or game.fire_touches_position(p):
		return false
	for bomb in game.placed_bombs:
		if bomb.position.distance_to(p)<1.6 or game.threatened(bomb,p):
			return false
	for bot in game.sentinels:
		if bot.position.distance_to(p)<2.4:
			return false
		if bot.is_in_group("juggernaut") and bot.rifle.in_warning(p):
			return false
	return true

func reserve(game):
	wait = DELAY
	for z in range(-7,8,2):
		for x in range(-7,8,2):
			if markers.size()>=pending:
				return
			var p = Vector3(x*Grid.STEP,.55,z*Grid.STEP)
			if not free_space(game,p) or markers.any(func(m):return m.position.distance_to(p)<7.0):
				continue
			var signal_mesh = MeshInstance3D.new()
			var ring = TorusMesh.new()
			ring.outer_radius = .69
			ring.inner_radius = .59
			ring.rings = 24
			ring.ring_segments = 6
			ring.material = game.presentation.fx_material(Color("#FFA633"))
			signal_mesh.mesh = ring
			signal_mesh.position = p-Vector3.UP*.44
			game.add_child(signal_mesh)
			markers.append(signal_mesh)

func tick(game,delta):
	if pending<=0:
		return
	wait -= delta
	for m in markers:
		m.scale = Vector3.ONE*(.83+.16*sin(wait*15))
	if wait>0:
		return
	for m in markers:
		var p = m.position+Vector3.UP*.44
		m.queue_free()
		if not free_space(game,p):
			continue
		var bot = game.deploy("K",p)
		bot.visual_model.position.y = 1.8
		bot.create_tween().tween_property(bot.visual_model,"position:y",0.,.32)
		bot.marker.highlight(Color.ORANGE,.7,2)
		spawned += 1
		pending -= 1
	markers.clear()
	game.update_upgrade_hud()
	if pending>0:
		reserve(game)
