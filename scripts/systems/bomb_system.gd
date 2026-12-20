extends Node3D

const Grid = preload("res://scripts/systems/arena_grid.gd")

const Progress = preload("res://scripts/components/game_progress.gd")
const Presentation = preload("res://scripts/components/game_presentation.gd")
var presentation
var tactical_hud
var pause_menu
var gameplay_clock: float = 0.0
var last_hud_second: int = -1
var boost_refresh := 0.0

const FUSE_TIME = 2.0
const FLAME_WIDTH = 1.1

@export var max_bombs: int = 1
@export var blast_range: int = 2

var active_bombs: int = 0
var bomb_requested: bool = false
var pending_explosions: Array[Vector3] = []
var placed_bombs: Dictionary = {}
var sentinels: Array[CharacterBody3D] = []

const SENTINEL_SHOT_RANGE = 7.0
const SENTINEL_SHOT_SPEED = 7.0
const SENTINEL_CHARGE_TIME = 1.0
const SENTINEL_SHOT_COOLDOWN = 4.0

var sentinel_cooldown: float = 1.5
var sentinel_charge_left: float = 0.0
var sentinel_aim: Vector3 = Vector3.ZERO
var sentinel_warning: Label3D
var charging_sentinel: CharacterBody3D

var sentinel_shot: MeshInstance3D
var sentinel_shot_direction: Vector3 = Vector3.ZERO
var sentinel_shot_remaining: float = 0.0


var exit_unlocked: bool = false
var boss_spawned: bool = false
var level_completed: bool = false
var exit_material: StandardMaterial3D
var mission_time: float = 0.0

const SCORE_CRATE = 50
const SCORE_PICKUP = 100
const SCORE_SENTINEL = 300
const SCORE_VICTORY = 500
const SCORE_LIFE = 200
const TARGET_TIME = 240

var stats = preload("res://scripts/systems/mission_stats.gd").new()
var score: int = 0
var stars: int = 0

@onready var ash: CharacterBody3D = get_parent().get_node("ASH")

func mission_key() -> String:
	return get_parent().get_meta("mission_id","factory")

func is_laboratory() -> bool:
	return String(get_parent().get_meta("mission_id","factory")) == "laboratory"

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.pressed and not event.echo:
			if event.physical_keycode == KEY_SPACE:
				bomb_requested = true

func clock_msec() -> int:
	return int(gameplay_clock * 1000.0)

func _physics_process(_delta: float) -> void:
	gameplay_clock += _delta
	boost_refresh -= _delta
	if boost_refresh <= 0.0:
		boost_refresh = 0.1
		tactical_hud.show_boost(ash.get("boosts").caption())
	if bomb_requested:
		bomb_requested = false
		place_bomb()

	update_bomb_fuses(_delta)
	trigger_bombs_in_fire()

	while not pending_explosions.is_empty():
		var center: Vector3 = pending_explosions.pop_front()
		explode(center)
		trigger_bombs_in_fire()

	if not game_over:
		update_sentinels()

	if not game_over:
		update_sentinel_weapon(_delta)

	if not game_over:
		check_fire_damage()
		if not game_over:
			update_pickups(_delta)
			mission_time += _delta
			if int(mission_time) != last_hud_second:
				last_hud_second = int(mission_time)
				update_upgrade_hud()
			check_level_victory()

func bomb_reserved(_center: Vector3) -> bool:
	return false

func place_bomb() -> void:
	if game_over or active_bombs >= max_bombs:
		return



	if level_completed:
		return

	var center: Vector3 = find_bomb_cell()

	if center == Vector3.INF:
		return

	if bomb_reserved(center):
		return
	for existing in placed_bombs.keys():
		if existing.global_position.distance_squared_to(center) < 0.01:
			return

	active_bombs += 1
	update_upgrade_hud()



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

	if install_bomb_visual(bomb):
		bomb.mesh = null
	else:
		var blink = bomb.create_tween().set_loops(4)
		blink.tween_property(mat, "emission_energy_multiplier", 2.0, 0.25)
		blink.tween_property(mat, "emission_energy_multiplier", 0.1, 0.25)

	var warning := MeshInstance3D.new()
	warning.name = "FuseRing"
	var ring := TorusMesh.new()
	ring.inner_radius = 0.41
	ring.outer_radius = 0.47
	ring.rings = 20
	ring.ring_segments = 6
	ring.material = presentation.fx_material(Color("#FF703A"))
	warning.mesh = ring
	warning.position.y = -0.23
	warning.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bomb.add_child(warning)
	placed_bombs[bomb] = FUSE_TIME
	presentation.cue("place")

