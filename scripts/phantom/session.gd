extends Node3D
const Progress = preload("res://scripts/components/game_progress.gd")
const Flame = preload("res://scripts/components/blast_flame.gd")
const Flux = preload("res://scripts/environment/reactor_flux.gd")
const Enemy = preload("res://scripts/phantom/unit.gd")
const SCORE_VICTORY = 5000
const SCORE_LIFE = 1000
@onready var arena = get_parent()
@onready var ash = arena.ash
# Interface used by the shared Stalker rig.
var motion = self
var presentation = preload("res://scripts/components/game_presentation.gd").new()
var audio = preload("res://scripts/environment/reactor_audio.gd").new()
var tactical_hud = preload("res://scripts/ui/tactical_hud.gd").new()
var pause = preload("res://scripts/ui/pause_menu.gd").new()
var gate = preload("res://scripts/environment/armored_gate.gd").new()
var stats = {"robots":0,"crates":0,"pickups":0,"time_bonus":0}
var lives = 3
var score = 0
var stars = 0
var mission_time = 0.
var gameplay_clock = 0.
var crossing = false
var game_over = false
var bomb_requested = false
var capacity = 2
var reach = 3
var pressure = preload("res://scripts/phantom/pressure.gd").new()
var next_strike = 0.
var retreat = Vector3i.MAX
var chambers = {}
var bombs = {}
var loot = {}
var drops = {}
var enemies = []
var paths = {}
var here = Vector3i(0,0,8)
var immune = 3.
var wave = 1
var pending = 0.
var rifle
var ammo = 0
var boss
var lab
var reserved = {}
var hazard = {}
var status = Label.new()
var last_cell = Vector3i.MAX
var death_focus = null
var death_until = 0.

func mission_key():
	return "phantom"

func is_laboratory():
	return false

func clock_msec():
	return int(gameplay_clock*1000.)

func restart_level():
	get_tree().reload_current_scene()

func cell(p):
	return arena.cell(p)

func _ready():
	lab = arena.get_meta("lab","")
	if lab == "":
		capacity = 1
		reach = 2
	add_child(presentation)
	add_child(audio)
	audio.setup(presentation)
	for base in arena.chamber_lights:
		var device = preload("res://scripts/phantom/chamber.gd").new()
		add_child(device)
		device.setup(self,base,arena.chamber_lights[base])
		chambers[base] = device
	var ui = CanvasLayer.new()
	add_child(ui)
	ui.add_child(tactical_hud)
	tactical_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(status)
	status.position = Vector2(14,72)
	status.add_theme_color_override("font_color",Color("#ffcf83"))
	status.add_theme_constant_override("outline_size",5)
	add_child(pause)
	add_child(gate)
	gate.setup(self,arena.world(arena.EXIT)+Vector3.RIGHT*.83)
	var threshold = arena.part(arena.world(arena.EXIT)+Vector3(0,.055,1.14),Vector3(2.3,.09,.1),gate.indicator)
	gate.opened.connect(threshold.hide)
	for side in [-1,1]:
		var jamb = arena.world(arena.EXIT)+Vector3(2.02*side,0,-.36)
		arena.part(jamb+Vector3.UP*1.7,Vector3(.51,3.4,.74),arena.steel,true)
		for j in 5:
			arena.part(jamb+Vector3(0,.42+j*.52,.39),Vector3(.32,.1,.065),gate.indicator)
	arena.part(arena.world(arena.EXIT)+Vector3(0,3.54,-.36),Vector3(4.65,.34,.83),arena.graphite,true)
	refresh()
	distribute_loot()
	pressure.setup(self)
	if lab=="enemies":
		for i in 4:
			spawn(i,Vector3i([-3,-1,1,3][i],0,4 if i in [1,2] else 5))
		for i in 4:
			if not enemies.any(func(e): return e.kind==i):
				for c in paths:
					if spawn(i,c):
						break
		enemies[0].hidden_until = 2.
		enemies[0].cloak(true)
	elif lab=="prime":
		wave = 3
	if lab not in ["arena","enemies"]:
		deploy()
	tactical_hud.notice("SECTOR 07   /   PHANTOM COMPLEX",2.4)

