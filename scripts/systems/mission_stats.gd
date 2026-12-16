extends RefCounted

var robots := 0
var crates := 0
var pickups := 0
var bonus := 0
var time_bonus := 0

func finish(seconds: float, lives: int, target: int, victory_points: int, life_points: int) -> int:
	time_bonus = maxi(0, target - ceili(seconds)) * 5
	bonus = victory_points + lives * life_points + time_bonus
	if lives == 3 and seconds <= target:
		return 3
	return 2 if lives >= 2 else 1

func snapshot() -> Dictionary:
	return {"robots": robots, "crates": crates, "pickups": pickups, "bonus": bonus}