func install_bomb_visual(bomb: MeshInstance3D) -> bool:
	var path = "res://assets/items/bomb/bomb.glb"
	if not ResourceLoader.exists(path):
		return false

	var packed = load(path) as PackedScene
	if packed == null:
		return false

	var model = packed.instantiate() as Node3D
	if model == null:
		return false

	var holder = Node3D.new()
	bomb.add_child(holder)
	holder.add_child(model)

	var bounds = AABB()
	var found = false
	var meshes = model.find_children("*", "MeshInstance3D", true, false)
	if model is MeshInstance3D:
		meshes.append(model)

	for node in meshes:
		var part = node as MeshInstance3D
		if part.mesh == null:
			continue
		var relative = holder.global_transform.affine_inverse() * part.global_transform
		var local_bounds = relative * part.get_aabb()
		if found:
			bounds = bounds.merge(local_bounds)
		else:
			bounds = local_bounds
			found = true

	var width = maxf(bounds.size.x, bounds.size.z)
	if not found or width < 0.001 or bounds.size.y < 0.001:
		holder.queue_free()
		return false

	var factor = minf(0.72 / width, 0.82 / bounds.size.y) * 0.88
	holder.scale = Vector3.ONE * factor
	var midpoint = bounds.get_center()
	holder.position = Vector3(
		-midpoint.x * factor,
		-bomb.position.y - bounds.position.y * factor,
		-midpoint.z * factor
	)

	# A local visual pulse only; the existing fuse and explosion remain authoritative.
	var glow = OmniLight3D.new()
	glow.name = "BombWarningLight"
	glow.light_color = Color("#FF481C")
	glow.light_energy = 0.25
	glow.omni_range = 1.6
	glow.position = Vector3(0, 0.3, 0)
	bomb.add_child(glow)
	return true


func explode(center: Vector3) -> void:
	presentation.cue("blast")
	presentation.shake_camera(0.045, 0.13)
	var effect = Node3D.new()
	add_child(effect)
	effect.global_position = center

	var fire_mat = StandardMaterial3D.new()
	fire_mat.albedo_color = Color("#FFAA22")
	fire_mat.emission_enabled = true
	fire_mat.emission = Color("#FF6600")
	fire_mat.emission_energy_multiplier = 3.0

	create_flame(effect, Vector3.ZERO,
		Vector3(1.1, 0.6, 1.1), fire_mat)

	for direction: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:

		var reach = Grid.reach(blast_range)

		var hit = find_blast_obstacle(center, direction, reach)

		reach = float(hit["reach"])

		var obstacle = hit["obstacle"] as StaticBody3D

		if is_instance_valid(obstacle):
			if obstacle.is_in_group("destructible"):
				if not obstacle.is_queued_for_deletion():
					spawn_upgrade(
						obstacle.global_position,
						effect.get_instance_id()
					)

					obstacle.queue_free()
					for robot in sentinels:
						if is_instance_valid(robot) and robot.has_method("refresh_obstacles"):
							robot.refresh_obstacles()
					presentation.crate_burst(obstacle.global_position)
					stats.crates += 1
					tactical_hud.points(obstacle.global_position, "", SCORE_CRATE)
					add_score(SCORE_CRATE)
					print("CRATE DESTROYED!")

		if reach > 0.05:
			var dimensions = Vector3(1.1, 0.6, reach)

			if absf(direction.x) > 0.5:
				dimensions = Vector3(reach, 0.6, 1.1)

			create_flame(
				effect,
				direction * reach * 0.5,
				dimensions,
				fire_mat
			)

	var light = OmniLight3D.new()
	light.light_color = Color("#FF8822")
	light.light_energy = 2.0 if presentation.low_fx else 5.0
	light.omni_range = 5.0
	light.shadow_enabled = false
	effect.add_child(light)
	effect.create_tween().tween_property(light,"light_energy",0.0,0.40)
	# Visual smoke/embers persist; fire damage expires at the original 400 ms.
	await get_tree().create_timer(1.05, false).timeout

	effect.queue_free()

func create_flame(parent_node: Node3D, at: Vector3,
		dimensions: Vector3, _mat: Material) -> void:

	register_fire(
		parent_node.global_position + at,
		dimensions,
		parent_node.get_instance_id()
	)

	preload("res://scripts/components/blast_flame.gd").create(
		parent_node, at, dimensions, presentation.low_fx
	)


var pickups: Array[Node3D] = []
var next_upgrade: int = 0
const CHICKEN_COUNT = 2
var chicken_positions: Array[Vector3] = []
# Lifetime is the current scene. No distribution state is written to campaign saves.
var crate_bonuses := {}
var opened_crates := {}
var reachable_crates := []
var planting_cells := {}
var rewards_ready := false
var reward_rng := RandomNumberGenerator.new()

func _ready() -> void:
	var layer = CanvasLayer.new()
	layer.layer = 10
	add_child(layer)

	tactical_hud = preload("res://scripts/ui/tactical_hud.gd").new()
	layer.add_child(tactical_hud)
	tactical_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	presentation = Presentation.new()
	add_child(presentation)
	pause_menu = preload("res://scripts/ui/pause_menu.gd").new()
	add_child(pause_menu)
	plan_rewards()
	spawn_sentinels()
	setup_exit()
	update_upgrade_hud()
	mission_intro()

