extends SceneTree

func _initialize():
	var folder = "res://.godot/qa/biogenesis41/pcm/"
	var bank = AudioStreamRandomizer.new()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/audio/bio41"))
	for file in DirAccess.get_files_at(folder):
		if not file.ends_with(".raw"):
			continue
		var stream = AudioStreamWAV.new()
		stream.format = AudioStreamWAV.FORMAT_16_BITS
		stream.mix_rate = 32000
		stream.data = FileAccess.get_file_as_bytes(folder+file)
		var key = file.get_basename()
		if key in ["breach","predator","nightmare"]:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_end = stream.data.size()/2
			if ResourceSaver.save(stream,"res://assets/audio/bio41/"+key+".res",ResourceSaver.FLAG_COMPRESS)!=OK:
				quit(1)
				return
		else:
			stream.resource_name = key
			bank.add_stream(bank.streams_count,stream)
	print("BAKED ",bank.streams_count)
	quit(ResourceSaver.save(bank,"res://assets/audio/bio41/bank.res",ResourceSaver.FLAG_COMPRESS))
