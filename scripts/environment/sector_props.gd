extends "res://scripts/environment/metal_work.gd"

const BLACK = Color("#101820")
const IRON = Color("#3A4754")
const ALLOY = Color("#8495A1")
const EDGE = Color("#C0CED2")
const GOLD = Color("#F1AD25")
const ORANGE = Color("#C76018")
const AMBER = Color("#FF9C35")
const BLUE = Color("#152F49")
const ICE = Color("#43E4FF")
const UV_LIGHT = Color("#A081FF")
const INK = Color("#0B192C")

func vent(at: Vector3, w: float, d: float, bars: int) -> void:
	box(at,Vector3(w,0.016,d),BLACK)
	for i in bars:
		var dz := ((i+0.5)/bars-0.5)*d
		box(at+Vector3(0,0.012,dz),Vector3(w*0.9,0.012,d/bars*0.34),IRON,STEEL)

func bolts(at: Vector3, x: float, z: float, diameter := 0.066) -> void:
	if low:
		return
	for dx in [-x,x]:
		for dz in [-z,z]:
			drum(at+Vector3(dx,0,dz),diameter,0.018,ALLOY,STEEL,8)

func floor_tile(lab: bool, style: int) -> ArrayMesh:
	var paint: Color = [Color("#41505C"),Color("#394754"),Color("#46535B")][style]
	if lab:
		paint = [Color("#29405A"),Color("#2C465E"),Color("#314B64")][style]
	box(Vector3.ZERO,Vector3(1.534,0.012,1.534),paint)
	if lab:
		for s in [-1,1]:
			box(Vector3(0.65*s,0.009,0.6*s),Vector3(0.024,0.005,0.26),ALLOY,STEEL)
			box(Vector3(0.54*s,0.009,0.72*s),Vector3(0.22,0.005,0.024),ALLOY,STEEL)
		if style == 1:
			box(Vector3(-0.63,0.009,0),Vector3(0.08,0.006,0.62),INK)
			box(Vector3(-0.63,0.014,0),Vector3(0.018,0.004,0.44),Color("#389EB9"),PULSE)
	else:
		bolts(Vector3(0,0.007,0),0.66,0.66,0.042)
		if style == 1:
			for i in 3:
				box(Vector3(0.47+i*0.055,0.01,0.59),Vector3(0.02,0.006,0.12),ALLOY,STEEL,0.32)
	if style == 2:
		vent(Vector3(0,0.012,-0.53),0.58,0.27,5)
	return finish()

func machine(style: int) -> ArrayMesh:
	# Reinforced service housing. All elevations are relative to the floor.
	plate(Vector3(0,0.13,0),Vector3(1.84,0.26,1.84),0.13,BLACK)
	box(Vector3(0,0.78,0),Vector3(1.54,1.18,1.54),IRON,STEEL)
	for x in [-0.73,0.73]:
		for z in [-0.73,0.73]:
			box(Vector3(x,0.8,z),Vector3(0.29,1.22,0.29),ALLOY,STEEL)
			box(Vector3(x,0.39,z),Vector3(0.32,0.17,0.32),GOLD)
		for j in [-0.28,0.28]:
			rod(Vector3(x,0.36,j),Vector3(x,1.4,j),0.18,BLACK)
			rod(Vector3(x,0.71,j),Vector3(x,0.82,j),0.21,ORANGE)
	box(Vector3(0,0.83,0.79),Vector3(1.02,0.76,0.1),BLACK)
	for j in 4:
		box(Vector3(0,0.64+j*0.124,0.86),Vector3(0.88,0.052,0.06),ALLOY,STEEL)
	plate(Vector3(0,1.375,0),Vector3(1.84,0.15,1.84),0.15,BLACK)
	plate(Vector3(0,1.493,0),Vector3(1.74,0.10,1.74),0.18,Color("#65717A"),STEEL)
	plate(Vector3(0,1.548,0),Vector3(1.38,0.042,1.38),0.14,IRON)
	if style == 3:
		for side in [-1,1]:
			drum(Vector3(0.32*side,1.65,0),0.52,0.16,BLACK)
			drum(Vector3(0.32*side,1.75,0),0.41,0.07,GOLD,PAINT,8)
			drum(Vector3(0.32*side,1.8,0),0.24,0.05,ALLOY)
	elif style == 0:
		vent(Vector3(0,1.575,-0.08),0.92,0.82,7)
	elif style == 1:
		drum(Vector3(0,1.582,-0.06),1.04,0.027,BLACK)
		ring(Vector3(0,1.605,-0.06),0.94,ALLOY)
		drum(Vector3(0,1.601,-0.06),0.56,0.055,IRON,STEEL,8)
		drum(Vector3(0,1.63,-0.06),0.28,0.02,GOLD,PAINT,8)
	else:
		for x in [-0.31,0,0.31]:
			rod(Vector3(x,1.566,-0.45),Vector3(x,1.566,0.32),0.16,ALLOY)
			box(Vector3(x,1.59,-0.26),Vector3(0.2,0.12,0.085),BLACK)
	bolts(Vector3(0,1.55,0),0.68,0.68,0.087)
	box(Vector3(0,1.574,0.536),Vector3(0.67,0.04,0.14),BLACK)
	box(Vector3(-0.06,1.597,0.536),Vector3(0.32,0.012,0.048),AMBER,PULSE)
	for s in [-1,1]:
		box(Vector3(s*0.785,1.552,0),Vector3(0.073,0.024,0.63),GOLD)
	return finish()

