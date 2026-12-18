extends SceneTree

const P = preload("res://scripts/components/game_progress.gd")
const Grid = preload("res://scripts/systems/arena_grid.gd")
var checks := 0
var failures := 0
var g
var j

func _initialize():
	run.call_deferred()

func check(ok,title):
	checks += 1
	if not ok:
		failures += 1
		push_error("FAILED "+title)

func tile(x,z):
	return Vector3(x*Grid.STEP,.55,z*Grid.STEP)

func load_level(low=false):
	P.save_setting("low_fx",low)
	P.save_setting("touch",true)
	change_scene_to_file(P.BIO)
	await scene_changed
	g = current_scene.systems
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	for r in g.sentinels:
		r.set_physics_process(false)

func spawn():
	for unit in g.sentinels:
		unit.queue_free()
	g.sentinels.clear()
	g.check_level_victory()
	j = g.boss
	j.set_physics_process(false)
	j.position = tile(0,0)
	g.ash.position = tile(-3,0)-Vector3.UP*.55

func advance(n):
	for i in n:
		g.gameplay_clock += 1./60
		j._physics_process(1./60)

func reachable():
	var start = Vector2i(-7,7)
	var missed = []
	for x in range(-7,8):
		for z in range(-7,8):
			var cell = Vector2i(x,z)
			if not g.lanes.is_point_solid(cell) and g.lanes.get_id_path(start,cell).is_empty():
				missed.append(cell)
	check(missed.is_empty(),"isolated cells "+str(missed))

