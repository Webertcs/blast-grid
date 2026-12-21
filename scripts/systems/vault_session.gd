extends "res://scripts/systems/bomb_system.gd"

const Cold = preload("res://scripts/environment/vault_fx.gd")
var gate = preload("res://scripts/environment/armored_gate.gd").new()
var crossing := false
var motion = VaultMotion.new()

class VaultMotion extends "res://scripts/systems/bomb_motion.gd":
	func valid(bomb,axis):
		if not session.placed_bombs.has(bomb) or bomb.has_meta("destination"):
			return false
		var start = cell(bomb.position)
		var finish = cell(bomb.position+axis*Grid.STEP)
		var level = session.vault
		return finish-start in level.CARDINALS and level.traversable(start,finish) and not occupied(level.world(finish),bomb)

	func advance(delta):
		for bomb in session.placed_bombs:
			if not bomb.has_meta("destination") or session.fire_touches_position(bomb.position):
				continue
			var dest = bomb.get_meta("destination")
			dest.y = bomb.position.y
			bomb.position = bomb.position.move_toward(dest,bomb.get_meta("speed")*minf(delta,session.placed_bombs[bomb]))
			var arrived = bomb.position == dest
			bomb.position.y = session.vault.elevation(bomb.position)+.32
			bomb.get_node("FuseRing").basis = session.vault.slope_basis(bomb.position)
			if arrived:
				bomb.remove_meta("destination")
				var axis = bomb.get_meta("heading")
				var left = bomb.get_meta("steps")-1
				if left>0 and valid(bomb,axis):
					bomb.set_meta("steps",left)
					bomb.set_meta("destination",bomb.position+axis*Grid.STEP)

func install_bomb_visual(bomb:MeshInstance3D) -> bool:
	if not super.install_bomb_visual(bomb):
		return false
	# The shared visual uses global floor zero. Keep a local offset on ramps.
	bomb.get_child(0).position.y += bomb.position.y-.32
	return true

func place_bomb() -> void:
	super.place_bomb()
	for bomb in placed_bombs:
		bomb.get_node("FuseRing").basis = vault.slope_basis(bomb.position)

func bomb_reserved(center:Vector3) -> bool:
	return motion.occupied(center)

var ice_velocity := Vector3.ZERO
var chill := 0.
var vents := []
var rifle
var rifle_cell := Vector2i.MAX
var ammo_cells := []
var cartridges := []
var reserved := 0
var vital_cell := Vector2i.MAX
var vital
var vault
var boss
var audio = preload("res://scripts/environment/reactor_audio.gd").new()
var drone_slot := 1.5
var warden_down := false
var wave := 1
var next_wave_at := -1.
var guards = [Vector2i(-8,-5),Vector2i(-2,-6),Vector2i(7,5),Vector2i(4,-3),Vector2i(-3,2),Vector2i(1,4)]

func _ready():
	vault = get_parent()
	motion.session = self
	bomb_region = vault.REGION
	vault.route_to(vault.cell(ash.position))
	super._ready()
	add_child(audio)
	audio.setup(presentation)
	add_child(gate)
	gate.setup(self,vault.world(Vector2i(9,-9)))
	ash.terrain_motion = terrain_motion
	for c in [Vector2i(-6,4),Vector2i(0,3),Vector2i(7,-3),Vector2i(-2,-8),Vector2i(2,-1)]:
		var p = vault.world(c)
		vault.visual(vault,p+Vector3.UP*.022,Vector3(1.1,.042,1.1),vault.dark_mat)
		if not vault.reduced:
			Cold.condensation(self,p)
		for i in 7:
			vault.visual(vault,p+Vector3((i-3)*.14,.049,0),Vector3(.06,.043,1.),vault.steel_mat)
		vents.append({"at":p,"left":2.5+vents.size()*1.45,"warning":null,"live":false})

func mission_intro():
	tactical_hud.notice("SECTOR 06   /   CRYOGENIC VAULT",2.5)
	if not vault.has_meta("lab"):
		create_tween().tween_interval(2.7).finished.connect(announce_repulsor)

func announce_repulsor():
	if not game_over and not crossing:
		tactical_hud.notice("NEW ABILITY UNLOCKED   /   REPULSOR   [R]",3.)