func mission_intro() -> void:
	var sector = "02   /   SECRET LABORATORY" if is_laboratory() else "01   /   INDUSTRIAL FACTORY"
	tactical_hud.notice("BLAST GRID   •   SECTOR " + sector + "\nELIMINATE ALL ROBOTS + COLOSSUS\nREACH THE GREEN EXTRACTION PAD", 3.0)

func update_upgrade_hud() -> void:
	if is_instance_valid(tactical_hud):
		tactical_hud.set_snapshot(lives, max_bombs, blast_range, sentinels.size(), score, mission_time, active_bombs)

func spawn_upgrade(at: Vector3, source_id: int) -> void:
	var cell = reward_cell(at)
	if get_tree().paused or game_over or opened_crates.has(cell):
		return
	# Claim the actual box, even if an extra pickup appears on a neighboring tile.
	if crate_bonuses.has(cell):
		opened_crates[cell] = true
	var first = pickups.size()
	reveal_upgrade(at,source_id)
	for i in range(first,pickups.size()):
		pickups[i].set_meta("bonus_kind",crate_bonuses.get(cell,-1))

func reveal_upgrade(at: Vector3, source_id: int) -> void:
	var kind: int = next_upgrade % 2

	for i in range(chicken_positions.size()):
		if at.distance_to(chicken_positions[i]) < 0.05:
			kind = 2
			chicken_positions.remove_at(i)
			break
	if kind != 2:
		next_upgrade += 1

	create_upgrade(at, source_id, kind)

func create_upgrade(at: Vector3, source_id: int, kind: int) -> void:
	var pickup = Node3D.new()
	pickup.set_meta("kind", kind)
	pickup.set_meta("source_id", source_id)
	pickup.set_meta("available_at", clock_msec() + 500)

	add_child(pickup)
	pickup.global_position = Vector3(at.x, 0.5, at.z)

	pickups.append(pickup)
	if kind == 2:
		if not install_pickup_visual(pickup, kind):
			create_chicken(pickup)
		return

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

	var has_imported_visual = install_pickup_visual(pickup, kind)
	if has_imported_visual:
		model.hide()

	var label = Label3D.new()
	label.text = "B+1" if kind == 0 else "F+1"

	# Keep the label above the raised, bobbing model.
	var label_height = 1.70 if has_imported_visual else 0.65
	label.position = Vector3(0, label_height, 0)
	label.font_size = 40
	label.pixel_size = 0.008
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	pickup.add_child(label)


func install_pickup_visual(pickup: Node3D, kind: int) -> bool:
	var path = "res://assets/items/capacity/capacity.glb"
	var accent = Color("#38C8FF")
	if kind == 1:
		path = "res://assets/items/range/range.glb"
		accent = Color("#FF941F")
	elif kind == 2:
		path = "res://assets/items/chicken/chicken.glb"

	if not ResourceLoader.exists(path):
		return false

	var packed = load(path) as PackedScene
	if packed == null:
		return false

	var robot = packed.instantiate()
	if not robot is Node3D:
		robot.free()
		return false
	var asset = robot as Node3D

	var holder = Node3D.new()
	holder.name = "PickupVisual"
	pickup.add_child(holder)
	holder.add_child(asset)

	var bounds = AABB()
	var found = false
	var meshes = asset.find_children("*", "MeshInstance3D", true, false)
	if asset is MeshInstance3D:
		meshes.append(asset)

	for node in meshes:
		var part = node as MeshInstance3D
		if part.mesh == null:
			continue
		var relative = holder.global_transform.affine_inverse() * part.global_transform
		var local_bounds = relative * part.get_aabb()
		if found:
			bounds = bounds.merge(local_bounds)
		else:
			bounds = local_bounds
			found = true

	var width = maxf(bounds.size.x, bounds.size.z)
	if not found or width < 0.001 or bounds.size.y < 0.001:
		pickup.remove_child(holder)
		holder.queue_free()
		return false

	# The factory pillars occlude ground-level items from the tilted camera.
	# Raise only the visual; collection and fire checks use the unchanged root.
	var target_width = 0.95 if kind == 2 else 0.78
	var max_height = 0.82
	var extra_lift = 1.15 if kind == 2 else 1.05
	var factor = minf(target_width / width, max_height / bounds.size.y)
	var midpoint = bounds.get_center()
	holder.scale = Vector3.ONE * factor
	holder.position = Vector3(
		-midpoint.x * factor,
		-midpoint.y * factor + extra_lift,
		-midpoint.z * factor
	)
	holder.set_meta("base_y", holder.position.y)

	if kind == 2:
		return true

	# Decorative ring only. No physics body or change to the pickup position.
	var ring = MeshInstance3D.new()
	var torus = TorusMesh.new()
	torus.inner_radius = 0.37
	torus.outer_radius = 0.44
	torus.rings = 24
	torus.ring_segments = 8
	var ring_mat = StandardMaterial3D.new()
	ring_mat.albedo_color = accent
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.emission_enabled = true
	ring_mat.emission = accent
	ring_mat.emission_energy_multiplier = 1.2
	torus.material = ring_mat
	ring.mesh = torus
	ring.position.y = 0.48
	pickup.add_child(ring)

	print("PICKUP 3D READY: ", path)
	return true


