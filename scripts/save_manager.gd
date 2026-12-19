extends Node

var progress: Dictionary = {}
var settings: Dictionary = {}
var save_dir_path: String = ""
var save_file_path: String = ""

func _ready() -> void:
	_init_save_folder()
	load_all()

func _init_save_folder() -> void:
	var base_dir: String = ""
	if OS.has_feature("editor"):
		base_dir = ProjectSettings.globalize_path("res://").rstrip("/")
	else:
		base_dir = OS.get_executable_path().get_base_dir()

	var preferred_dir: String = base_dir.path_join("saves")
	if _ensure_writable_dir(preferred_dir):
		save_dir_path = preferred_dir
	else:
		var fallback_dir: String = ProjectSettings.globalize_path("user://saves")
		DirAccess.make_dir_recursive_absolute(fallback_dir)
		save_dir_path = fallback_dir

	save_file_path = save_dir_path.path_join("save.json")

func _ensure_writable_dir(dir_path: String) -> bool:
	var err: int = DirAccess.make_dir_recursive_absolute(dir_path)
	if err != OK and not DirAccess.dir_exists_absolute(dir_path):
		return false
	var test_path: String = dir_path.path_join(".write_test")
	var f: FileAccess = FileAccess.open(test_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string("ok")
	f.close()
	DirAccess.remove_absolute(test_path)
	return true

func get_save_dir() -> String:
	return save_dir_path

func get_save_file() -> String:
	return save_file_path

func open_save_folder() -> void:
	if save_dir_path != "":
		OS.shell_open(save_dir_path)

func default_progress() -> Dictionary:
	return {
		"unlocked_night": 1,
		"completed_nights": [],
		"max_night_beaten": false,
		"game_beaten": false,
		"secret_night_7_beaten": false,
		"deaths": 0,
		"orders_served": 0,
		"lures_used": 0,
		"best_custom_sum": 0,
	}

func default_settings() -> Dictionary:
	return {
		"difficulty": "normal",
		"fullscreen": false,
		"fx": 1,
		"shake": true,
		"hints": true,
		"muted": false,
		"mouse_pan": true,
		"mouse_sens": 1.0,
		"brightness": 1.0,
		"volume": 0.85,
		"ambient_volume": 0.85,
	}

func normalize_progress(raw: Variant) -> Dictionary:
	var p: Dictionary = raw if typeof(raw) == TYPE_DICTIONARY else {}
	var done_raw: Variant = p.get("completed_nights", [])
	var done_set: Dictionary = {}
	if typeof(done_raw) == TYPE_ARRAY:
		for v in done_raw:
			var n: int = int(v)
			if n >= 1 and n <= 5:
				done_set[n] = true
	var unique_done: Array = done_set.keys()
	unique_done.sort()
	var game_beaten: bool = bool(p.get("game_beaten", false)) or unique_done.has(5)
	return {
		"unlocked_night": clampi(int(p.get("unlocked_night", 1)), 1, 5),
		"completed_nights": unique_done,
		"max_night_beaten": bool(p.get("max_night_beaten", false)),
		"game_beaten": game_beaten,
		"secret_night_7_beaten": bool(p.get("secret_night_7_beaten", false)),
		"deaths": maxi(0, int(p.get("deaths", 0))),
		"orders_served": maxi(0, int(p.get("orders_served", 0))),
		"lures_used": maxi(0, int(p.get("lures_used", 0))),
		"best_custom_sum": maxi(0, int(p.get("best_custom_sum", 0))),
	}

func normalize_settings(raw: Variant) -> Dictionary:
	var s: Dictionary = raw if typeof(raw) == TYPE_DICTIONARY else {}
	var diff: String = str(s.get("difficulty", "normal"))
	if diff != "easy" and diff != "normal" and diff != "hard":
		diff = "normal"
	return {
		"difficulty": diff,
		"fullscreen": bool(s.get("fullscreen", false)),
		"fx": clampi(int(s.get("fx", 1)), 0, 2),
		"shake": bool(s.get("shake", true)),
		"hints": bool(s.get("hints", true)),
		"muted": bool(s.get("muted", false)),
		"mouse_pan": bool(s.get("mouse_pan", true)),
		"mouse_sens": clampf(float(s.get("mouse_sens", 1.0)), 0.5, 1.8),
		"brightness": clampf(float(s.get("brightness", 1.0)), 0.75, 1.45),
		"volume": clampf(float(s.get("volume", 0.85)), 0.0, 1.0),
		"ambient_volume": clampf(float(s.get("ambient_volume", 0.85)), 0.0, 1.0),
	}

func load_all() -> void:
	progress = default_progress()
	settings = default_settings()
	if save_file_path == "" or not FileAccess.file_exists(save_file_path):
		return
	var f: FileAccess = FileAccess.open(save_file_path, FileAccess.READ)
	if f == null:
		return
	var text: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	if d.has("progress"):
		progress = normalize_progress(d["progress"])
	if d.has("settings"):
		settings = normalize_settings(d["settings"])

func save_all() -> void:
	if save_dir_path != "":
		DirAccess.make_dir_recursive_absolute(save_dir_path)
	var payload: Dictionary = {
		"game": GameData.SAVE_GAME_ID,
		"version": 5,
		"saved_at": Time.get_datetime_string_from_system(false, true),
		"progress": progress,
		"settings": settings,
	}
	var f: FileAccess = FileAccess.open(save_file_path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()

func reset_progress() -> void:
	progress = default_progress()
	save_all()
