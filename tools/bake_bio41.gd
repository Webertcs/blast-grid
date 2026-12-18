extends "res://scripts/environment/bake_lab.gd"

# The extra props are narrow and peripheral. Share 512px atlases.
func compact(texture:Texture2D) -> Texture2D:
	if not texture:
		return null
	var img = texture.get_image().duplicate()
	var key = hash(img.get_data())
	if not textures.has(key):
		img.resize(512,512,Image.INTERPOLATE_LANCZOS)
		img.convert(Image.FORMAT_RGB8)
		img.generate_mipmaps()
		textures[key] = ImageTexture.create_from_image(img)
	return textures[key]

func _initialize():
	for part in ["Columns/Column_Pipes","Props/Prop_Cable_3","Props/Prop_PipeHolder","Props/Prop_Vent_Wide"]:
		if not bake_item(part):
			quit(1)
			return
	quit(ResourceSaver.save(library,"res://assets/lab23/containment.res",ResourceSaver.FLAG_COMPRESS))
