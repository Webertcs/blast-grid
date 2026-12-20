extends SkeletonModifier3D
# Upper body layer. Leg, pelvis and spine animation remain owned by ASH.
const POSES = preload("res://assets/characters/ash/armed_poses.res")
const ARMS = ["RightArm","RightForeArm","RightHand","LeftArm","LeftForeArm","LeftHand"]
var owner_weapon
var indices := []
var rest := []
const RIGHT_GRIP = Vector3(-.037,-.112,-.15)
const LEFT_GRIP = Vector3(.059,-.077,.121)
var chest: int
var neck: int
var clip := "combat"
var clock := 0.
var transition := 0.
var aim_weight := 0.
var recoil := -1.
var stride := 0.
var run := 0.
var wrist_error := 0.

func bind(weapon):
	owner_weapon = weapon
	var sk = get_skeleton()
	chest = sk.find_bone("mixamorig_Spine2")
	neck = sk.find_bone("mixamorig_Neck")
	for name_suffix in ARMS:
		var index = sk.find_bone("mixamorig_"+name_suffix)
		indices.append(index)
		rest.append(sk.get_bone_global_rest(index))

func tick(delta,ash,aiming):
	clock += delta
	var running = ash.animation.current_animation=="Running"
	stride = move_toward(stride,1. if ash.velocity.length_squared()>.25 else 0.,delta*6.)
	run = move_toward(run,1. if running else 0.,delta*6.)
	aim_weight = move_toward(aim_weight,1. if aiming else 0.,delta*5.)
	if recoil>=0.:
		recoil += delta
		if recoil>=POSES.get_animation("fire").length:
			recoil = -1.

func sample(key,t):
	var a = POSES.get_animation(key)
	var time = clampf(t,0.,1.)*a.length
	var result = [a.position_track_interpolate(0,time),a.rotation_track_interpolate(1,time),a.position_track_interpolate(2,time)]
	for i in range(3,9):
		result.append(a.rotation_track_interpolate(i,time))
	return result

func blend(a,b,t):
	for i in a.size():
		a[i] = a[i].lerp(b[i],t) if i in [0,2] else a[i].slerp(b[i],t)
	return a

func pose(ash):
	var base = sample("combat",fposmod(clock/2.5,1.))
	if stride>0. and ash.animation.is_playing():
		var phase = ash.animation.current_animation_position/maxf(.01,ash.animation.current_animation_length)
		var gait = blend(sample("walk",phase),sample("run",phase),run)
		blend(base,gait,stride)
	if aim_weight>0.:
		blend(base,sample("aim",fposmod(clock*.6,1.)),aim_weight*(1.-stride*.28))
	if recoil>=0.:
		var t = recoil/POSES.get_animation("fire").length
		blend(base,sample("fire",t),1.-smoothstep(.36,1.,t))
	if clip=="draw":
		return blend(sample("draw",transition),base,smoothstep(.82,1.,transition))
	if clip=="store":
		return blend(sample("store",transition),base,1.-smoothstep(0.,.18,transition))
	return base

func _process_modification():
	if not is_instance_valid(owner_weapon):
		return
	var gun = owner_weapon
	var ash = gun.session.ash
	var sk = get_skeleton()
	var torso = sk.get_bone_global_pose(chest)
	var back = Transform3D(torso.basis*sk.get_bone_global_rest(chest).basis.inverse(),torso.origin)
	var holster = sample("draw",0.)
	var parked = back*Transform3D(Basis(holster[1]),holster[0])
	if gun.state==gun.State.STOWED or gun.session.game_over:
		gun.socket.transform = parked
		return
	var p = pose(ash)
	var frame = Transform3D(Basis(p[1]),torso.origin+p[0])
	var reach = transition if clip=="draw" else (1.-transition if clip=="store" else 1.)
	frame = parked.interpolate_with(frame,smoothstep(.15,.42,reach))
	if aim_weight>0. and gun.has_target():
		var local = sk.to_local(gun.session.boss.global_position)-frame.origin
		if local.length()>.15 and local.normalized().z>.5:
			var sight = Basis.looking_at(local,Vector3.UP,true)
			var kick = maxf(0.,1.-recoil/.23) if recoil>=0. else 0.
			sight = sight*Basis(Vector3.RIGHT,-kick*.095)
			frame.basis = frame.basis.slerp(sight,smoothstep(.8,1.,reach)*aim_weight)
	# A moving shoulder can shorten the reach left for the support hand.
	# Shift the whole rifle before solving either arm, keeping both grips rigid.
	for first in [0,3]:
		var weight = p[2].x if first==0 else p[2].y
		var target = frame*(RIGHT_GRIP if first==0 else LEFT_GRIP)
		var arm = sk.get_bone_global_pose(indices[first]).origin
		var limit = rest[first].origin.distance_to(rest[first+1].origin)+rest[first+1].origin.distance_to(rest[first+2].origin)-.005
		var offset = target-arm
		frame.origin += (offset.limit_length(limit)-offset)*weight
	if aim_weight>0. and reach>.8 and gun.has_target():
		var focus = sk.to_local(gun.session.boss.global_position)-frame.origin
		if focus.normalized().z>.5:
			var tilt = Basis.looking_at(focus,Vector3.UP,true)
			var neutral = sk.get_bone_global_rest(neck).basis
			var relative = torso.basis.inverse()*tilt*neutral
			var amount = .68*aim_weight*smoothstep(.8,1.,reach)
			sk.set_bone_pose_rotation(neck,sk.get_bone_pose_rotation(neck).slerp(relative.orthonormalized().get_rotation_quaternion(),amount))
	gun.socket.transform = frame
	wrist_error = 0.
	solve(sk,0,frame,p,p[2].x)
	solve(sk,3,frame,p,p[2].y)

func solve(sk,first,frame,p,weight):
	if weight<=0.:
		return
	var right = first==0
	var wrist = frame*(RIGHT_GRIP if right else LEFT_GRIP)
	var a = sk.get_bone_global_pose(indices[first]).origin
	var upper = rest[first+1].origin-rest[first].origin
	var lower = rest[first+2].origin-rest[first+1].origin
	var axis = a.direction_to(wrist)
	var dist = clampf(a.distance_to(wrist),.04,upper.length()+lower.length()-.001)
	var along = (upper.length_squared()-lower.length_squared()+dist*dist)/(2.*dist)
	# Use the baked elbow as the pole. Correct for live shoulder motion and target height.
	var pole = (p[first+3]*upper).slide(axis)
	if pole.length_squared()<.0001:
		pole = Vector3(-.6 if right else .6,-1.,0.).slide(axis)
	var elbow = a+axis*along+pole.normalized()*sqrt(maxf(0.,upper.length_squared()-along*along))
	var corrected = a+axis*dist
	var rotations = [Quaternion((p[first+3]*upper).normalized(),a.direction_to(elbow))*p[first+3],
		Quaternion((p[first+4]*lower).normalized(),elbow.direction_to(corrected))*p[first+4],
		frame.basis.get_rotation_quaternion()*p[1].inverse()*p[first+5]]
	for i in 3:
		var index = indices[first+i]
		var parent = sk.get_bone_global_pose(sk.get_bone_parent(index)).basis
		var local = parent.inverse()*Basis(rotations[i])*rest[first+i].basis
		sk.set_bone_pose_rotation(index,sk.get_bone_pose_rotation(index).slerp(local.orthonormalized().get_rotation_quaternion(),weight))
	if weight>.99:
		wrist_error = maxf(wrist_error,sk.get_bone_global_pose(indices[first+2]).origin.distance_to(wrist))
