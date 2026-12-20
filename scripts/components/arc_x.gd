extends "res://scripts/components/ranged_weapon.gd"

const Flux = preload("res://scripts/environment/reactor_flux.gd")
const Rifle = preload("res://assets/weapons/arc_x_rifle.glb")
var muzzle := Marker3D.new()
var last_origin: Vector3
var last_hit: Vector3

func _ready():
	setup("ARC-X",5)
	var rifle = Rifle.instantiate()
	socket.add_child(rifle)
	rifle.rotation.y = PI*.5
	rifle.scale = Vector3.ONE*.49
	rifle.position.y = -.0588
	rifle.add_child(muzzle)
	muzzle.position = Vector3(-.957,.12,0)
	socket.scale = Vector3.ONE*1.3

func fire(boss):
	var origin = muzzle.global_position
	var target = boss.global_position
	var query = PhysicsRayQueryParameters3D.create(origin,target,1,[session.ash.get_rid(),boss.get_rid()])
	query.hit_from_inside = true
	var space = get_world_3d().direct_space_state
	# Do not allow a barrel already pushed into cover to shoot through it.
	var guard = PhysicsRayQueryParameters3D.create(session.ash.global_position+Vector3.UP*1.25,origin,1,query.exclude)
	if not space.intersect_ray(guard).is_empty():
		session.tactical_hud.notice("ARC-X   /   MUZZLE BLOCKED",.6)
		return false
	var hit = space.intersect_ray(query)
	var point = hit.get("position",target)
	last_origin = origin
	last_hit = point
	boss.audio.sound("rail",origin,"boss_cannon")
	var low = session.presentation.low_fx
	flash(origin,low)
	if origin.distance_to(point)>.02:
		Flux.rail_shot(session,origin,point,low,1)
		Flux.streak(session,origin,point,Color(1.6,2.,2.6),.065)
	Flux.impact(session,point,hit.get("normal",target.direction_to(origin)),low)
	preload("res://scripts/components/cargo_fx.gd").sparks(session,session.to_local(point))
	if hit.is_empty():
		boss.apply_damage(2)
	return true

func flash(origin,low):
	var flare = MeshInstance3D.new()
	flare.mesh = SphereMesh.new()
	flare.scale = Vector3.ONE*.34
	flare.material_override = session.get_parent().blue
	session.add_child(flare)
	flare.global_position = origin
	if not low:
		var light = OmniLight3D.new()
		light.light_color = Color("#60cdff")
		light.light_energy = 4.
		light.omni_range = 2.4
		flare.add_child(light)
	var fade = flare.create_tween()
	fade.tween_property(flare,"scale",Vector3.ONE*.01,.11)
	fade.tween_callback(flare.queue_free)
