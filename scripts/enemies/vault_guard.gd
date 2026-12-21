extends "res://scripts/enemies/sentinel.gd"

var stalker := false
var chasing := true
var armor := 2
var hits := {}
var goal := Vector2i.MAX
var wait := 0.
func create_robot():
	if stalker:
		tactics = preload("res://scripts/systems/bomb_tactics.gd").new("K")
		visual_model = preload("res://scripts/enemies/meshy_rig.gd").new(true)
		add_child(visual_model)
		visual_model.position.y = .13
		visual_model.finish.set_shader_parameter("energy",Color("#60eaff"))
		add_to_group("stalkers")
		set_meta("callsign","CRYO STALKER")
		set_meta("reward",700)
		return
	visual_model = Node3D.new()
	add_child(visual_model)
	install_sentinel_model()

func _ready():
	super._ready()
	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	floor_snap_length = .42
	floor_constant_speed = true

func receive_blast(id):
	if not stalker:
		return true
	if not hits.has(id):
		hits[id] = true
		armor -= 1
		visual_model.hit = .22
		if armor==0:
			visual_model.destroyed()
	return armor<=0

func contact_safe():
	return get_meta("stunned",false)

func _physics_process(delta):
	if contact_safe():
		return
	var game = get_parent()
	var level = game.get_parent()
	if game.game_over:
		return
	level.route_to(level.cell(game.ash.position))
	var here = level.cell(position)
	if stalker:
		if is_instance_valid(tactics.kicking) and game.placed_bombs.has(tactics.kicking):
			if game.gameplay_clock>=tactics.launch:
				game.motion.start(tactics.kicking,tactics.axis)
				tactics.cancel()
			return
		if game.gameplay_clock>=tactics.next_kick:
			for b in game.placed_bombs:
				if game.placed_bombs[b]>1.25 and level.traversable(here,level.cell(b.position)) and tactics.try_kick(self,game,b):
					return
	var offset = level.world(goal if goal!=Vector2i.MAX else here)-position
	offset.y = 0.
	if goal==Vector2i.MAX or offset.length()>1.8 or offset.length()<.095 or wait>.58:
		goal = game.coordinated_goal(self,here,level.routes.get(here,here))
		if wait>.58:
			for d in level.CARDINALS:
				if level.traversable(here,here+d) and here+d!=goal:
					goal = here+d
					break
		wait = 0.
		offset = level.world(goal)-position
		offset.y = 0.
	var before = position
	velocity = offset.limit_length(delta*(3.12 if stalker else 2.32))/delta
	velocity.y = -2.
	if offset.length()>.05:
		visual_model.rotation.y = lerp_angle(visual_model.rotation.y,atan2(offset.x,offset.z),minf(delta*9.,1.))
	move_and_slide()
	wait = wait+delta if before.distance_to(position)<delta*.35 else 0.
