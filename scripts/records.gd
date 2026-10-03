class_name Records
extends RefCounted
## Saves and loads best times and ghost laps (in Godot's user:// folder, so
## they survive between sessions and aren't part of the project files).

const FILE := "user://records.cfg"


static func load_track(track_id: String) -> Dictionary:
	var cfg := ConfigFile.new()
	cfg.load(FILE)
	return {
		"best_lap": float(cfg.get_value(track_id, "best_lap", INF)),
		"best_total": float(cfg.get_value(track_id, "best_total", INF)),
		"best_splits": cfg.get_value(track_id, "best_splits", PackedFloat32Array()),
	}


static func save_track(track_id: String, best_lap: float, best_total: float, best_splits: PackedFloat32Array) -> void:
	var cfg := ConfigFile.new()
	cfg.load(FILE)
	cfg.set_value(track_id, "best_lap", best_lap)
	cfg.set_value(track_id, "best_total", best_total)
	cfg.set_value(track_id, "best_splits", best_splits)
	cfg.save(FILE)


static func load_ghost(track_id: String) -> PackedFloat32Array:
	var path := "user://ghost_%s.bin" % track_id
	if not FileAccess.file_exists(path):
		return PackedFloat32Array()
	var f := FileAccess.open(path, FileAccess.READ)
	var data = f.get_var()
	return data if data is PackedFloat32Array else PackedFloat32Array()


static func save_ghost(track_id: String, frames: PackedFloat32Array) -> void:
	var f := FileAccess.open("user://ghost_%s.bin" % track_id, FileAccess.WRITE)
	f.store_var(frames)


## 83.456 → "1:23.45". Infinity → "--:--.--".
static func format_time(seconds: float) -> String:
	if is_inf(seconds) or is_nan(seconds):
		return "--:--.--"
	var total_cs := int(round(seconds * 100.0))
	return "%d:%02d.%02d" % [total_cs / 6000, (total_cs / 100) % 60, total_cs % 100]
