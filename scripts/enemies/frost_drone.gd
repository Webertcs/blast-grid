extends CharacterBody3D
const Cold = preload("res://scripts/environment/vault_fx.gd")
const Flux = preload("res://scripts/environment/reactor_flux.gd")
var game
var vault
var tactics
var armor := 2
var hits := {}
var target
var chassis := Node3D.new()
var jets := []
var phase := 0.
var flight_height := 1.02
var goal := Vector2i.MAX
var cooldown := 1.8
var windup := 0.
var locked := Vector3.ZERO
var warning
var missile
var muzzle:Vector3
var heavy := false

func _ready():
	game = get_parent()
	vault = game.vault
	target = game.ash
	add_to_group("enemies")
	add_to_group("titans")
	set_meta("reward",650)
	set_meta("callsign","FROST DRONE")
	collision_layer = 0
	collision_mask = 0
	add_child(chassis)
	var model = load("res://assets/enemies/frost_warden/frost_warden.glb" if heavy else "res://assets/enemies/frost_drone/frost_drone.glb").instantiate()
	chassis.add_child(model)
	model.scale = Vector3.ONE*(1.53 if heavy else .71)
	if not heavy:
		model.rotation.y = PI/2
	for side in [-1,1]:
		var pivot = Node3D.new()
		chassis.add_child(pivot)
		pivot.position = Vector3(side*(1.05 if heavy else .46),-.12,0.)
		pivot.scale = Vector3.ONE*(1. if heavy else .41)
		jets.append(pivot)
		for i in 3:
			var piece = MeshInstance3D.new()
			piece.mesh = CylinderMesh.new()
			piece.mesh.radial_segments = 12
			piece.mesh.rings = 1
			piece.mesh.top_radius = [.24,.28,.21][i]
			piece.mesh.bottom_radius = [.29,.265,.035][i]
			piece.mesh.height = [.33,.115,.40][i]
			piece.position.y = [-.04,-.23,-.48][i]
			piece.material_override = [vault.steel_mat,vault.dark_mat,vault.blue][i]
			pivot.add_child(piece)

func _physics_process(delta):
	if game.game_over or armor<=0:
		return
	phase += delta
	cooldown -= delta
	if get_meta("stunned",false):
		if not missile:
			return
	else:
		fly(delta,3.85 if flat_distance(target.position)>4. else 1.3)
	if warning:
		windup -= delta
		if windup<=.58 and not missile:
			muzzle = position
			missile = MeshInstance3D.new()
			missile.mesh = SphereMesh.new()
			missile.scale = Vector3.ONE*.38
			missile.material_override = vault.blue
			game.add_child(missile)
			game.presentation.cue("shot")
		if missile:
			var t = clampf(1.-windup/.58,0.,1.)
			missile.position = muzzle.lerp(locked,t)+Vector3.UP*sin(PI*t)*1.15
			if t>=1.:
				missile.queue_free()
				missile = null
				warning.queue_free()
				warning = null
				Cold.burst(game,locked)
				if target.position.distance_to(locked)<1.02:
					game.freeze()
					game.receive_damage()
	elif cooldown<=0 and game.drone_slot<=0 and flat_distance(target.position)<7.6 and clear_to(target.position+Vector3.UP*.55):
		locked = target.position
		warning = Cold.mark(game,locked,1.02,Color("#ffb52f"))
		windup = 1.36
		game.drone_slot = 1.6
		cooldown = 5.1
		game.presentation.cue("fuse")

func flat_distance(p):
	return Vector2(position.x-p.x,position.z-p.z).length()

func clear_to(p):
	var ray = PhysicsRayQueryParameters3D.create(global_position,p,1,[target.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func fly(delta,speed):
	var here = vault.cell(position)
	vault.route_to(vault.cell(target.position))
	if goal==Vector2i.MAX or flat_distance(vault.world(goal))<.06:
		goal = vault.routes.get(here,here)
		if not heavy and flat_distance(target.position)<3.7:
			for i in 4:
				var d = vault.CARDINALS[(i+int(phase)+get_index())%4]
				if vault.traversable(here,here+d) and vault.world(here+d).distance_to(target.position)>2.5:
					goal = here+d
					break
		if not heavy:
			goal = game.coordinated_goal(self,here,goal)
	var wish = vault.world(goal)-position
	wish.y = 0.
	velocity = wish.limit_length(speed*delta)/delta
	position += velocity*delta
	position.y = move_toward(position.y,vault.elevation(position)+flight_height,delta*4.8)
	var facing = target.position-position
	rotation.y = lerp_angle(rotation.y,atan2(facing.x,facing.z),minf(1.,delta*6.))
	var local = basis.inverse()*velocity
	chassis.position.y = sin(phase*3.8)*(.16 if heavy else .085)
	chassis.position.x = sin(phase*1.8)*(.14 if heavy else .055)
	chassis.rotation.z = lerpf(chassis.rotation.z,-local.x*.055,minf(1.,delta*6.))
	chassis.rotation.x = lerpf(chassis.rotation.x,.045*local.z,minf(1.,delta*6.))
	for jet in jets:
		jet.rotation.x = .095*local.z
		jet.rotation.z = -.1*local.x
		jet.get_child(2).scale.y = .7+velocity.length()*.13+.13*sin(phase*26)

func receive_blast(id):
	if not hits.has(id):
		hits[id] = true
		armor -= 1
		Cold.burst(game,position)
		game.presentation.cue("damage")
		if armor<=0:
			destroy()
	return armor<=0

func destroy():
	if is_instance_valid(warning):
		warning.queue_free()
	if is_instance_valid(missile):
		missile.queue_free()
	chassis.reparent(game)
	var tw = chassis.create_tween().set_parallel()
	tw.tween_property(chassis,"rotation:x",PI*1.5,.42)
	tw.tween_property(chassis,"position:y",vault.elevation(position)+.1,.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(chassis,"scale",Vector3.ONE*.015,.19).set_delay(.28)
	tw.chain().tween_callback(chassis.queue_free)

func contact_safe():
	return get_meta("stunned",false) or flight_height>2. or (heavy and windup>0.) or absf(vault.elevation(position)-vault.elevation(target.position))>.65
