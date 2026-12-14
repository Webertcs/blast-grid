extends TextureRect
## Isolated, scripted 3D tutorial: no player input, damage or progress changes.
var step: int = 0
var elapsed: float = 0.0
var actor: Node3D
var animator: AnimationPlayer
var bomb: Node3D
var barrier: Node3D
var flame: Node3D
var rewards: Node3D
var exit_pad: Node3D
var trail: Node3D
var caption: Label
var last_clip: String = ""
var nitro_material: StandardMaterial3D

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	custom_minimum_size.y = 188
	var viewport = SubViewport.new()
	viewport.size = Vector2i(640, 300)
	viewport.own_world_3d = true
	viewport.gui_disable_input = true
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(viewport)
	var stage = Node3D.new()
	viewport.add_child(stage)
	var world = WorldEnvironment.new()
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#14232F")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#D0DCEB")
	env.ambient_light_energy = 0.8
	world.environment = env
	stage.add_child(world)
	var light = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50,-30,0)
	light.light_energy = 1.7
	stage.add_child(light)
	var camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 4.6
	stage.add_child(camera)
	camera.position = Vector3(0,6.0,8.0)
	camera.look_at(Vector3(0,0.55,0), Vector3.UP)
	camera.make_current()
	box(stage, Vector3(0,-0.12,0), Vector3(8.6,0.24,4.0), Color("#354656"))
	for x in range(-4,5):
		box(stage,Vector3(x,0.015,0),Vector3(0.022,0.02,4),Color("#202E3B"))
	for z in range(-2,3):
		box(stage,Vector3(0,0.016,z),Vector3(8.4,0.02,0.022),Color("#202E3B"))
	for x in range(-4,4):
		box(stage,Vector3(x+0.5,0.03,-1.85),Vector3(0.8,0.025,0.12),Color("#DDB443") if x%2==0 else Color("#17222C"))
	actor = Node3D.new()
	stage.add_child(actor)
	var model = fitted_asset(actor,"res://assets/characters/ash/ash.glb",1.7,1.4)
	if model != null:
		animator = model.find_child("AnimationPlayer",true,false) as AnimationPlayer
	else:
		box(actor,Vector3(0,0.8,0),Vector3(0.45,1.6,0.38),Color("#B23C3C"))
	bomb = Node3D.new()
	stage.add_child(bomb)
	bomb.position = Vector3(-2.1,0,0)
	if fitted_asset(bomb,"res://assets/items/bomb/bomb.glb",0.55,0.6) == null:
		box(bomb,Vector3(0,0.25,0),Vector3(0.5,0.5,0.5),Color("#FF7340"))
	barrier = Node3D.new()
	stage.add_child(barrier)
	barrier.position = Vector3(0,0,0.7)
	box(barrier,Vector3(0,0.5,0),Vector3(1.0,1.0,1.0),Color("#627487"))
	box(barrier,Vector3(0,1.02,0),Vector3(1.05,0.08,1.05),Color("#F4C64F"))
	flame = Node3D.new()
	stage.add_child(flame)
	flame.position = bomb.position
	box(flame,Vector3(0,0.13,0),Vector3(3.8,0.26,0.42),Color("#FF8D24"),true)
	box(flame,Vector3(0,0.14,0),Vector3(0.42,0.28,3.4),Color("#FFB844"),true)
	rewards = Node3D.new()
	stage.add_child(rewards)
	for i in range(3):
		var holder = Node3D.new()
		rewards.add_child(holder)
		holder.position = Vector3(float(i)*1.1-1.1,0.25,0)
		var paths = ["range/range.glb","capacity/capacity.glb","chicken/chicken.glb"]
		if fitted_asset(holder,"res://assets/items/"+paths[i],0.62,0.65) == null:
			box(holder,Vector3(0,0.3,0),Vector3.ONE*0.5,[Color("#FFAB46"),Color("#65CFFF"),Color("#71DFA4")][i])
	exit_pad = Node3D.new()
	stage.add_child(exit_pad)
	exit_pad.position = Vector3(2.4,0,0)
	box(exit_pad,Vector3(0,0.05,0),Vector3(1.1,0.1,1.1),Color("#21D98A"),true)
	trail = Node3D.new()
	actor.add_child(trail)
	for i in range(3):
		box(trail,Vector3(-0.65-float(i)*0.40,0.65+float(i)*0.17,0),Vector3(0.65,0.045,0.045),Color("#65DFFF"),true)
	texture = viewport.get_texture()
	apply_frame(0.0)

