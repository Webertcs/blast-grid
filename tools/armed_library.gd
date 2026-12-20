extends SceneTree

# The Blender bake stores absolute rest-space rotations, independent of the
# bone roll conventions chosen by the two glTF importers.
func _initialize():
	var frames = JSON.parse_string(FileAccess.get_file_as_string("res://.godot/ash_armed.json"))
	var library = AnimationLibrary.new()
	var tracks = ["Rifle","Rifle","Grip","RightArm","RightForeArm","RightHand","LeftArm","LeftForeArm","LeftHand"]
	for clip in frames:
		var anim = Animation.new()
		anim.length = (frames[clip].size()-1)/24.
		anim.resource_name = clip
		for i in tracks.size():
			var index = anim.add_track(Animation.TYPE_POSITION_3D if i in [0,2] else Animation.TYPE_ROTATION_3D)
			anim.track_set_path(index,NodePath(tracks[i]))
			for frame in frames[clip].size():
				var sample = frames[clip][frame]
				var t = frame/24.
				if i==2:
					anim.position_track_insert_key(index,t,Vector3(sample[2],sample[3],0))
				elif i==0:
					var p = sample[0]
					anim.position_track_insert_key(index,t,Vector3(p[0],p[1],p[2]))
				else:
					var q = sample[1 if i==1 else i+1]
					anim.rotation_track_insert_key(index,t,Quaternion(q[0],q[1],q[2],q[3]).normalized())
		library.add_animation(clip,anim)
	var err = ResourceSaver.save(library,"res://assets/characters/ash/armed_poses.res")
	print("ARMED LIBRARY ",library.get_animation_list()," ",err)
	quit(err)
