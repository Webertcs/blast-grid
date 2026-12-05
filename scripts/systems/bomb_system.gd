extends Node3D

const FUSE_TIME = 2.0

@export var max_bombs: int = 1
@export var blast_range: int = 2

var active_bombs: int = 0
var pending_explosions: Array[Vector3] = []
var placed_bombs: Dictionary = {}
var sentinels: Array[CharacterBody3D] = []

var exit_unlocked: bool = false
var level_completed: bool = false
var exit_material: StandardMaterial3D
var mission_time: float = 0.0

const SCORE_CRATE = 50
const SCORE_PICKUP = 100
const SCORE_SENTINEL = 300
const SCORE_VICTORY = 500
const SCORE_LIFE = 200
const TARGET_TIME = 120

var score: int = 0
var stars: int = 0

@onready var ash: CharacterBody3D = get_parent().get_node("ASH")

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.pressed and not event.echo:
			if event.physical_keycode == KEY_SPACE:
				place_bomb()

func _physics_process(_delta: float) -> void:
	update_bomb_fuses(_delta)
	trigger_bombs_in_fire()

	while not pending_explosions.is_empty():
		var center: Vector3 = pending_explosions.pop_front()
		explode(center)
		trigger_bombs_in_fire()

	if not game_over:
		update_sentinels()

	if not game_over:
		check_fire_damage()
		if not game_over:
			update_pickups(_delta)
			mission_time += _delta
			check_level_victory()

func place_bomb() -> void:
	if game_over or active_bombs >= max_bombs:
		return



	active_bombs += 1

	var center = Vector3(
		ash.global_position.x,
		0.32,
		ash.global_position.z
	)



	var bomb = MeshInstance3D.new()
	var sphere = SphereMesh.new()
	sphere.radius = 0.32
	sphere.height = 0.64

	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color("#242831")
	mat.metallic = 0.6
	mat.emission_enabled = true
	mat.emission = Color("#FF3010")
	mat.emission_energy_multiplier = 0.1

	sphere.material = mat
	bomb.mesh = sphere

	add_child(bomb)
	bomb.global_position = center

	var blink = bomb.create_tween().set_loops(4)
	blink.tween_property(mat, "emission_energy_multiplier", 2.0, 0.25)
	blink.tween_property(mat, "emission_energy_multiplier", 0.1, 0.25)

	placed_bombs[bomb] = FUSE_TIME

func explode(center: Vector3) -> void:
	var effect = Node3D.new()
	add_child(effect)
	effect.global_position = center

	var fire_mat = StandardMaterial3D.new()
	fire_mat.albedo_color = Color("#FFAA22")
	fire_mat.emission_enabled = true
	fire_mat.emission = Color("#FF6600")
	fire_mat.emission_energy_multiplier = 3.0

	create_flame(effect, Vector3.ZERO,
		Vector3(0.75, 0.6, 0.75), fire_mat)

	var space = get_world_3d().direct_space_state

	for direction: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:

		var reach = float(blast_range) + 0.45

		var query = PhysicsRayQueryParameters3D.create(
			center, center + direction * reach
		)

		query.exclude = [ash.get_rid()]
		query.collision_mask = 1

		var hit = space.intersect_ray(query)

		if not hit.is_empty():
			var hit_position: Vector3 = hit["position"]
			reach = center.distance_to(hit_position)

			var obstacle: Node = hit["collider"]

			if obstacle.is_in_group("destructible"):
				if not obstacle.is_queued_for_deletion():
					spawn_upgrade((obstacle as Node3D).global_position, effect.get_instance_id())
					obstacle.queue_free()
					add_score(SCORE_CRATE)
					print("CRATE DESTROYED!")

		if reach > 0.05:
			var dimensions = Vector3(0.75, 0.6, reach)

			if absf(direction.x) > 0.5:
				dimensions = Vector3(reach, 0.6, 0.75)

			create_flame(
				effect,
				direction * reach * 0.5,
				dimensions,
				fire_mat
			)

	var light = OmniLight3D.new()
	light.light_color = Color("#FF8822")
	light.light_energy = 5.0
	light.omni_range = 5.0
	effect.add_child(light)

	await get_tree().create_timer(0.4).timeout

	effect.queue_free()

