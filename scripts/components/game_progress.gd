extends RefCounted

const SAVE_PATH = "user://blast_grid.cfg"
const MENU = "res://scenes/ui/blast_menu.tscn"
const FACTORY = "res://scenes/levels/factory_level_01.tscn"
const PHANTOM = "res://scenes/levels/phantom_complex_07.tscn"
const CRYO = "res://scenes/levels/cryogenic_vault_06.tscn"
const REACTOR = "res://scenes/levels/reactor_core_05.tscn"
const BIO = "res://scenes/levels/biogenesis_04.tscn"
const CARGO = "res://scenes/levels/cargo_level_03.tscn"
const LABORATORY = "res://scenes/levels/laboratory_level_02.tscn"

static func load_data() -> ConfigFile:
	var cfg = ConfigFile.new()
	cfg.load(SAVE_PATH)
	return cfg

static func editable_data() -> ConfigFile:
	var cfg := ConfigFile.new()
	var status := cfg.load(SAVE_PATH)
	if status != OK and status != ERR_FILE_NOT_FOUND:
		push_warning("BLAST GRID: Could not read the existing save. Write cancelled.")
		return null
	return cfg

static func save_result(score: int, stars: int, seconds: float, mission: String = "factory", stats: Dictionary = {}) -> void:
	var cfg = editable_data()
	if cfg == null:
		return
	cfg.set_value(mission, "completed", true)
	cfg.set_value(mission, "wins", int(cfg.get_value(mission, "wins", 0)) + 1)
	if not stats.is_empty():
		cfg.set_value(mission, "last_clear", stats)
		for key in ["robots", "crates", "pickups"]:
			var total = "total_" + key
			cfg.set_value(mission, total, int(cfg.get_value(mission, total, 0)) + int(stats[key]))
	cfg.set_value(mission, "score", maxi(score, int(cfg.get_value(mission, "score", 0))))
	cfg.set_value(mission, "stars", maxi(stars, int(cfg.get_value(mission, "stars", 0))))
	var best = float(cfg.get_value(mission, "time", 0.0))
	cfg.set_value(mission, "time", seconds if best <= 0.0 else minf(best, seconds))
	if cfg.save(SAVE_PATH) != OK:
		push_warning("BLAST GRID: Could not save progress.")

static func setting(key: String, fallback: Variant) -> Variant:
	return load_data().get_value("settings", key, fallback)

static func save_setting(key: String, value: Variant) -> void:
	var cfg = editable_data()
	if cfg == null:
		return
	cfg.set_value("settings", key, value)
	if cfg.save(SAVE_PATH) != OK:
		push_warning("BLAST GRID: Could not save settings.")
