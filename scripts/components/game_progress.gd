extends RefCounted

const SAVE_PATH = "user://blast_grid.cfg"
const MENU = "res://scenes/ui/blast_menu.tscn"
const FACTORY = "res://scenes/levels/factory_level_01.tscn"
const LABORATORY = "res://scenes/levels/laboratory_level_02.tscn"

static func load_data() -> ConfigFile:
	var cfg = ConfigFile.new()
	cfg.load(SAVE_PATH)
	return cfg

static func save_result(score: int, stars: int, seconds: float, mission: String = "factory") -> void:
	var cfg = load_data()
	cfg.set_value(mission, "completed", true)
	cfg.set_value(mission, "score", maxi(score, int(cfg.get_value(mission, "score", 0))))
	cfg.set_value(mission, "stars", maxi(stars, int(cfg.get_value(mission, "stars", 0))))
	var best = float(cfg.get_value(mission, "time", 0.0))
	cfg.set_value(mission, "time", seconds if best <= 0.0 else minf(best, seconds))
	if cfg.save(SAVE_PATH) != OK:
		push_warning("BLAST GRID: nao foi possivel salvar o progresso.")

static func setting(key: String, fallback: Variant) -> Variant:
	return load_data().get_value("settings", key, fallback)

static func save_setting(key: String, value: Variant) -> void:
	var cfg = load_data()
	cfg.set_value("settings", key, value)
	if cfg.save(SAVE_PATH) != OK:
		push_warning("BLAST GRID: nao foi possivel salvar a configuracao.")
