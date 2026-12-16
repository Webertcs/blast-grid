extends "res://scripts/environment/sector_props.gd"

func manipulator() -> ArrayMesh:
	# Compact industrial arm mounted outside the safety rail.
	var shoulder := Vector3(0,0.75,-1.43)
	var elbow := Vector3(-0.71,1.8,-1.52)
	var wrist := Vector3(0.58,1.48,-0.64)
	drum(Vector3(0,0.5,-1.43),0.86,0.22,BLACK)
	drum(Vector3(0,0.64,-1.43),0.71,0.11,GOLD)
	rod(shoulder,elbow,0.42,ORANGE,PAINT)
	rod(elbow,wrist,0.36,GOLD,PAINT)
	for joint in [shoulder,elbow,wrist]:
		rod(joint-Vector3.BACK*0.27,joint+Vector3.BACK*0.27,0.48,IRON)
		rod(joint+Vector3.BACK*0.27,joint+Vector3.BACK*0.31,0.32,ALLOY)
		rod(joint+Vector3.BACK*0.30,joint+Vector3.BACK*0.34,0.14,BLACK)
	for s in [-1,1]:
		var off := Vector3(s*0.19,0,0)
		rod(wrist+off,wrist+off*1.6+Vector3.DOWN*0.36,0.115,BLACK)
		rod(wrist+off*1.6+Vector3.DOWN*0.36,wrist+off*0.76+Vector3.DOWN*0.59,0.11,ALLOY)
	var link := elbow+Vector3(-0.28,0.23,-0.12)
	rod(shoulder+Vector3.LEFT*0.2,link,0.07,BLACK)
	rod(link,wrist+Vector3.UP*0.21,0.07,BLACK)
	return finish()

func wall_bay(lab: bool) -> ArrayMesh:
	# Origin on the outside edge. Positive Z faces the playable floor.
	var signal_color := ICE if lab else AMBER
	var shell := BLUE if lab else IRON
	box(Vector3(0,1.04,-0.24),Vector3(3.96,2.08,0.6),shell,STEEL)
	for x in [-1.86,1.86]:
		box(Vector3(x,1,0.13),Vector3(0.21,2.13,0.46),INK if lab else BLACK)
		box(Vector3(x,1.72,0.36),Vector3(0.11,0.51,0.04),signal_color,LAMP)
	for j in 3:
		var y := 2.2+j*0.21
		rod(Vector3(-2,y,-0.56),Vector3(2,y,-0.56),0.17,ALLOY if j != 1 else shell)
		for x in [-1.54,1.54]:
			box(Vector3(x,y,-0.55),Vector3(0.09,0.22,0.24),BLACK)
	for s in [-1,1]:
		rod(Vector3(1.62*s,1.83,0.12),Vector3(1.31*s,0.47,0.31),0.09,BLACK)
		rod(Vector3(1.31*s,0.47,0.31),Vector3(0.48*s,0.19,0.34),0.09,BLACK)
	if lab:
		box(Vector3(0,1.24,0.28),Vector3(2.26,1.18,0.17),ALLOY)
		box(Vector3(0,1.24,0.375),Vector3(2.1,1.03,0.04),INK)
		for i in 12:
			var h := 0.15+0.53*absf(sin(i*2.3))
			box(Vector3(-0.87+i*0.102,0.86+h/2,0.4),Vector3(0.054,h,0.02),ICE if i%4 else UV_LIGHT,PULSE)
		for i in 6:
			box(Vector3(0.64,0.95+i*0.1,0.4),Vector3(0.51-0.09*(i%3),0.024,0.021),ICE,LAMP)
		box(Vector3(0,0.47,0.36),Vector3(2.36,0.21,0.46),EDGE)
	else:
		for x in [-1.23,1.23]:
			box(Vector3(x,1.18,0.22),Vector3(0.6,1.58,0.34),ALLOY,STEEL)
			for j in 6:
				box(Vector3(x,0.85+j*0.14,0.41),Vector3(0.45,0.075,0.04),BLACK)
			box(Vector3(x,0.58,0.418),Vector3(0.29,0.11,0.04),AMBER,PULSE)
		box(Vector3(0,1.17,0.25),Vector3(1.65,1.65,0.29),BLACK)
		ring(Vector3(0,1.17,0.42),1.57,ALLOY,STEEL,Basis(Vector3.RIGHT,PI/2))
	return finish()

func rotor() -> ArrayMesh:
	for i in 7:
		var a := i*TAU/7
		part("box",Vector3(cos(a),sin(a),0)*0.37,Vector3(0.53,0.145,0.06),ALLOY,STEEL,Basis(Vector3.BACK,a+0.32))
	rod(Vector3(0,0,-0.05),Vector3(0,0,0.09),0.31,GOLD)
	return finish()

