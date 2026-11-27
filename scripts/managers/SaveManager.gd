## SaveManager.gd
## Autoload handling persistence for run records and user settings.
## Stores offline data in user://save.json with atomic write and corrupt-safety.
extends Node

const SAVE_PATH: String = "user://save.json"
const TMP_SAVE_PATH: String = "user://save.json.tmp"

signal records_updated(records: Dictionary)
signal settings_updated(settings: Dictionary)

var _records: Dictionary = {
	"high_score": 0,
	"longest_survival": 0.0,
	"highest_kills": 0,
	"longest_distance": 0.0
}

var _settings: Dictionary = {
	"master_volume": 1.0,
	"music_volume": 0.8,
	"sfx_volume": 1.0,
	"fullscreen": false,
	"reduced_motion": false
}

var _has_written_current_run: bool = false

func _ready() -> void:
	load_data()
	apply_settings()

## Resets per-run write guard (called on fresh run start).
func reset_run_guard() -> void:
	_has_written_current_run = false

## Loads persisted save data from user://save.json.
## Falls back to defaults without crashing if missing or corrupt.
func load_data() -> void:
	var default_records = {
		"high_score": 0,
		"longest_survival": 0.0,
		"highest_kills": 0,
		"longest_distance": 0.0
	}
	var default_settings = {
		"master_volume": 1.0,
		"music_volume": 0.8,
		"sfx_volume": 1.0,
		"fullscreen": false,
		"reduced_motion": false
	}
	
	if not FileAccess.file_exists(SAVE_PATH):
		_records = default_records.duplicate()
		_settings = default_settings.duplicate()
		return
	
	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		push_warning("[SaveManager] Failed to open save file at %s. Using defaults." % SAVE_PATH)
		_records = default_records.duplicate()
		_settings = default_settings.duplicate()
		return
	
	var json_str = file.get_as_text()
	file.close()
	
	var json = JSON.new()
	var error = json.parse(json_str)
	if error != OK:
		push_warning("[SaveManager] Corrupt save file at %s (error %d). Using defaults." % [SAVE_PATH, error])
		_records = default_records.duplicate()
		_settings = default_settings.duplicate()
		return
	
	var data = json.data
	if typeof(data) != TYPE_DICTIONARY:
		push_warning("[SaveManager] Malformed save data (not a dictionary). Using defaults.")
		_records = default_records.duplicate()
		_settings = default_settings.duplicate()
		return
	
	# Parse & validate records
	_records = default_records.duplicate()
	if data.has("records") and typeof(data["records"]) == TYPE_DICTIONARY:
		var rec = data["records"]
		if rec.has("high_score") and (typeof(rec["high_score"]) == TYPE_INT or typeof(rec["high_score"]) == TYPE_FLOAT):
			_records["high_score"] = maxi(0, int(rec["high_score"]))
		if rec.has("longest_survival") and (typeof(rec["longest_survival"]) == TYPE_INT or typeof(rec["longest_survival"]) == TYPE_FLOAT):
			_records["longest_survival"] = maxf(0.0, float(rec["longest_survival"]))
		if rec.has("highest_kills") and (typeof(rec["highest_kills"]) == TYPE_INT or typeof(rec["highest_kills"]) == TYPE_FLOAT):
			_records["highest_kills"] = maxi(0, int(rec["highest_kills"]))
		if rec.has("longest_distance") and (typeof(rec["longest_distance"]) == TYPE_INT or typeof(rec["longest_distance"]) == TYPE_FLOAT):
			_records["longest_distance"] = maxf(0.0, float(rec["longest_distance"]))
	
	# Parse & validate settings
	_settings = default_settings.duplicate()
	if data.has("settings") and typeof(data["settings"]) == TYPE_DICTIONARY:
		var setts = data["settings"]
		if setts.has("master_volume") and (typeof(setts["master_volume"]) == TYPE_INT or typeof(setts["master_volume"]) == TYPE_FLOAT):
			_settings["master_volume"] = clampf(float(setts["master_volume"]), 0.0, 1.0)
		if setts.has("music_volume") and (typeof(setts["music_volume"]) == TYPE_INT or typeof(setts["music_volume"]) == TYPE_FLOAT):
			_settings["music_volume"] = clampf(float(setts["music_volume"]), 0.0, 1.0)
		if setts.has("sfx_volume") and (typeof(setts["sfx_volume"]) == TYPE_INT or typeof(setts["sfx_volume"]) == TYPE_FLOAT):
			_settings["sfx_volume"] = clampf(float(setts["sfx_volume"]), 0.0, 1.0)
		if setts.has("fullscreen") and typeof(setts["fullscreen"]) == TYPE_BOOL:
			_settings["fullscreen"] = bool(setts["fullscreen"])
		if setts.has("reduced_motion") and typeof(setts["reduced_motion"]) == TYPE_BOOL:
			_settings["reduced_motion"] = bool(setts["reduced_motion"])

## Atomically writes current records and settings to disk via temporary file.
func save_data() -> bool:
	var payload: Dictionary = {
		"records": _records,
		"settings": _settings
	}
	var json_str = JSON.stringify(payload, "\t")
	
	# 1. Write to temporary file
	var tmp_file = FileAccess.open(TMP_SAVE_PATH, FileAccess.WRITE)
	if not tmp_file:
		push_warning("[SaveManager] Failed to create tmp save file at %s" % TMP_SAVE_PATH)
		return false
	tmp_file.store_string(json_str)
	tmp_file.flush()
	tmp_file.close()
	
	# 2. Atomic replacement: remove old save and rename tmp to target
	var dir = DirAccess.open("user://")
	if dir:
		if dir.file_exists("save.json"):
			dir.remove("save.json")
		var err = dir.rename("save.json.tmp", "save.json")
		if err != OK:
			push_warning("[SaveManager] Failed to rename tmp save to save.json (error %d)" % err)
			return false
	else:
		push_warning("[SaveManager] Failed to open user:// directory")
		return false
	
	return true

