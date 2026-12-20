extends "res://scripts/enemies/hunter.gd"

func _ready() -> void:
	super._ready()
	add_to_group("reactor_drones")
	chasing = true