func distribute_loot():
	loot.clear()
	var pool = []
	for c in arena.boxes:
		for d in arena.DIR:
			if arena.link(c,d) in paths:
				pool.append(c)
				break
	pool.shuffle()
	for key in ["ARC-X","+3","LIFE","LIFE","LIFE","BOMB","BOMB","BOMB","RANGE","RANGE","RANGE"]:
		loot[pool.pop_back()] = key
	for c in pool:
		if randf()<.005:
			loot[c] = "VITAL CORE"
			break

func refresh():
	paths = arena.flood(here,arena.boxes)
	last_cell = here

func deploy():
	var roster = [6,4,2,0,0] if wave==1 else [6,4,3,3,0] if wave==2 else [0,0,0,0,1]
	var pool = paths.keys()
	pool.shuffle()
	if wave==2:
		for device in chambers.values():
			pool.erase(device.outlet)
			if device.charging and device.outlet not in reserved and spawn(0,device.outlet):
				roster[0] -= 1
			device.charging = false
	if wave==3:
		presentation.start_boss_music()
		tactical_hud.notice("PHANTOM PRIME   /   X-07",2.)
		pool.push_front(Vector3i(0,0,1))
	for kind in roster.size():
		for i in roster[kind]:
			for c in pool:
				if spawn(kind,c):
					break

func spawn(kind,c):
	if not paths.has(c) or c in bombs or c in hazard or c in arena.ramps or c==arena.EXIT or arena.world(c).distance_to(ash.position)<8.:
		return false
	for e in enemies:
		if e.position.distance_to(arena.world(c))<2.:
			return false
	var unit = Enemy.new()
	unit.kind = kind
	if kind==1:
		unit.armed = enemies.filter(func(e): return e.kind==1).size()%2==0
	unit.at = c
	unit.position = arena.world(c)
	add_child(unit)
	enemies.append(unit)
	if kind==4:
		boss = unit
	return true

func blocked(c):
	return bombs.has(c) or terrain_blocked(c)

func terrain_blocked(c):
	if c==arena.EXIT and gate.phase!=gate.Phase.OPEN:
		return true
	return not arena.cells.has(c) or arena.walls.has(c) or arena.boxes.has(c)

func next_cell(c,p):
	var change = cell(p)-c
	change.y = 0
	if change==Vector3i.ZERO:
		return c
	if abs(change.x)+abs(change.z)!=1:
		return Vector3i.MAX
	return arena.link(c,change)

func motion_step(v,dt):
	var p = ash.position
	for axis in [0,2]:
		if v[axis]==0:
			continue
		var q = p
		q[axis] += v[axis]*dt
		var valid = true
		for signum in [-1,1]:
			var tip = q
			tip[axis] += signf(v[axis])*.39
			tip[2-axis] += signum*.35
			var center = tip
			center[2-axis] = p[2-axis]
			var edge = next_cell(here,center)
			if edge!=here and (terrain_blocked(edge) or (cell(tip)[2-axis]!=edge[2-axis] and terrain_blocked(next_cell(edge,tip)))):
				valid = false
		# Test each axis against the live enemy bodies before committing a grid step.
		var from = ash.global_transform
		from.origin = p
		if valid and not ash.test_move(from,q-p):
			p = q
			here = next_cell(here,p)
		else:
			v[axis] = 0.
	var y = here.y*arena.H
	if here.x in arena.STAIRS and (here.y>0 or here.z==5) and p.z>=0:
		y = clampf(5.-p.z/arena.S,0.,5.)*arena.H
	v.y = (y-ash.position.y)/dt
	return v

# Trace in floor space. On a diagonal corner both paths must be open.
func clear_ray(a,b):
	var c = cell(a)
	var steps = ceili(a.distance_to(b)*12)+1
	for i in range(1,steps+1):
		var p = a.lerp(b,float(i)/steps)
		var n = next_cell(c,p)
		var delta = cell(p)-c
		if delta.x and delta.z:
			var x = Vector3i(delta.x,0,0)
			var z = Vector3i(0,0,delta.z)
			var cx = arena.link(c,x)
			var cz = arena.link(c,z)
			if blocked(cx) or blocked(cz) or arena.link(cx,z)!=arena.link(cz,x):
				return false
			n = arena.link(cx,z)
		if n!=c and blocked(n):
			return false
		if absf(n.y*arena.H-p.y)>.66:
			return false
		c = n
	return c==cell(b)

func _unhandled_key_input(event):
	if event.pressed and not event.echo and event.physical_keycode==KEY_SPACE:
		bomb_requested = true

