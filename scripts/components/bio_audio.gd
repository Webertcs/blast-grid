extends RefCounted

const BANK = preload("res://assets/audio/bio41/bank.res")
const ROUTES = {
	"place":"place","blast":"blast","kick":"kick","step":"step","gate":"gate","seal":"seal",
	"rupture":"rupture","toxin":"toxin","servo":"servo","vent":"vent","damage":"hit","pickup":"pickup",
	"boss_hit":"hit","robot":"robot","robot_hunter":"robot","robot_titan":"robot","boss_destroy":"blast",
	"fuse":"fuse","shot":"shot","boost":"servo","boss_arrival":"entry","boss_stage":"vent",
	"boss_charge":"servo","boss_impact":"kick","kick_ready":"servo","metal":"robot",
	"SHADOW CLOAK":"cloak","PREDATOR LEAP":"leap","PHANTOM DASH":"dash",
	"LASER STRIKE":"charge","LASER IMPACT":"boss_cannon","ENERGY CLAWS":"claws","PHANTOM LEGION":"legion","BERSERK MODE":"rage"
}
const LEVEL = {"step":-23.,"servo":-18.,"fuse":-23.,"metal":-19.,"blast":-12.,"place":-12.,"vent":-19.,"gate":-15.,"toxin":-14.}
var phase := 0
var fading
var fade
var pace := .64
var metal_cd := 0.
var iteration := 0

static func score(mixer,boss):
	return mixer.load_external_music("boss" if boss else "heavy_battle_",true)

static func bank_samples() -> Dictionary:
	var samples := {}
	for i in BANK.streams_count:
		var clip = BANK.get_stream(i)
		samples[clip.resource_name] = clip
	return samples

func setup(mix):
	if mix.music:
		mix.music.volume_db = -10.
	if not mix.clips.has("place"):
		return
	var samples = bank_samples()
	for key in ROUTES:
		if key in ["LASER STRIKE","LASER IMPACT"]:
			mix.clips[key] = mix.clips[ROUTES[key]]
		elif key!="blast":
			mix.clips[key] = samples[ROUTES[key]]

func transition(mix,next):
	if next<=phase:
		return
	var already_playing = phase>0
	phase = next
	# Berserk keeps the boss theme running at its current playback position.
	if not mix.music or already_playing:
		return
	close()
	fading = mix.music
	var player = AudioStreamPlayer.new()
	player.bus = "MUSIC"
	player.stream = score(mix,true)
	player.volume_db = -42.
	mix.add_child(player)
	mix.music = player
	player.play()
	fade = mix.create_tween().set_parallel()
	fade.tween_property(fading,"volume_db",-48.,.84)
	fade.tween_property(player,"volume_db",-8.,1.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fade.chain().tween_callback(close)

func close():
	if fade and fade.is_valid():
		fade.kill()
	if is_instance_valid(fading):
		fading.stop()
		fading.queue_free()
	fading = null

func tick(game,delta):
	pace -= delta
	metal_cd -= delta
	var mix = game.presentation
	var nearest = 100.
	for r in game.sentinels:
		if r.is_physics_processing():
			nearest = minf(nearest,game.flat(r.position,game.ash.position))
	if phase==0 and mix.music:
		mix.music.volume_db = move_toward(mix.music.volume_db,-6. if nearest<5. else -8.,delta*2.)
	if pace<=0 and nearest<6.:
		pace = .61 if not phase else .49
		if not phase or (is_instance_valid(game.boss) and game.boss.mode in ["hunt","hidden"]):
			mix.cue("step")

func play(mix,key):
	var cue = ROUTES[key]
	var now = Time.get_ticks_msec()
	if now-mix.last_cue.get(cue,-200)<(125 if cue in ["blast","robot","fuse"] else 60):
		return
	mix.last_cue[cue] = now
	var important = key in ["boss_arrival","gate","toxin"] or key.contains(" ")
	var selected
	for i in mix.voices.size():
		if i<2 and not important:
			continue
		if not mix.voices[i].playing:
			selected = mix.voices[i]
			break
	if not selected and important:
		selected = mix.voices[0]
	if selected:
		iteration += 1
		selected.pitch_scale = .60 if key=="LASER STRIKE" else (.82 if key=="LASER IMPACT" else 1.+.044*sin(iteration*2.4))
		selected.volume_db = LEVEL.get(key,-12. if important else -15.)
		selected.stream = mix.clips[key]
		selected.play()
