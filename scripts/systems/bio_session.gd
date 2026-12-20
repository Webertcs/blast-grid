extends "res://scripts/systems/cargo_session.gd"

const Predator = preload("res://scripts/enemies/gridstalker.gd")
var boss
var grace := 0.
var last_contact := {}
var revision := 0

# Keep Cargo's delayed deployment, retry and extraction interlock.
class NightmarePack extends "res://scripts/systems/stalker_pack.gd":
	func free_space(game,p):
		if not super.free_space(game,p) or game.unsafe(p):
			return false
		if game.motion.cell(p)==Vector2i(7,-7):
			return false
		for pool in game.get_parent().pools:
			if game.flat(p,pool.at)<1.85:
				return false
		for gate in game.get_parent().gates:
			if game.flat(p,gate.body.position)<1.3:
				return false
		if is_instance_valid(game.boss) and game.boss.landing.distance_to(p)<1.6:
			return false
		return not game.lanes.get_id_path(game.motion.cell(p),game.motion.cell(game.ash.position)).is_empty()

func deploy(code,at):
	var bot = super.deploy(code,at)
	if boss_spawned and code=="K":
		bot.tactics.reinforcement = true
	return bot

func receive_damage(fire:bool=false) -> void:
	var before = lives
	super.receive_damage(fire)
	if lives<before:
		grace = gameplay_clock+1.5

func _ready():
	pack = NightmarePack.new()
	tactics_script = preload("res://scripts/systems/bio_tactics.gd")
	super._ready()
	presentation.bio_mix = preload("res://scripts/components/bio_audio.gd").new()
	presentation.bio_mix.setup(presentation)

func calculate_final_score() -> void:
	# Seven minutes is a scoring target, never a forced timeout.
	stars = stats.finish(mission_time,lives,420,SCORE_VICTORY,SCORE_LIFE)
	add_score(stats.bonus)

func mission_intro():
	tactical_hud.notice("04   /   BIOGENESIS\nAVOID CONTAMINATION   •   WATCH THE GATES\nHUNT GRIDSTALKER AND EXTRACT",3.5)

func spawn_boss():
	var at = Vector3.INF
	var best = 0.
	for x in [-1,1]:
		for z in [-1,1]:
			var p = Vector3(x*Grid.EDGE,.55,z*Grid.EDGE)
			if ash.position.distance_to(p)>best and not bomb_reserved(p) and not fire_touches_position(p):
				at = p
				best = ash.position.distance_to(p)
	if at==Vector3.INF:
		return
	clear_sentinel_weapon()
	boss_spawned = true
	boss = Predator.new()
	boss.target = ash
	boss.position = at
	add_child(boss)
	sentinels.append(boss)
	update_upgrade_hud()
	preload("res://scripts/ui/cargo_alert.gd").new().show_entry(self,true)
	presentation.cue("boss_arrival")
	presentation.start_boss_music()

func reveal_upgrade(at:Vector3,source_id:int) -> void:
	for pod in get_tree().get_nodes_in_group("rupture"):
		if pod.position.is_equal_approx(at):
			presentation.cue("rupture")
			preload("res://scripts/components/cargo_fx.gd").sparks(self,at)
			break
	if presentation.bio_mix.metal_cd<=0:
		presentation.cue("metal")
		presentation.bio_mix.metal_cd = .26
	super.reveal_upgrade(at,source_id)

func refresh_obstacles():
	super.refresh_obstacles()
	revision += 1

func bomb_reserved(center:Vector3) -> bool:
	return (is_instance_valid(boss) and boss.mode=="air" and flat(center,boss.landing)<1.) or super.bomb_reserved(center)

func occupied(door):
	var p = door.body.position
	if bomb_reserved(p) or fire_touches_position(p):
		return true
	for unit in [ash]+sentinels+placed_bombs.keys():
		var d = unit.position-p
		if absf(d.x)<1.36 and absf(d.z)<1.36:
			return true
	return is_instance_valid(boss) and boss.landing.distance_to(p)<1.6

func switch_gate(door,closed):
	if closed and occupied(door):
		return false
	door.closed = closed
	door.warning = false
	door.timer = 3.6 if closed else 10.
	door.body.collision_layer = 1 if closed else 0
	door.body.get_child(0).visible = closed
	if closed:
		get_parent().blocks.append(door.cell)
	else:
		get_parent().blocks.erase(door.cell)
	refresh_obstacles()
	for unit in sentinels:
		if unit.has_method("refresh_obstacles"):
			unit.refresh_obstacles()
		if unit.tactics:
			unit.tactics.path.clear()
	presentation.cue("seal")
	return true

func unsafe(p):
	for pool in get_parent().pools:
		if pool.phase and flat(p,pool.at)<1.52:
			return true
	for door in get_parent().gates:
		if door.warning and flat(p,door.body.position)<1.25:
			return true
	return false

static func flat(p,q):
	return Vector2(p.x-q.x,p.z-q.z).length()

func containment(delta):
	for door in get_parent().gates:
		door.timer -= delta
		if not door.closed and door.timer<1.6 and not door.warning:
			door.warning = true
			presentation.cue("gate")
		if door.timer<=0:
			switch_gate(door,not door.closed)
		door.lamp.albedo_color = Color.TOMATO if door.closed else (Color.ORANGE if door.warning else Color.SEA_GREEN)
		door.lamp.emission = door.lamp.albedo_color
		door.lamp.emission_energy_multiplier = 1.+sin(gameplay_clock*17.) if door.warning else .5
	for i in get_parent().pools.size():
		var pool = get_parent().pools[i]
		var t = fposmod(gameplay_clock-i*5.,15.)
		var phase = 2 if t>=12.8 else (1 if t>=11.1 else 0)
		if pool.phase!=phase:
			pool.phase = phase
			pool.hit.clear()
			if phase==1:
				presentation.cue("toxin")
		pool.surface.set_shader_parameter("phase",float(phase))
		if pool.has("glow"):
			pool.glow.light_energy = [.0,.47+.3*sin(t*14),1.55][phase]
		if phase==2:
			for unit in [ash]+sentinels:
				if flat(unit.position,pool.at)>1.31 or pool.hit.has(unit):
					continue
				pool.hit[unit] = true
				if unit==ash:
					receive_damage()
					if game_over:
						return
				elif unit!=boss:
					friendly_fire(unit,-clock_msec())

func _physics_process(delta):
	if level_completed or game_over:
		return
	presentation.bio_mix.tick(self,delta)
	containment(delta)
	if not game_over:
		super._physics_process(delta)

func finish_game() -> void:
	if is_instance_valid(boss):
		boss.clear_attack()
	super.finish_game()
