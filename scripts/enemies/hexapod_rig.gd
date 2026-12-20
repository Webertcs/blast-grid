extends "res://scripts/enemies/meshy_rig.gd"

# Bake indices 1..6 are hips, 7..12 are the corresponding distal segments.
var supports := []
var tuck := PackedFloat32Array([0.,0.,0.,0.,0.,0.])

func leg_axis(i):
	var row = floori(i*.5)
	var side = 1 if i%2 else -1
	return Vector3(side*(1. if row==1 else .62),0,row-1).normalized()

func _physics_process(delta):
	if dying:
		return
	# Fold the distal segments towards the chassis beside solid scenery.
	var space = get_world_3d().direct_space_state
	for i in 6:
		var axis = leg_axis(i)
		var ray = PhysicsRayQueryParameters3D.create(actor.position,actor.position+axis*1.65,1)
		var contact = space.intersect_ray(ray)
		var clearance = 1.65 if contact.is_empty() else actor.position.distance_to(contact.position)
		var fold = clampf((1.48-clearance)/factor,0.,.39)
		tuck[i] = move_toward(tuck[i],fold,delta*3.6)

var heading := Vector3.FORWARD
var stomp := 0.

func rig_names(_names):
	var names = ["Chassis"]
	for part in ["Hip","Shin"]:
		for i in 6:
			names.append(part+str(i))
	return names

func mesh_path():
	return "res://assets/environments/reactor_core/optimized/hexapod"

func _ready():
	factor = 1.4
	for i in 6:
		supports.append(Vector3.ZERO)
	super._ready()
	skeleton.position = Vector3.UP*(-.55+.307*factor)

	finish.set_shader_parameter("lift",1.52)

func _process(delta):
	if dying:
		return
	var moved = actor.position-last
	last = actor.position
	moved.y = 0.
	var distance = minf(moved.length(),.09)
	if distance>.001:
		heading = moved.normalized()
	speed = move_toward(speed,distance/maxf(delta,.001),delta*18)
	var previous = phase
	phase = fposmod(phase+distance/.74,1.)
	if phase<previous:
		actor.audio.sound("step",actor.global_position)
	pose(delta)

func pose(delta):
	clock += delta
	hit = maxf(0.,hit-delta)
	var gait = minf(1.,speed*.65)
	var body = .014*sin(clock*3)+.025*gait*absf(sin(phase*TAU))+.16*stomp
	bone(0,Transform3D(Basis.IDENTITY,Vector3.UP*body))
	for i in 6:
		var row = floori(i*.5)
		var radial = leg_axis(i)
		var t = fposmod(phase+(.5 if (i+row)%2 else 0.),1.)
		# Tripod stance travels backwards at chassis speed. Swing returns above deck.
		var lift = sin(PI*2.*t) if t<.5 else 0.
		var step = (smoothstep(0.,.5,t)-.5)*.37 if t<.5 else (.75-t)*.74
		var foot = heading*step*gait/factor+Vector3.UP*(lift*.17*gait+stomp*.19)
		supports[i] = foot
		foot -= radial*tuck[i]
		var axis = radial.cross(Vector3.UP)
		var upper = joint(radial*.35,Basis(axis,foot.y*.78-body))
		upper.origin += Vector3.UP*(body+tuck[i]*.21)+foot*.38
		bone(1+i,upper)
		var tip = radial*.94-Vector3.UP*.3
		var lower = Basis(axis,-lift*.13*gait)
		bone(7+i,Transform3D(lower,tip+foot-lower*tip))
	finish.set_shader_parameter("heat",1.-actor.armor/30.)
	finish.set_shader_parameter("energy",actor.energy())
	finish.set_shader_parameter("hit",hit*6.)
	finish.set_shader_parameter("power",1.5+stomp)
