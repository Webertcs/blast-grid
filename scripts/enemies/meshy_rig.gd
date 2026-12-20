extends Node3D

const HOUND = "res://assets/enemies/stalker/stalker"
const ARMED = "res://assets/enemies/juggernaut/juggernaut_armed"
var dog: bool
var actor
var skeleton := Skeleton3D.new()
var surface := MeshInstance3D.new()
var finish := ShaderMaterial.new()
var phase := 0.0
var clock := 0.0
var speed := 0.0
var state := "IDLE"
var last := Vector3.INF
var last_yaw := 0.0
var hit := 0.0
var slam := 0.0
var alert := 0.0
var was_chasing := false
var kick := 0.0
var aiming := false
var dying := false
var factor: float
var reduced: bool
var update_time := 0.0

func _init(quadruped:bool):
	dog = quadruped
	factor = .94 if dog else .90

func rig_names(names):
	return names

func mesh_path():
	return HOUND if dog else ARMED

func _ready():
	actor = get_parent()
	reduced = actor.get_parent().presentation.low_fx
	skeleton.name = "MechanicalRig"
	add_child(skeleton)
	skeleton.scale = Vector3.ONE*factor
	skeleton.position = Vector3(0,-.55+factor*(.36232 if dog else .952775),-.155 if dog else 0)
	var skin = Skin.new()
	var names = ["Chassis"]
	for limb in (["FL","FR","HL","HR"] if dog else ["L","R"]):
		for segment in ["Upper","Lower","Foot"]:
			names.append(limb+segment)
	names.append_array(["TailBase","TailMid","TailEnd","Head"] if dog else ["RifleArm","RifleGrip","Arm","Claw"])
	names = rig_names(names)
	for i in names.size():
		skeleton.add_bone(names[i])
		skin.add_bind(i,Transform3D.IDENTITY)
	surface.mesh = load(mesh_path()+("_rig32_low.res" if reduced else "_rig32.res"))
	surface.skin = skin
	surface.skeleton = NodePath("..")
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if reduced else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var material = surface.mesh.surface_get_material(0)
	finish.shader = preload("res://scripts/enemies/meshy32.gdshader")
	finish.set_shader_parameter("base_map",material.albedo_texture)
	finish.set_shader_parameter("normal_map",material.normal_texture)
	finish.set_shader_parameter("orm",material.roughness_texture)
	if dog:
		finish.set_shader_parameter("lift",1.25)
	surface.material_override = finish
	skeleton.add_child(surface)
	last = actor.position
	pose(0.0)

func _process(delta):
	if dying:
		return
	update_time += delta
	if reduced and update_time<.032:
		return
	var moved = actor.position-last
	last = actor.position
	var distance = Vector2(moved.x,moved.z).length()
	if distance>.45:
		distance = 0
	var rate = distance/maxf(.001,update_time)
	speed = move_toward(speed,rate,update_time*24)
	phase = fposmod(phase+distance/(.74 if dog else (1.62 if actor.travel>0 else 1.09)),1.)
	pose(update_time)
	update_time = 0

