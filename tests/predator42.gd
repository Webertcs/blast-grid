extends SceneTree

const P = preload("res://scripts/components/game_progress.gd")
const BANK = preload("res://assets/audio/bio41/bank.res")
var checks := 0
var failures := 0

func _initialize():
	run.call_deferred()

func check(ok,label):
	checks += 1
	if not ok:
		failures += 1
		push_error("FAILED "+label)

func run():
	if not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(ProjectSettings.globalize_path("res://.godot/qa/").replace("\\","/")):
		quit(2)
		return
	seed(42)
	change_scene_to_file(P.BIO)
	await scene_changed
	await physics_frame
	var g = current_scene.systems
	var mix = g.presentation
	var blast
	for i in BANK.streams_count:
		if BANK.get_stream(i).resource_name=="blast":
			blast = BANK.get_stream(i)
	check(blast!=null and mix.clips.blast==blast,"V4.1 explosion")
	mix.cue("blast")
	check(mix.voices.any(func(v): return v.stream==blast and v.bus=="SFX" and v.playing),"blast playback")
	for robot in g.sentinels:
		robot.queue_free()
	g.sentinels.clear()
	g.check_level_victory()
	var j = g.boss
	j.set_physics_process(false)
	g.set_physics_process(false)
	var theme = mix.music
	j.position = Vector3(0,.55,0)
	g.ash.position = Vector3(6.2,0,0)
	var door = current_scene.gates[1]
	g.switch_gate(door,true)
	await physics_frame
	await physics_frame
	check(not j.clear_strike(),"closed gate blocks damage")
	j.choose()
	check(j.attack==j.LEAP and j.armor==26,"first phase leap over cover")
	var at = j.position
	var goal = j.landing
	g.ash.position = Vector3(-1.55,0,0)
	for i in 60:
		j._physics_process(1./60.)
	check(j.mode=="warn" and j.position==at and j.landing==goal and j.mark.visible,"locked preparation")
	j.rest()
	g.switch_gate(door,false)
	j.choose()
	check(j.attack==j.CLAW,"close claws")
	j.rest()
	j.choose()
	check(j.mode!="warn","claw cooldown")
	g.ash.position = Vector3(-4.65,0,0)
	j.choose()
	check(j.attack==j.DASH,"clear corridor")
	j.rest()
	j.armor = 14
	j.reloads[j.LASER] = INF
	j.reloads[j.CLOAK] = INF
	j.choose()
	check(j.attack==j.LEGION,"legion when other attacks cooling down")
	j.execute()
	check(not j.clones.is_empty() and not j.begin(j.LEGION),"no stacked legion")
	j.reloads.erase(j.CLOAK)
	j.choose()
	check(j.attack==j.CLOAK,"covered approach")
	j.execute()
	check(j.visual_model.veil>0,"cloak visible")
	j.rest()
	check(j.visual_model.veil==0.,"solid after cloak")
	j.armor = 7
	j._physics_process(2.)
	j._physics_process(.01)
	check(j.furious and j.attack==j.RAGE and mix.music==theme,"berserk preserves theme")
	j.rest()
	j.reloads.clear()
	g.ash.position = Vector3(-1.55,0,0)
	j.attack = j.LEAP
	j.rest()
	j._physics_process(3.)
	check(j.chain and j.attack==j.CLAW and j.timer==j.WARN[j.CLAW],"berserk follow-up has full warning")
	print("PREDATOR CHECKS ",checks," FAILURES ",failures)
	quit(1 if failures else 0)
