extends "res://scripts/systems/bomb_system.gd"

var motion = preload("res://scripts/systems/bomb_motion.gd").new()
var lanes = AStarGrid2D.new()
var boss
var pending := 0
var called := false
var duel := false
const LIFE_CELLS = [Vector2i(-7,4),Vector2i(6,-2)]
var rifle_cell := Vector2i.MAX
var rifle_candidates := 0
var rifle
var vital_cell := Vector2i.MAX
var vital_spawned := false
var vital
const CORE_CHANCE = .005

func random_reward_allowed(at: Vector3) -> bool:
	var cell = reward_cell(at)
	return cell not in LIFE_CELLS

func plan_special_rewards(candidates: Array) -> void:
	# Two fixed and two shuffled chicken crates have already been reserved.
	rifle_candidates = candidates.size()
	if rifle_candidates==0:
		push_error("Reactor has no reachable ARC-X crate")
		return
	var index = reward_rng.randi_range(0,rifle_candidates-1)
	rifle_cell = reward_cell(candidates.pop_at(index))
	if OS.is_debug_build() and "--audit-arc-x" in OS.get_cmdline_user_args():
		print("ARC_X_DRAW ",get_parent().scene_file_path," ",rifle_candidates," ",rifle_cell)
	# The remaining 23 boxes retain the original independent 0.5% rolls.
	var force = OS.is_debug_build() and get_tree().get_meta("debug_force_vital_core",false)
	for at in candidates:
		if force or reward_rng.randf()<CORE_CHANCE:
			vital_cell = reward_cell(at)
			break

func robot_destroyed_by_fire(robot: CharacterBody3D) -> bool:
	# Route a lethal rifle hit through the standard score and victory handling.
	if robot==boss and robot.armor<=0:
		return true
	return super.robot_destroyed_by_fire(robot)

func _ready():
	duel = get_parent().duel
	if duel:
		max_bombs = 5
		blast_range = 6
	bomb_region = get_parent().REGION
	lanes.region = bomb_region
	lanes.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	lanes.update()
	motion.session = self
	reward_rng.randomize()
	super._ready()
	if presentation.clips.has("blast"):
		for spec in [["voltage",.69,1680,112,.71],["kick",.21,360,48,.33],["meltdown",1.6,60,970,.42]]:
			presentation.clips[spec[0]] = presentation.synth_effect(spec[1],spec[2],spec[3],spec[4])
		presentation.clips["LASER IMPACT"] = presentation.clips["boss_cannon"]
	if duel:
		spawn_boss()

func mission_intro():
	tactical_hud.notice("SECTOR 05   /   REACTOR CORE\nCLEAR HOSTILES   /   AVOID FLASHING TILES",2.6)

func spawn_sentinels():
	var level = get_parent()
	bomb_region = level.REGION
	if duel:
		return
	for cell in level.slots:
		var hunter = level.slots[cell]=="H"
		var enemy = preload("res://scripts/enemies/hunter.gd").new() if hunter else preload("res://scripts/enemies/sentinel.gd").new()
		if hunter:
			enemy.target = ash
		enemy.position = level.world(cell)+Vector3.UP*.55
		add_child(enemy)
		if hunter:
			enemy.grid.region = bomb_region
			enemy.grid.update()
			enemy.refresh_obstacles()
		sentinels.append(enemy)