## Checks if given score strictly beats the current high score (strictly greater tie rule).
func is_new_high_score(score: int) -> bool:
	return score > int(_records.get("high_score", 0))

## Submits final run metrics on player death.
## Enforces single write per run and strictly greater record replacement.
func submit_run_records(score: int, survival_time: float, kills: int, distance: float) -> Dictionary:
	var results: Dictionary = {
		"is_new_high_score": false,
		"is_new_longest_survival": false,
		"is_new_highest_kills": false,
		"is_new_longest_distance": false
	}
	
	if _has_written_current_run:
		# Return previous evaluation results without double-writing
		results["is_new_high_score"] = (score > int(_records.get("high_score", 0)))
		return results
	
	_has_written_current_run = true
	var changed: bool = false
	
	if score > int(_records.get("high_score", 0)):
		_records["high_score"] = score
		results["is_new_high_score"] = true
		changed = true
	
	if survival_time > float(_records.get("longest_survival", 0.0)):
		_records["longest_survival"] = survival_time
		results["is_new_longest_survival"] = true
		changed = true
	
	if kills > int(_records.get("highest_kills", 0)):
		_records["highest_kills"] = kills
		results["is_new_highest_kills"] = true
		changed = true
	
	if distance > float(_records.get("longest_distance", 0.0)):
		_records["longest_distance"] = distance
		results["is_new_longest_distance"] = true
		changed = true
	
	save_data()
	records_updated.emit(_records)
	return results

# --- Record Getters ---
func get_records() -> Dictionary:
	return _records.duplicate()

func get_high_score() -> int:
	return int(_records.get("high_score", 0))

func get_longest_survival() -> float:
	return float(_records.get("longest_survival", 0.0))

func get_highest_kills() -> int:
	return int(_records.get("highest_kills", 0))

func get_longest_distance() -> float:
	return float(_records.get("longest_distance", 0.0))

# --- Settings API ---
func get_settings() -> Dictionary:
	return _settings.duplicate()

func get_master_volume() -> float:
	return float(_settings.get("master_volume", 1.0))

func get_music_volume() -> float:
	return float(_settings.get("music_volume", 0.8))

func get_sfx_volume() -> float:
	return float(_settings.get("sfx_volume", 1.0))

func is_fullscreen() -> bool:
	return bool(_settings.get("fullscreen", false))

func is_reduced_motion() -> bool:
	return bool(_settings.get("reduced_motion", false))

func set_setting(key: String, value) -> void:
	match key:
		"master_volume":
			_settings["master_volume"] = clampf(float(value), 0.0, 1.0)
		"music_volume":
			_settings["music_volume"] = clampf(float(value), 0.0, 1.0)
		"sfx_volume":
			_settings["sfx_volume"] = clampf(float(value), 0.0, 1.0)
		"fullscreen":
			_settings["fullscreen"] = bool(value)
		"reduced_motion":
			_settings["reduced_motion"] = bool(value)
	
	apply_settings()
	save_data()
	settings_updated.emit(_settings)

func set_all_settings(master_vol: float, sfx_vol: float, fullscreen_enabled: bool, music_vol: float = 0.8, red_motion: bool = false) -> void:
	_settings["master_volume"] = clampf(master_vol, 0.0, 1.0)
	_settings["music_volume"] = clampf(music_vol, 0.0, 1.0)
	_settings["sfx_volume"] = clampf(sfx_vol, 0.0, 1.0)
	_settings["fullscreen"] = bool(fullscreen_enabled)
	_settings["reduced_motion"] = bool(red_motion)
	apply_settings()
	save_data()
	settings_updated.emit(_settings)

## Applies stored volume and window mode settings to Godot engine servers.
func apply_settings() -> void:
	# 1. Master Volume
	var master_idx = AudioServer.get_bus_index("Master")
	if master_idx != -1:
		var mv: float = float(_settings.get("master_volume", 1.0))
		if mv <= 0.0001:
			AudioServer.set_bus_mute(master_idx, true)
		else:
			AudioServer.set_bus_mute(master_idx, false)
			AudioServer.set_bus_volume_db(master_idx, linear_to_db(mv))
	
	# 2. Music Volume
	var music_idx = AudioServer.get_bus_index("Music")
	if music_idx != -1:
		var muv: float = float(_settings.get("music_volume", 0.8))
		if muv <= 0.0001:
			AudioServer.set_bus_mute(music_idx, true)
		else:
			AudioServer.set_bus_mute(music_idx, false)
			AudioServer.set_bus_volume_db(music_idx, linear_to_db(muv))
	
	# 3. SFX Volume
	var sfx_idx = AudioServer.get_bus_index("SFX")
	if sfx_idx != -1:
		var sv: float = float(_settings.get("sfx_volume", 1.0))
		if sv <= 0.0001:
			AudioServer.set_bus_mute(sfx_idx, true)
		else:
			AudioServer.set_bus_mute(sfx_idx, false)
			AudioServer.set_bus_volume_db(sfx_idx, linear_to_db(sv))
	
	# 4. Fullscreen
	var fs: bool = bool(_settings.get("fullscreen", false))
	if DisplayServer.has_feature(DisplayServer.FEATURE_SUBWINDOWS):
		var target_mode = DisplayServer.WINDOW_MODE_FULLSCREEN if fs else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != target_mode:
			DisplayServer.window_set_mode(target_mode)