func plant(c):
	if blocked(c) or bombs.size()>=capacity:
		return
	var m = Node3D.new()
	add_child(m)
	m.position = arena.world(c)
	var shell = MeshInstance3D.new()
	m.add_child(shell)
	shell.position.y = .32
	var factory = preload("res://scripts/systems/bomb_system.gd").new()
	factory.install_bomb_visual(shell)
	factory.free()
	var warning = MeshInstance3D.new()
	warning.mesh = TorusMesh.new()
	warning.mesh.inner_radius = .41
	warning.mesh.outer_radius = .47
	warning.mesh.rings = 20
	warning.mesh.ring_segments = 6
	warning.material_override = presentation.fx_material(Color("#ff703a"))
	warning.position.y = .09
	m.add_child(warning)
	bombs[c] = [m,gameplay_clock+2.45,reach]
	presentation.cue("place")

func detonate(c):
	if not bombs.has(c):
		return
	var b = bombs[c]
	bombs.erase(c)
	b[0].queue_free()
	var area = [c]
	var chain = []
	for d in arena.DIR:
		var n = c
		for i in b[2]:
			n = arena.link(n,d)
			if chambers.has(n):
				chambers[n].disable()
				break
			if n==Vector3i.MAX or arena.walls.has(n):
				break
			area.append(n)
			if n in bombs:
				chain.append(n)
				break
			if arena.boxes.has(n):
				destroy(n)
				break
	presentation.cue("blast")
	for n in area:
		# A chain can revisit a tile several times in this physics step.
		# Share its flame particles, while keeping each bomb's damage independent.
		if hazard.get(n,-1.)==gameplay_clock+.38:
			continue
		hazard[n] = gameplay_clock+.38
		Flame.create(self,arena.world(n)+Vector3.UP*.45,Vector3(2.,1.,2.),arena.reduced)
	for e in enemies.duplicate():
		if e.at in area:
			e.hit(3 if e.kind==4 else 1,arena.world(c))
	if here in area:
		damage()
	for n in chain:
		detonate(n)

func destroy(c):
	arena.boxes[c].queue_free()
	arena.boxes.erase(c)
	presentation.crate_burst(arena.world(c))
	stats.crates+=1
	score+=100
	refresh()
	if loot.has(c):
		var tag = Label3D.new()
		tag.text = {"BOMB":"B+1","RANGE":"F+1"}.get(loot[c],loot[c])
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.font_size = 54
		tag.modulate = Color("#76ffed")
		tag.position = arena.world(c)+Vector3.UP
		add_child(tag)
		drops[c] = tag
		var models = {"BOMB":preload("res://assets/items/capacity/capacity.glb"),"RANGE":preload("res://assets/items/range/range.glb"),"LIFE":preload("res://assets/items/chicken/chicken.glb"),"ARC-X":preload("res://assets/weapons/arc_x_rifle.glb"),"+3":preload("res://assets/items/arc_x_ammo/arc_x_ammo.glb"),"VITAL CORE":preload("res://assets/items/vital_core/vital_core.glb")}
		var item = models[loot[c]].instantiate()
		tag.add_child(item)
		var bounds = AABB()
		for mesh in item.find_children("*","MeshInstance3D",true,false):
			var rect = mesh.global_transform*mesh.get_aabb()
			bounds = rect if not bounds.has_volume() else bounds.merge(rect)
		var factor = 1.15/maxf(bounds.size[bounds.size.max_axis_index()],.01)
		item.scale *= factor
		item.position = (item.global_position-bounds.get_center())*factor-Vector3.UP*.39
		tag.position.y += .25

func collect():
	var key = loot[here]
	if lives >= 3 and key in ["LIFE", "VITAL CORE"]:
		return
	match key:
		"ARC-X":
			rifle = preload("res://scripts/phantom/rifle.gd").new()
			add_child(rifle)
			rifle.capacity = 8
			rifle.equip()
			rifle.ammo = 5+ammo
			rifle.update_counter()
		"+3":
			ammo+=3
			if rifle:
				rifle.ammo+=3
				rifle.update_counter()
		"BOMB": capacity+=1
		"RANGE": reach+=1
		"LIFE": lives = mini(3,lives+1)
		"VITAL CORE": lives = mini(3,lives+2)
	if key!="ARC-X":
		stats.pickups+=1
	drops[here].queue_free()
	drops.erase(here)
	loot.erase(here)
	presentation.cue("pickup")
	tactical_hud.notice(key,1.)