func create_flame(parent_node: Node3D, at: Vector3,
		dimensions: Vector3, mat: Material) -> void:

	var flame = MeshInstance3D.new()
	var mesh = BoxMesh.new()
	mesh.size = dimensions
	mesh.material = mat
	flame.mesh = mesh
	flame.position = at
	parent_node.add_child(flame)
	register_fire(parent_node.global_position + at, dimensions, parent_node.get_instance_id())


var pickups: Array[Node3D] = []
var next_upgrade: int = 0
var upgrade_hud: Label

func _ready() -> void:
	var layer = CanvasLayer.new()
	layer.layer = 10
	add_child(layer)

	upgrade_hud = Label.new()
	upgrade_hud.position = Vector2(16, 12)
	upgrade_hud.add_theme_font_size_override("font_size", 22)
	upgrade_hud.add_theme_color_override("font_shadow_color", Color.BLACK)
	upgrade_hud.add_theme_constant_override("shadow_offset_x", 2)
	upgrade_hud.add_theme_constant_override("shadow_offset_y", 2)

	layer.add_child(upgrade_hud)
	spawn_sentinels()
	setup_exit()
	update_upgrade_hud()

func update_upgrade_hud() -> void:
	upgrade_hud.text = "VIDAS: %d  |  BOMBAS: %d  |  ALCANCE: %d  |  ROBOS: %d\nPONTOS: %06d" % [
		lives, max_bombs, blast_range, sentinels.size(), score
	]

func spawn_upgrade(at: Vector3, source_id: int) -> void:
	var kind: int = next_upgrade % 2
	next_upgrade += 1

	var pickup = Node3D.new()
	pickup.set_meta("kind", kind)
	pickup.set_meta("source_id", source_id)
	pickup.set_meta("available_at", Time.get_ticks_msec() + 500)

	add_child(pickup)
	pickup.global_position = Vector3(at.x, 0.5, at.z)

	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color("#298CFF") if kind == 0 else Color("#FF8811")
	mat.emission_enabled = true
	mat.emission = mat.albedo_color
	mat.emission_energy_multiplier = 1.5

	var model = MeshInstance3D.new()
	var mesh = BoxMesh.new()
	mesh.size = Vector3(0.65, 0.65, 0.65)
	mesh.material = mat
	model.mesh = mesh
	pickup.add_child(model)

	var label = Label3D.new()
	label.text = "B+1" if kind == 0 else "F+1"
	label.position = Vector3(0, 0.65, 0)
	label.font_size = 40
	label.pixel_size = 0.008
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	pickup.add_child(label)

	pickups.append(pickup)

func update_pickups(delta: float) -> void:
	for i in range(pickups.size() - 1, -1, -1):
		var pickup: Node3D = pickups[i]

		pickup.rotate_y(delta * 2.0)

		if fire_touches_position(
			pickup.global_position,
			int(pickup.get_meta("source_id"))
		):
			pickups.remove_at(i)
			pickup.queue_free()
			print("POWER UP DESTROYED!")
			continue

		if Time.get_ticks_msec() < int(pickup.get_meta("available_at")):
			continue

		var distance = ash.global_position - pickup.global_position
		distance.y = 0.0

		if distance.length() < 0.8:
			add_score(SCORE_PICKUP)
			var kind: int = int(pickup.get_meta("kind"))

			if kind == 0:
				max_bombs = mini(max_bombs + 1, 5)
				print("BOMB UP! Capacity: ", max_bombs)
			else:
				blast_range = mini(blast_range + 1, 6)
				print("FIRE UP! Range: ", blast_range)

			pickups.remove_at(i)
			pickup.queue_free()
			update_upgrade_hud()


var lives: int = 3
var game_over: bool = false
var invulnerable_until: int = 0
var damage_zones: Array[Dictionary] = []

func register_fire(center: Vector3, dimensions: Vector3, source_id: int) -> void:
	var half = Vector2(dimensions.x, dimensions.z) * 0.5
	var point = Vector2(center.x, center.z)

	damage_zones.append({
		"bounds": Rect2(point - half, half * 2.0),
		"source_id": source_id,
		"expires": Time.get_ticks_msec() + 400
	})

