extends SceneTree

func _initialize():
	var track = AudioStreamWAV.load_from_file("res://.godot/qa/cryo_score.wav")
	if not track or not is_equal_approx(track.get_length(),15.0):
		quit(1)
		return
	quit(ResourceSaver.save(track,"res://assets/audio/bio41/cryo_score.res"))
