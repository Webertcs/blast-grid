extends "res://scripts/environment/laboratory_art.gd"

var finish41
var facility
const SAP = Color("#86db58")
const RUST = Color("#a5472d")

func setup(level:Node3D,laboratory:bool,reduced:bool) -> void:
	facility = level
	finish41 = preload("res://scripts/environment/containment.gd").new(self,reduced)
	super.setup(level,laboratory,reduced)
	name = "Biogenesis"
	var sun = level.get_node("DirectionalLight3D")
	sun.light_color = Color("#cce3ff")
	sun.light_energy = 1.24
	if not reduced:
		for p in [Vector3(-9,2.1,6),Vector3(8,2.1,-6),Vector3(0,2.2,0),Vector3(-5,1.9,-8)]:
			var lamp = OmniLight3D.new()
			lamp.position = p
			lamp.light_color = Color("#76ddb0") if p.x==0 else (Color("#ff9b40") if p.x>0 else Color("#ff3921"))
			lamp.light_energy = 2.6
			lamp.omni_range = 5.3
			lamp.shadow_enabled = false
			add_child(lamp)

func source(key:String) -> Mesh:
	return finish41.mesh(key)

func deck_finish(key:String) -> Mesh:
	return source(key)

func deck() -> void:
	finish41.kit = kit
	for gate in facility.gates:
		finish41.hardware(gate)
	for pool in facility.pools:
		finish41.spill(pool)
	for side in [-1,1]:
		for k in 3:
			var p = Vector3(side*12.12,.22,-7.7+k*7.7)
			place("Column_Pipes",p,Vector3(.64,2.84,.64))
			place("Prop_Vent_Wide",p+Vector3(-side*.94,-.193,.61),Vector3(.62,.047,1.19),PI/2)
			if not kit.low:
				place("Prop_PipeHolder",p+Vector3.UP*.62,Vector3(1.84,.52,.59),PI/2)
				place("Prop_Cable_3",p+Vector3(-side*.79,-.18,1.5),Vector3(.68,.09,3.11))
	var rng = RandomNumberGenerator.new()
	rng.seed = 401
	for x in range(-7,8):
		for z in range(-7,8):
			var p = Vector3(x,0,z)*Grid.STEP
			place("Platform_DarkPlates" if rng.randf()<.73 else "Platform_3Plates",p+Vector3.UP*.011,Vector3(1.54,.0001,1.54),rng.randi_range(0,3)*PI/2)
			if Vector2i(x,z) in facility.blocks:
				kit.plate(p+Vector3.UP*.19,Vector3(1.49,.38,1.49),.16,Kit.IRON)
				kit.plate(p+Vector3.UP*.41,Vector3(1.43,.09,1.43),.12,Kit.ALLOY,Kit.STEEL)
				kit.bolts(p+Vector3.UP*.46,.56,.56,.06)
				if (x+z)%3==0:
					place("cryo",p+Vector3.UP*.45,Vector3(1,1.37,1),PI/4)
					vines(p,rng)
				else:
					station(p)
					if x%2==0:
						vines(p,rng)
				kit.box(p+Vector3(0,.24,.75),Vector3(.81,.055,.025),RUST,Kit.LAMP)
			elif not kit.low and rng.randf()<.28:
				for j in 6:
					kit.box(p+Vector3(rng.randf_range(-.3,.3),.021,j*.05),Vector3(.25,.006,.018),Kit.IRON,Kit.STEEL,.32)
	for pool in facility.pools:
		for i in 20:
			var offset = Vector3.RIGHT.rotated(Vector3.UP,i*TAU/20)
			kit.box(pool.at+offset*1.31+Vector3.UP*.062,Vector3(.052,.011,.115),Color("#9c7f41"),Kit.PAINT,i*TAU/20)
			kit.drum(pool.at+offset*rng.randf_range(.35,1.18)+Vector3.UP*.066,.054,.015,Color("#50654a"),Kit.STEEL,8)
	for side in [-1,1]:
		for i in 6:
			var p = Vector3(side*12.18,.15,-10+i*4)
			kit.rod(p,p+Vector3(0,.35,3.61),.18,Kit.ALLOY)
			kit.drum(p+Vector3.UP*.55,.19,.13,Color.ORANGE_RED,Kit.PULSE,16)
			vines(p,rng)
			if not kit.low and i%3==0:
				mist(p)
				preload("res://scripts/components/cargo_fx.gd").sparks(self,p+Vector3.UP*.76,true)
		for k in 3:
			var bay = Vector3(side*10.94,.26,k*7.-7.)
			kit.box(bay+Vector3(side*.53,.43,0),Vector3(.21,.17,1.21),Color("#ff4918"),Kit.PULSE)
		var broken = Vector3(side*6,.07,12.36)
		place("cryo",broken,Vector3(1,1.95,1),PI/2,1.41)
		for j in 21:
			kit.plate(broken+Vector3(rng.randf_range(-1.,1.),.05,rng.randf_range(-.64,.64)),Vector3(.14,.04,.21),.064,Color("#8daeb2"),Kit.STEEL)
	prop(kit.finish(),Vector3.ZERO)
	sector_sign("04   /   BIOGENESIS",Vector3(-8.2,.06,10.85),.008)
	sector_sign("QUARANTINE",Vector3(2.35,.06,-10.85),.008)

