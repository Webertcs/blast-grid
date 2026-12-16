extends RefCounted

# Optional bonus on collection of a regular upgrade. Never replaces a drop.
# Shield strength counts hits, recharge is seconds restored, fire strength is the fraction of fire damage events resisted.
const SPECS = [
	{"name":"SHIELD", "chance":0.035, "duration":18.0, "strength":1.0},
	{"name":"SPEED BOOST", "chance":0.045, "duration":6.0, "strength":1.15},
	{"name":"NITRO RECHARGE", "chance":0.045, "duration":2.0, "strength":8.0},
	{"name":"FIRE RESISTANCE", "chance":0.035, "duration":5.0, "strength":1.0}
]
enum Kind { SHIELD, SPEED, RECHARGE, FIRE }
var current := -1
var remaining := 0.0
var strength := 0.0

func roll(value: float, cooldown: float) -> int:
	for i in range(SPECS.size()):
		value -= float(SPECS[i].chance)
		if value < 0.0:
			if i == Kind.RECHARGE and cooldown <= 0.0:
				return -1
			return i
	return -1

func activate(kind: int) -> void:
	current = kind
	remaining = SPECS[kind].duration
	strength = SPECS[kind].strength

func tick(delta: float) -> void:
	remaining = maxf(0.0, remaining - delta)
	if remaining <= 0.0:
		current = -1

func absorb(fire: bool) -> bool:
	if current != Kind.SHIELD and not (fire and current == Kind.FIRE):
		return false
	if current == Kind.FIRE:
		return strength >= 1.0 or randf() < strength
	strength -= 1.0
	if strength <= 0:
		tick(remaining)
	return true

func recharge(delta: float) -> float:
	if current != Kind.RECHARGE:
		return 0.0
	return minf(delta, remaining) * strength / maxf(0.001, SPECS[current].duration)

func speed_factor() -> float:
	return strength if current == Kind.SPEED else 1.0

func caption() -> String:
	return "" if current < 0 else "%s  %.1fs" % [SPECS[current].name, remaining]
