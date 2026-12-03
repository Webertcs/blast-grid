extends Area2D


func _on_area_2d_body_entered(body: Node2D) -> void:
	print("KABUUUM! FRANK ENCOSTOU NA BOMBA!")
	body.queue_free()
	get_parent().game_over()
