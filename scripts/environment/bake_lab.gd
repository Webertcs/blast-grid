extends SceneTree
## Offline conversion only. Keep the source archive outside the import pipeline.
const BASE = "res://assets/external/quaternius/"
const PARTS = ["Platforms/Platform_DarkPlates","Platforms/Platform_3Plates","Props/Prop_Crate4","Props/Prop_Computer","Props/Prop_Barrel_Large","Props/Prop_Vent_Big","Columns/Column_Round","Walls/WallBand_Straight","Platforms/Door_Frame_Square","Platforms/Door_Metal","Walls/ShortWall_MetalPlates_Straight","Props/Prop_AccessPoint","Props/Prop_Clamp","Props/Prop_ItemHolder","Props/Prop_Vent_Small","cryo"]
var library := MeshLibrary.new()
var textures := {}
var materials := {}

func compact(texture: Texture2D) -> Texture2D:
	if not texture:
		return null
	var img := texture.get_image().duplicate() as Image
	var key := hash(img.get_data())
	if not textures.has(key):
		print("Map ",img.get_size())
		var size := 512 if library.get_last_unused_item_id()==PARTS.size()-1 or img.get_width()==2000 else 1024
		if img.get_width()>size:
			img.resize(size,size,Image.INTERPOLATE_LANCZOS)
		img.convert(Image.FORMAT_RGB8)
		img.generate_mipmaps()
		textures[key] = ImageTexture.create_from_image(img)
	return textures[key]

func display_material() -> ShaderMaterial:
	var screen := ShaderMaterial.new()
	screen.shader = Shader.new()
	screen.shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
void fragment() {
	vec2 p = fract(UV * 5.0);
	float line = step(0.76, fract(p.y * 9.0));
	float bar = step(0.32, fract(p.x * 14.0)) * step(p.y, 0.48 + 0.18 * sin(floor(p.x * 14.0) * 2.5));
	float info = p.x < 0.52 ? bar : line * step(p.x,0.91);
	ALBEDO = vec3(0.012,0.032,0.043) + vec3(0.13,0.34,0.38)*info;
}
"""
	return screen

func bake_item(item: String) -> bool:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var path := BASE+"glTF/"+item+".gltf"
	var err: int
	if item=="cryo":
		err = doc.append_from_file("res://assets/external/cryo_pod/sci-fi-cryo-pod.glb",state)
	else:
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		for image in data.images:
			image.uri = "../../Textures/"+image.uri.replace("_Red.png",".png")
		err = doc.append_from_buffer(JSON.stringify(data).to_utf8_buffer(),path.get_base_dir()+"/",state)
	if err != OK:
		return false
	var scene := doc.generate_scene(state)
	var nodes := scene.find_children("*","MeshInstance3D",true,false)
	if nodes.size()!=1:
		print("Unexpected node count ",item,nodes.size())
		scene.free()
		return false
	var mesh: ArrayMesh = nodes[0].mesh
	print(item," ",mesh.get_aabb()," ",mesh.get_faces().size()/3," ",nodes[0].transform)
	for i in mesh.get_surface_count():
		var mat := mesh.surface_get_material(i) as StandardMaterial3D
		var key := "pod" if item=="cryo" else mat.resource_name
		if key == "M_Decal_Screen" and not materials.has(key):
			materials[key] = display_material()
		if not materials.has(key):
			print("Material ",key)
			mat.albedo_texture = compact(mat.albedo_texture)
			mat.normal_texture = compact(mat.normal_texture)
			mat.metallic_texture = compact(mat.metallic_texture)
			mat.roughness_texture = compact(mat.roughness_texture)
			mat.ao_texture = compact(mat.ao_texture)
			mat.metallic = minf(mat.metallic,0.52)
			mat.roughness = 0.87
			mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
			materials[key] = mat
		mesh.surface_set_material(i,materials[key])
	var idx := library.get_last_unused_item_id()
	library.create_item(idx)
	library.set_item_name(idx,item.get_file())
	library.set_item_mesh(idx,mesh)
	scene.free()
	return true

func _initialize():
	for item in PARTS:
		if not bake_item(item):
			quit(1)
			return
	var result := ResourceSaver.save(library,"res://assets/lab23/equipment.res",ResourceSaver.FLAG_COMPRESS)
	print("Saved ",result," maps ",textures.size()," materials ",materials.size())
	quit(result)