func update_pickups(delta: float) -> void:
	for i in range(pickups.size() - 1, -1, -1):
		var pickup: Node3D = pickups[i]

		pickup.rotate_y(delta * 2.0)

		var visual = pickup.get_node_or_null("PickupVisual") as Node3D
		if is_instance_valid(visual):
			var phase = float(pickup.get_meta("visual_phase", 0.0)) + delta * TAU * 1.1
			pickup.set_meta("visual_phase", fposmod(phase, TAU))
			visual.position.y = float(visual.get_meta("base_y")) + sin(phase) * 0.16

		if fire_touches_position(
			pickup.global_position,
			int(pickup.get_meta("source_id"))
		):
			pickups.remove_at(i)
			pickup.queue_free()
			print("POWER UP DESTROYED!")
			continue

		if clock_msec() < int(pickup.get_meta("available_at")):
			continue

		var distance = ash.global_position - pickup.global_position
		distance.y = 0.0

		if distance.length() < 0.8:
			var kind: int = int(pickup.get_meta("kind"))

			if (kind == 0 and max_bombs >= 5) or (kind == 1 and blast_range >= 6) or (kind == 2 and lives >= 3):
				continue

			stats.pickups += 1
			if clock_msec() >= invulnerable_until:
				ash.get("marker").highlight(Color("#FFE179"), 0.42)
			add_score(SCORE_PICKUP)
			var boosts = ash.get("boosts")
			if kind != 2 and boosts.current < 0:
				var bonus: int = pickup.get_meta("bonus_kind",-1)
				var usable = bonus!=boosts.Kind.RECHARGE or ash.get("nitro_cooldown_remaining")>0.
				if bonus >= 0 and usable:
					boosts.activate(bonus)
					presentation.cue("boost")
			tactical_hud.points(pickup.global_position, ["CAPACITY", "RANGE", "LIFE"][kind], SCORE_PICKUP)
			presentation.cue("pickup")

			if kind == 0:
				max_bombs = mini(max_bombs + 1, 5)
				print("BOMB UP! Capacity: ", max_bombs)
			elif kind == 1:
				blast_range = mini(blast_range + 1, 6)
				print("FIRE UP! Range: ", blast_range)
			else:
				lives = mini(lives + 1, 3)
				print("CHICKEN! LIFE RECOVERED: ", lives)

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
		"expires": clock_msec() + 400
	})

func check_fire_damage() -> void:
	var now: int = clock_msec()
	var point = Vector2(ash.global_position.x, ash.global_position.z)

	for i in range(damage_zones.size() - 1, -1, -1):
		var zone: Dictionary = damage_zones[i]

		if now >= int(zone["expires"]):
			damage_zones.remove_at(i)
			continue

		var bounds: Rect2 = zone["bounds"]

		if bounds.has_point(point):
			receive_damage(true)
			if game_over:
				return

func receive_damage(fire: bool = false) -> void:
	if game_over:
		return

	var now: int = clock_msec()

	if now < invulnerable_until:
		return

	var boosts = ash.get("boosts")
	if boosts.absorb(fire):
		if boosts.current < 0:
			invulnerable_until = now + 1500
			tactical_hud.notice("SHIELD  /  HIT BLOCKED")
			presentation.cue("boost")
		return
	lives -= 1
	tactical_hud.damage()
	ash.get("marker").highlight(Color("#FF4C53"), 1.5, 5)
	if lives > 0:
		presentation.cue("damage")
	invulnerable_until = now + 1500

	update_upgrade_hud()
	print("ASH HIT! Lives: ", lives)

	if lives <= 0:
		finish_game()
	else:
		ash.call("start_action", "Hit_Reaction", 0.9, true)

func finish_game() -> void:
	pause_menu.end_run()
	presentation.end_run(false)
	clear_sentinel_weapon()
	for robot in sentinels:
		if is_instance_valid(robot):
			robot.set_physics_process(false)
			robot.velocity = Vector3.ZERO
			if robot.is_in_group("colossus") or robot.is_in_group("juggernaut"):
				robot.call("clear_attack")
	game_over = true
	ash.velocity = Vector3.ZERO
	ash.set_physics_process(false)
	ash.set_process(false)
	prepare_death_pose()

	var animator = ash.find_child("AnimationPlayer", true, false) as AnimationPlayer

	if animator != null and animator.has_animation("Dead"):
		animator.play("Dead", 0.1)

	update_upgrade_hud()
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
	var now = clock_msec()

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

		var ring := bomb.get_node("FuseRing") as MeshInstance3D
		var elapsed_time := FUSE_TIME - remaining
		var tension := sin(TAU * (elapsed_time + elapsed_time * elapsed_time))
		ring.scale = Vector3.ONE * (1.0 + 0.09 * tension)
		if remaining <= 0.5:
			if remaining + delta > 0.5:
				presentation.cue("fuse")
			ring.mesh.material.albedo_color = Color.WHITE if tension > 0 else Color("#FF352B")
		var glow = bomb.get_node_or_null("BombWarningLight") as OmniLight3D
		if is_instance_valid(glow):
			var elapsed = clampf(FUSE_TIME - remaining, 0.0, FUSE_TIME)
			var pulse = 0.5 + 0.5 * sin(TAU * (1.5 * elapsed + 1.0 * elapsed * elapsed))
			glow.light_energy = lerpf(0.2, 2.0, pulse)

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
	update_upgrade_hud()

	bomb.queue_free()

	pending_explosions.append(center)


