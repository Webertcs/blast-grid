extends CanvasLayer

const Progress = preload("res://scripts/components/game_progress.gd")
var column: VBoxContainer
var tiles: GridContainer
var panel: PanelContainer

func display(session: Node, won: bool) -> void:
	layer = 30
	var overlay := ColorRect.new()
	overlay.color = Color("#050D18DD")
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scroll := ScrollContainer.new()
	overlay.add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	panel = PanelContainer.new()
	center.add_child(panel)
	var accent := Color("#FFD266") if won else Color("#FF7B73")
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#102130")
	style.border_color = accent
	style.border_width_top = 3
	style.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", style)
	column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	panel.add_child(column)
	var lab: bool = session.is_laboratory()
	var mission: String = session.mission_key()
	var best := int(Progress.load_data().get_value(mission, "score", 0))
	line(column, "SECTOR 07   /   PHANTOM COMPLEX" if mission=="phantom" else "SECTOR 06   /   CRYOGENIC VAULT" if mission == "cryo" else "SECTOR 05   /   REACTOR CORE" if mission == "reactor" else "SECTOR 04   /   BIOGENESIS" if mission == "bio" else "SECTOR 03   /   CARGO BAY" if mission == "cargo" else "SECTOR 02   /   SECRET LABORATORY" if lab else "SECTOR 01   /   INDUSTRIAL FACTORY", 13)
	line(column, "MISSION COMPLETE" if won else "MISSION FAILED", 24, accent)
	line(column, "MISSION STARS    " + "★".repeat(session.stars) + "☆".repeat(3 - session.stars), 17, accent)
	line(column, "FINAL SCORE     %06d" % session.score, 21, Color.WHITE)
	tiles = GridContainer.new()
	tiles.add_theme_constant_override("h_separation", 8)
	tiles.add_theme_constant_override("v_separation", 6)
	column.add_child(tiles)
	tile("COMPLETION TIME" if won else "ELAPSED TIME", "%02d:%02d" % [floori(session.mission_time / 60.0), int(session.mission_time) % 60])
	tile("PERSONAL BEST", "%06d" % best if best else "—")
	tile("ROBOTS DESTROYED", str(session.stats.robots))
	tile("CRATES DESTROYED", str(session.stats.crates))
	tile("LIVES REMAINING", "%d / 3" % session.lives)
	tile("ITEMS COLLECTED", str(session.stats.pickups))
	if won:
		line(column, "CLEAR +%d    LIVES +%d    TIME +%d" % [session.SCORE_VICTORY, session.lives * session.SCORE_LIFE, session.stats.time_bonus], 13, accent)
	if won and mission == "cryo":
		action("NEXT MISSION",continue_to_phantom)
	elif won and mission == "reactor":
		action("NEXT MISSION", continue_to_vault)
	elif won and mission == "bio":
		action("NEXT MISSION", func(): get_tree().change_scene_to_file(Progress.REACTOR))
	elif won and mission == "cargo":
		action("NEXT MISSION", func(): get_tree().change_scene_to_file(Progress.BIO))
	elif won and lab:
		action("NEXT MISSION", func(): get_tree().change_scene_to_file(Progress.CARGO))
	elif won and mission == "factory":
		action("NEXT MISSION", func(): get_tree().change_scene_to_file(Progress.LABORATORY))
	action("REPLAY MISSION", session.restart_level)
	action("MAIN MENU", func(): get_tree().change_scene_to_file(Progress.MENU))
	scroll.resized.connect(layout)
	layout()
	panel.modulate.a = 0.0
	create_tween().tween_property(panel, "modulate:a", 1.0, 0.24)

func layout() -> void:
	var screen := get_viewport().get_visible_rect().size
	tiles.columns = 3 if screen.x >= 510 else 2
	panel.custom_minimum_size.x = minf(550, screen.x - 24)

func tile(title: String, value: String) -> void:
	var cell := VBoxContainer.new()
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tiles.add_child(cell)
	line(cell, title, 11)
	line(cell, value, 17, Color.WHITE)

func line(parent: Control, value: String, font_size: int, ink := Color("#99C5DF")) -> void:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", ink)
	parent.add_child(label)

func action(title: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size.y = 40
	button.pressed.connect(DisplayMode.mixer.play_click)
	button.pressed.connect(callback)
	column.add_child(button)
	if title == "REPLAY MISSION":
		button.grab_focus()

var continuing := false
const ARRIVAL = "res://scenes/cinematics/campaign_cryo.tscn"

func continue_to_phantom():
	if continuing or not is_inside_tree():
		return
	continuing = true
	enter_phantom(get_tree())

static func enter_phantom(tree):
	var path = "res://scenes/cinematics/phantom_arrival.tscn"
	if not Progress.setting("seen_cryo_phantom",false) and ResourceLoader.exists(path):
		tree.set_meta("campaign_arrival",true)
		if tree.change_scene_to_file(path)==OK:
			verify_arrival(tree,Progress.PHANTOM)
			return
		tree.remove_meta("campaign_arrival")
	tree.change_scene_to_file(Progress.PHANTOM)

func continue_to_vault():
	if continuing or not is_inside_tree():
		return
	continuing = true
	var tree = get_tree()
	if not Progress.setting("seen_reactor_cryo",false) and ResourceLoader.exists(ARRIVAL):
		var scene = load(ARRIVAL) as PackedScene
		if scene and scene.can_instantiate():
			tree.set_meta("campaign_arrival",true)
			if tree.change_scene_to_packed(scene)==OK:
				verify_arrival(tree)
				return
			tree.remove_meta("campaign_arrival")
	if tree.change_scene_to_file(Progress.CRYO)!=OK:
		continuing = false
		push_error("Could not load Cryogenic Vault")

static func verify_arrival(tree: SceneTree,destination=Progress.CRYO):
	await tree.scene_changed
	# A broken inherited script can still yield a valid PackedScene.
	if tree.has_meta("campaign_arrival"):
		tree.remove_meta("campaign_arrival")
		if tree.change_scene_to_file(destination)!=OK:
			push_error("Could not load Cryogenic Vault")