func pod(style: int) -> ArrayMesh:
	plate(Vector3(0,0.12,0),Vector3(1.84,0.24,1.84),0.2,BLUE,STEEL)
	drum(Vector3(0,0.27,0),1.73,0.18,INK)
	drum(Vector3(0,0.35,0),1.52,0.07,ICE,LAMP)
	drum(Vector3(0,0.407,0),1.36,0.08,BLUE)
	# Suspended prototypes: optical core, armature or processor stack.
	rod(Vector3(0,0.42,0),Vector3(0,1.04,0),0.21,ALLOY)
	if style == 0:
		plate(Vector3(0,1.09,-0.19),Vector3(0.75,0.45,0.54),0.12,EDGE)
		box(Vector3(0,1.2,0.066),Vector3(0.6,0.22,0.09),INK)
		box(Vector3(0,1.23,0.116),Vector3(0.41,0.065,0.015),ICE,PULSE)
		box(Vector3(0,1.32,-0.12),Vector3(0.58,0.035,0.17),INK)
		for x in [-0.15,0.15]:
			box(Vector3(x,1.344,-0.12),Vector3(0.14,0.015,0.049),ICE,PULSE)
		for x in [-0.42,0.42]:
			drum(Vector3(x,0.87,0),0.21,0.32,ALLOY,STEEL,8)
	elif style == 1:
		for a in [-0.21,0.0,0.21]:
			box(Vector3(a,1.25,0),Vector3(0.115,0.11,0.39),INK,STEEL)
			box(Vector3(a,1.31,0),Vector3(0.043,0.01,0.27),UV_LIGHT,PULSE)
		for j in 3:
			drum(Vector3(0,0.69+0.22*j,0),0.69,0.14,ALLOY,STEEL,8)
			drum(Vector3(0,0.78+0.22*j,0),0.51,0.046,UV_LIGHT,PULSE,8)
	else:
		drum(Vector3(0,1.16,-0.2),0.68,0.2,ALLOY,STEEL,8)
		drum(Vector3(0,1.27,-0.2),0.5,0.08,INK,STEEL,8)
		drum(Vector3(0,1.32,-0.2),0.32,0.035,ICE,PULSE,8)
		rod(Vector3(0,1,0),Vector3(0,1,0.33),0.65,IRON)
		rod(Vector3(0,1,0.32),Vector3(0,1,0.36),0.4,ICE,PULSE)
		rod(Vector3(-0.39,1.02,-0.12),Vector3(0.39,1.02,-0.12),0.13,BLACK)
	for s in [-1,1]:
		for z in [-0.55,0.55]:
			box(Vector3(0.55*s,1.53,z),Vector3(0.24,0.13,0.18),BLUE,STEEL,0.785*sign(z)*s)
			box(Vector3(0.55*s,1.603,z),Vector3(0.1,0.024,0.059),ICE,LAMP,0.785*sign(z)*s)
		box(Vector3(0.74*s,0.93,0),Vector3(0.14,1.19,0.26),ALLOY,STEEL)
		box(Vector3(0.74*s,0.98,0.14),Vector3(0.038,0.74,0.024),ICE,LAMP)
		rod(Vector3(0.52*s,0.39,-0.39),Vector3(0.52*s,1.5,-0.39),0.082,INK)
	ring(Vector3(0,1.46,0),1.57,INK)
	ring(Vector3(0,1.50,0),1.45,Color("#268CA9"),PULSE)
	ring(Vector3(0,1.555,0),1.56,ALLOY)
	box(Vector3(0,0.35,0.77),Vector3(0.67,0.28,0.25),IRON)
	box(Vector3(0,0.5,0.77),Vector3(0.48,0.023,0.14),ICE,PULSE)
	return finish()

