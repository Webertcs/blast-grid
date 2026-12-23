extends SceneTree
const P = preload("res://scripts/components/game_progress.gd")
var g
var b
var m

func _initialize():
	run.call_deferred()

func run():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.godot/qa/"):
		quit(2)
		return
	P.save_setting("low_fx",true)
	for trial in 3:
		seed(7404+trial)
		change_scene_to_file(P.PHANTOM)
		await scene_changed
		m = current_scene
		g = m.systems
		g.immune = 1000.
		for wave in 2:
			for e in g.enemies.duplicate():
				g.killed(e)
			await create_timer(3.1).timeout
		b = g.boss
		assert(b.armor==50 and not b.drive.manual)
		var start = g.gameplay_clock
		var due = 9.+trial
		var side = 1
		var previous = ""
		var last = 0.
		var count = {}
		var cells = {}
		var fire_start = -1.
		var kick_probe = 5.
		var damage = []
		var armor = 50
		var final_hp = []
		b.tree_exiting.connect(func(): final_hp.append(b.armor), CONNECT_ONE_SHOT)
		var stamp = 0.
		var stage = 1
		while g.boss and stamp<215.:
			stamp = g.gameplay_clock-start
			if trial>0:
				if absf(m.ash.position.x)>[0.,5.,11.][trial]:
					side = -signf(m.ash.position.x)
				m.ash.touch_direction = Vector2(side,0)
			if fire_start>=0.:
				for c in b.drive.burns:
					cells[c] = true
				if stamp-fire_start>=2.72:
					print("FIRE|%d|%.3f|%d" % [trial+1,fire_start,cells.size()])
					fire_start = -1.
					cells.clear()
			if b.attack=="" and previous!="":
				if previous=="HELLFIRE SWEEP":
					fire_start = stamp
				var key = "P%d %s" % [b.stage,previous]
				count[key] = count.get(key,0)+1
				print("MOVE|%d|%.3f|%s|%.3f|%.2f" % [trial+1,stamp,key,stamp-last,maxf(0.,b.open_until-b.clock)])
				last = stamp
			previous = b.attack
			if armor!=b.armor or (damage.size()>0 and not g.bombs and damage.back()==-1):
				print("BOMB|%d|%.3f|P%d|%d|%d" % [trial+1,stamp,stage,armor-b.armor,b.armor])
				damage[-1] = armor-b.armor
				armor = b.armor
			stage = b.stage
			if stamp>=kick_probe and g.bombs.is_empty() and due-stamp>3.:
				for d in m.DIR:
					var c = m.link(b.at,d)
					var dest = m.link(c,d)
					if g.blocked(c) or g.blocked(dest) or dest==g.here or dest in g.reserved:
						continue
					g.plant(c)
					damage.append(-1)
					kick_probe = stamp+32.
					break
			if stamp>=due and g.bombs.is_empty() and not g.blocked(b.at):
				var c = b.at
				g.plant(c)
				damage.append(-1)
				var expected = 6 if b.open_until>b.clock else 3
				g.detonate(c)
				assert(armor-b.armor==expected)
				damage[-1] = armor-b.armor
				armor = b.armor
				print("BOMB|%d|%.3f|P%d|%d|%d" % [trial+1,stamp,stage,expected,armor])
				due = stamp+9.+trial
			if not g.boss:
				break
			await physics_frame
		if damage.back()==-1 and not g.boss:
			stamp = g.gameplay_clock-start
			if final_hp.is_empty():
				await process_frame
			damage[-1] = armor-final_hp[0]
			armor -= damage[-1]
			print("BOMB|%d|%.3f|P%d|%d|%d" % [trial+1,stamp,stage,damage[-1],armor])
		print("SUMMARY ",trial+1," t=",stamp," damage=",damage," counts=",count)
		assert(not g.boss and armor<=0)
		print("PASS auto ",trial+1)
	# Isolated blast accounting, still with automatic AI.
	change_scene_to_file("res://scenes/debug/phantom_prime.tscn")
	await scene_changed
	await process_frame
	g = current_scene.systems
	b = g.boss
	assert(not b.drive.manual)
	var center = b.at
	var adjacent = center+Vector3i.BACK
	g.plant(center)
	g.detonate(center)
	assert(b.armor==47 and g.hazard.size()>1)
	print("PASS single blast ",g.hazard.size()," cells, 3 damage")
	g.plant(center)
	g.plant(adjacent)
	g.detonate(center)
	assert(b.armor==41 and g.bombs.is_empty())
	print("PASS two distinct chained bombs, 6 total")
	unload_current_scene()
	for i in 10:
		await process_frame
		OS.delay_msec(15)
	quit()
