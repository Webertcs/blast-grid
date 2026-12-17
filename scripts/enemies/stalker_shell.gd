extends Node3D

# Low-slung pursuit hound. Local +Z points along the Hunter's steering axis.
const Kit = preload("res://scripts/environment/perimeter.gd")
const ARMOR = Color("#586C4C")
const LENS = Color("#B1F967")
var legs := []
var stride := 0.0
var chassis: MeshInstance3D
static var body_mesh: ArrayMesh
static var leg_mesh: ArrayMesh

func _ready():
	if not body_mesh:
		build()
	chassis = MeshInstance3D.new()
	chassis.mesh = body_mesh
	add_child(chassis)
	for z in [-1,1]:
		for x in [-1,1]:
			var leg = MeshInstance3D.new()
			leg.mesh = leg_mesh
			leg.position = Vector3(x*.25,.03,z*.31)
			leg.scale = Vector3(x,1,z)
			add_child(leg)
			legs.append(leg)

func build():
	var k = Kit.new(true)
	k.plate(Vector3(0,.035,-.05),Vector3(.49,.31,.91),.1,k.BLACK)
	for i in 4:
		k.plate(Vector3(0,.185+i*.018,.17-i*.17),Vector3(.56-i*.045,.12,.22),.054,ARMOR)
		k.box(Vector3(0,.248+i*.018,.17-i*.17),Vector3(.123,.018,.09),k.IRON,k.STEEL)
	k.rod(Vector3(0,.1,.22),Vector3(0,.19,.47),.23,k.ALLOY)
	k.plate(Vector3(0,.166,.48),Vector3(.48,.262,.425),.11,k.IRON,k.STEEL)
	k.plate(Vector3(0,.289,.48),Vector3(.416,.086,.36),.09,ARMOR)
	k.box(Vector3(0,.17,.681),Vector3(.294,.123,.069),k.BLACK)
	k.plate(Vector3(0,.026,.57),Vector3(.25,.103,.32),.048,k.BLACK)
	for s in [-1,1]:
		k.box(Vector3(.105*s,.218,.719),Vector3(.118,.057,.039),LENS,k.LAMP)
		k.box(Vector3(.151*s,.334,.565),Vector3(.046,.022,.13),LENS,k.LAMP,-.36*s)
		k.rod(Vector3(.113*s,.08,.679),Vector3(.087*s,-.074,.758),.053,k.ALLOY)
		k.rod(Vector3(.22*s,.103,-.34),Vector3(.31*s,.148,.239),.061,k.ALLOY)
		k.plate(Vector3(.292*s,.134,.224),Vector3(.211,.256,.37),.06,ARMOR)
		k.box(Vector3(.3*s,.27,.205),Vector3(.096,.019,.152),k.BLACK)
		k.box(Vector3(.3*s,.283,.204),Vector3(.037,.019,.086),LENS,k.LAMP)
		k.rod(Vector3(.15*s,.05,-.39),Vector3(.225*s,.17,-.603),.122,k.IRON)
		k.rod(Vector3(.15*s,.05,-.39),Vector3(.229*s,.175,-.615),.08,k.ORANGE,k.LAMP)
	body_mesh = k.finish()
	var knee = Vector3(.228,-.112,.155)
	var foot = Vector3(.162,-.486,.11)
	k.rod(Vector3.ZERO,knee,.159,k.BLACK)
	k.rod(knee,foot,.092,k.ALLOY)
	k.rod(knee+Vector3(0,-.065,0),foot,.128,ARMOR)
	k.rod(Vector3(.043,0,0),foot,.047,k.IRON)
	k.rod(knee-Vector3.RIGHT*.085,knee+Vector3.RIGHT*.085,.168,k.IRON)
	k.rod(knee+Vector3.RIGHT*.083,knee+Vector3.RIGHT*.097,.092,k.ALLOY)
	k.plate(foot,Vector3(.157,.119,.253),.038,k.BLACK)
	for i in [-1,1]:
		k.box(foot+Vector3(.039*i,-.015,.129),Vector3(.046,.074,.101),k.ALLOY)
	leg_mesh = k.finish()

func _process(delta):
	var speed = minf(get_parent().get_real_velocity().length(),3.1)
	stride += delta*speed*5.7
	var swing = minf(speed*.16,.43)*sin(stride)
	for i in 4:
		legs[i].rotation.x = swing if i in [0,3] else -swing
	chassis.position.y = absf(swing)*.1
