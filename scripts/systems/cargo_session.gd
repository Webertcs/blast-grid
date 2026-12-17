extends "res://scripts/systems/bomb_system.gd"

const TYPES = {
	"S":preload("res://scripts/enemies/sentinel.gd"),
	"H":preload("res://scripts/enemies/hunter.gd"),
	"T":preload("res://scripts/enemies/titan.gd"),
	"K":preload("res://scripts/enemies/stalker.gd"),
	"J":preload("res://scripts/enemies/juggernaut.gd")
}
var motion = preload("res://scripts/systems/bomb_motion.gd").new()
var tactics_script = preload("res://scripts/systems/bomb_tactics.gd")
var lanes := AStarGrid2D.new()
var danger := {}
var hint := false
@export_range(2,3) var reinforcement_count := 2
var pack = preload("res://scripts/systems/stalker_pack.gd").new()
var ally_hits := {}
var combat_counts := {}

func record(action):
	combat_counts[action] = combat_counts.get(action,0)+1

func check_level_victory():
	if pack.pending>0:
		return
	super.check_level_victory()

func friendly_fire(robot,source):
	if not robot.is_in_group("juggernaut"):
		if not ally_hits.has(robot):
			ally_hits[robot] = []
		ally_hits[robot].append(source)

func robot_destroyed_by_fire(robot: CharacterBody3D) -> bool:
	if ally_hits.has(robot):
		var sources = ally_hits[robot]
		ally_hits.erase(robot)
		for source in sources:
			if not robot.has_method("receive_blast") or robot.receive_blast(source):
				return true
	return super.robot_destroyed_by_fire(robot)

func burn_crate(crate,source):
	if not is_instance_valid(crate) or crate.is_queued_for_deletion():
		return
	spawn_upgrade(crate.position,source)
	crate.queue_free()
	presentation.crate_burst(crate.position)
	stats.crates += 1
	add_score(SCORE_CRATE)
	tactical_hud.points(crate.position,"",SCORE_CRATE)
	refresh_obstacles()
	for r in sentinels:
		if r.has_method("refresh_obstacles"):
			r.refresh_obstacles()

func _ready():
	lanes.region = Grid.REGION
	lanes.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	lanes.update()
	refresh_obstacles()
	motion.session = self
	super._ready()
	if presentation.clips.has("kick"):
		for spec in [["pack",1.1,220,840,.09],["ignition",1.25,77,640,.15],["plasma",.23,920,81,.24],["kick_ready",.33,280,580,.07],["vent",.54,180,55,.42]]:
			presentation.clips[spec[0]] = presentation.synth_effect(spec[1],spec[2],spec[3],spec[4])
		presentation.clips["hellfire"] = presentation.synth_inferno()

func refresh_obstacles():
	Grid.refresh(lanes,get_tree())
	danger.clear()

func mission_intro():
	tactical_hud.notice("SECTOR 03   /   CARGO BAY\nELIMINATE ALL HOSTILES\nDEFEAT JUGGERNAUT X-02\nREACH EXTRACTION",3.5)

func deploy(code, at):
	var robot = TYPES[code].new()
	if code in ["H","K","J"]:
		robot.target = ash
	robot.tactics = tactics_script.new(code)
	robot.position = at
	add_child(robot)
	sentinels.append(robot)
	return robot

func spawn_sentinels():
	var remaining = get_parent().counts.duplicate()
	for cell in get_parent().slots:
		var code = get_parent().slots[cell]
		if remaining.get(code,0)>0:
			deploy(code,Vector3(cell.x*Grid.STEP,0.55,cell.y*Grid.STEP))
			remaining[code] -= 1

	# Fill extra configured units from vacant, distant lanes.
	for code in remaining:
		if remaining[code]<=0:
			continue
		for y in range(-7,8):
			for x in range(-7,8):
				var cell = Vector2i(x,y)
				if remaining[code]<=0 or lanes.is_point_solid(cell) or cell in get_parent().slots:
					continue
				var at = Vector3(x*Grid.STEP,0.55,y*Grid.STEP)
				if at.distance_to(ash.position)<7 or cell==Vector2i(7,-7):
					continue
				if sentinels.any(func(r):return r.position.distance_to(at)<2.0):
					continue
				deploy(code,at)
				remaining[code] -= 1

func spawn_boss():
	boss_spawned = true
	clear_sentinel_weapon()
	var at := Vector3.ZERO
	var best := -1.0
	for x in [-1,1]:
		for z in [-1,1]:
			var p = Vector3(x*Grid.EDGE,0.55,z*Grid.EDGE)
			if ash.position.distance_to(p)>best and not bomb_reserved(p) and not fire_touches_position(p):
				best = ash.position.distance_to(p)
				at = p
	if best < 0:
		boss_spawned = false
		return
	deploy("J",at)
	update_upgrade_hud()
	preload("res://scripts/ui/cargo_alert.gd").new().show_entry(self)
	presentation.cue("boss_arrival")
	presentation.start_boss_music()

func bomb_reserved(center: Vector3) -> bool:
	return motion.occupied(center)

func explode(center: Vector3):
	super.explode(center)
	refresh_obstacles()

func _physics_process(delta):
	pack.tick(self,delta)
	if not hint and gameplay_clock>4 and not boss_spawned:
		hint = true
		tactical_hud.notice("WATCH FOR KICKS\nTITANS AND STALKERS CAN REDIRECT BOMBS",3.0)
	if get_parent().conveyors:
		preload("res://scripts/systems/conveyors.gd").advance(self,delta)
	motion.advance(delta)
	super._physics_process(delta)

func queue_bomb_explosion(bomb: MeshInstance3D):
	danger.erase(bomb)
	super.queue_bomb_explosion(bomb)

# Same box sweep and flame width as explode. Cache only while the origin is stationary.
func threatened(bomb, p: Vector3) -> bool:
	var origin = bomb.position
	if not danger.has(bomb) or danger[bomb][0]!=origin or danger[bomb][1]!=blast_range:
		var rays = {}
		for axis in [Vector3.LEFT,Vector3.RIGHT,Vector3.BACK,Vector3.FORWARD]:
			rays[axis] = find_blast_obstacle(origin,axis,Grid.reach(blast_range)).reach
		danger[bomb] = [origin,blast_range,rays]
	var d = p-origin
	d.y = 0
	if maxf(absf(d.x),absf(d.z))<=FLAME_WIDTH/2:
		return true
	for axis in danger[bomb][2]:
		if absf(d.cross(axis).y)<=FLAME_WIDTH/2 and d.dot(axis)>=0 and d.dot(axis)<=danger[bomb][2][axis]:
			return true
	return false