func spawn_sentinels() -> void:
	# Distinct open grid cells; leave the ASH spawn and exit clear.
	var positions: Array[Vector3] = [
		Vector3(-Grid.EDGE, 0.55, -4.65),
		Vector3(4.65, 0.55, -Grid.EDGE),
		Vector3(Grid.EDGE, 0.55, 4.65),
		Vector3(Grid.EDGE, 0.55, -4.65),
		Vector3(-4.65, 0.55, -Grid.STEP),
		Vector3(4.65, 0.55, Grid.EDGE)
	]
	if is_laboratory():
		positions.append_array([Vector3(-Grid.EDGE,0.55,Grid.STEP),Vector3(Grid.EDGE,0.55,-Grid.STEP),Vector3(-4.65,0.55,-Grid.EDGE)])
	for i in range(positions.size()):
		var robot: CharacterBody3D
		match i % 3:
			1:
				robot = preload("res://scripts/enemies/hunter.gd").new()
				robot.set("target", ash)
			2:
				robot = preload("res://scripts/enemies/titan.gd").new()
			_:
				robot = preload("res://scripts/enemies/sentinel.gd").new()
		robot.position = positions[i]
		add_child(robot)
		sentinels.append(robot)
	print("ROBOTS READY: ", sentinels.size())

func update_sentinels() -> void:
	for i in range(sentinels.size() - 1, -1, -1):
		var robot: CharacterBody3D = sentinels[i]

		if not is_instance_valid(robot):
			sentinels.remove_at(i)
			update_upgrade_hud()
			continue

		if robot_destroyed_by_fire(robot):
			if robot.tactics:
				robot.tactics.cancel()
			var kind = 3 if robot.is_in_group("colossus") or robot.is_in_group("juggernaut") else (2 if robot.is_in_group("titans") else (1 if robot.is_in_group("hunters") else 0))
			if kind == 3:
				robot.call("clear_attack")
			stats.robots += 1
			var reward: int = [SCORE_SENTINEL, 500, 800, 2500][kind]
			reward = robot.get_meta("reward",reward)
			tactical_hud.points(robot.global_position, robot.get_meta("callsign",["SENTINEL","HUNTER","TITAN","COLOSSUS"][kind]), reward)
			presentation.robot_burst(robot.global_position, kind)
			sentinels.remove_at(i)
			robot.set_physics_process(false)
			robot.queue_free()

			update_upgrade_hud()

			add_score(reward)
			continue

	for robot in sentinels:
		if robot.has_method("contact_safe") and robot.contact_safe():
			continue
		if robot.is_in_group("gridstalker") or (robot.is_in_group("juggernaut") and robot.recovery>0):
			continue
		var distance = robot.global_position - ash.global_position
		distance.y = 0.0

		if distance.length() < (1.05 if robot.is_in_group("colossus") else 0.95):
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

	if not boss_spawned and sentinels.is_empty():
		spawn_boss()
		return

	if boss_spawned and not exit_unlocked and sentinels.is_empty():
		exit_unlocked = true
		tactical_hud.notice("GRIDSTALKER DOWN   /   EXTRACTION OPEN" if mission_key()=="bio" else "JUGGERNAUT DOWN   /   EXTRACTION OPEN" if mission_key() == "cargo" else "COLOSSUS DOWN   /   EXTRACTION OPEN", 3.0)
		set_exit_color(Color("#21D98A"))

		print("EXIT UNLOCKED!")

	if not exit_unlocked:
		return

	var position_on_map = ash.global_position

	if absf(position_on_map.x - Grid.EDGE) <= 0.65:
		if absf(position_on_map.z + Grid.EDGE) <= 0.65:
			finish_level()


func spawn_boss() -> void:
	tactical_hud.notice("HOSTILES CLEARED   /   COLOSSUS X-01 INBOUND")
	spawn_colossus()

func spawn_colossus() -> void:
	boss_spawned = true
	clear_sentinel_weapon()
	var boss = preload("res://scripts/enemies/colossus.gd").new()
	var choices: Array[Vector3] = [
		Vector3(-Grid.EDGE,0.55,-Grid.EDGE), Vector3(Grid.EDGE,0.55,-Grid.EDGE),
		Vector3(Grid.EDGE,0.55,Grid.EDGE), Vector3(-Grid.EDGE,0.55,Grid.EDGE)
	]
	var best = choices[0]
	var best_distance = -1.0
	for point in choices:
		var distance = point.distance_squared_to(ash.global_position)
		if distance > best_distance:
			best = point
			best_distance = distance
	boss.position = best
	boss.target = ash
	add_child(boss)
	sentinels.append(boss)
	update_upgrade_hud()
	presentation.cue("boss_arrival")
	presentation.start_boss_music()
	print("BOSS ARRIVAL: COLOSSUS X-01")

