extends SceneTree
# Rebuild only the two runtime derivatives. Coordinates are in original glTF space.
const ROOT = "res://assets/enemies/"
func _initialize():
	for stem in ["stalker/stalker","juggernaut/juggernaut_armed"]:
		if not bake(stem,stem.begins_with("stalker")):
			quit(1)
			return
	quit()

func weights(p:Vector3,hound:bool) -> Array:
	var x = absf(p.x)
	var side = 0 if p.x<0 else 1
	if hound:
		if p.z<-.35 and x<.11 and p.y>.0:
			var t = clampf((-.36-p.z)*6.,0,3)
			return [0 if t<1 else 12+floori(t),mini(15,13+floori(t)),fmod(t,1.)]
		if p.z>.59 and p.y>.055 and x<.19:
			return [0,16,smoothstep(.59,.723,p.z)]
		var front = p.z>.1
		var root = 1+side*3+(0 if front else 6)
		var knee = -.034 if front else -.014
		var leg = smoothstep(.108,.175,x)*(1.-smoothstep(.135,.245,p.y))
		if p.y>knee+.036:
			return [0,root,leg]
		if p.y>-.20:
			return [root,root+1,1.-smoothstep(knee-.033,knee+.036,p.y)]
		return [root+1,root+2,1.-smoothstep(-.309,-.254,p.y)]
	# The rifle and fingers are welded. Keep the entire weapon on the forearm.
	if x>.485 and p.y>-.64:
		var arm = 7+side*2
		var blend = smoothstep(.485,.579,x)*(1.-smoothstep(.603,.805,p.y))
		if p.y>.26:
			return [0,arm,blend]
		return [arm,arm+1,1.-smoothstep(.125,.26,p.y)]
	var leg = 1+side*3
	if p.y>-.16:
		return [0,leg,smoothstep(.064,.172,x)*(1.-smoothstep(-.124,.129,p.y))]
	if p.y>-.58:
		return [leg,leg+1,1.-smoothstep(-.337,-.188,p.y)]
	return [leg+1,leg+2,1.-smoothstep(-.788,-.643,p.y)]

func bake(stem,hound):
	var src = ROOT+stem+".glb"
	var doc = GLTFDocument.new()
	var state = GLTFState.new()
	if doc.append_from_file(src,state)!=OK:
		return false
	var scene = doc.generate_scene(state)
	var node = scene.find_children("*","MeshInstance3D",true,false)[0]
	var arrays = node.mesh.surface_get_arrays(0)
	var bones = PackedInt32Array()
	var values = PackedFloat32Array()
	for point in arrays[Mesh.ARRAY_VERTEX]:
		var w = weights(point,hound)
		bones.append_array(PackedInt32Array([w[0],w[1],0,0]))
		values.append_array(PackedFloat32Array([1.-w[2],w[2],0,0]))
	arrays[Mesh.ARRAY_BONES]=bones
	arrays[Mesh.ARRAY_WEIGHTS]=values
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var original = node.mesh.surface_get_material(0)
	for size in [1024,512]:
		if not save_mesh(mesh,original,stem,src,size):
			scene.free()
			return false
	print("BAKED ",stem," ",mesh.get_aabb()," ",arrays[Mesh.ARRAY_INDEX].size()/3)
	scene.free()
	return true

func save_mesh(mesh,original,stem,src,size):
	var mat = StandardMaterial3D.new()
	mat.metallic = 1.0
	mat.roughness = 1.0
	mat.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	mat.normal_enabled = true
	mat.normal_scale = .8
	for key in ["albedo_texture","normal_texture","roughness_texture"]:
		var tex = original.get(key)
		if tex==null:
			tex = original.metallic_texture
		var img = tex.get_image()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGB8)
		img.resize(size,size,Image.INTERPOLATE_LANCZOS)
		img.generate_mipmaps(key=="normal_texture")
		var portable = PortableCompressedTexture2D.new()
		portable.keep_compressed_buffer = true
		portable.create_from_image(img,PortableCompressedTexture2D.COMPRESSION_MODE_LOSSLESS,key=="normal_texture")
		mat.set(key,portable)
	mat.metallic_texture = mat.roughness_texture
	mesh.surface_set_material(0,mat)
	mesh.set_meta("original_sha256",FileAccess.get_sha256(src))
	mesh.set_meta("generator","meshy-serving/remesh xremesh")
	mesh.set_meta("source_tool","Meshy")
	var suffix = "_rig32.res" if size==1024 else "_rig32_low.res"
	return ResourceSaver.save(mesh,ROOT+stem+suffix,ResourceSaver.FLAG_COMPRESS)==OK
