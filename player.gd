extends CharacterBody2D

@export var speed: float = 200.0
var can_move = true

func _physics_process(_delta):
	if not can_move:
		velocity = Vector2.ZERO
		return

	var direction = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	velocity = direction * speed
	move_and_slide()
