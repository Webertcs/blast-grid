extends SceneTree

func _initialize():
	var doc = GLTFDocument.new()
	var state = GLTFState.new()
	assert(doc.append_from_file("res://.godot/repulsor642.glb",state)==OK)
	var model = doc.generate_scene(state)
	var mesh = model.find_children("*","MeshInstance3D",true,false)[0].mesh
	var wear = Image.create_from_data(512,512,false,Image.FORMAT_R8,FileAccess.get_file_as_bytes("res://.godot/wear642.raw"))
	wear.generate_mipmaps()
	var tex = ImageTexture.create_from_image(wear)
	var colors = {"Carbon":"111923","Graphite":"465463","Titanium":"9bafbd","Copper":"c07842","Bronze":"643622","Azure":"007aff","Ice":"87ecff","Amber":"ff922c"}
	var triangles = 0
	for i in mesh.get_surface_count():
		var mat = mesh.surface_get_material(i)
		var key = mat.resource_name
		print(key)
		triangles += mesh.surface_get_array_index_len(i)/3
		mat.albedo_color = Color(colors[key])
		if key in ["Azure","Ice","Amber"]:
			mat.emission_enabled = true
			mat.emission = mat.albedo_color
			mat.emission_energy_multiplier = 1.3
		else:
			mat.metallic = .24 if key=="Carbon" else .72
			mat.roughness = 1.
			mat.roughness_texture = tex
			mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	print(mesh.get_aabb()," triangles ",triangles)
	assert(ResourceSaver.save(mesh,"res://assets/items/repulsor.res",ResourceSaver.FLAG_COMPRESS)==OK)
	model.free()
	quit()