func check_fire_damage() -> void:
	var now: int = Time.get_ticks_msec()
	var point = Vector2(ash.global_position.x, ash.global_position.z)

	for i in range(damage_zones.size() - 1, -1, -1):
		var zone: Dictionary = damage_zones[i]

		if now >= int(zone["expires"]):
			damage_zones.remove_at(i)
			continue

		var bounds: Rect2 = zone["bounds"]

		if bounds.has_point(point):
			receive_damage()
			if game_over:
				return

func receive_damage() -> void:
	if game_over:
		return

	var now: int = Time.get_ticks_msec()

	if now < invulnerable_until:
		return

	lives -= 1
	invulnerable_until = now + 1500

	update_upgrade_hud()
	print("ASH HIT! Lives: ", lives)

	if lives <= 0:
		finish_game()
	else:
		ash.call("start_action", "Hit_Reaction", 0.9, true)

func finish_game() -> void:
	for robot in sentinels:
		if is_instance_valid(robot):
			robot.set_physics_process(false)
			robot.velocity = Vector3.ZERO
	game_over = true
	ash.velocity = Vector3.ZERO
	ash.set_physics_process(false)
	ash.set_process(false)
	prepare_death_pose()

	var animator = ash.find_child("AnimationPlayer", true, false) as AnimationPlayer

	if animator != null and animator.has_animation("Dead"):
		animator.play("Dead", 0.1)

	upgrade_hud.text += "  |  GAME OVER"
	print("GAME OVER")

	for bomb in placed_bombs.keys():
		if is_instance_valid(bomb):
			bomb.queue_free()

	placed_bombs.clear()
	pending_explosions.clear()
	damage_zones.clear()
	active_bombs = 0

	set_physics_process(false)
	show_result_screen(false)

func fire_touches_position(
	at: Vector3,
	ignored_source: int = 0
) -> bool:

	var point = Vector2(at.x, at.z)
	var now = Time.get_ticks_msec()

	for zone in damage_zones:
		if now >= int(zone["expires"]):
			continue

		if int(zone["source_id"]) == ignored_source:
			continue

		var bounds: Rect2 = zone["bounds"]

		if bounds.has_point(point):
			return true

	return false


func prepare_death_pose() -> void:
	var model: Node3D = ash.get_node_or_null("ASH") as Node3D

	if model == null:
		return

	var space = get_world_3d().direct_space_state

	var shape = BoxShape3D.new()
	shape.size = Vector3(0.8, 0.7, 3.0)

	var query = PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.exclude = [ash.get_rid()]
	query.collision_mask = ash.collision_mask
	query.collide_with_areas = false
	query.collide_with_bodies = true

	var angles: Array[float] = [
		model.global_rotation.y,
		0.0,
		PI / 2.0,
		PI,
		-PI / 2.0
	]

	var offsets: Array[Vector3] = [Vector3.ZERO]

	for distance: float in [0.35, 0.7, 0.95]:
		for direction: Vector3 in [
			Vector3.LEFT,
			Vector3.RIGHT,
			Vector3.FORWARD,
			Vector3.BACK
		]:
			offsets.append(direction * distance)

	for offset in offsets:
		if offset != Vector3.ZERO:
			if ash.move_and_collide(offset, true) != null:
				continue

		for angle in angles:
			query.transform = Transform3D(
				Basis(Vector3.UP, angle),
				ash.global_position + offset + Vector3.UP * 0.55
			)

			if space.intersect_shape(query, 1).is_empty():
				if offset != Vector3.ZERO:
					ash.move_and_collide(offset)

				model.global_rotation = Vector3(0.0, angle, 0.0)
				return


func update_bomb_fuses(delta: float) -> void:
	for item in placed_bombs.keys():
		var bomb: MeshInstance3D = item

		var remaining: float = float(placed_bombs[bomb]) - delta

		placed_bombs[bomb] = remaining

		if remaining <= 0.0:
			queue_bomb_explosion(bomb)


func trigger_bombs_in_fire() -> void:
	for item in placed_bombs.keys():
		var bomb: MeshInstance3D = item

		if fire_touches_position(bomb.global_position):
			print("CHAIN REACTION!")
			queue_bomb_explosion(bomb)


