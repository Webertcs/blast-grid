extends SceneTree

const P = preload("res://scripts/components/game_progress.gd")
const BANK = preload("res://assets/audio/bio41/bank.res")
var checks := 0
var failures := 0

func _initialize():
	run.call_deferred()

func check(ok, label):
	checks += 1
	if not ok:
		failures += 1
		push_error("FAILED " + label)

func run():
	var qa = ProjectSettings.globalize_path("res://.godot/qa/").replace("\\","/")
	if not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(qa):
		quit(2)
		return
	var blast
	for i in BANK.streams_count:
		if BANK.get_stream(i).resource_name == "blast":
			blast = BANK.get_stream(i)
	var bus = AudioServer.get_bus_index("SFX")
	var gain = AudioServer.get_bus_volume_db(bus)
	var capture = AudioEffectCapture.new()
	capture.buffer_length = 1.
	AudioServer.add_bus_effect(bus,capture)
	for path in [P.FACTORY,P.LABORATORY,P.CARGO,P.BIO]:
		for enabled in [true,false]:
			P.save_setting("sfx",enabled)
			change_scene_to_file(path)
			await scene_changed
			await physics_frame
			var game = get_first_node_in_group("enemies").get_parent()
			game.set_physics_process(false)
			var mix = game.presentation
			var music = mix.music.stream
			capture.clear_buffer()
			# Two detonations in one frame, outside the playable area to isolate audio.
			game.explode(Vector3(50,0,50))
			game.explode(Vector3(55,0,55))
			if enabled:
				check(blast!=null and mix.clips.blast==blast,"bank sample")
				var active = mix.voices.filter(func(v): return v.playing and v.stream==blast)
				check(active.size()==1 and active[0].bus=="SFX","single explosion")
				check(active.size()==1 and active[0].volume_db==(-12. if path==P.BIO else -13.),"voice level")
				while Time.get_ticks_msec()-mix.last_cue.blast<240:
					await process_frame
				var peak = 0.
				for sample in capture.get_buffer(capture.get_frames_available()):
					peak = maxf(peak,sample.length())
				check(peak>.001,"SFX signal")
				print("BLAST ",path," peak ",peak," voices ",active.size())
				var last = mix.last_cue.blast
				mix.cue("blast")
				check(mix.last_cue.blast>last,"next explosion allowed")
			else:
				check(not mix.clips.has("blast") and mix.voices.is_empty(),"SFX disabled")
			check(mix.music.playing and mix.music.stream==music,"music preserved")
			check(is_equal_approx(gain,AudioServer.get_bus_volume_db(bus)),"SFX gain")
	print("GLOBAL BLAST CHECKS ",checks," FAILURES ",failures)
	quit(1 if failures else 0)
