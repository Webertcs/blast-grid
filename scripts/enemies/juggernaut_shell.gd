extends RefCounted

static func build(root,core,k):
	var paint = Color("#626D59")
	k.plate(Vector3(0,0.08,0),Vector3(1.14,0.66,1.15),0.18,k.BLACK)
	k.plate(Vector3(0,0.55,0),Vector3(1.32,0.67,1.16),0.17,paint)
	for s in [-1,1]:
		k.plate(Vector3(s*0.51,-0.21,0),Vector3(0.44,0.55,1.39),0.1,k.IRON)
		for i in range(-3,4):
			k.box(Vector3(s*0.51,-0.18,i*0.185),Vector3(0.5,0.58,0.09),k.BLACK)
		k.plate(Vector3(s*0.76,0.7,0),Vector3(0.54,0.63,1.32),0.11,paint)
		# Paired ram cylinders terminate in three-toed impact gauntlets.
		var elbow = Vector3(s*.952,.535,.19)
		var wrist = Vector3(s*.887,.26,.838)
		k.rod(elbow-Vector3(.23,0,0),elbow+Vector3(.23,0,0),.458,k.BLACK)
		k.rod(elbow-Vector3(.24,0,0),elbow+Vector3(.24,0,0),.271,k.ALLOY)
		for j in [-1,1]:
			var offset = Vector3(j*.124,.067,0)
			k.rod(elbow+offset,wrist+offset,.118,k.EDGE)
			k.rod(elbow+offset,elbow.lerp(wrist,.55)+offset,.172,k.IRON)
		k.plate(wrist,Vector3(.58,.54,.52),.098,paint)
		k.plate(wrist+Vector3.UP*.275,Vector3(.51,.064,.36),.078,k.IRON,k.STEEL)
		for i in range(-1,2):
			k.box(wrist+Vector3(.151*i,-.068,.274),Vector3(.128,.354,.177),k.BLACK)
			k.box(wrist+Vector3(.151*i,.103,.314),Vector3(.127,.089,.117),k.ALLOY)
		k.box(wrist+Vector3(0,.32,0),Vector3(.39,.04,.06),k.GOLD)
		k.plate(Vector3(s*.78,1.02,0),Vector3(.61,.14,1.27),.105,k.IRON,k.STEEL)
		k.plate(Vector3(s*.78,1.104,.061),Vector3(.502,.053,.99),.068,paint)
		for i in 5:
			k.box(Vector3(s*.788,1.141,-.225+i*.071),Vector3(.331,.036,.044),k.BLACK)
		for j in [-1,1]:
			k.drum(Vector3(s*.78+j*.183,1.138,.41),.057,.042,k.ALLOY,k.STEEL,8)
		k.rod(Vector3(s*.53,.77,-.5),Vector3(s*.488,1.31,-.735),.186,k.IRON)
		k.rod(Vector3(s*.53,.77,-.5),Vector3(s*.488,1.326,-.742),.131,k.BLACK)
		k.plate(Vector3(s*.38,.68,.591),Vector3(.411,.435,.312),.085,k.IRON)
		k.rod(Vector3(.43*s,.747,.657),Vector3(.249*s,.41,.81),.074,k.ALLOY)
		for i in 3:
			k.box(Vector3(s*0.77,1.142,0.19+i*0.092),Vector3(0.29,0.04,0.054),k.GOLD,k.PAINT,.33*s)
		k.drum(Vector3(s*0.76,1.04,-0.38),0.35,0.24,k.BLACK)
		k.ring(Vector3(s*0.76,1.17,-0.38),0.31,k.ORANGE,k.LAMP)
	k.drum(Vector3(0,0.96,0),1.03,0.26,k.BLACK)
	k.ring(Vector3(0,1.1,0),0.96,k.ALLOY)
	k.plate(Vector3(0,.819,.627),Vector3(.69,.425,.503),.118,k.BLACK)
	k.plate(Vector3(0,1.017,.634),Vector3(.702,.106,.475),.098,paint)
	k.box(Vector3(0,.858,.889),Vector3(.429,.071,.035),Color.RED,k.LAMP)
	for i in range(-2,3):
		k.box(Vector3(i*.071,.69,.886),Vector3(.039,.14,.034),k.ALLOY)
	for i in 12:
		var theta = i*PI/6
		var around = Vector3(sin(theta),0,cos(theta))
		k.box(around*.407+Vector3.UP*1.159,Vector3(.133,.131,.144),k.IRON,k.STEEL,theta)
		k.drum(around*.407+Vector3.UP*1.229,.051,.031,k.EDGE,k.STEEL,8)
	k.ring(Vector3.UP*1.249,.696,k.BLACK)
	var shell = MeshInstance3D.new()
	shell.mesh = k.finish()
	root.add_child(shell)
	var reactor = MeshInstance3D.new()
	var dome = SphereMesh.new()
	dome.radial_segments = 20
	dome.rings = 10
	dome.radius = 0.296
	dome.height = 0.51
	core.emission_enabled = true
	core.emission_energy_multiplier = 1.6
	dome.material = core
	reactor.mesh = dome
	reactor.position.y = 1.16
	root.add_child(reactor)
	var cage = MeshInstance3D.new()
	for i in range(-2,3):
		k.box(Vector3(i*.093,1.389-abs(i)*.026,0),Vector3(.019,.027,.49-abs(i)*.048),k.BLACK)
	cage.mesh = k.finish()
	root.add_child(cage)
