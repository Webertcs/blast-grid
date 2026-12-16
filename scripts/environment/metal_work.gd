extends RefCounted
## Bake coloured hard-surface parts into one indexed mesh per reusable prop.
## Vertex alpha carries the finish code, not transparency.
const PAINT = 0.0
const STEEL = 0.3
const LAMP = 0.65
const PULSE = 1.0
var palette: ShaderMaterial
var low: bool
var forms := {}
var builder: SurfaceTool
var vertex_count := 0

func _init(reduced: bool) -> void:
	low = reduced
	var cube := BoxMesh.new()
	forms["box"] = cube.get_mesh_arrays()
	for sides in [8,16,24]:
		var drum := CylinderMesh.new()
		drum.height = 1.0
		drum.radial_segments = sides
		drum.rings = 0
		forms[sides] = drum.get_mesh_arrays()
	var hoop := TorusMesh.new()
	hoop.outer_radius = 0.5
	hoop.inner_radius = 0.40
	hoop.rings = 16 if low else 24
	hoop.ring_segments = 6
	forms["ring"] = hoop.get_mesh_arrays()
	palette = metal_finish()
	begin()

func metal_finish() -> ShaderMaterial:
	var metal := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform float activity = 0.0;
uniform float pitch = 3.1;
varying vec3 world;
void vertex(){
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment(){
	vec4 wear = texture(grain, UV);
	float steel = step(0.15,COLOR.a);
	float lamp = step(0.5,COLOR.a);
	float pulse = step(0.9,COLOR.a);
	float age = (wear.r - 0.5) * 0.34 + (wear.g - 0.5) * 0.12;
	// Contact darkening on the deck below each fixed station.
	vec2 axis = abs(mod(world.xz + pitch*0.5, pitch) - pitch*0.5);
	float edge = max(axis.x,axis.y);
	float shadow = (1.0 - smoothstep(0.92,1.26,edge)) * (1.0-step(0.05,world.y)) * step(-0.02,world.y);
	float patina = (1.0-smoothstep(0.06,0.29,wear.r)) * 0.17;
	ALBEDO = COLOR.rgb * (1.0 + age - patina) * (1.0 - shadow*0.38);
	ROUGHNESS = clamp(0.77 - steel*0.25 + age, 0.37, 0.92);
	METALLIC = mix(0.18,0.60,steel) * (1.0-lamp);
	AO = (0.76 + 0.24*wear.r) * (1.0 - shadow*0.36);
	NORMAL_MAP = texture(relief,UV).rgb;
	NORMAL_MAP_DEPTH = 0.22;
	EMISSION = COLOR.rgb * lamp * (1.1 + pulse*activity);
}
"""
	metal.shader = shader
	var size := 128 if low else 256
	var noise := FastNoiseLite.new()
	noise.seed = 221
	noise.frequency = 0.088
	noise.fractal_octaves = 4
	var grain := noise.get_seamless_image(size,size)
	grain.convert(Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 279
	for i in size * 2:
		var x := rng.randi_range(0,size-1)
		var y := rng.randi_range(0,size-1)
		var length := rng.randi_range(2, floori(size / 7.0))
		var tint := rng.randf_range(0.14,0.85)
		for j in length:
			var px := (x + j) % size
			var py := (y + floori(j * 0.19)) % size
			var tone := grain.get_pixel(px,py)
			tone.g = tint
			grain.set_pixel(px,py,tone)
	var relief := grain.duplicate() as Image
	relief.bump_map_to_normal_map(1.4)
	grain.generate_mipmaps()
	relief.generate_mipmaps()
	metal.set_shader_parameter("grain",ImageTexture.create_from_image(grain))
	metal.set_shader_parameter("relief",ImageTexture.create_from_image(relief))
	return metal

func begin() -> void:
	vertex_count = 0
	builder = SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	builder.set_material(palette)

func finish() -> ArrayMesh:
	var mesh := builder.commit()
	begin()
	return mesh

func part(form: Variant, at: Vector3, size: Vector3, tint: Color, finish_code: float, rotation: Basis) -> void:
	var data: Array = forms[form]
	var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	var tangents: PackedFloat32Array = data[Mesh.ARRAY_TANGENT]
	var tex: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var base := vertex_count
	var color := tint.srgb_to_linear()
	color.a = finish_code
	var uv_scale := Vector2(maxf(size.x,size.z),maxf(size.y,size.z)) * 0.62
	for i in vertices.size():
		var t := i*4
		var tangent := Vector3(tangents[t],tangents[t+1],tangents[t+2])
		builder.set_color(color)
		builder.set_normal(rotation * (normals[i]/size).normalized())
		builder.set_tangent(Plane(rotation * tangent,tangents[t+3]))
		builder.set_uv(tex[i]*uv_scale + Vector2(at.x,at.z))
		builder.add_vertex(at + rotation * (vertices[i]*size))
	for i in indices:
		builder.add_index(base+i)
	vertex_count += vertices.size()

func box(at: Vector3, size: Vector3, color: Color, finish_code := PAINT, angle := 0.0) -> void:
	part("box",at,size,color,finish_code,Basis(Vector3.UP,angle))

func drum(at: Vector3, diameter: float, height: float, color: Color, finish_code := STEEL, sides := 16) -> void:
	part(sides,at,Vector3(diameter,height,diameter),color,finish_code,Basis.IDENTITY)

func ring(at: Vector3, diameter: float, color: Color, finish_code := STEEL, orientation := Basis.IDENTITY) -> void:
	part("ring",at,Vector3(diameter,diameter*0.64,diameter),color,finish_code,orientation)

func rod(a: Vector3,b: Vector3,width: float,color: Color,finish_code := STEEL) -> void:
	var delta := b-a
	part(8,(a+b)*0.5,Vector3(width,delta.length(),width),color,finish_code,Basis(Quaternion(Vector3.UP,delta.normalized())))

func plate(at: Vector3, size: Vector3, cut: float, color: Color, finish_code := PAINT) -> void:
	# Central spine, two inset edges and four diagonal chamfers.
	box(at,Vector3(size.x-2*cut,size.y,size.z),color,finish_code)
	for side in [-1,1]:
		box(at+Vector3(side*(size.x-cut)/2,0,0),Vector3(cut,size.y,size.z-2*cut),color,finish_code)
		for edge in [-1,1]:
			box(at+Vector3(side*(size.x/2-cut),-0.001,edge*(size.z/2-cut)),Vector3(cut*1.414,size.y,cut*1.414),color,finish_code,PI/4)
