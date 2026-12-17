extends "res://scripts/enemies/hunter.gd"

var armor := 2
var hits := {}

func _ready():
	super._ready()
	add_to_group("stalkers")
	set_meta("callsign","STALKER")
	set_meta("reward",700)
	chasing = true
	set_process(true)

func create_robot() -> void:
	visual_model = preload("res://scripts/enemies/meshy_rig.gd").new(true)
	add_child(visual_model)

func customize_hunter() -> void:
	# The quadruped has a separate articulated rig.
	pass

func pursuit_goal() -> Vector3:
	if randf()<0.32:
		return target.position+Vector3(target.velocity.x,0,target.velocity.z).limit_length(3.1)*0.78
	return target.position

func receive_blast(id):
	if not hits.has(id):
		hits[id] = true
		armor -= 1
		visual_model.hit = .22
		if armor<=0:
			visual_model.destroyed()
		marker.highlight(Color.AQUAMARINE,0.46,3)
	return armor<=0
