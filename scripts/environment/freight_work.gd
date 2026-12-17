extends "res://scripts/environment/perimeter.gd"

const OXIDE = Color("#8D5432")
const PALE = Color("#D8CFAB")
const SAFETY = Color("#DDA339")

func finish_material(shader: Shader) -> ShaderMaterial:
	var mat = ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("grain",palette.get_shader_parameter("grain"))
	return mat

func container(style:int):
	var paint = [Color("#566343"),Color("#445442"),Color("#485358")][style]
	plate(Vector3(0,.67,0),Vector3(1.41,1.32,1.41),.078,paint)
	for i in range(-5,6,2 if low else 1):
		var x = i*.105
		box(Vector3(x,1.345,0),Vector3(.065,.045,1.16),paint,STEEL)
		box(Vector3(x,.66,.709),Vector3(.064,1.13,.035),paint,STEEL)
	for s in [-1,1]:
		box(Vector3(s*.66,.7,0),Vector3(.11,1.37,1.46),IRON,STEEL)
		box(Vector3(0,1.365,s*.651),Vector3(1.46,.082,.12),IRON,STEEL)
		box(Vector3(s*.31,.71,.736),Vector3(.056,1.16,.043),ALLOY,STEEL)
		box(Vector3(s*.23,.51,.753),Vector3(.21,.059,.05),BLACK)
		box(Vector3(s*.31,.68,.754),Vector3(.099,.106,.038),IRON)
		box(Vector3(s*.64,1.391,0),Vector3(.028,.013,1.18),ALLOY,STEEL)
		for j in [-1,1]:
			var corner=Vector3(.638*s,1.39,.638*j)
			box(corner,Vector3(.196,.09,.195),ALLOY,STEEL)
			box(corner+Vector3.UP*.05,Vector3(.09,.02,.062),BLACK)
			if not low:
				drum(Vector3(.63*s,1.407,.45*j),.049,.024,EDGE,STEEL,8)
				box(Vector3(s*.68,1.407,j*.31),Vector3(.049,.015,.103),OXIDE)
	# Weathered ID stencil and locking rail.
	box(Vector3(0,1.382,.39),Vector3(1.16,.043,.113),BLACK)
	box(Vector3(-.25,1.402,-.29),Vector3(.46,.032,.25),PALE)
	for i in (4 if low else 8):
		box(Vector3(-.434+i*.051,1.424,-.29),Vector3(.013+.01*(i%3),.015,.15),BLACK)
	for i in 3+style:
		box(Vector3(-.46+i*.102,1.413,.39),Vector3(.054,.016,.105),SAFETY,PAINT,.37)
	box(Vector3(.37,1.417,.39),Vector3(.14,.014,.033),Color("#E03B21"),LAMP)
	return finish()

func transport_seal():
	plate(Vector3(0,.523,0),Vector3(1.18,.062,1.05),.09,IRON,STEEL)
	plate(Vector3(0,.56,0),Vector3(.83,.052,.77),.08,BLACK)
	for s in [-1,1]:
		box(Vector3(s*.48,.579,0),Vector3(.109,.079,1.146),SAFETY)
		box(Vector3(s*.48,.27,.615),Vector3(.108,.65,.052),SAFETY)
		box(Vector3(s*.48,.19,.64),Vector3(.157,.218,.067),IRON,STEEL)
		box(Vector3(s*.48,.21,.683),Vector3(.094,.063,.034),PALE)
		for j in [-1,1]:
			box(Vector3(s*.49,.59,j*.4),Vector3(.166,.079,.15),ALLOY,STEEL)
			box(Vector3(s*.49,.636,j*.4),Vector3(.086,.021,.067),BLACK)
		box(Vector3(.14*s,.605,-.02),Vector3(.048,.02,.545),SAFETY,LAMP,.55*s)
	box(Vector3(0,.605,.214),Vector3(.57,.022,.045),SAFETY,LAMP)
	box(Vector3(0,.61,-.03),Vector3(.058,.021,.18),PALE)
	box(Vector3(0,.61,.119),Vector3(.057,.022,.047),PALE)
	box(Vector3(.17,.6,.324),Vector3(.24,.019,.075),PALE)
	for i in 3:
		box(Vector3(-.26+i*.056,.601,.32),Vector3(.027,.02,.074),ALLOY)
	return finish()

func machinery():
	for s in [-1,1]:
		box(Vector3(0,.048,.657*s),Vector3(1.544,.093,.18),BLACK)
		box(Vector3(0,.103,.69*s),Vector3(1.51,.038,.056),ALLOY,STEEL)
		box(Vector3(.39,.105,.601*s),Vector3(.171,.028,.044),AMBER,LAMP)
		for x in [-.62,.62]:
			box(Vector3(x,.102,.654*s),Vector3(.134,.066,.19),IRON,STEEL)
			if not low:
				drum(Vector3(x,.14,.65*s),.046,.02,EDGE,STEEL,8)
	for i in range(-3,4):
		var x = i*.215
		rod(Vector3(x,.02,-.586),Vector3(x,.02,.586),.126,ALLOY)
	return finish()