func finish_level() -> void:
	clear_sentinel_weapon()
	if level_completed or game_over:
		return

	calculate_final_score()
	if not get_parent().get_meta("training",false):
		Progress.save_result(score, stars, mission_time, mission_key(), stats.snapshot())
	pause_menu.end_run()
	presentation.end_run(true)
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
	stars = stats.finish(mission_time, lives, TARGET_TIME, SCORE_VICTORY, SCORE_LIFE)
	add_score(stats.bonus)


func show_result_screen(won: bool) -> void:
	await get_tree().create_timer(1.0, false).timeout
	tactical_hud.hide()
	var result = preload("res://scripts/ui/mission_result.gd").new()
	add_child(result)
	result.display(self, won)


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
	if not robot.is_in_group("titans") and not robot.is_in_group("stalkers"):
		return fire_touches_position(robot.global_position)

	var point = Vector2(
		robot.global_position.x,
		robot.global_position.z
	)

	var now: int = clock_msec()

	for zone in damage_zones:
		if now >= int(zone["expires"]):
			continue

		var bounds: Rect2 = zone["bounds"]

		if bounds.has_point(point):
			var source_id: int = int(zone["source_id"])

			if bool(robot.call("receive_blast", source_id)):
				return true

	return false


var bomb_region := Grid.REGION

func find_bomb_cell() -> Vector3:
	var origin = Vector3(
		ash.global_position.x,
		0.32,
		ash.global_position.z
	)

	var nearest = Vector2i(
		roundi(origin.x / Grid.STEP),
		roundi(origin.z / Grid.STEP)
	)

	var space = get_world_3d().direct_space_state

	var best: Vector3 = Vector3.INF
	var best_distance: float = 4.01

	for dx in range(-1, 2):
		for dz in range(-1, 2):

			var cell = nearest + Vector2i(dx, dz)

			if not bomb_region.has_point(cell):
				continue

			var candidate = Vector3(
				cell.x * Grid.STEP,
				0.32,
				cell.y * Grid.STEP
			)

			var distance = origin.distance_squared_to(candidate)

			if distance >= best_distance:
				continue

			var point_query = PhysicsPointQueryParameters3D.new()
			point_query.position = candidate
			point_query.collision_mask = 1
			point_query.exclude = [ash.get_rid()]

			if not space.intersect_point(point_query, 1).is_empty():
				continue

			if distance > 0.001:
				var ray = PhysicsRayQueryParameters3D.create(
					origin,
					candidate,
					1,
					[ash.get_rid()]
				)

				if not space.intersect_ray(ray).is_empty():
					continue

			best = candidate
			best_distance = distance

	return best


func reward_cell(at: Vector3) -> Vector2i:
	return Vector2i(roundi(at.x/Grid.STEP),roundi(at.z/Grid.STEP))

func plan_rewards() -> void:
	if rewards_ready:
		return
	rewards_ready = true
	var grid = AStarGrid2D.new()
	grid.region = bomb_region
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	Grid.refresh(grid,get_tree())
	var start = reward_cell(ash.global_position)
	for crate in get_tree().get_nodes_in_group("destructible"):
		var cell = reward_cell(crate.global_position)
		crate_bonuses[cell] = -1
		# Require a route to a planting tile with all other crates still intact.
		for step in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var near = cell+step
			if not grid.region.has_point(near) or grid.is_point_solid(near):
				continue
			if not grid.get_id_path(start,near).is_empty():
				planting_cells[cell] = near
				reachable_crates.append(crate.global_position)
				crate_bonuses[cell] = ash.boosts.roll(reward_rng.randf(),INF)
				break
	var candidates = reachable_crates.filter(random_reward_allowed)
	# Keep the original shuffle so seeded enemy patrols retain their RNG sequence.
	candidates.shuffle()
	var count = mini(candidates.size(),CHICKEN_COUNT + (2 if mission_key()=="cargo" else 0))
	for i in count:
		chicken_positions.append(candidates[i])
	plan_special_rewards(candidates.slice(count))

func random_reward_allowed(_at: Vector3) -> bool:
	return true

func plan_special_rewards(_candidates: Array) -> void:
	pass