func reveal_upgrade(at:Vector3,source_id:int):
	var level = get_parent()
	var cell = motion.cell(at)
	if cell in LIFE_CELLS or cell==rifle_cell:
		# The rifle may be next to a wall or at the edge of the arena.
		var neighbor = planting_cells[cell] if cell==rifle_cell else cell+Vector2i.RIGHT
		super.reveal_upgrade(level.world(neighbor),source_id)
		if cell in LIFE_CELLS:
			create_upgrade(at,source_id,2)
		elif rifle==null:
			rifle = preload("res://scripts/components/arc_x.gd").new()
			rifle.source_id = source_id
			add_child(rifle)
			rifle.global_position = Vector3(at.x,.5,at.z)
	else:
		super.reveal_upgrade(at,source_id)
		if cell==vital_cell and not vital_spawned:
			vital_spawned = true
			vital = preload("res://scripts/components/vital_core.gd").new()
			vital.source_id = source_id
			add_child(vital)
			vital.global_position = Vector3(at.x+.35,.5,at.z)
			pickups.back().position.x -= .35
	if level.charged.erase(cell):
		for offset in [Vector2i.ZERO,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var next = cell+offset
			if bomb_region.has_point(next) and next not in level.blocks:
				level.hazard(level.world(next),"arc",0.,0.)

func _physics_process(delta):
	if boss_spawned and not game_over:
		motion.advance(delta)
		if pending>0:
			reinforce()
	if not game_over and is_instance_valid(vital):
		vital.advance(delta)
	if not game_over and is_instance_valid(rifle):
		rifle.advance(delta)
	super._physics_process(delta)
	if not game_over:
		get_parent().advance_hazards(delta)

func check_level_victory():
	if game_over or not sentinels.is_empty():
		return
	if not boss_spawned:
		spawn_boss()
		return
	if pending>0:
		return
	if not exit_unlocked:
		exit_unlocked = true
		clear_sentinel_weapon()
		set_exit_color(Color("#21D98A"))
		tactical_hud.notice("SECTOR CLEAR   /   EXTRACTION OPEN",3.)
	var edge = get_parent().EDGE
	if absf(ash.position.x-edge)<.65 and absf(ash.position.z+edge)<.65:
		finish_level()

func calculate_final_score() -> void:
	stars = stats.finish(mission_time,lives,420,SCORE_VICTORY,SCORE_LIFE)
	add_score(stats.bonus)

func bomb_reserved(center:Vector3) -> bool:
	return motion.occupied(center)

func burn_crate(crate,source):
	if crate.is_queued_for_deletion():
		return
	spawn_upgrade(crate.position,source)
	crate.queue_free()
	presentation.crate_burst(crate.position)
	if not presentation.low_fx:
		preload("res://scripts/components/cargo_fx.gd").sparks(self,crate.position)
	stats.crates += 1
	add_score(SCORE_CRATE)
	tactical_hud.points(crate.position,"",SCORE_CRATE)
	Grid.refresh(lanes,get_tree())
	for robot in sentinels:
		if robot.has_method("refresh_obstacles"):
			robot.refresh_obstacles()

func available(center,minimum):
	Grid.refresh(lanes,get_tree())
	var result = []
	var start = motion.cell(ash.position)
	for x in range(-8,9):
		for z in range(-8,9):
			var cell = Vector2i(x,z)
			var p = get_parent().world(cell)+Vector3.UP*.55
			if lanes.is_point_solid(cell) or ash.position.distance_to(p)<minimum or motion.occupied(p) or fire_touches_position(p):
				continue
			if sentinels.any(func(r):return r.position.distance_to(p)<1.45):
				continue
			result.append(p)
	result.sort_custom(func(a,b):return center.distance_squared_to(a)<center.distance_squared_to(b))
	return result.filter(func(p):return not lanes.get_id_path(start,motion.cell(p)).is_empty())

func spawn_boss():
	var candidates = available(ash.position+Vector3(5,0,-4),4.)
	if candidates.is_empty():
		return
	boss_spawned = true
	clear_sentinel_weapon()
	boss = preload("res://scripts/enemies/hexapod.gd").new()
	boss.target = ash
	boss.position = candidates[0]
	add_child(boss)
	sentinels.append(boss)
	update_upgrade_hud()
	presentation.cue("boss_arrival")
	presentation.start_boss_music()
	tactical_hud.notice("HEXAPOD   /   REACTOR GUARDIAN",2.)

func reinforce():
	for p in available(ash.position,4.5):
		if pending<=0:
			break
		if sentinels.any(func(r):return r.position.distance_to(p)<2.3):
			continue
		var drone = preload("res://scripts/enemies/reactor_drone.gd").new()
		drone.target = ash
		drone.position = p
		add_child(drone)
		drone.grid.region = bomb_region
		drone.grid.update()
		drone.refresh_obstacles()
		sentinels.append(drone)
		pending -= 1
	update_upgrade_hud()