func vines(p,rng):
	var color = Color("#3d2524")
	for i in (3 if kit.low else 5):
		var angle = i*2.4+sin(p.x+p.z)*2.
		var last = p+Vector3.UP*1.15
		var twist = rng.randf_range(-1.,1.)
		for j in 13:
			var t = j/12.
			var theta = angle+.49*sin(t*6.+twist)
			var pt = p+Vector3(.27+1.18*t,maxf(.049,1.11-t*1.56),twist*.19).rotated(Vector3.UP,theta)
			var width = lerpf(.146,.012,t)
			kit.rod(last,pt,width,color if i%2 else Color("#292323"),Kit.PAINT)
			if not kit.low:
				var tangent = Vector3.RIGHT.rotated(Vector3.UP,theta+PI/2)
				kit.rod(last+tangent*width*.39,pt+tangent*width*.42,.018,Color("#865138") if j%4 else Color("#b36d31"),Kit.PULSE if j%4==0 else Kit.PAINT)
				if j in [6,9]:
					var branch = pt
					for k in 4:
						var end = branch+tangent*.108+Vector3(.06*sin(k+i),-.04,.066*cos(k+j))
						end.y = maxf(p.y+.04,end.y)
						kit.rod(branch,end,.046-.009*k,Color("#542c28"),Kit.PAINT)
						branch = end
			last = pt

func mist(p):
	var steam = CPUParticles3D.new()
	steam.amount = 12
	steam.lifetime = 2.
	steam.position = p
	steam.gravity = Vector3(.14,.48,0)
	steam.initial_velocity_min = .23
	steam.initial_velocity_max = .46
	steam.direction = Vector3.UP
	steam.mesh = SphereMesh.new()
	steam.mesh.radial_segments = 8
	steam.mesh.rings = 4
	steam.scale_amount_min = .12
	steam.scale_amount_max = .38
	var mat = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(.7,.86,.8,.09)
	steam.mesh.material = mat
	add_child(steam)

func containers(level:Node3D) -> void:
	for body in level.get_children():
		if not body.is_in_group("destructible"):
			continue
		var pod = body.is_in_group("rupture")
		if pod:
			finish41.chamber(body,body.position.z>0)
			continue
		var item = body.get_child(0)
		item.mesh = source("Prop_Crate4")
		var bounds = item.mesh.get_aabb()
		item.scale = Vector3(1.34,1.08,1.29)/bounds.size
		item.position = -bounds.get_center()*item.scale
		for s in [-1,1]:
			kit.box(Vector3(.32*s,.55,0),Vector3(.082,.03,1.27),Kit.GOLD)
			kit.box(Vector3(.32*s,0,.65),Vector3(.082,1.06,.02),Kit.GOLD)
			for i in 6:
				kit.box(Vector3(.32*s,.57,.19*i-.5),Vector3(.069,.012,.051),Kit.IRON,Kit.PAINT,.47)
		kit.bolts(Vector3(0,.55,0),.53,.51,.056)
		var detail = MeshInstance3D.new()
		detail.mesh = kit.finish()
		body.add_child(detail)