func spawn_sentinels():
	for c in guards:
		var guard = preload("res://scripts/enemies/vault_guard.gd").new()
		guard.position = vault.world(c)+Vector3.UP*.43
		add_child(guard)
		sentinels.append(guard)

	for c in [Vector2i(-6,1),Vector2i(2,-4),Vector2i(8,6),Vector2i(-6,-8)]:
		drone(c)

func safe_cell(preferred,reserved_cells=[]):
	vault.route_to(vault.cell(ash.position))
	for c in [preferred]+vault.routes.keys():
		if not vault.routes.has(c):
			continue
		var p = vault.world(c)
		if p.y not in [0.,vault.H] or p.distance_to(ash.position)<5. or fire_touches_position(p):
			continue
		if reserved_cells.any(func(slot): return vault.world(slot).distance_to(p)<3.2):
			continue
		if sentinels.any(func(bot): return bot.position.distance_to(p)<3.2):
			continue
		if placed_bombs.keys().any(func(b): return b.position.distance_to(p)<Grid.reach(blast_range)+1.):
			continue
		if vents.any(func(vent): return vent.at.distance_to(p)<1.4):
			continue
		return c
	return Vector2i.MAX

func second_wave():
	var slots = [Vector2i(-8,-5),Vector2i(7,5),Vector2i(4,-3),Vector2i(-3,2),Vector2i(1,4),Vector2i(-2,-6),Vector2i(-6,1),Vector2i(2,-4),Vector2i(8,6),Vector2i(-6,-8)]
	# Reserve the complete formation first. Retry if temporary hazards block it.
	var formation = []
	for slot in slots:
		var c = safe_cell(slot,formation)
		if c==Vector2i.MAX:
			next_wave_at = gameplay_clock+.35
			return
		formation.append(c)
	for i in formation.size():
		var c = formation[i]
		if i>=6:
			drone(c)
		else:
			var bot = preload("res://scripts/enemies/vault_guard.gd").new()
			bot.stalker = i>=4
			bot.position = vault.world(c)+Vector3.UP*.43
			add_child(bot)
			sentinels.append(bot)
		Cold.burst(self,vault.world(c),true)
	wave = 2
	update_upgrade_hud()
	tactical_hud.notice("WAVE 02   /   CRYO STALKERS",2.)

func drone(c):
	var air = preload("res://scripts/enemies/frost_drone.gd").new()
	air.position = vault.world(c)+Vector3.UP
	add_child(air)
	sentinels.append(air)
	return air

func coordinated_goal(bot,here,preferred):
	if not vault.routes.has(here):
		return here
	var best = here
	var cost = INF
	for d in vault.CARDINALS:
		var c = here+d
		if not vault.traversable(here,c) or not vault.routes.has(c):
			continue
		var point = vault.world(c)
		var score = point.distance_to(ash.position)+(0. if c==preferred else 2.)
		if fire_touches_position(point):
			score += 30.
		for other in sentinels:
			if other!=bot and (other.goal==c or vault.cell(other.position)==c):
				score += 5.
		if score<cost:
			cost = score
			best = c
	return best

func robot_destroyed_by_fire(robot:CharacterBody3D) -> bool:
	if is_instance_valid(boss) and robot==boss and robot.armor<=0:
		return true
	for zone in damage_zones:
		if touches(zone,robot.position):
			if not robot.has_method("receive_blast") or robot.receive_blast(zone.source_id):
				return true
	return false

func random_reward_allowed(at: Vector3) -> bool:
	var cell = vault.cell(at)
	for d in vault.CARDINALS:
		var near = cell+d
		if vault.routes.has(near) and absf(vault.world(near).y-vault.world(cell).y)<.1:
			planting_cells[cell] = near
			return true
	return false

func plan_special_rewards(candidates:Array):
	assert(candidates.size()>=5)
	for i in 2:
		chicken_positions.append(candidates.pop_back())
	rifle_cell = vault.cell(candidates.pop_back())
	for i in 2:
		ammo_cells.append(vault.cell(candidates.pop_back()))
	for at in candidates:
		if reward_rng.randf()<.005:
			vital_cell = vault.cell(at)
			break