func queue_bomb_explosion(bomb: MeshInstance3D) -> void:
	if not placed_bombs.has(bomb):
		return

	var center: Vector3 = bomb.global_position

	placed_bombs.erase(bomb)

	active_bombs -= 1

	bomb.queue_free()

	pending_explosions.append(center)


func spawn_sentinels() -> void:
	var positions: Array[Vector3] = [
		Vector3(-10.0, 0.55, -4.0),
		Vector3(8.0, 0.55, -10.0),
		Vector3(10.0, 0.55, 4.0)
	]

	for spawn_position in positions:
		var robot: CharacterBody3D
		if spawn_position == positions[1]:
			robot = preload("res://scripts/enemies/hunter.gd").new()
			robot.set("target", ash)
		elif spawn_position == positions[2]:
			robot = preload("res://scripts/enemies/titan.gd").new()
		else:
			robot = preload("res://scripts/enemies/sentinel.gd").new()

		robot.position = spawn_position
		add_child(robot)
		sentinels.append(robot)

	print("SENTINELS READY: ", sentinels.size())


func update_sentinels() -> void:
	for i in range(sentinels.size() - 1, -1, -1):
		var robot: CharacterBody3D = sentinels[i]

		if not is_instance_valid(robot):
			sentinels.remove_at(i)
			update_upgrade_hud()
			continue

		if robot_destroyed_by_fire(robot):
			sentinels.remove_at(i)
			robot.set_physics_process(false)
			robot.queue_free()

			update_upgrade_hud()

			add_score(800 if robot.is_in_group("titans") else (500 if robot.is_in_group("hunters") else SCORE_SENTINEL))
			print("TITAN DESTROYED!" if robot.is_in_group("titans") else ("HUNTER DESTROYED!" if robot.is_in_group("hunters") else "SENTINEL DESTROYED!"))
			continue

	for robot in sentinels:
		var distance = robot.global_position - ash.global_position
		distance.y = 0.0

		if distance.length() < 0.95:
			receive_damage()

			if game_over:
				return


func setup_exit() -> void:
	exit_material = get_parent().get("green_mat") as StandardMaterial3D

	set_exit_color(Color("#DC2626"))


func set_exit_color(color: Color) -> void:
	if exit_material == null:
		return

	exit_material.albedo_color = color
	exit_material.emission_enabled = true
	exit_material.emission = color
	exit_material.emission_energy_multiplier = 0.5


func check_level_victory() -> void:
	if game_over or level_completed:
		return

	if not exit_unlocked and sentinels.is_empty():
		exit_unlocked = true
		set_exit_color(Color("#21D98A"))

		print("EXIT UNLOCKED!")

	if not exit_unlocked:
		return

	var position_on_map = ash.global_position

	if absf(position_on_map.x - 9.0) <= 0.9:
		if absf(position_on_map.z + 9.0) <= 0.9:
			finish_level()


func finish_level() -> void:
	if level_completed or game_over:
		return

	calculate_final_score()
	level_completed = true
	game_over = true

	ash.velocity = Vector3.ZERO
	ash.set_physics_process(false)
	ash.set_process(false)

	for bomb in placed_bombs.keys():
		if is_instance_valid(bomb):
			bomb.queue_free()

	placed_bombs.clear()
	pending_explosions.clear()
	damage_zones.clear()
	active_bombs = 0

	set_physics_process(false)

	var animator = ash.find_child(
		"AnimationPlayer", true, false
	) as AnimationPlayer

	if animator != null and animator.has_animation("victory"):
		animator.play("victory", 0.15)

	show_result_screen(true)

	print("MISSION COMPLETE!")
	print("TIME: ", mission_time)
	print("LIVES: ", lives)


func add_score(points: int) -> void:
	if game_over or level_completed:
		return

	score += points
	update_upgrade_hud()

	print("SCORE +", points, " | TOTAL: ", score)


func calculate_final_score() -> void:
	var time_bonus: int = maxi(
		0, TARGET_TIME - ceili(mission_time)
	) * 5

	var final_bonus: int = (
		SCORE_VICTORY
		+ lives * SCORE_LIFE
		+ time_bonus
	)

	add_score(final_bonus)

	stars = 1

	if lives >= 2:
		stars = 2

	if lives == 3 and mission_time <= TARGET_TIME:
		stars = 3

	print("FINAL SCORE: ", score)
	print("STARS: ", stars)