func service_trench(lab: bool) -> ArrayMesh:
	# Rear of each module extends down into the service pit.
	box(Vector3(0,-1,-1.75),Vector3(4,0.28,3.5),INK)
	for i in 4:
		var z := -0.44-i*0.51
		rod(Vector3(-2,-0.36,z),Vector3(2,-0.36,z),0.37,BLUE if lab else IRON)
		for x in [-1.41,1.41]:
			rod(Vector3(x-0.065,-0.36,z),Vector3(x+0.065,-0.36,z),0.43,ALLOY)
		if lab or i == 1:
			rod(Vector3(-2,-0.175,z),Vector3(2,-0.175,z),0.04,ICE if lab else ORANGE,PULSE if lab else PAINT)
	box(Vector3(0,-0.22,-2.86),Vector3(3.96,0.64,0.98),IRON)
	for s in [-1,1]:
		vent(Vector3(s,0.109,-2.8),1.5,0.64,6)
		box(Vector3(s*1.89,0.075,-1.6),Vector3(0.17,0.19,3),ALLOY,STEEL)
	if lab:
		drum(Vector3(0,0.17,-1.21),1.2,0.45,BLUE)
		ring(Vector3(0,0.41,-1.21),1.12,ICE,PULSE)
		drum(Vector3(0,0.48,-1.21),0.72,0.41,ALLOY)
		drum(Vector3(0,0.70,-1.21),0.54,0.065,UV_LIGHT,LAMP)
	else:
		plate(Vector3(0,0.05,-1.21),Vector3(1.28,0.36,1.45),0.18,BLACK)
		drum(Vector3(0,0.3,-1.21),1.05,0.21,ORANGE)
		for i in 6:
			rod(Vector3(-0.6,0.38,-1.54+i*0.13),Vector3(0.6,0.38,-1.54+i*0.13),0.11,ALLOY)
	return finish()

func airlock(lab: bool) -> ArrayMesh:
	var tint := ICE if lab else AMBER
	box(Vector3(0,1.54,-0.14),Vector3(4.04,3.08,0.95),BLACK)
	for s in [-1,1]:
		box(Vector3(0.77*s,1.28,0.375),Vector3(1.5,2.56,0.12),BLUE if lab else IRON)
		box(Vector3(0.066*s,1.2,0.45),Vector3(0.036,2.4,0.038),tint,LAMP)
		box(Vector3(1.76*s,1.28,0.39),Vector3(0.45,2.56,0.25),ALLOY,STEEL)
		rod(Vector3(1.48*s,0.1,0.5),Vector3(1.48*s,1.84,0.5),0.086,tint,LAMP)
		rod(Vector3(1.48*s,1.84,0.5),Vector3(0.98*s,2.34,0.5),0.086,tint,LAMP)
		for j in 4:
			box(Vector3(1.75*s,0.42+j*0.41,0.523),Vector3(0.36,0.11,0.03),tint if lab else GOLD)
	rod(Vector3(-0.98,2.34,0.5),Vector3(0.98,2.34,0.5),0.086,tint,LAMP)
	return finish()

func electrodes() -> ArrayMesh:
	for i in 4:
		var a := i*PI/2
		var turn := Basis(Vector3.UP,a)
		part("box",turn*Vector3(0,0.06,0.62),Vector3(1.26,0.08,0.095),INK,STEEL,turn)
		part("box",turn*Vector3(0,0.105,0.62),Vector3(0.6,0.017,0.072),EDGE,STEEL,turn)
		drum(turn*Vector3(0.565,0.083,0.565),0.17,0.105,ALLOY,STEEL,8)
	for j in [-1,1]:
		rod(Vector3(-0.31,0.082,0.38*j),Vector3(0.31,0.082,0.38*j),0.046,INK)
	rod(Vector3(0.12,0.085,-0.32),Vector3(-0.14,0.085,0.015),0.078,EDGE)
	rod(Vector3(-0.14,0.085,0.015),Vector3(0.14,0.085,-0.015),0.078,EDGE)
	rod(Vector3(0.14,0.085,-0.015),Vector3(-0.12,0.085,0.32),0.078,EDGE)
	return finish()

func surge() -> ArrayMesh:
	var p := Vector3(-0.55,0,-0.5)
	for i in range(1,9):
		var q := Vector3(-0.55+i*0.1375,0.1+0.18*(i%2),-0.5+i*0.125+sin(i*3.8)*0.13)
		rod(p,q,0.047,Color("#E3F7FF"),LAMP)
		if not low:
			rod(q+Vector3(0.16,0.06,-0.11),q+Vector3(0.24,0.17,-0.17),0.022,AMBER,LAMP)
		p = q
	return finish()
