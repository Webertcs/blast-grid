extends SceneTree
const P = preload("res://scripts/components/game_progress.gd")
const ACTION = preload("res://assets/audio/music/heavy_battle_.ogg")
const BOSS = preload("res://assets/audio/music/boss.wav")
var count := 0
var failed := 0
var g
var j
var mix
var music := AudioEffectCapture.new()
var fx := AudioEffectCapture.new()

func _initialize():
	run.call_deferred()

func check(ok,label):
	count += 1
	if not ok:
		failed += 1
		push_error("FAILED "+label)

func rms(capture):
	var samples = capture.get_buffer(capture.get_frames_available())
	var energy = 0.
	for s in samples:
		energy += s.length_squared()
	return linear_to_db(sqrt(energy/maxi(1,2*samples.size())))

func listen(title,phase):
	var stream = mix.music.stream
	var correct = (stream is AudioStreamWAV and stream.data==BOSS.data) if phase>0 else (stream is AudioStreamOggVorbis and stream.packet_sequence==ACTION.packet_sequence)
	check(mix.music.bus=="MUSIC" and correct,title+" routing")
	var start = mix.music.get_playback_position()
	music.clear_buffer()
	await create_timer(.46).timeout
	var db = rms(music)
	print("AUDIO ",title," RMS ",db," cursor ",mix.music.get_playback_position())
	check(db> -38 and mix.music.playing,title+" samples")
	check(start!=mix.music.get_playback_position(),title+" cursor")
	check(stream.loop_mode==AudioStreamWAV.LOOP_FORWARD if phase>0 else stream.loop,title+" loop")

func enter(low):
	P.save_setting("low_fx",low)
	change_scene_to_file(P.BIO)
	await scene_changed
	g = current_scene.systems
	mix = g.presentation
	await physics_frame
	check(mix.low_fx==low,"quality")
	check(current_scene.pools[0].surface.shader!=null,"pool shader")
	check(current_scene.gates[0].body.get_child(1).shape.size==Vector3(1.48,1.22,1.48),"gate bounds")
	check(is_equal_approx(current_scene.pools[0].disk.mesh.top_radius,1.31),"pool bounds")
	check(g.sentinels.size()==15,"population")

func run():
	if not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(ProjectSettings.globalize_path("res://.godot/qa/").replace("\\","/")):
		quit(2)
		return
	seed(411)
	music.buffer_length = 1.
	fx.buffer_length = 1.
	var bus = AudioServer.get_bus_index("MUSIC")
	AudioServer.add_bus_effect(bus,music)
	AudioServer.add_bus_effect(AudioServer.get_bus_index("SFX"),fx)
	var volume = AudioServer.get_bus_volume_db(bus)
	await enter(false)
	await listen("arena",0)
	fx.clear_buffer()
	g.bomb_requested = true
	await create_timer(.32).timeout
	check(rms(fx)> -46.,"mechanical sound on SFX")
	g.pause_menu.toggle_pause()
	await create_timer(.17,true).timeout
	music.clear_buffer()
	var stopped = mix.music.get_playback_position()
	await create_timer(.3,true).timeout
	check(rms(music)< -62. and absf(mix.music.get_playback_position()-stopped)<.1,"paused")
	g.pause_menu.resume_run()
	await listen("resume",0)
	mix.music.seek(mix.music.stream.get_length()-.18)
	await listen("wrap",0)
	check(mix.music.get_playback_position()<1.,"wrapped")
	for r in g.sentinels:
		r.queue_free()
	g.sentinels.clear()
	g.check_level_victory()
	j = g.boss
	j.set_physics_process(false)
	check(is_instance_valid(mix.bio_mix.fading),"crossfade")
	await create_timer(1.28).timeout
	check(not is_instance_valid(mix.bio_mix.fading),"previous track removed")
	await listen("boss",1)
	check(j.armor==26 and j.visual_model.factor>1.08,"model scale")
	for c in j.get_children():
		if c is CollisionShape3D:
			check(is_equal_approx(c.shape.radius,.48),"boss radius")
	g.set_physics_process(false)
	j.position = Vector3(0,.55,0)
	g.ash.position = Vector3(-1.55,0,0)
	j.timer = 0.
	j.choose()
	check(j.attack==j.CLAW and j.mark.visible,"context claws")
	check(j.mark.material_override.get_shader_parameter("cover_count")>0,"cover in telegraph")
	check(is_equal_approx(j.mark.mesh.top_radius,j.radius),"warning equals attack radius")
	# Isolate the slash from the invulnerability granted by our audio-test bomb.
	g.grace = 0.
	g.invulnerable_until = 0
	var lives = g.lives
	j._physics_process(.84)
	check(j.mode=="slash" and j.visual_model.slash>0 and g.lives==lives,"pose before hit")
	j._physics_process(.17)
	check(g.lives==lives-1 and j.mode=="rest","sync hit")
	j.armor = 14
	g.grace = 0.
	j.recent = j.DASH
	j.reloads.clear()
	g.ash.position = Vector3(-4.65,0,0)
	for i in 8:
		j.recent = j.DASH
		j.reloads.clear()
		j.choose()
		check(j.attack in [j.LEGION,j.LEAP,j.CLOAK,j.LASER],"no dash repeat")
		j.rest()
	j.attack = j.LEAP
	j.rest()
	check(j.mode=="rest" and j.timer>1.,"leap recovery")
	g.ash.position = Vector3(-1.55,0,0)
	j._physics_process(1.4)
	check(j.attack==j.CLAW and j.mode=="warn","leap followup")
	j.attack = j.LEGION
	j.rest()
	j._physics_process(1.4)
	check(j.flank_left>0 and j.flank!=Vector3.INF,"legion flank")
	j.armor = 7
	j._physics_process(.01)
	check(j.furious and mix.bio_mix.phase==2,"berserk transition")
	await create_timer(1.23).timeout
	await listen("nightmare",2)
	check(is_equal_approx(volume,AudioServer.get_bus_volume_db(bus)),"user gain")
	var old = weakref(mix.music)
	g.restart_level()
	await scene_changed
	g = current_scene.systems
	mix = g.presentation
	check(old.get_ref()==null,"restart clear")
	await listen("restart",0)
	old = weakref(mix.music)
	change_scene_to_file(P.CARGO)
	await scene_changed
	check(old.get_ref()==null and current_scene.systems.presentation.bio_mix==null and current_scene.systems.presentation.music.playing,"switch")
	P.save_setting("music",false)
	await enter(true)
	check(mix.music==null,"persisted music off")
	music.clear_buffer()
	await create_timer(.32).timeout
	check(rms(music)< -63.,"silent with preference off")
	for unit in g.sentinels:
		unit.queue_free()
	g.sentinels.clear()
	g.check_level_victory()
	j = g.boss
	j.armor = 14
	g.invulnerable_until = 9999999
	j.position = Vector3(0,.55,0)
	g.ash.position = Vector3(-4.65,0,0)
	# No attack calls or cooldown changes during this observation.
	for i in 1440:
		await physics_frame
		if i%240==0:
			g.ash.touch_direction = Vector2.RIGHT if i%480==0 else Vector2.LEFT
	print("AUDIO autonomous ",g.combat_counts)
	check(g.combat_counts.size()>=3,"autonomous variety")
	check(g.combat_counts.get(j.DASH,0)<=3,"dash cooldown")
	check(j.visual_model.reduced and g.presentation.music==null,"reduced boss honors music off")
	print("CINEMATIC CHECKS ",count," failures ",failed)
	quit(1 if failed else 0)