func reveal_upgrade(at:Vector3,source_id:int):
	super.reveal_upgrade(at,source_id)
	var c = vault.cell(at)
	if c!=rifle_cell and c!=vital_cell and c not in ammo_cells:
		return
	pickups.back().position.x -= .37
	var item
	if c==rifle_cell:
		rifle = preload("res://scripts/components/arc_x.gd").new()
		item = rifle
	elif c==vital_cell:
		vital = preload("res://scripts/components/vital_core.gd").new()
		item = vital
	else:
		item = Node3D.new()
		var model = preload("res://assets/items/arc_x_ammo/arc_x_ammo.glb").instantiate()
		model.scale = Vector3.ONE*.43
		item.add_child(model)
		cartridges.append(item)
		item.set_meta("source",source_id)
		item.set_meta("ready_at",clock_msec()+500)
	if item==rifle or item==vital:
		item.source_id = source_id
	add_child(item)
	item.position = vault.world(c)+Vector3(.35,.5,0)

func arsenal(delta):
	if is_instance_valid(vital):
		vital.advance(delta)
	if is_instance_valid(rifle):
		rifle.advance(delta)
	for item in cartridges.duplicate():
		item.rotate_y(delta*1.8)
		item.get_child(0).position.y = .79+.12*sin(gameplay_clock*4.)
		if fire_touches_position(item.position,item.get_meta("source")):
			cartridges.erase(item)
			item.queue_free()
		elif clock_msec()>=item.get_meta("ready_at") and ash.position.distance_to(item.position)<.94:
			cartridges.erase(item)
			item.queue_free()
			reserved += 3
			stats.pickups += 1
			presentation.cue("pickup")
			tactical_hud.notice("ARC-X   /   +3 CELLS",1.)
	if reserved>0 and is_instance_valid(rifle) and rifle.equipped:
		rifle.capacity += reserved
		rifle.ammo += reserved
		reserved = 0
		rifle.update_counter()

func find_bomb_cell() -> Vector3:
	var c = vault.cell(ash.position)
	if not bomb_region.has_point(c) or c in vault.blocks or vault.boxes.has(c):
		return Vector3.INF
	return vault.world(c)+Vector3.UP*.32

func create_upgrade(at:Vector3,source_id:int,kind:int):
	super.create_upgrade(at,source_id,kind)
	pickups.back().position.y = vault.elevation(at)+.5

func explode(center: Vector3):
	presentation.cue("blast")
	presentation.shake_camera(.042,.14)
	var fx = Node3D.new()
	add_child(fx)
	fx.position = center
	var origin = vault.cell(center)
	ignite(fx,origin)
	for d in vault.CARDINALS:
		var previous = origin
		for i in range(1,1+floori((Grid.reach(blast_range)+.58)/Grid.STEP)):
			var c = origin+d*i
			if not bomb_region.has_point(c) or not vault.traversable(previous,c,true):
				break
			if vault.boxes.has(c):
				var crate = vault.boxes[c]
				vault.boxes.erase(c)
				vault.routes.clear()
				spawn_upgrade(crate.position,fx.get_instance_id())
				presentation.crate_burst(crate.position)
				stats.crates += 1
				add_score(SCORE_CRATE)
				crate.queue_free()
				break
			ignite(fx,c)
			previous = c
	fx.create_tween().tween_callback(fx.queue_free).set_delay(1.05)

func ignite(fx,c):
	var at = vault.world(c)+Vector3.UP*.32
	var size = Vector3(Grid.STEP,.6,Grid.STEP)
	register_fire(at,size,fx.get_instance_id())
	damage_zones.back()["deck"] = at.y-.32
	var patch = Node3D.new()
	fx.add_child(patch)
	patch.position = at-fx.position
	patch.basis = vault.slope_basis(at)
	# Project the tilted square back onto a complete grid cell.
	patch.scale.x = 1./Vector2(patch.basis.x.x,patch.basis.x.z).length()
	patch.scale.z = 1./Vector2(patch.basis.z.x,patch.basis.z.z).length()
	preload("res://scripts/components/blast_flame.gd").create(patch,Vector3.ZERO,size,presentation.low_fx)

func touches(zone,at):
	return clock_msec()<zone.expires and zone.bounds.has_point(Vector2(at.x,at.z)) and absf(vault.elevation(at)-zone.deck)<.55

func fire_touches_position(at:Vector3,ignored_source:int=0) -> bool:
	for zone in damage_zones:
		if zone.source_id!=ignored_source and touches(zone,at):
			return true
	return false

