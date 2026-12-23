extends CanvasLayer

var legend = Label.new()

func _ready():
	if not OS.is_debug_build():
		queue_free()
		return
	layer = 10
	add_child(legend)
	legend.position = Vector2(14,104)
	legend.add_theme_font_size_override("font_size",13)
	legend.add_theme_constant_override("outline_size",4)
	describe("AUTO")
	position_for_test.call_deferred()

func position_for_test():
	var g = get_parent().systems
	var b = g.boss
	var start = Vector3i(0,0,6)
	if not is_instance_valid(b) or g.blocked(start):
		return
	b.at = start
	b.position = g.arena.world(start)
	b.goal = Vector3i.MAX
	b.next = 2.
	b.rotation.y = 0.

func describe(mode):
	legend.text = "X-07  /  "+mode+"    F1-F3  STAGE    0  AUTO    R  RESET\n1 FIRE    2 TESLA    3 PLASMA    4 QUAKE    5 DRIVE\n6 CLOAK    7 REINFORCE    8 CORE    9 KICK"

func select_move(index):
	var b = get_parent().systems.boss
	if not is_instance_valid(b):
		return
	b.interrupt()
	b.stunned = 0.
	b.open_until = 0.
	b.drive.pending_drive = false
	b.drive.manual = index>=0
	b.next = b.clock+.5
	if index<0:
		describe("AUTO")
		return
	var move = b.MOVES[index]
	describe(move)
	b.prepare(move,1.1,1.45)

func select_stage(stage):
	var b = get_parent().systems.boss
	if not is_instance_valid(b):
		return
	select_move(-1)
	b.armor = [0,50,35,15][stage]
	b.core.material_override.emission = get_parent().amber.emission
	b.hit(0,b.position)
	b.drive.pending_drive = stage==3
	b.cycle = 0

func _input(event):
	if not OS.is_debug_build() or not event is InputEventKey or not event.pressed or event.echo:
		return
	var key = event.keycode
	if key==KEY_R:
		get_tree().reload_current_scene.call_deferred()
	elif key>=KEY_F1 and key<=KEY_F3:
		select_stage(key-KEY_F1+1)
	elif key>=KEY_0 and key<=KEY_9:
		select_move(key-KEY_1)
	else:
		return
	get_viewport().set_input_as_handled()
