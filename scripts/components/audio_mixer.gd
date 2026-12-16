extends Node

const Progress = preload("res://scripts/components/game_progress.gd")
const CHANNELS = ["Master", "MUSIC", "SFX", "UI"]
var click: AudioStreamPlayer

func set_level(channel: String, value: float) -> void:
	var bus := AudioServer.get_bus_index(channel)
	AudioServer.set_bus_volume_db(bus, linear_to_db(clampf(value, 0.0001, 1.0)))
	AudioServer.set_bus_mute(bus, value <= 0.0)

func play_click() -> void:
	if not click.playing:
		click.play()

func _ready() -> void:
	var cfg = Progress.load_data()
	for channel in CHANNELS:
		if AudioServer.get_bus_index(channel) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, channel)
		set_level(channel, float(cfg.get_value("settings", "volume_" + channel, 1.0)))
	var sample := AudioStreamWAV.new()
	sample.format = AudioStreamWAV.FORMAT_8_BITS
	sample.mix_rate = 22050
	var data := PackedByteArray()
	for i in range(1200):
		data.append(int(54.0 * sin(i * 0.22) * pow(1.0 - i / 1200.0, 3)) & 255)
	sample.data = data
	click = AudioStreamPlayer.new()
	click.bus = "UI"
	click.stream = sample
	add_child(click)
