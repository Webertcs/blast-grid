extends RefCounted

const Flux = preload("res://scripts/environment/reactor_flux.gd")
const FX = preload("res://scripts/environment/vault_fx.gd")
const Flame = preload("res://scripts/components/blast_flame.gd")
const BLAST_RADIUS = 1.55
var g
var map
var sites = []
var next_event = 5.
var next_drop = 4.
var hot = Vector3i.MAX
var active_at = 0.
var end_at = 0.
var next_fx = 0.
var electric = false
var ring
var mine
var target
var fuse = 0.
var last = Vector3i.MAX

func setup(session):
	g = session
	map = g.arena
	# Existing pipe outlets, drain grilles and the edges of the upper pits.
	for side in [-1,1]:
		for c in [Vector3i(2,0,1),Vector3i(7,0,1),Vector3i(4,0,5),Vector3i(4,0,8),Vector3i(7,0,8),Vector3i(3,5,-4),Vector3i(3,5,-7),Vector3i(4,5,-1)]:
			var site = Vector3i(c.x*side,c.y,c.z)
			if site in g.paths and alternate(site):
				sites.append(site)

func alternate(c):
	var blocked = map.boxes.duplicate()
	blocked[c] = true
	return map.flood(map.START,blocked).size()==g.paths.size()-1

func unsafe(c):
	return hot==c or (mine!=null and map.world(c).distance_to(target)<=BLAST_RADIUS)

func escape(c):
	for d in map.DIR:
		var n = map.link(c,d)
		if not g.terrain_blocked(n) and n not in g.reserved and n not in g.hazard and not unsafe(n):
			return true
	return false

func can_drop():
	return not mine and g.gameplay_clock>=next_drop and hot==Vector3i.MAX and g.here not in map.ramps and escape(g.here)

func drop(point):
	if mine or not escape(map.cell(point)):
		return
	target = point
	fuse = g.gameplay_clock+1.22
	next_drop = fuse+5.
	mine = FX.mark(g,target,BLAST_RADIUS,Color("#ff883c"))
	var shell = MeshInstance3D.new()
	shell.mesh = SphereMesh.new()
	shell.scale = Vector3.ONE*.46
	shell.position.y = .23
	shell.material_override = map.amber
	mine.add_child(shell)
	g.audio.sound("mine",target,"place")

func choose_site():
	var best = INF
	for c in sites:
		if c.y!=g.here.y or c==last or c in g.hazard or c in g.drops or not escape(c):
			continue
		var distance = map.world(c).distance_to(g.ash.position)
		if distance<best:
			best = distance
			hot = c
	if hot==Vector3i.MAX:
		next_event = g.gameplay_clock+1.
		return
	last = hot
	electric = not electric
	active_at = g.gameplay_clock+1.65
	end_at = active_at+1.35
	next_fx = active_at
	var p = map.world(hot)
	ring = FX.mark(g,p,1.13,Color("#36ddff") if electric else Color("#ff9c38"))
	g.audio.sound("charge" if electric else "hiss",p,"boss_charge")

func tick():
	var now = g.gameplay_clock
	if mine:
		mine.get_child(-1).scale = Vector3.ONE*(.46+.09*sin(now*23.))
		if now>=fuse:
			mine.queue_free()
			mine = null
			Flame.create(g,target+Vector3.UP*.36,Vector3(2.7,1.4,2.7),map.reduced)
			Flux.impact(g,target,Vector3.UP,map.reduced)
			g.audio.sound("impact",target,"blast")
			if target.distance_to(g.ash.position)<=BLAST_RADIUS and g.clear_ray(target,g.ash.position):
				g.damage()
		return
	if g.lab=="prime":
		return
	if hot==Vector3i.MAX:
		if now>=next_event and not g.crossing and (g.wave<3 or g.boss):
			choose_site()
		return
	if now>=end_at or (g.wave==3 and not g.boss):
		ring.queue_free()
		hot = Vector3i.MAX
		next_event = now+3.6
		return
	if now<active_at:
		ring.get_child(1).material_override.albedo_color.a = .2+.13*sin(now*13.)
		return
	var p = map.world(hot)
	if now>=next_fx:
		if next_fx==active_at:
			g.audio.sound("tesla" if electric else "overload",p,"blast")
		next_fx = now+.39
		if electric:
			Flux.bolt(g,p+Vector3.UP*2.4,p,map.reduced)
			FX.burst(g,p)
		else:
			Flame.create(g,p+Vector3.UP*.38,Vector3(2.15,1.5,2.15),map.reduced)
	if g.ash.position.distance_to(p)<=1.13:
		g.damage()
