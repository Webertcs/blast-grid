extends Node2D

var venceu = false

func _on_goal_area_body_entered(body: Node2D) -> void:
	if body != $Player:
		return

	if venceu:
		return

	venceu = true
	$Player.can_move = false
	print ("LEVEL COMPLETE!")
	$VictoryLabel.show()

func game_over() -> void:
	$GameOverLabel.show()