func create_chicken(parent_node: Node3D) -> void:
	var chicken = Node3D.new()
	parent_node.add_child(chicken)

	# Plate
	var plate = CylinderMesh.new()
	plate.top_radius = 0.44
	plate.bottom_radius = 0.38
	plate.height = 0.06
	plate.radial_segments = 24

	var plate_instance = MeshInstance3D.new()
	plate_instance.mesh = plate

	var plate_mat = StandardMaterial3D.new()
	plate_mat.albedo_color = Color("#E4E9EF")
	plate_instance.material_override = plate_mat

	chicken.add_child(plate_instance)

	# Roasted chicken body
	chicken_piece(
		chicken,
		Vector3(0, 0.18, 0),
		Vector3(0.58, 0.36, 0.68),
		Color("#C87A32")
	)

	# Wings
	for side in [-1.0, 1.0]:
		chicken_piece(
			chicken,
			Vector3(side * 0.25, 0.17, -0.05),
			Vector3(0.20, 0.23, 0.35),
			Color("#A85B25")
		)

		# Drumsticks
		chicken_piece(
			chicken,
			Vector3(side * 0.21, 0.14, 0.23),
			Vector3(0.24, 0.24, 0.36),
			Color("#D68B36")
		)

		# Bones
		chicken_piece(
			chicken,
			Vector3(side * 0.26, 0.15, 0.41),
			Vector3(0.10, 0.10, 0.20),
			Color("#FFF0CF")
		)


func chicken_piece(
	parent_node: Node3D,
	at: Vector3,
	dimensions: Vector3,
	color: Color
) -> void:
	var mesh = SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 16
	mesh.rings = 8

	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.55

	var instance = MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = mat
	instance.position = at
	instance.scale = dimensions

	parent_node.add_child(instance)


func find_blast_obstacle(
	center: Vector3,
	direction: Vector3,
	maximum: float
) -> Dictionary:

	var reach: float = maximum
	var obstacle: StaticBody3D = null

	var half_width: float = FLAME_WIDTH * 0.5
	var along_x: bool = absf(direction.x) > 0.5

	for node in get_parent().get_children():

		if not node is StaticBody3D:
			continue

		var body = node as StaticBody3D

		if (body.collision_layer & 1) == 0:
			continue

		for child in body.get_children():

			var collision = child as CollisionShape3D

			if collision == null or collision.disabled:
				continue

			var shape = collision.shape as BoxShape3D

			if shape == null:
				continue

			var local_box = AABB(
				-shape.size * 0.5,
				shape.size
			)

			var bounds: AABB = collision.global_transform * local_box

			var low: Vector3 = bounds.position
			var high: Vector3 = bounds.end

			# Ignore the floor and objects above the blast.
			if center.y < low.y or center.y > high.y:
				continue

			var lateral: float
			var lateral_min: float
			var lateral_max: float

			var entry: float
			var exit: float

			if along_x:
				lateral = center.z
				lateral_min = low.z
				lateral_max = high.z

				if direction.x > 0.0:
					entry = low.x - center.x
					exit = high.x - center.x
				else:
					entry = center.x - high.x
					exit = center.x - low.x

			else:
				lateral = center.x
				lateral_min = low.x
				lateral_max = high.x

				if direction.z > 0.0:
					entry = low.z - center.z
					exit = high.z - center.z
				else:
					entry = center.z - high.z
					exit = center.z - low.z

			# Check the entire width of the flame.
			if lateral + half_width <= lateral_min:
				continue

			if lateral - half_width >= lateral_max:
				continue

			if exit <= 0.0:
				continue

			entry = maxf(entry, 0.0)

			if entry > reach:
				continue

			reach = entry
			obstacle = body

	return {
		"reach": reach,
		"obstacle": obstacle
	}



func update_sentinel_weapon(delta: float) -> void:
	update_sentinel_projectile(delta)
	if game_over:
		return
	sentinel_cooldown = maxf(sentinel_cooldown - delta, 0.0)

	# Keep the same robot during its wind-up. Never transfer a charged shot
	# to another robot if the original shooter is destroyed.
	if sentinel_charge_left > 0.0:
		if not is_instance_valid(charging_sentinel) or charging_sentinel.is_queued_for_deletion():
			sentinel_charge_left = 0.0
			remove_sentinel_warning()
			charging_sentinel = null
			return
		sentinel_charge_left -= delta
		if is_instance_valid(sentinel_warning):
			sentinel_warning.visible = fmod(sentinel_charge_left, 0.2) < 0.12
		if sentinel_charge_left <= 0.0:
			remove_sentinel_warning()
			fire_sentinel_projectile(charging_sentinel)
			sentinel_cooldown = SENTINEL_SHOT_COOLDOWN
			charging_sentinel.set_physics_process(true)
			charging_sentinel = null
		return

	if sentinel_cooldown > 0.0:
		return

	# Both Sentinels can fire; use a shared cooldown to keep the six-enemy
	# encounter fair and retain the existing single-projectile system.
	var shooter: CharacterBody3D = null
	var best_distance = INF
	var best_aim = Vector3.ZERO
	for robot in sentinels:
		if not is_instance_valid(robot) or robot.is_queued_for_deletion():
			continue
		if robot.get_script().resource_path != "res://scripts/enemies/sentinel.gd":
			continue
		var aim = sentinel_target_direction(robot)
		if aim == Vector3.ZERO:
			continue
		var distance = robot.global_position.distance_squared_to(ash.global_position)
		if distance < best_distance:
			best_distance = distance
			shooter = robot
			best_aim = aim

	if shooter == null:
		return
	charging_sentinel = shooter
	sentinel_aim = best_aim
	sentinel_charge_left = SENTINEL_CHARGE_TIME
	shooter.velocity = Vector3.ZERO
	shooter.set_physics_process(false)
	var visual = shooter.get("visual_model") as Node3D
	if is_instance_valid(visual):
		visual.rotation.y = atan2(best_aim.x, best_aim.z)
	shooter.get("marker").highlight(Color("#FF3030"), SENTINEL_CHARGE_TIME, 3)
	create_sentinel_warning(shooter)
	print("SENTINEL: TARGET LOCKED!")

