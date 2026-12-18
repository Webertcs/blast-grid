extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	if not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(ProjectSettings.globalize_path("res://.godot/qa/").replace("\\","/")):
		quit(2)
		return
	var lib = load("res://assets/lab23/equipment.res")
	for id in lib.get_item_list():
		var mesh = lib.get_item_mesh(id)
		var rows = []
		for index in mesh.get_surface_count():
			var mat = mesh.surface_get_material(index)
			if mat is StandardMaterial3D:
				var maps = []
				for key in ["albedo","normal","roughness","metallic","ao"]:
					var tex = mat.get(key+"_texture")
					maps.append(tex.get_width() if tex else 0)
				rows.append([mat.resource_name,maps,mat.normal_enabled,mat.ao_enabled,mat.roughness_texture_channel,mat.metallic_texture_channel])
			else:
				rows.append("custom")
		print("MAP ",lib.get_item_name(id)," ",rows)
	change_scene_to_file("res://scenes/levels/biogenesis_04.tscn")
	await scene_changed
	var g = current_scene.systems
	var bus = AudioServer.get_bus_index("MUSIC")
	var capture = AudioEffectCapture.new()
	capture.buffer_length = 1.
	AudioServer.add_bus_effect(bus,capture)
	for i in 5:
		await create_timer(.42).timeout
		var samples = capture.get_buffer(capture.get_frames_available())
		var total = 0.
		for s in samples:
			total += s.length_squared()
		print("AUDIO ",g.presentation.music.playing," cursor ",g.presentation.music.get_playback_position()," samples ",samples.size()," RMS ",linear_to_db(sqrt(total/maxi(1,2*samples.size())))," bus ",AudioServer.get_bus_volume_db(bus)," mute ",AudioServer.is_bus_mute(bus))
	quit()
