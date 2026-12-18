extends RefCounted

const EXTRA = preload("res://assets/lab23/containment.res")
const KIT = preload("res://scripts/environment/perimeter.gd")
const FINISH = preload("res://scripts/environment/quarantine.gdshader")
var meshes := {}
var surfaces := {}
var grain
var low
var kit
var art

func _init(owner,lightweight):
	art = owner
	low = lightweight
	var noise = FastNoiseLite.new()
	noise.frequency = .018
	noise.fractal_octaves = 5
	noise.seed = 411
	var side = 256 if low else 512
	var image = noise.get_seamless_image(side,side)
	image.convert(Image.FORMAT_RGB8)
	var pixels = image.get_data()
	for k in range(1,pixels.size(),3):
		pixels[k] = 0
	image.set_data(side,side,false,Image.FORMAT_RGB8,pixels)
	var rng = RandomNumberGenerator.new()
	rng.seed = 914
	for i in side*2:
		var pt = Vector2i(rng.randi_range(0,side),rng.randi_range(0,side))
		var angle = rng.randf_range(-.47,.47)+(PI*.5 if i%3==0 else 0.)
		for j in rng.randi_range(3,side/10):
			var uv = (pt+Vector2i(Vector2.RIGHT.rotated(angle)*j))%side
			uv.x = posmod(uv.x,side)
			uv.y = posmod(uv.y,side)
			var c = image.get_pixel(uv.x,uv.y)
			c.g = rng.randf_range(.67,.98)
			image.set_pixel(uv.x,uv.y,c)
	image.generate_mipmaps()
	grain = ImageTexture.create_from_image(image)

func surface(src,deck):
	var id = [src.get_instance_id(),deck]
	if not surfaces.has(id):
		var mat = ShaderMaterial.new()
		mat.shader = FINISH
		mat.set_shader_parameter("grime",grain)
		mat.set_shader_parameter("base_map",src.albedo_texture)
		mat.set_shader_parameter("details",src.normal_texture)
		mat.set_shader_parameter("orm",src.roughness_texture)
		mat.set_shader_parameter("deck",deck)
		mat.set_shader_parameter("trim",src.resource_name.begins_with("MI_"))
		mat.set_shader_parameter("exposure",1.52 if deck else 1.26)
		surfaces[id] = mat
	return surfaces[id]

func mesh(key):
	if not meshes.has(key):
		var index = EXTRA.find_item_by_name(key)
		var source = EXTRA.get_item_mesh(index) if index>=0 else art.LIB.get_item_mesh(art.LIB.find_item_by_name(key))
		var copy = source.duplicate()
		for i in copy.get_surface_count():
			var src = copy.surface_get_material(i)
			if src is StandardMaterial3D and src.normal_texture and src.roughness_texture and src.albedo_texture:
				copy.surface_set_material(i,surface(src,key.begins_with("Platform_")))
		meshes[key] = copy
	return meshes[key]

func part(body,geo,at):
	var prop = MeshInstance3D.new()
	prop.mesh = geo
	prop.position = at
	prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(prop)
	return prop