func sentinel_target_direction(shooter: CharacterBody3D) -> Vector3:
	var origin = shooter.global_position
	origin.y = 0.45
	var offset = ash.global_position - origin
	offset.y = 0.0
	if offset.length() < 1.2 or offset.length() > SENTINEL_SHOT_RANGE:
		return Vector3.ZERO
	var aim: Vector3
	if absf(offset.x) >= absf(offset.z):
		if absf(offset.z) > 0.30:
			return Vector3.ZERO
		aim = Vector3.RIGHT if offset.x > 0.0 else Vector3.LEFT
	else:
		if absf(offset.x) > 0.30:
			return Vector3.ZERO
		aim = Vector3.BACK if offset.z > 0.0 else Vector3.FORWARD
	var hit = sentinel_ray(origin, origin + aim * (offset.dot(aim) + 0.1))
	if hit.is_empty() or hit.get("collider") != ash:
		return Vector3.ZERO
	return aim

func sentinel_ray(
	origin: Vector3,
	destination: Vector3
) -> Dictionary:

	var query = PhysicsRayQueryParameters3D.create(
		origin,
		destination,
		1
	)

	query.hit_from_inside = true

	return get_world_3d().direct_space_state.intersect_ray(
		query
	)


func create_sentinel_warning(
	shooter: CharacterBody3D
) -> void:

	remove_sentinel_warning()

	sentinel_warning = Label3D.new()
	sentinel_warning.text = "LOCK"
	sentinel_warning.font_size = 42
	sentinel_warning.pixel_size = 0.008
	sentinel_warning.modulate = Color("#FF3030")
	sentinel_warning.outline_size = 12
	sentinel_warning.billboard = BaseMaterial3D.BILLBOARD_ENABLED

	shooter.add_child(sentinel_warning)

	sentinel_warning.position = Vector3(
		0.0, 0.75, 0.0
	)


func remove_sentinel_warning() -> void:
	if is_instance_valid(sentinel_warning):
		sentinel_warning.queue_free()

	sentinel_warning = null


func fire_sentinel_projectile(
	shooter: CharacterBody3D
) -> void:

	remove_sentinel_projectile()

	var sphere = SphereMesh.new()
	sphere.radius = 0.12
	sphere.height = 0.24
	sphere.radial_segments = 12
	sphere.rings = 6

	var material = StandardMaterial3D.new()
	material.albedo_color = Color("#FF2525")
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.emission_enabled = true
	material.emission = Color("#FF2020")
	material.emission_energy_multiplier = 3.0

	sphere.material = material

	sentinel_shot = MeshInstance3D.new()
	sentinel_shot.mesh = sphere

	add_child(sentinel_shot)

	var origin = shooter.global_position
	origin.y = 0.45

	sentinel_shot.global_position = origin

	sentinel_shot_direction = sentinel_aim
	sentinel_shot_remaining = SENTINEL_SHOT_RANGE

	sentinel_shot.rotation.y = atan2(
		sentinel_aim.x,
		sentinel_aim.z
	)

	sentinel_shot.scale = Vector3(
		0.8, 0.8, 1.8
	)

	presentation.cue("shot")
	print("SENTINEL: FIRE!")


func update_sentinel_projectile(delta: float) -> void:
	if not is_instance_valid(sentinel_shot):
		return

	var origin = sentinel_shot.global_position

	var distance = minf(
		SENTINEL_SHOT_SPEED * delta,
		sentinel_shot_remaining
	)

	if distance <= 0.0:
		remove_sentinel_projectile()
		return

	var destination = (
		origin + sentinel_shot_direction * distance
	)

	var hit = sentinel_ray(origin, destination)

	if not hit.is_empty():
		var hit_ash = hit.get("collider") == ash

		remove_sentinel_projectile()

		if hit_ash:
			print("SENTINEL: ASH HIT!")
			receive_damage()
		else:
			print("SENTINEL: SHOT BLOCKED!")

		return

	sentinel_shot.global_position = destination

	sentinel_shot_remaining -= distance

	if sentinel_shot_remaining <= 0.0:
		remove_sentinel_projectile()


func remove_sentinel_projectile() -> void:
	if is_instance_valid(sentinel_shot):
		sentinel_shot.queue_free()

	sentinel_shot = null
	sentinel_shot_remaining = 0.0


func clear_sentinel_weapon() -> void:
	sentinel_charge_left = 0.0
	if is_instance_valid(charging_sentinel) and not charging_sentinel.is_queued_for_deletion():
		charging_sentinel.set_physics_process(true)
	charging_sentinel = null
	remove_sentinel_warning()
	remove_sentinel_projectile()
