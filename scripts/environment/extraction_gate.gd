extends Node3D
## The mission owns the indicator material. Read it without touching extraction logic.
const Grid = preload("res://scripts/systems/arena_grid.gd")
var indicator: StandardMaterial3D
var doors: Array[MeshInstance3D] = []
var caption := Label3D.new()
var reduced: bool

func install(art: Node3D, level: Node3D) -> void:
	name = "ExtractionGate"
	art.add_child(self)
	reduced = art.kit.low
	indicator = level.green_mat
	var k = art.kit
	var trim: Color = k.ALLOY if art.lab else k.GOLD
	var center := Vector3(10.34,0,-11.48)
	k.box(center+Vector3(0,1.25,0),Vector3(3.25,2.5,0.12),Color("#080F14"))
	for s in [-1,1]:
		k.box(center+Vector3(s*1.42,1.27,0.12),Vector3(0.38,2.54,0.44),k.IRON,k.STEEL)
		for j in 4:
			k.box(center+Vector3(s*1.42,0.5+j*0.39,0.36),Vector3(0.28,0.09,0.03),trim)
		level.visual(self,center+Vector3(s*1.19,1.16,0.32),Vector3(0.065,2.28,0.06),indicator)
	k.box(center+Vector3(0,2.57,0.12),Vector3(3.32,0.23,0.54),k.IRON,k.STEEL)
	level.visual(self,center+Vector3(0,2.706,0.14),Vector3(2.52,0.04,0.12),indicator)
	# Leave the original pad visible as a narrow status rim.
	var pad := Vector3(Grid.EDGE,0.095,-Grid.EDGE)
	k.plate(pad,Vector3(1.13,0.022,1.13),0.09,k.BLACK)
	for z in [-0.19,0.12]:
		for s in [-1,1]:
			level.visual(self,pad+Vector3(0.18*s,0.023,z),Vector3(0.45,0.012,0.09),indicator)
			(get_child(-1) as Node3D).rotation.y = -0.56*s
	art.prop(k.finish(),Vector3.ZERO)
	for s in [-1,1]:
		k.box(Vector3.ZERO,Vector3(1.16,2.37,0.1),k.IRON,k.STEEL)
		k.box(Vector3(-s*0.49,0,0.065),Vector3(0.064,2.32,0.04),trim)
		for j in 4:
			k.box(Vector3(0,j*0.54-0.8,0.06),Vector3(0.81,0.45,0.05),k.ALLOY,k.STEEL)
		doors.append(art.prop(k.finish(),center+Vector3(s*0.59,1.2,0.16)))
	caption.rotation.x = -0.91
	caption.position = Vector3(10.34,1.38,-11.04)
	caption.font_size = 42
	caption.pixel_size = 0.0049
	caption.text = "LOCKED"
	caption.modulate = Color("#FF9984")
	add_child(caption)

func _process(_delta: float) -> void:
	if indicator.albedo_color.g <= indicator.albedo_color.r:
		return
	caption.text = "EXTRACTION READY"
	caption.modulate = Color("#91FEC2")
	var motion := create_tween().set_parallel() if not reduced else null
	for door in doors:
		if reduced:
			door.scale.y = 0.04
			door.position.y = 2.34
		else:
			motion.tween_property(door,"scale:y",0.04,0.45)
			motion.tween_property(door,"position:y",2.34,0.45)
	set_process(false)