func pose(delta):
	clock += delta
	var game = actor.get_parent()
	var on_belt = game.get_parent().belts.has(game.motion.cell(actor.position))
	var floor_y = .088 if on_belt else .012
	var height = -.55+factor*(.36232 if dog else .952775)+floor_y
	skeleton.position.y = move_toward(skeleton.position.y,height,delta*.94) if delta>0 else height
	hit = maxf(0,hit-delta)
	slam = maxf(0,slam-delta)
	kick = maxf(0,kick-delta)
	alert = maxf(0,alert-delta)
	if not dog and (actor.rifle.phase!="" or actor.travel>0 or (actor.warning>0 and actor.attack=="BERSERKER CHARGE")):
		rotation.y = lerp_angle(rotation.y,atan2(actor.aim.x,actor.aim.z),minf(delta*11.,1.))
	var turn = wrapf(rotation.y-last_yaw,-PI,PI)
	last_yaw = rotation.y
	var moving = clampf(speed*1.55,0,1)
	var rhythm = sin(phase*TAU)
	var pitch = -.34*hit
	var lift = .007*sin(clock*3.7)-moving*(.025+.019*absf(rhythm))
	var lean = .0
	var winding = is_instance_valid(actor.tactics.kicking)
	if aiming and not winding:
		kick = .18
	aiming = winding
	var strike = sin(PI*kick/.18)
	var action = 0.
	var raise_rifle = 0.
	state = "IDLE" if moving<.1 else ("WALK" if dog else "HEAVY WALK")
	finish.set_shader_parameter("hit",hit*4.)
	if dog:
		if actor.chasing and not was_chasing:
			alert = .32
		was_chasing = actor.chasing
		if speed>2.5:
			state = "RUN"
		if alert>0:
			state = "ALERT"
		if not actor.tactics.path.is_empty():
			state = "BOMB AVOIDANCE"
			lift -= .024
		pitch += .046*rhythm*moving
		finish.set_shader_parameter("power",2.45 if actor.chasing else .86)
	else:
		var stage = actor.stage()
		var pulse = actor.warning>0 and actor.attack=="MAGNETIC PULSE"
		var charge = actor.travel>0 or (actor.warning>0 and actor.attack=="BERSERKER CHARGE")
		var shock = actor.warning>0 and actor.attack=="GROUND SHOCK"
		if absf(turn)>.035:
			state = "TURN"
		if stage==3 and moving<.1:
			state = "OVERDRIVE"
		if actor.recovery>0:
			state = "RECOVERY"
			pitch += .099
			lift -= .076
		if actor.warning>0 or actor.travel>0:
			state = actor.attack
		if charge:
			pitch += .19
			lift -= .105
		if shock:
			action = smoothstep(.0,.4,1.-actor.warning/actor.WINDUP)
			pitch -= .105*action
		if pulse:
			action = .64
		if actor.rifle.phase!="":
			state = actor.attack
			raise_rifle = 1.04+actor.rifle.recoil*1.3
			if actor.rifle.phase=="warning":
				raise_rifle *= smoothstep(0.,.48,(1.3 if actor.attack=="HELLFIRE" else .94)-actor.rifle.timer)
			pitch -= actor.rifle.recoil*.44
		if slam>0:
			lift -= .21*slam/.34
			pitch += .31*slam/.34
			state = "GROUND SHOCK"
		lean = clampf(turn*.49,-.095,.095)+rhythm*.044*moving
		finish.set_shader_parameter("energy",actor.core.albedo_color)
		finish.set_shader_parameter("power",actor.core.emission_energy_multiplier+(1.7 if pulse else 0.))
		finish.set_shader_parameter("heat",0.0 if actor.status=="OVERHEATED" else (stage-1)*.5)
	if winding or kick>0:
		state = "BOMB KICK"
		lift -= .033
		pitch += .075*strike
	if hit>0:
		state = "HIT REACTION"
	var body = Transform3D(Basis.from_euler(Vector3(pitch,0,lean)),Vector3(0,lift,0))
	bone(0,body)
	for i in (4 if dog else 2):
		var t = fposmod(phase+(.5 if i in [1,2] else 0.),1.)
		var swing = smoothstep(.5,1.,t)
		var step = (.5-2.*t if t<.5 else swing-.5)*moving
		var up = sin(swing*PI)*moving
		var shift = Vector3(0,up*(.123 if dog else .165),step*(.34 if dog else .51))
		if i==1 and (winding or kick>0):
			shift = Vector3(0,.088+(.062 if dog else .125)*strike,(-.072 if winding else (.19 if dog else .31)*strike))
		leg(i,body,shift)
	if dog:
		var tail = body
		for i in 3:
			tail = tail*joint(Vector3(0,.245-i*.065,-.36-i*.167),Basis(Vector3.UP,.19*sin(clock*4.-i*.77)))
			bone(13+i,tail)
		bone(16,body*joint(Vector3(0,.167,.62),Basis(Vector3.RIGHT,-alert*.45+.04*rhythm*moving)))
	else:
		for i in 2:
			var side = -1 if i==0 else 1
			var arm = body*joint(Vector3(.51*side,.60,-.083),Basis(Vector3.RIGHT,-action*.73-(raise_rifle if i==0 else 0.)+side*rhythm*moving*.113+slam*.44))
			bone(7+i*2,arm)
			bone(8+i*2,arm*joint(Vector3(.66*side,.19,0),Basis(Vector3.RIGHT,-action*.22)))

# Solve hip-knee-ankle in the sagittal plane. Keep soles level throughout stance.
func leg(i,body,offset):
	var s = -1 if i%2==0 else 1
	var hip = Vector3(s*.191,.109,-.025)
	var knee = Vector3(s*.31,-.255,.124)
	var ankle = Vector3(s*.401,-.734,-.089)
	if dog:
		hip = Vector3(s*.19,.162,.45 if i<2 else -.229)
		knee = Vector3(s*.213,-.034,.434) if i<2 else Vector3(s*.229,-.014,-.18)
		ankle = Vector3(s*.233,-.281,.585 if i<2 else -.302)
	var start = body*hip
	var a = Vector2(knee.z-hip.z,hip.y-knee.y)
	var b = Vector2(ankle.z-knee.z,knee.y-ankle.y)
	var target = ankle+offset-start
	var v = Vector2(target.z,-target.y)
	var d = clampf(v.length(),absf(a.length()-b.length())+.0001,a.length()+b.length()-.0001)
	var alpha = acos(clampf((a.length_squared()+d*d-b.length_squared())/(2*a.length()*d),-1.,1.))
	var angle = v.angle()-signf(a.cross(b))*alpha-a.angle()
	var upper = Basis(Vector3.RIGHT,angle)
	var pivot = start+upper*(knee-hip)
	var lower = Basis(Vector3.RIGHT,Vector2(ankle.z+offset.z-pivot.z,pivot.y-ankle.y-offset.y).angle()-b.angle())
	bone(1+i*3,Transform3D(upper,start-upper*hip))
	bone(2+i*3,Transform3D(lower,pivot-lower*knee))
	bone(3+i*3,Transform3D(Basis.IDENTITY,pivot+lower*(ankle-knee)-ankle))

func joint(p,b):
	return Transform3D(b,p-b*p)

func bone(i,transform):
	skeleton.set_bone_pose_position(i,transform.origin)
	skeleton.set_bone_pose_rotation(i,transform.basis.get_rotation_quaternion())

func destroyed():
	if dying:
		return
	dying = true
	state = "DESTROYED"
	# Leave only the visual rig behind the existing damage and removal pipeline.
	reparent(actor.get_parent(),true)
	if not dog and not reduced:
		preload("res://scripts/components/cargo_fx.gd").sparks(get_parent(),position+Vector3.UP*.7)
	var fall = create_tween().set_parallel()
	fall.tween_property(self,"rotation:z",.79,.32)
	fall.tween_property(self,"position:y",.14,.32)
	fall.tween_property(self,"scale",Vector3.ONE*.01,.2).set_delay(.29)
	fall.chain().tween_callback(queue_free)
