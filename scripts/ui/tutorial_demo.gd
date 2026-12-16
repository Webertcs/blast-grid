extends TextureRect
## Safe interactive training stage. No effects on campaign progress.
signal lesson_completed
var completed = false
var distance_done = 0.0
var fuse = -1.0
var flash_left = 0.0
var nitro_left = 0.0
# This Control lives in the menu viewport. Its child SubViewport only renders.
const TRAINING_KEYS = {
	KEY_A:"left", KEY_LEFT:"left", KEY_D:"right", KEY_RIGHT:"right",
	KEY_W:"up", KEY_UP:"up", KEY_S:"down", KEY_DOWN:"down",
	KEY_SHIFT:"run", KEY_Q:"nitro", KEY_SPACE:"bomb"
}
var held := {}
var tapped := {}
var nitro_requested := false
var bomb_requested = false
var touch_keys: Dictionary = {}
var message = ""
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

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	custom_minimum_size.y = 230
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
	camera.size = 4.2
	stage.add_child(camera)
	camera.position = Vector3(0,7.0,9.0)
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
		box(trail,Vector3(0,0.65+float(i)*0.17,-0.65-float(i)*0.40),Vector3(0.045,0.045,0.65),Color("#65DFFF"),true)
	texture = viewport.get_texture()
	replay()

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

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey:
		return
	var code: Key = event.physical_keycode if TRAINING_KEYS.has(event.physical_keycode) else event.keycode
	if not TRAINING_KEYS.has(code):
		return
	# Consume both edges before GUI navigation/accept, even after success.
	get_viewport().set_input_as_handled()
	if not event.pressed:
		held.erase(code)
		return
	if event.echo or held.has(code):
		return
	var command: String = TRAINING_KEYS[code]
	held[code] = command
	tapped[command] = true
	request_action(command)

func request_action(command: String) -> void:
	match command:
		"bomb":
			bomb_requested = true
		"nitro":
			nitro_requested = true

func set_touch(key: String, down: bool) -> void:
	touch_keys[key] = down
	if down:
		request_action(key)

func pressed(command: String) -> bool:
	return bool(touch_keys.get(command,false)) or tapped.has(command) or held.find_key(command) != null

func clear_input() -> void:
	held.clear()
	tapped.clear()
	bomb_requested = false
	nitro_requested = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		clear_input()
		for command in ["left","right","up","down","bomb"]:
			touch_keys.erase(command)

func replay() -> void:
	clear_input()
	touch_keys.clear()
	elapsed = 0.0
	distance_done = 0.0
	fuse = -1.0
	flash_left = 0.0
	nitro_left = 0.0
	last_clip = ""
	completed = false
	if not is_instance_valid(actor):
		return
	actor.position = Vector3(-2.5,0,0)
	actor.rotation.y = PI*0.5
	bomb.hide()
	flame.hide()
	barrier.hide()
	rewards.visible = step == 4
	for item in rewards.get_children():
		item.show()
	exit_pad.visible = step == 5
	trail.hide()
	play_clip("Idle")
	message = ["Move around the arena.","Run using SHIFT + a direction.","Place a bomb with SPACE.","Move and press Q.","Collect all three items.","Walk to the green exit."][step]

func complete_lesson() -> void:
	message = "WELL DONE! Keep practicing."
	if not completed:
		completed = true
		lesson_completed.emit()

func practice_bomb(delta: float) -> void:
	if bomb_requested and fuse < 0.0 and flash_left <= 0.0:
		bomb.position = actor.position
		flame.position = bomb.position
		bomb.show()
		fuse = 2.0
	bomb_requested = false
	if fuse < 0.0:
		return
	fuse -= delta
	if step == 2:
		message = "Escape the blast!  %.1fs" % maxf(fuse,0.0)
	if fuse > 0.0:
		return
	fuse = -1.0
	bomb.hide()
	flame.show()
	flash_left = 0.5
	if step == 2:
		var d = actor.position - bomb.position
		if (absf(d.x)<0.48 and absf(d.z)<1.9) or (absf(d.z)<0.48 and absf(d.x)<2.1):
			message = "You were hit. Try again!"
		else:
			complete_lesson()

func _process(delta: float) -> void:
	if not is_instance_valid(actor):
		return
	var x = float(pressed("right")) - float(pressed("left"))
	var z = float(pressed("down")) - float(pressed("up"))
	var heading = Vector3(x,0,z).normalized()
	var running = pressed("run")
	if nitro_left <= 0.0 and (nitro_requested or touch_keys.get("nitro",false)) and heading != Vector3.ZERO:
		nitro_left = 2.0
	nitro_requested = false
	tapped.clear()
	var speed = 10.0 if nitro_left > 0.0 else (6.0 if running else 3.5)
	var before = actor.position
	var at = before + heading * speed * delta
	at.x = clampf(at.x,-3.5,3.5)
	at.z = clampf(at.z,-1.5,1.5)
	actor.position = at
	var travelled = at.distance_to(before)
	if heading != Vector3.ZERO:
		actor.rotation.y = atan2(heading.x,heading.z)
	play_clip(("Running" if running or nitro_left > 0.0 else "walking_2_inplace") if travelled > 0.001 else "Idle")
	trail.visible = nitro_left > 0.0 and travelled > 0.001
	if not completed:
		match step:
			0,1,3:
				if (step == 0 and not running) or (step == 1 and running) or (step == 3 and nitro_left > 0.0):
					distance_done += travelled
				if distance_done >= (1.5 if step == 3 else 2.0):
					complete_lesson()
			4:
				var remaining = 0
				for item in rewards.get_children():
					if item.visible:
						var p = Vector2(item.position.x,item.position.z)
						if p.distance_to(Vector2(at.x,at.z)) < 0.55:
							item.hide()
						else:
							remaining += 1
							item.rotation.y += delta*2.0
				message = "Items remaining: %d" % remaining
				if remaining == 0:
					complete_lesson()
			5:
				if Vector2(at.x,at.z).distance_to(Vector2(exit_pad.position.x,exit_pad.position.z)) < 0.5:
					complete_lesson()
	practice_bomb(delta)
	nitro_left = maxf(0.0,nitro_left-delta)
	if flash_left > 0.0:
		flash_left = maxf(0.0,flash_left-delta)
		if flash_left == 0.0:
			flame.hide()
	if is_instance_valid(caption):
		caption.text = message

func play_clip(clip: String) -> void:
	if not is_instance_valid(animator) or last_clip == clip:
		return
	if animator.has_animation(clip):
		last_clip = clip
		animator.play(clip,0.12)
		var anim = animator.get_animation(clip)
		anim.loop_mode = Animation.LOOP_LINEAR
