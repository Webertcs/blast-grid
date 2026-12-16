extends Node
## Desktop fullscreen is a window preference, independent of gameplay.
var previous_mode: int = Window.MODE_WINDOWED

# Bootstrap shared services without changing the existing autoload list.
var mixer = preload("res://scripts/components/audio_mixer.gd").new()

func _ready() -> void:
	add_child(mixer)
	process_mode = Node.PROCESS_MODE_ALWAYS

func supported() -> bool:
	return not OS.has_feature("mobile") and not OS.has_feature("web") and (OS.has_feature("windows") or OS.has_feature("linux") or OS.has_feature("macos"))

func _input(event: InputEvent) -> void:
	if supported() and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F11:
		toggle_fullscreen()
		get_viewport().set_input_as_handled()

func toggle_fullscreen() -> void:
	if not supported():
		return
	var window = get_tree().root
	if window.mode == Window.MODE_FULLSCREEN or window.mode == Window.MODE_EXCLUSIVE_FULLSCREEN:
		window.mode = Window.MODE_MAXIMIZED if previous_mode == Window.MODE_MAXIMIZED else Window.MODE_WINDOWED
	else:
		previous_mode = window.mode
		window.mode = Window.MODE_FULLSCREEN
