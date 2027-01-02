extends Node
## Ajustes persistentes del jugador (se guardan en user://snipboard.cfg).

signal changed

const PATH := "user://snipboard.cfg"
const DIFF_NAMES := ["FÁCIL", "NORMAL", "DIFÍCIL"]

var sensitivity := 1.0
var scope_sensitivity := 0.65
var volume_master := 85
var volume_music := 60
var volume_sfx := 90
var fov := 72.0
var invert_y := false
var vibration := true
var laser_hint := true
var difficulty := 1
var character_id := "kraft"
var story_unlocked := 0
var story_done := {}
var story_cinematics := true
var duel_map := 0

var _loaded := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_buses()
	load_settings()
	apply_audio()


func _setup_buses() -> void:
	for b in ["Music", "SFX"]:
		if AudioServer.get_bus_index(b) < 0:
			var idx: int = AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, b)
			AudioServer.set_bus_send(idx, "Master")


func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(PATH) == OK:
		sensitivity = clampf(float(cf.get_value("input", "sensitivity", sensitivity)), 0.3, 3.0)
		scope_sensitivity = clampf(float(cf.get_value("input", "scope_sensitivity", scope_sensitivity)), 0.2, 1.5)
		invert_y = bool(cf.get_value("input", "invert_y", invert_y))
		fov = clampf(float(cf.get_value("video", "fov", fov)), 60.0, 90.0)
		volume_master = clampi(int(cf.get_value("audio", "master", volume_master)), 0, 100)
		volume_music = clampi(int(cf.get_value("audio", "music", volume_music)), 0, 100)
		volume_sfx = clampi(int(cf.get_value("audio", "sfx", volume_sfx)), 0, 100)
		vibration = bool(cf.get_value("game", "vibration", vibration))
		laser_hint = bool(cf.get_value("game", "laser_hint", laser_hint))
		difficulty = clampi(int(cf.get_value("game", "difficulty", difficulty)), 0, 2)
		character_id = str(cf.get_value("game", "character", character_id))
		story_unlocked = clampi(int(cf.get_value("story", "unlocked", story_unlocked)), 0, 8)
		story_cinematics = bool(cf.get_value("story", "cinematics", story_cinematics))
		duel_map = clampi(int(cf.get_value("game", "duel_map", duel_map)), 0, 2)
		var done = cf.get_value("story", "done", {})
		if done is Dictionary:
			story_done = done
	_loaded = true


func get_val(key: String) -> Variant:
	return get(key)


func set_val(key: String, value: Variant) -> void:
	set(key, value)


func save_settings() -> void:
	var cf := ConfigFile.new()
	cf.set_value("input", "sensitivity", sensitivity)
	cf.set_value("input", "scope_sensitivity", scope_sensitivity)
	cf.set_value("input", "invert_y", invert_y)
	cf.set_value("video", "fov", fov)
	cf.set_value("audio", "master", volume_master)
	cf.set_value("audio", "music", volume_music)
	cf.set_value("audio", "sfx", volume_sfx)
	cf.set_value("game", "vibration", vibration)
	cf.set_value("game", "laser_hint", laser_hint)
	cf.set_value("game", "difficulty", difficulty)
	cf.set_value("game", "character", character_id)
	cf.set_value("story", "unlocked", story_unlocked)
	cf.set_value("story", "done", story_done)
	cf.set_value("story", "cinematics", story_cinematics)
	cf.set_value("game", "duel_map", duel_map)
	cf.save(PATH)


func apply_audio() -> void:
	for pair in [["Master", volume_master], ["Music", volume_music], ["SFX", volume_sfx]]:
		var idx: int = AudioServer.get_bus_index(str(pair[0]))
		if idx >= 0:
			var v: float = clampf(float(pair[1]) / 100.0, 0.0001, 1.0)
			AudioServer.set_bus_volume_db(idx, linear_to_db(v))
			AudioServer.set_bus_mute(idx, float(pair[1]) <= 0.5)


func sfx_target_db() -> float:
	return 0.0


func commit() -> void:
	apply_audio()
	save_settings()
	changed.emit()


func difficulty_hit_mult() -> float:
	match difficulty:
		0:
			return 0.78
		2:
			return 1.24
		_:
			return 1.0


func difficulty_label() -> String:
	return DIFF_NAMES[clampi(difficulty, 0, 2)]


func record_story(idx: int, rank: String, score: int) -> void:
	var prev: Dictionary = story_done.get(idx, {})
	if prev.is_empty() or score > int(prev.get("score", 0)):
		story_done[idx] = {"rank": rank, "score": score}
	story_unlocked = maxi(story_unlocked, idx + 1)
	commit()


func story_best(idx: int) -> Dictionary:
	var v = story_done.get(idx, {})
	return v if v is Dictionary else {}
