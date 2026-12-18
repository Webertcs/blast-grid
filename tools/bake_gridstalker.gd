extends "res://tools/bake_enemy32.gd"

func _initialize():
	quit(0 if bake("gridstalker/gridstalker",false) else 1)

# Bind the outstretched fingers with the wrist and blend at the elbows.
func weights(p:Vector3,_hound:bool) -> Array:
	var x = absf(p.x)
	var arm = 7 if p.x<0 else 9
	if x>.31 and p.y>-.46 and (p.z>.12 or x>.49 or p.y>.06):
		if p.y>.08:
			return [0,arm,smoothstep(.31,.53,x)]
		return [arm,arm+1,1.-smoothstep(-.19,.08,p.y)]
	var leg = 1 if p.x<0 else 4
	if p.y>-.38:
		return [0,leg,1.-smoothstep(-.35,-.13,p.y)]
	if p.y>-.69:
		return [leg,leg+1,1.-smoothstep(-.61,-.39,p.y)]
	return [leg+1,leg+2,1.-smoothstep(-.86,-.72,p.y)]