func damage():
	if immune>gameplay_clock or game_over:
		return
	lives-=1
	immune = gameplay_clock+2.6
	presentation.cue("damage")
	tactical_hud.damage()
	if lives<=0:
		finish(false)

func killed(e):
	enemies.erase(e)
	e.collision_layer = 0
	e.collision_mask = 0
	e.queue_free()
	score+=500*(1+e.kind)
	stats.robots+=1
	presentation.robot_burst(e.position,3 if e.kind==4 else 1)
	if e==boss:
		boss = null
		death_focus = e.position
		death_until = gameplay_clock+1.45
		pending = gameplay_clock+1.5
		immune = maxf(immune,death_until+.8)
		for i in 5:
			create_tween().tween_interval(.24*i).finished.connect(presentation.robot_burst.bind(e.position+Vector3.UP*i*.4,2))

func reserve_retreat():
	retreat = Vector3i.MAX
	for d in arena.DIR:
		var c = arena.link(here,d)
		if not terrain_blocked(c) and c not in reserved and c not in hazard and not pressure.unsafe(c):
			retreat = c
			return

func _physics_process(dt):
	if game_over:
		return
	gameplay_clock+=dt
	mission_time = gameplay_clock
	for device in chambers.values():
		device.tick(gameplay_clock)
	if death_focus!=null and gameplay_clock>=death_until:
		death_focus = null
	# Use the actual post-slide position, including contacts on ramps.
	var actual = cell(ash.position)
	if arena.cells.has(actual) and not arena.walls.has(actual):
		here = actual
	if last_cell!=here:
		refresh()
	if bomb_requested:
		bomb_requested = false
		plant(here)
	for c in bombs.keys():
		if bombs.has(c):
			if bombs[c][1]<=gameplay_clock:
				detonate(c)
			else:
				bombs[c][0].scale = Vector3.ONE*(1.+.11*sin(gameplay_clock*16.))
	for c in hazard.keys():
		if hazard[c]<gameplay_clock:
			hazard.erase(c)
	if here in hazard:
		damage()
	if game_over:
		return
	if here in drops and not here in hazard:
		collect()
	if rifle:
		rifle.advance(dt)
	reserved.clear()
	for e in enemies:
		reserved[e.at] = e
		if e.goal!=Vector3i.MAX:
			reserved[e.goal] = e
	pressure.tick()
	reserve_retreat()
	for e in enemies.duplicate():
		if not game_over:
			e.tick(dt)
	if game_over:
		return
	if lab!="arena" and enemies.is_empty():
		if wave<3:
			if pending==0.:
				pending = gameplay_clock+3.
				if wave==1:
					for device in chambers.values():
						device.charge()
				audio.sound("alarm",ash.position,"boss_arrival")
				tactical_hud.notice("REINFORCEMENTS   /   WAVE 02" if wave==1 else "ALERT   /   X-07",2.8)
			elif pending<=gameplay_clock:
				pending = 0.
				wave+=1
				deploy()
		elif gameplay_clock>=pending:
			if gate.phase==gate.Phase.LOCKED:
				gate.unlock()
			if gate.phase==gate.Phase.OPEN and here==arena.EXIT:
				finish(true)
	tactical_hud.set_snapshot(lives,capacity,reach,enemies.size(),score,mission_time,bombs.size())
	status.text = "07  /  L%d   WAVE %d" % [2 if here.y==5 else 1,wave]
	if is_instance_valid(boss):
		status.text+="   X-07   %02d   /   P%d   %s" % [boss.armor,boss.stage,"CORE EXPOSED" if boss.open_until>gameplay_clock else (boss.attack if boss.attack!="" else boss.drive.sequence)]
	elif gate.phase==gate.Phase.OPEN:
		status.text+="   EXTRACT   N / L2"

func finish(won):
	if game_over:
		return
	game_over = true
	ash.set_physics_process(false)
	pause.end_run()
	presentation.end_run(won)
	if won:
		crossing = true
		stars = lives
		stats.time_bonus = maxi(0,600-int(mission_time))*10
		score+=SCORE_VICTORY+SCORE_LIFE*lives+stats.time_bonus
		if lab=="":
			Progress.save_result(score,stars,mission_time,"phantom",stats)
		await gate.cross_gate(ash,arena.camera)
	var result = preload("res://scripts/ui/mission_result.gd").new()
	add_child(result)
	result.display(self,won)