func box(parent: Node3D, at: Vector3, dimensions: Vector3, color: Color, glow: bool = false) -> void:
	var instance = MeshInstance3D.new()
	var mesh = BoxMesh.new()
	mesh.size = dimensions
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	if glow:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 1.5
	mesh.material = mat
	instance.mesh = mesh
	parent.add_child(instance)
	instance.position = at

func fitted_asset(parent: Node3D, path: String, height: float, width: float) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var packed = load(path) as PackedScene
	if packed == null:
		return null
	var model = packed.instantiate() as Node3D
	if model == null:
		return null
	var pivot = Node3D.new()
	parent.add_child(pivot)
	pivot.add_child(model)
	var bounds = AABB()
	var found = false
	var meshes = model.find_children("*","MeshInstance3D",true,false)
	if model is MeshInstance3D:
		meshes.append(model)
	for node in meshes:
		var part = node as MeshInstance3D
		if part.mesh == null:
			continue
		var local_bounds = (pivot.global_transform.affine_inverse()*part.global_transform)*part.get_aabb()
		bounds = bounds.merge(local_bounds) if found else local_bounds
		found = true
	if found:
		var factor = minf(height/maxf(bounds.size.y,0.001),width/maxf(maxf(bounds.size.x,bounds.size.z),0.001))
		pivot.scale = Vector3.ONE*factor
		var center = bounds.get_center()
		pivot.position = Vector3(-center.x,-bounds.position.y,-center.z)*factor
	return model

func replay() -> void:
	elapsed = 0.0
	last_clip = ""
	if is_instance_valid(actor):
		apply_frame(0.0)

func _process(delta: float) -> void:
	if not is_instance_valid(actor):
		return
	elapsed = fposmod(elapsed+delta,5.0)
	apply_frame(elapsed)

func play_clip(clip: String) -> void:
	if not is_instance_valid(animator) or last_clip == clip:
		return
	if animator.has_animation(clip):
		last_clip = clip
		animator.play(clip,0.12)
		var anim = animator.get_animation(clip)
		anim.loop_mode = Animation.LOOP_LINEAR

func apply_frame(t: float) -> void:
	bomb.visible = step == 2 and t >= 0.65 and t < 2.65
	barrier.visible = step == 2
	flame.visible = step == 2 and t >= 2.65 and t < 3.15
	rewards.visible = step == 4
	exit_pad.visible = step == 5
	trail.visible = step == 3 and t >= 0.7 and t < 2.7
	var at = Vector3(-2.5,0,0)
	var direction = Vector3.RIGHT
	var clip = "Idle"
	var message = ""
	match step:
		0,1,3:
			var duration = 2.5 if step == 0 else (1.65 if step == 1 else 1.0)
			var u = clampf((t-0.7)/duration,0.0,1.0)
			at.x = lerpf(-2.5,2.5,u)
			if u > 0.0 and u < 1.0:
				clip = "walking_2_inplace" if step == 0 else "Running"
			message = ["WASD / SETAS — caminhar","SHIFT + DIREÇÃO — correr","","Q + DIREÇÃO — NITRO"][step]
		2:
			at.x = -2.1
			if t < 0.65:
				message = "ESPAÇO — colocar a bomba"
			elif t < 1.45:
				at.z = lerpf(0.0,1.5,clampf((t-0.65)/0.8,0.0,1.0))
				direction = Vector3.BACK
				clip = "Running"
				message = "Afaste-se e saia da linha da explosão!"
			elif t < 2.35:
				at = Vector3(lerpf(-2.1,1.8,clampf((t-1.45)/0.9,0.0,1.0)),0,1.5)
				clip = "Running"
				message = "Procure um local seguro."
			else:
				at = Vector3(1.8,0,1.5)
				message = "Pronto! ASH está fora do alcance."
		4:
			at.x = lerpf(-2.6,2.4,clampf((t-0.5)/3.5,0.0,1.0))
			clip = "walking_2_inplace" if t > 0.5 and t < 4.0 else "Idle"
			for i in range(rewards.get_child_count()):
				var item = rewards.get_child(i) as Node3D
				item.visible = at.x < item.position.x + 0.12
				item.rotation.y = t*2.0
			message = "Passe sobre os itens para coletar."
		5:
			at.x = lerpf(-2.5,2.4,clampf((t-0.6)/2.7,0.0,1.0))
			clip = "walking_2_inplace" if t > 0.6 and t < 3.3 else "Idle"
			message = "Saída verde — missão concluída!"
	actor.position = at
	actor.rotation.y = atan2(direction.x,direction.z)
	play_clip(clip)
	if is_instance_valid(caption):
		caption.text = message
