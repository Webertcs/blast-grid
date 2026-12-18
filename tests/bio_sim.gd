extends SceneTree

const P = preload("res://scripts/components/game_progress.gd")
const Grid = preload("res://scripts/systems/arena_grid.gd")
var args = OS.get_cmdline_user_args()

func _initialize():
	run.call_deferred()

func run():
	if not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(ProjectSettings.globalize_path("res://.godot/qa/").replace("\\","/")):
		quit(2)
		return
	var seeds = [42,81,456,789]
	if "single" in args:
		seeds = [137]
	if "more" in args:
		seeds = [137,231,321,882,18,53,260,12]
	if "movie" in args:
		seeds = [42]
	for n in seeds:
		seed(n)
		change_scene_to_file(P.BIO)
		await scene_changed
		var g = current_scene.systems
		if "duel" in args:
			for r in g.sentinels:
				r.queue_free()
			g.sentinels.clear()
			g.check_level_victory()
		if "protected" in args:
			g.invulnerable_until = 99999999
		var elapsed = 0
		var step = Vector3.INF
		var bombs = 0
		var last = -100
		var cleared = -1
		var frames = {"observe":0,"pursue":0,"warn":0,"attack":0,"rest":0,"flank":0}
		var previous = Vector3.INF
		var streak = 0
		var longest = 0
		var trace = []
		var shots = 0
		var hits = 0
		var stages = []
		var counters = 0
		var hp = 26
		var last_count = 0
		for frame in 28800:
			await physics_frame
			elapsed = frame
			if is_instance_valid(g.boss):
				# Include a killing shot on the final frame before leaving the loop.
				shots = g.boss.shots
				hits = g.boss.laser_hits
			if g.game_over or g.level_completed:
				break
			if g.boss_spawned and is_instance_valid(g.boss) and g.boss.mode!="off":
				var boss = g.boss
				if not stages.has(boss.stage()):
					stages.append(boss.stage())
				if hp>boss.armor and boss.mode=="rest":
					counters += 1
				hp = boss.armor
				var count = g.combat_counts.values().reduce(func(a,b):return a+b,0)
				if count>last_count:
					trace.append([frame,boss.recent])
					last_count = count
				var state = boss.mode
				if state=="hunt":
					state = "observe" if boss.position==previous else ("flank" if boss.flank_left>0 and boss.flank!=Vector3.INF else "pursue")
				elif state=="reveal":
					state = "warn"
				elif state not in ["warn","rest"]:
					state = "attack"
				frames[state] += 1
				previous = boss.position
				streak = streak+1 if boss.mode=="hunt" else 0
				longest = maxi(longest,streak)
			if "movie" in args and frame%600==0:
				print("TAKE ",frame/60," ",g.stats.robots," ",g.combat_counts)
			var ash = g.ash
			var cautious = "run" in args
			if cautious:
				ash.touch_run = true
			if not g.exit_unlocked and frame%(5 if cautious else 8)==0:
				var here = g.motion.cell(ash.position)
				var goal = Vector3(Grid.EDGE,0,-Grid.EDGE)
				var distance = INF
				for r in g.sentinels:
					if g.flat(ash.position,r.position)<distance:
						distance = g.flat(ash.position,r.position)
						goal = r.position
				if distance<(3.45 if cautious else 3.9) and frame-last>68 and g.active_bombs<g.max_bombs:
					g.bomb_requested = true
					last = frame
					bombs += 1
				var best = -INF
				for shift in [Vector2i.ZERO,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
					var cell = here+shift
					if not Grid.REGION.has_point(cell) or g.lanes.is_point_solid(cell):
						continue
					var p = Vector3(cell.x*Grid.STEP,0,cell.y*Grid.STEP)
					var route = g.lanes.get_id_path(cell,g.motion.cell(goal),true)
					var score = -float(route.size())+randf()*.64
					if distance<(3.15 if cautious else 2.75) or (g.active_bombs and distance<4.):
						score = g.flat(p,goal)
					if cautious:
						for pickup in g.pickups:
							if g.flat(p,pickup.position)<.55 and distance>2.8:
								score += 2.8
						if g.boss_spawned and is_instance_valid(g.boss) and is_instance_valid(g.boss.mark):
							var j = g.boss
							if j.attack==j.LEAP and g.flat(p,j.landing)<2.25 or j.attack==j.CLAW and g.flat(p,j.position)<3. or j.attack in [j.DASH,j.LASER] and absf((p-j.position).cross(j.aim).y)<.85:
								score -= 10.
					if g.unsafe(p) or g.fire_touches_position(p):
						score -= 32.
					for b in g.placed_bombs:
						if g.threatened(b,p):
							score -= 22.-g.flat(b.position,p)
					for r in g.sentinels:
						if cautious and g.flat(r.position,p)<2.:
							score -= (2.-g.flat(r.position,p))*4.
						if g.flat(r.position,p)<1.12:
							score -= 12.
					if score>best:
						step = p
						best = score
			if g.exit_unlocked:
				if cleared<0:
					cleared = frame
					step = Vector3(g.motion.cell(ash.position).x,0,g.motion.cell(ash.position).y)*Grid.STEP
				if g.flat(ash.position,step)<.09 or g.lanes.is_point_solid(g.motion.cell(step)):
					var path = g.lanes.get_id_path(g.motion.cell(ash.position),Vector2i(7,-7))
					if not path.is_empty():
						var dest = path[mini(1,path.size()-1)]
						step = Vector3(dest.x,0,dest.y)*Grid.STEP
			var offset = step-ash.position
			ash.touch_direction = Vector2(offset.x,offset.z).limit_length(1.)*minf(1.,offset.length()*4.)
		print("PROFILE ",JSON.stringify({"seed":n,"shots":shots,"hits":hits,"stages":stages,"counters":counters,"pack":g.pack.spawned,"trace":trace,"frames":frames,"longest":longest,"skills":g.combat_counts,"win":g.level_completed,"lives":g.lives}))
		print("BIO SIM ",n," ",args," time ",elapsed/60.," bombs ",bombs," kills ",g.stats.robots," armor ",g.boss.armor if is_instance_valid(g.boss) else -1," cleared ",cleared/60.," lives ",g.lives," win ",g.level_completed," counts ",g.combat_counts)
	quit()