func show_result_screen(won: bool) -> void:

	await get_tree().create_timer(1.0).timeout

	var layer = CanvasLayer.new()
	layer.layer = 30
	add_child(layer)

	var overlay = ColorRect.new()
	overlay.color = Color(0.02, 0.04, 0.07, 0.72)
	layer.add_child(overlay)

	overlay.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	var center = CenterContainer.new()
	overlay.add_child(center)

	center.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	var panel = PanelContainer.new()
	center.add_child(panel)

	var accent = Color("#FACC15") if won else Color("#FF5050")

	var style = StyleBoxFlat.new()
	style.bg_color = Color("#18232E")
	style.border_color = accent
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 22
	style.content_margin_bottom = 22

	panel.add_theme_stylebox_override("panel", style)

	var column = VBoxContainer.new()
	column.custom_minimum_size.x = 310
	column.add_theme_constant_override("separation", 12)

	panel.add_child(column)

	add_result_label(
		column, "BLAST GRID",
		20, Color("#94A3B8")
	)

	var heading = "MISSAO CUMPRIDA!" if won else "GAME OVER"

	add_result_label(column, heading, 32, accent)

	var result_stars: int = stars if won else 0

	var star_text = "★".repeat(result_stars)
	star_text += "☆".repeat(3 - result_stars)

	add_result_label(
		column, star_text, 44, accent
	)

	add_result_label(
		column, "PONTUACAO FINAL",
		16, Color("#94A3B8")
	)

	add_result_label(
		column, "%06d" % score,
		42, Color.WHITE
	)

	column.add_child(HSeparator.new())

	var minutes = floori(mission_time / 60.0)
	var seconds = int(mission_time) % 60

	add_result_label(
		column,
		"TEMPO: %02d:%02d" % [minutes, seconds],
		20, Color.WHITE
	)

	add_result_label(
		column,
		"VIDAS: %d/3" % lives,
		20, Color.WHITE
	)

	add_result_label(
		column,
		"ROBOS RESTANTES: %d" % sentinels.size(),
		20, Color.WHITE
	)

	var retry = Button.new()

	retry.text = "JOGAR NOVAMENTE" if won else "TENTAR NOVAMENTE"

	retry.custom_minimum_size.y = 58

	retry.add_theme_font_size_override(
		"font_size", 21
	)

	var button_style = StyleBoxFlat.new()

	button_style.bg_color = Color("#20784B") if won else Color("#A62E30")

	button_style.set_corner_radius_all(10)

	retry.add_theme_stylebox_override(
		"normal", button_style
	)

	var hover_style = button_style.duplicate()
	hover_style.bg_color = button_style.bg_color.lightened(0.15)

	retry.add_theme_stylebox_override(
		"hover", hover_style
	)

	var pressed_style = button_style.duplicate()
	pressed_style.bg_color = button_style.bg_color.darkened(0.15)

	retry.add_theme_stylebox_override(
		"pressed", pressed_style
	)

	column.add_child(retry)

	retry.pressed.connect(restart_level)

	retry.grab_focus()


func add_result_label(
	parent_node: VBoxContainer,
	value: String,
	font_size: int,
	color: Color
) -> void:

	var label = Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	label.add_theme_font_size_override(
		"font_size", font_size
	)

	label.add_theme_color_override(
		"font_color", color
	)

	parent_node.add_child(label)


func restart_level() -> void:

	get_tree().call_deferred("reload_current_scene")



func robot_destroyed_by_fire(robot: CharacterBody3D) -> bool:
	if not robot.is_in_group("titans"):
		return fire_touches_position(robot.global_position)

	var point = Vector2(
		robot.global_position.x,
		robot.global_position.z
	)

	var now: int = Time.get_ticks_msec()

	for zone in damage_zones:
		if now >= int(zone["expires"]):
			continue

		var bounds: Rect2 = zone["bounds"]

		if bounds.has_point(point):
			var source_id: int = int(zone["source_id"])

			if bool(robot.call("receive_blast", source_id)):
				return true

	return false