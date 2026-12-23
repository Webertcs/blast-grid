extends "res://scripts/components/arc_x.gd"
func fire(target):
	var origin = muzzle.global_position
	var end = target.position+Vector3.UP*1.45
	var from = session.ash.position
	if not session.clear_ray(from,target.position) or not session.clear_ray(from,Vector3(origin.x,from.y,origin.z)):
		session.tactical_hud.notice("ARC-X   /   BLOCKED",.7)
		return false
	flash(origin,session.arena.reduced)
	Flux.streak(session,origin,end,Color(1.6,2.,2.6),.065)
	session.audio.sound("rail",origin,"boss_cannon")
	target.hit(2,from)
	return true

func advance(delta):
	if requested and not has_target():
		requested = false
		session.tactical_hud.notice("ARC-X   /   WAITING FOR PHANTOM PRIME",1.)
	super.advance(delta)