func run():
	if not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(ProjectSettings.globalize_path("res://.godot/qa/").replace("\\","/")):
		quit(2)
		return
	seed(47)
	P.save_result(900,3,135,"factory")
	P.save_result(5500,2,201,"laboratory")
	change_scene_to_file(P.MENU)
	await scene_changed
	current_scene.show_levels()
	await process_frame
	check(current_scene.find_children("*","Label",true,false).any(func(l):return l.text.contains("COMPLETE SECTOR 03")),"locked")
	P.save_result(15120,3,225,"cargo")
	current_scene.show_levels()
	await process_frame
	check(current_scene.find_children("*","Label",true,false).any(func(l):return l.text.contains("DEFEAT GRIDSTALKER")),"unlock")
	var start = current_scene.find_children("*","Button",true,false).filter(func(b):return b.text=="START MISSION")
	check(start.size()==1,"unique bio start")
	start[0].pressed.emit()
	await scene_changed
	check(current_scene.scene_file_path==P.BIO,"menu transition")
	await load_level()
	check(P.load_data().get_value("cargo","completed"),"old save")
	check(g.mission_key()=="bio" and not g.exit_unlocked,"load")
	check(g.sentinels.size()==15,"count")
	for code in ["S","H","T","K"]:
		check(g.sentinels.filter(func(r):return r.get_script()==g.TYPES[code]).size()==current_scene.counts[code],"population "+code)
	check(current_scene.blocks.size()==26,"fixed count")
	check(get_nodes_in_group("destructible").size()==25 and get_nodes_in_group("rupture").size()==5,"breakable count")
	check(g.ash.position.distance_to(tile(-7,7))<1.,"safe start")
	reachable()
	var event = InputEventKey.new()
	event.physical_keycode = KEY_SPACE
	event.pressed = true
	g._unhandled_key_input(event)
	check(g.bomb_requested,"keyboard")
	g.bomb_requested = false
	var pad = g.presentation.touch
	pad.press_at(1,pad.pad()+Vector2.RIGHT*pad.radius())
	check(g.ash.touch_direction.x>.5,"touch joystick")
	pad.release_id(1)
	pad.press_at(2,pad.bomb_button())
	check(g.bomb_requested,"touch bomb")
	g.bomb_requested = false
	pad.press_at(3,pad.nitro_button())
	check(g.ash.touch_nitro_requested,"touch nitro")
	g.ash.touch_nitro_requested = false
	g.pause_menu.toggle_pause()
	check(paused,"pause")
	g.pause_menu.resume_run()
	check(not paused,"resume")
	var door = current_scene.gates[1]
	var save = g.ash.position
	g.ash.position = tile(2,0)-Vector3.UP*.55
	check(not g.switch_gate(door,true),"player interlock")
	g.place_bomb()
	g.ash.position = save
	check(g.active_bombs==1 and not g.switch_gate(door,true),"bomb interlock")
	var bomb = g.placed_bombs.keys()[0]
	g.queue_bomb_explosion(bomb)
	g.pending_explosions.clear()
	var guard = g.sentinels[0]
	var home = guard.position
	guard.position = door.body.position
	check(not g.switch_gate(door,true),"enemy interlock")
	guard.position = home
	for gate in current_scene.gates:
		check(g.switch_gate(gate,true) and g.lanes.is_point_solid(gate.cell),"close")
		check(gate.body.collision_layer==1,"physical door")
		reachable()
	check(g.find_blast_obstacle(tile(0,0),Vector3.RIGHT,6.).obstacle==door.body,"blast blocked")
	for gate in current_scene.gates:
		check(g.switch_gate(gate,false) and not g.lanes.is_point_solid(gate.cell),"reopen")
	check(g.find_blast_obstacle(tile(0,0),Vector3.RIGHT,6.).obstacle==null,"blast clear")
	for mask in 8:
		for index in 3:
			var gate = current_scene.gates[index]
			var closed = bool(mask & (1<<index))
			if gate.closed!=closed:
				g.switch_gate(gate,closed)
		reachable()
	for gate in current_scene.gates:
		g.switch_gate(gate,false)
	g.ash.position = tile(1,0)-Vector3.UP*.55
	g.place_bomb()
	bomb = g.placed_bombs.keys()[0]
	g.ash.position = save
	check(g.motion.start(bomb,Vector3.RIGHT) and not g.switch_gate(door,true),"moving bomb reservation")
	g.queue_bomb_explosion(bomb)
	g.pending_explosions.clear()
	door.timer = 1.2
	g.containment(.01)
	check(door.warning and not door.closed,"gate warning")
	var pool = current_scene.pools[0]
	g.ash.position = pool.at
	g.gameplay_clock = 11.8
	g.containment(.01)
	check(pool.phase==1 and g.lives==3,"contamination warning")
	g.gameplay_clock = 13.
	g.containment(.01)
	check(pool.phase==2 and g.lives==2,"contamination hit")
	g.receive_damage()
	g.containment(.01)
	check(g.lives==2,"immunity")
	guard.position = pool.at
	g.containment(.01)
	check(g.ally_hits.has(guard),"enemy contamination")
	g.ash.position = save
	var pod = get_first_node_in_group("rupture")
	var cell = g.motion.cell(pod.position)
	g.explode(pod.position+Vector3.LEFT*Grid.STEP)
	check(pod.is_queued_for_deletion() and not g.lanes.is_point_solid(cell),"chamber break")
	check(g.stats.crates>0 and g.pickups.size()>0,"reward")
	await load_level(true)
	spawn()
	await physics_frame
	check(j.armor==26 and j.stage()==1 and not g.exit_unlocked,"boss entry")
	var rig = j.visual_model
	check(rig.reduced and rig.skeleton.get_bone_count()==11,"reduced rig")
	check(rig.surface.mesh.surface_get_material(0).albedo_texture.get_width()==512,"512 texture")
	check(rig.surface.mesh.get_meta("original_sha256")==FileAccess.get_sha256("res://assets/enemies/gridstalker/gridstalker.glb"),"source hash")
	check(j.begin(j.DASH) and j.mark.visible,"dash warning")
	var aim = j.aim
	g.ash.position.z += Grid.STEP
	advance(80)
	check(j.aim==aim and j.position.z==0 and g.lives==3,"dash locked dodge")
	advance(60)
	check(j.mode=="rest","dash recovery")
	j.position = tile(0,0)
	g.ash.position = tile(4,0)-Vector3.UP*.55
	door = current_scene.gates[1]
	g.switch_gate(door,true)
	j.begin(j.DASH)
	check(j.span<2.4,"dash clipped")
	advance(100)
	check(j.position.x<2.4 and g.lives==3,"gate stops dash")
	g.switch_gate(door,false)
	j.position = tile(0,-7)
	g.ash.position = tile(-5,-7)-Vector3.UP*.55
	j.begin(j.DASH)
	advance(110)
	check(g.stats.crates==1,"dash crate")
	j.position = tile(0,0)
	g.ash.position = tile(-1,0)-Vector3.UP*.55
	j.begin(j.CLAW)
	advance(38)
	check(g.lives==3 and j.mark.visible,"claw warning")
	advance(26)
	check(g.lives==2,"sync claw")
	for id in 8:
		j.receive_blast(id)
	check(j.stage()==2 and j.armor==18,"phantom threshold")
	j.begin(j.CLOAK)
	advance(42)
	check(j.mode=="hidden" and rig.veil>0 and j.collision_layer==2,"cloak")
	j.receive_blast(8)
	j.receive_blast(8)
	check(j.armor==17,"cloak damage once")
	advance(12)
	check(j.mode=="reveal","reappear warning")
	j.rest()
	g.ash.position = tile(-4,0)-Vector3.UP*.55
	j.begin(j.LEAP)
	var goal = j.landing
	check(j.valid(goal) and j.mark.visible,"landing clear")
	g.ash.position = save
	advance(90)
	check(j.mode=="air" and j.position.y>1. and j.landing==goal,"locked leap")
	advance(34)
	check(j.position.distance_to(goal)<.01 and j.mode=="rest" and j.collision_layer==2,"land")
	j.begin(j.LEGION)
	advance(60)
	j.summon()
	check(j.clones.size()>0 and j.clones.size()<=2 and g.sentinels.size()==1,"clone cap")
	var score = g.score
	var before = j.clones.size()
	g.register_fire(j.clones[0].node.position,Vector3.ONE,88)
	j.echoes(.01)
	check(j.clones.size()<before and g.score==score,"clone explosion no score")
	j.summon()
	j.echoes(8.)
	check(j.clones.is_empty(),"expiry")
	for id in range(9,17):
		j.receive_blast(id)
	check(j.stage()==3 and j.armor==9,"nightmare threshold")
	j.mode = "hunt"
	advance(2)
	check(j.furious and g.combat_counts[j.RAGE]==1,"berserk once")
	advance(105)
	j.begin(j.CLAW)
	advance(66)
	check(j.exhausted,"exhaustion")
	j.receive_blast(99)
	check(j.armor==7,"bonus")
	j.summon()
	for id in range(101,105):
		g.register_fire(j.position,Vector3.ONE,id)
		g.update_sentinels()
	g.check_level_victory()
	check(not g.exit_unlocked and g.stats.robots==1 and j.clones.is_empty() and g.pack.pending==2,"pending reinforcements lock exit")
	g.pack.tick(g,2.)
	check(g.sentinels.size()==2 and g.pack.spawned==2,"two real reinforcements")
	var reward_before = g.score
	for bot in g.sentinels.duplicate():
		g.register_fire(bot.position,Vector3.ONE,201)
		g.register_fire(bot.position,Vector3.ONE,202)
		g.update_sentinels()
		g.check_level_victory()
		check(g.exit_unlocked==g.sentinels.is_empty(),"all hostiles required")
	g.update_sentinels()
	check(g.score==reward_before+1400 and g.stats.robots==3 and g.exit_unlocked,"single rewards and extraction")
	g.ash.position = tile(7,-7)-Vector3.UP*.55
	g.check_level_victory()
	check(g.level_completed and P.load_data().get_value("bio","completed",false),"victory")
	P.save_result(25100,3,304.,"bio")
	P.save_result(80,1,480.,"bio")
	var cfg = P.load_data()
	check(cfg.get_value("bio","score")==25100 and cfg.get_value("bio","stars")==3 and cfg.get_value("bio","time")<=304.,"best")
	check(cfg.get_value("cargo","score")==15120,"preserve save")
	g.restart_level()
	await scene_changed
	g = current_scene.systems
	check(g.sentinels.size()==15 and g.lives==3,"restart")
	spawn()
	check(not j.visual_model.reduced or P.setting("low_fx",false),"settings")
	j.summon()
	j.begin(j.LEAP)
	g.lives = 1
	g.receive_damage()
	check(g.game_over and not g.level_completed and j.clones.is_empty() and j.mark==null,"loss cleanup")
	change_scene_to_file(P.MENU)
	await scene_changed
	current_scene.show_levels()
	await process_frame
	check(current_scene.find_children("*","Button",true,false).filter(func(b):return b.text=="REPLAY MISSION").size()==2,"cargo and bio replay")
	print("BIO CHECKS ",checks," FAILURES ",failures)
	quit(1 if failures else 0)