func case_mesh(lab: bool, variant: int) -> ArrayMesh:
	var paint: Color = [ORANGE,Color("#D37A20")][variant]
	if lab:
		paint = [Color("#754BB3"),Color("#624595")][variant]
	plate(Vector3.ZERO,Vector3(1.76,1.18,1.15),0.10,paint)
	for s in [-1,1]:
		box(Vector3(0,s*0.547,0),Vector3(1.8,0.088,1.2),INK if lab else IRON,STEEL)
		for z in [-0.5,0.5]:
			box(Vector3(s*0.81,0,z),Vector3(0.18,1.29,0.22),EDGE if lab else IRON,STEEL)
		box(Vector3(s*0.45,0.04,0.575),Vector3(0.18,0.91,0.07),BLACK)
		box(Vector3(s*0.45,0.22,0.61),Vector3(0.135,0.22,0.02),ALLOY)
	plate(Vector3(0,0.601,0),Vector3(1.56,0.054,1.05),0.11,paint)
	if lab:
		plate(Vector3(0,0.632,0),Vector3(0.93,0.016,0.6),0.12,INK)
		for s in [-1,1]:
			box(Vector3(s*0.6,0.629,0),Vector3(0.076,0.027,0.79),EDGE)
			box(Vector3(s*0.6,0.646,0),Vector3(0.04,0.009,0.5),UV_LIGHT,LAMP)
		for j in 3:
			drum(Vector3((j-1)*0.215,0.646,0),0.135,0.017,UV_LIGHT,LAMP,8)
		box(Vector3(0,0,0.59),Vector3(0.52,0.08,0.04),UV_LIGHT,LAMP)
	else:
		for x in [-0.51,0.51]:
			box(Vector3(x,0.63,0),Vector3(0.14,0.028,1.08),BLACK)
			box(Vector3(x,0.646,0.29),Vector3(0.19,0.022,0.15),ALLOY,STEEL)
		# Recessed hazard stencil on the lid, readable from above.
		box(Vector3(0,0.634,0),Vector3(0.64,0.016,0.61),Color("#873D17"))
		for s in [-1,1]:
			box(Vector3(0.13*s,0.648,-0.018),Vector3(0.066,0.012,0.50),GOLD,PAINT,0.54*s)
		box(Vector3(0,0.648,0.185),Vector3(0.55,0.014,0.066),GOLD)
		box(Vector3(0,0.649,0),Vector3(0.037,0.015,0.122),GOLD)
		bolts(Vector3(0,0.633,0),0.66,0.38)
	# White serial sticker and dark barcode.
	box(Vector3(0,0.28,0.585),Vector3(0.38,0.19,0.03),EDGE)
	for j in 6:
		box(Vector3(-0.145+0.055*j,0.28,0.604),Vector3(0.018+0.012*(j%2),0.12,0.01),BLACK)
	return finish()
