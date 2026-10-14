class_name RhythmSave
extends RefCounted
## The rhythm mode's own save file, user://rhythm.cfg (a new file, approved
## by Rauel on Oct 13, 2026; no existing save file is touched).
##
## [timing]
## offset_ms = how late the player's taps land against the audio they hear,
##             in milliseconds, measured on the calibration screen. Note times
##             are judged against (audio time - offset).

const FILE := "user://rhythm.cfg"
const MAX_OFFSET_MS := 400.0


static func offset_ms() -> float:
	var cfg := ConfigFile.new()
	if cfg.load(FILE) != OK:
		return 0.0
	return clampf(float(cfg.get_value("timing", "offset_ms", 0.0)), -MAX_OFFSET_MS, MAX_OFFSET_MS)


static func set_offset_ms(ms: float) -> void:
	var cfg := ConfigFile.new()
	cfg.load(FILE)   # keep anything else in it
	cfg.set_value("timing", "offset_ms", roundf(clampf(ms, -MAX_OFFSET_MS, MAX_OFFSET_MS)))
	cfg.save(FILE)