func chamber(body,damaged):
	body.get_child(0).hide()
	for i in 2:
		var glass = i==0
		var mat = ShaderMaterial.new()
		mat.shader = preload("res://scripts/environment/vessel.gdshader")
		mat.set_shader_parameter("grain",grain)
		mat.set_shader_parameter("glass",glass)
		mat.set_shader_parameter("fracture",1. if damaged else 0.)
		var tube = CylinderMesh.new()
		tube.radial_segments = 16 if low else 32
		tube.top_radius = .498 if glass else .458
		tube.bottom_radius = tube.top_radius
		tube.height = 1.29 if glass else (.58 if damaged else 1.11)
		tube.material = mat
		part(body,tube,Vector3.UP*(-.45+tube.height*.5))
		mat.render_priority = 2 if glass else 1
	for y in [-.49,.88]:
		kit.drum(Vector3.UP*y,1.19,.18,KIT.IRON,KIT.STEEL)
		kit.ring(Vector3.UP*(y+.077),1.21,KIT.ALLOY)
		kit.bolts(Vector3.UP*(y+.09),.36,.36,.08)
	kit.drum(Vector3.UP*1.01,.86,.13,KIT.BLACK)
	kit.ring(Vector3.UP*1.08,.72,Color("#b07d27") if damaged else Color("#6abdaa"),KIT.LAMP)
	kit.drum(Vector3.UP*1.066,.52,.04,KIT.IRON)
	for i in 5:
		kit.box(Vector3(0,1.092,(i-2)*.074),Vector3(.36,.021,.029),KIT.ALLOY,KIT.STEEL)
	for side in [-1,1]:
		var a = Vector3(side*.55,-.51,-.16)
		kit.rod(a,a+Vector3.UP*1.42,.12,KIT.ALLOY)
		kit.rod(a+Vector3.UP*.33,a+Vector3.UP*.68,.16,KIT.BLACK)
		for k in 3:
			var q = a+Vector3(0,.95+k*.11,0)
			kit.rod(q,q+Vector3(-side*.4,.22,-.31),.059,Color("#564534"))
	for i in 10:
		var t = i*.52
		var pt = Vector3(.145*cos(t),-.27+i*.098,.216*sin(t))
		kit.drum(pt,.41-i*.014,.104,Color("#9f3a1d"),KIT.PAINT,8)
		kit.rod(pt,pt+Vector3(.15*sin(t),.14,.18*cos(t)),.042,KIT.IRON)
		if damaged and i<6:
			var q = Vector3(.07*sin(i*11.),i*.11,.501)
			kit.rod(q,q+Vector3(.09*sin(i*6.),.11,-.008),.014,Color("#c8d9cc"))
			kit.rod(q,q+Vector3(-.14,.038,-.021),.009,Color("#a4cfc9"))
	part(body,kit.finish(),Vector3.ZERO)

func hardware(door):
	var block = door.body.get_child(0)
	block.material_override = mesh("Prop_Crate4").surface_get_material(0)
	for s in [-1,1]:
		var x = s*.59
		kit.box(Vector3(x,-.555,0),Vector3(.17,.04,1.45),KIT.IRON,KIT.STEEL)
		for j in 7:
			kit.box(Vector3(x,-.526,j*.2-.6),Vector3(.13,.017,.071),KIT.ALLOY,KIT.STEEL,.41)
	part(door.body,kit.finish(),Vector3.ZERO)
	for s in [-1,1]:
		var x = s*.56
		for y in [-.35,.18,.49]:
			kit.box(Vector3(x,y,.75),Vector3(.19,.17,.08),KIT.IRON,KIT.STEEL)
		kit.rod(Vector3(x,-.51,.79),Vector3(x,.59,.79),.111,KIT.ALLOY)
		kit.rod(Vector3(x,-.46,.79),Vector3(x,.09,.79),.164,KIT.IRON)
		for j in 4:
			kit.box(Vector3(x,.681,j*.34-.52),Vector3(.23,.035,.096),KIT.GOLD,KIT.PAINT,s*.56)
		kit.box(Vector3(s*.2,.14,.749),Vector3(.34,.64,.03),KIT.BLACK)
		for i in 5:
			kit.box(Vector3(s*.2,.38-i*.123,.775),Vector3(.27,.041,.041),KIT.ALLOY,KIT.STEEL)
	part(block,kit.finish(),Vector3.ZERO)

func spill(pool):
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://scripts/environment/seepage.gdshader")
	mat.set_shader_parameter("grain",grain)
	pool.disk.material_override = mat
	if not low:
		var glow = OmniLight3D.new()
		glow.position.y = .47
		glow.light_color = Color("#a8cc63")
		glow.omni_range = 2.28
		glow.light_energy = .0
		pool.disk.add_child(glow)
		pool.glow = glow
		art.mist(pool.at+Vector3(.24,.14,-.44))
	pool.surface = mat