func check_fire_damage():
	# finish_game can clear all zones. Dispatch only after traversal.
	var hit := false
	for i in range(damage_zones.size()-1,-1,-1):
		var zone = damage_zones[i]
		if clock_msec()>=zone.expires:
			damage_zones.remove_at(i)
		elif touches(zone,ash.position):
			hit = true
	if hit:
		receive_damage(true)

func update_sentinel_weapon(_delta:float):
	pass

func check_level_victory():
	if crossing or game_over or level_completed or not sentinels.is_empty():
		return
	if wave==1:
		if next_wave_at<0:
			next_wave_at = gameplay_clock+2.5
			audio.sound("alarm",ash.position,"boss_arrival")
			tactical_hud.notice("WARNING   /   WAVE 02 INBOUND",2.4)
		elif gameplay_clock>=next_wave_at:
			second_wave()
	elif not boss_spawned:
		spawn_boss()
	elif warden_down:
		if not exit_unlocked:
			exit_unlocked = true
			gate.unlock()
		if ash.position.distance_to(vault.world(Vector2i(9,-9)))<.85:
			crossing = true
			# Freeze the run at the original scoring threshold, even if the
			# player was standing there when the final enemy fell.
			set_physics_process(false)
			ash.set_physics_process(false)
			ash.velocity = Vector3.ZERO
			if gate.phase!=gate.Phase.OPEN:
				await gate.opened
			finish_level()

func show_result_screen(won:bool) -> void:
	if won and crossing:
		vault.set_process(false)
		tactical_hud.hide()
		gate.cross_gate(ash,vault.camera)
	super.show_result_screen(won)

func spawn_boss():
	var spawn = safe_cell(Vector2i(1,0))
	if spawn==Vector2i.MAX:
		return
	boss_spawned = true
	boss = preload("res://scripts/enemies/frost_warden.gd").new()
	boss.position = vault.world(spawn)+Vector3.UP
	add_child(boss)
	sentinels.append(boss)
	update_upgrade_hud()
	presentation.start_boss_music()
	presentation.cue("boss_arrival")
	tactical_hud.notice("FROST WARDEN   /   BOMB DURING COOLING",2.4)

func reinforce():
	for c in [Vector2i(1,0),Vector2i(-6,1),Vector2i(6,4),Vector2i(-3,-6)]:
		if sentinels.size()>=3:
			break
		var slot = safe_cell(c)
		if slot!=Vector2i.MAX:
			drone(slot)
	update_upgrade_hud()

func terrain_motion(v:Vector3,delta:float) -> Vector3:
	var wish = v*Vector3(1,0,1)
	if chill>0:
		wish *= .65
	var iced = false
	for c in vault.ICE:
		var offset = (ash.position-vault.world(c)).abs()
		if Vector2(offset.x*.9,offset.z*1.08).length()<1.39:
			iced = true
			break
	if iced:
		ice_velocity = ice_velocity.lerp(wish,1.-exp(-delta*8.))
	else:
		ice_velocity = wish
	return ice_velocity+Vector3.UP*v.y

func freeze():
	if chill<=0.:
		Cold.burst(self,ash.position+Vector3.UP*.42)
		audio.sound("hiss",ash.position,"fuse")
		ash.marker.highlight(Color("#80efff"),1.2,3)
		tactical_hud.notice("FROZEN   /   SPEED -35%",.82)
	chill = 1.35

func hazards(delta):
	chill = maxf(0.,chill-delta)
	for vent in vents.duplicate():
		vent.left -= delta
		if vent.left<1.35 and not vent.warning:
			vent.warning = Cold.mark(self,vent.at,1.13,Color.ORANGE)
			if ash.position.distance_to(vent.at)<7.:
				presentation.cue("fuse")
		if vent.warning:
			vent.warning.get_child(0).visible = sin(vent.left*20.)>-.55
		if vent.left<=0 and vent.left>=-1.:
			if not vent.live:
				vent.live = true
				Cold.burst(self,vent.at,true)
				if ash.position.distance_to(vent.at)<7.:
					presentation.cue("boss_charge")
			if ash.position.distance_to(vent.at)<1.13:
				freeze()
		if vent.left< -1.:
			vent.warning.queue_free()
			vent.warning = null
			vent.live = false
			vent.left = 7.4
			if vent.has("once"):
				vents.erase(vent)

func _physics_process(delta):
	if not game_over:
		drone_slot -= delta
		motion.advance(delta)
		arsenal(delta)
		hazards(delta)
	super._physics_process(delta)
