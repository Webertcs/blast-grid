extends Node3D

const LEVELS = {
	"hum":-24, "step":-14, "servo":-22, "hiss":-18, "charge":-12,
	"rail":-6, "tesla":-12, "shield":-15, "mine":-12, "alarm":-22,
	"overload":-13, "orb":-10, "cannon":-8, "impact":-13
}
var samples := {}
var voices := []
var mix
var variation := RandomNumberGenerator.new()

func setup(presentation):
	mix = presentation
	if not mix.clips.has("blast") or OS.has_environment("BLAST_GRID_NO_REACTOR_AUDIO"):
		return
	for key in LEVELS:
		var path = "res://assets/reactor_audio_local/"+key+".wav"
		if not FileAccess.file_exists(path):
			continue
		var sample = AudioStreamWAV.load_from_file(path,{"force/mono":true,"force/max_rate":true,"force/max_rate_hz":44100})
		if sample:
			sample.loop_mode = AudioStreamWAV.LOOP_DISABLED
			if key=="hum":
				sample.loop_mode = AudioStreamWAV.LOOP_FORWARD
				sample.loop_end = roundi(sample.get_length()*sample.mix_rate)
			samples[key] = sample
	# Dedicated ambience, movement and alarm. Four rotating combat voices.
	for i in 7:
		var voice = AudioStreamPlayer3D.new()
		voice.bus = "SFX"
		voice.unit_size = 22.
		voice.max_db = -5.
		voice.max_distance = 65.
		add_child(voice)
		voices.append(voice)
	sound("hum",global_position)

var cursor := 3
func sound(key,point,fallback=""):
	if not samples.has(key):
		if fallback!="":
			mix.cue(fallback)
		return
	var index = ["hum","step","alarm"].find(key)
	if index<0:
		index = cursor
		cursor = 3+(cursor-2)%4
	var voice = voices[index]
	if index in [1,2] and voice.playing:
		return
	voice.stream = samples[key]
	if index!=0:
		voice.top_level = true
		voice.global_position = point
	voice.volume_db = LEVELS[key]
	voice.pitch_scale = 1. if index==0 else variation.randf_range(.95,1.05)
	voice.play()

func stop_charge():
	if samples.has("charge"):
		for voice in voices:
			if voice.stream==samples.charge:
				voice.stop()
