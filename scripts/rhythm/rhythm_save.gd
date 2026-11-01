class_name RhythmSave
extends RefCounted
## The rhythm mode's own save file, user://rhythm.cfg (a new file, approved
## by Rauel on Oct 13, 2026; no existing save file is touched).
##
## [timing]
## offset_ms = how late the player's taps land against the audio they hear,
##             in milliseconds, measured on the calibration screen. Note times
##             are judged against (audio time - offset).
##
## [best]  (Oct 17, 2026; added, nothing above changed)
## <song id>.<easy|normal|hard> = {"score": int, "stars": 1-5, "accuracy":
##             percent, "gold": true if every note was hit}: the best run
##             (by score) on that song and difficulty. Stars and gold keep
##             the best ever, even from a lower-scoring run.

const FILE := "user://rhythm.cfg"
const MAX_OFFSET_MS := 400.0


static func offset_ms() -> float:
	var cfg := ConfigFile.new()
	if cfg.load(FILE) != OK:
		return 0.0
	return clampf(float(cfg.get_value("timing", "offset_ms", 0.0)), -MAX_OFFSET_MS, MAX_OFFSET_MS)


## (Nov 1) The 3D Summers Brew stage instead of the 2D band and the race
## footage (a test; off by default).
static func stage_3d() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(FILE) != OK:
		return false
	return bool(cfg.get_value("stage", "3d", false))


static func set_stage_3d(on: bool) -> void:
	var cfg := ConfigFile.new()
	cfg.load(FILE)
	cfg.set_value("stage", "3d", on)
	cfg.save(FILE)


static func set_offset_ms(ms: float) -> void:
	var cfg := ConfigFile.new()
	cfg.load(FILE)   # keep anything else in it
	cfg.set_value("timing", "offset_ms", roundf(clampf(ms, -MAX_OFFSET_MS, MAX_OFFSET_MS)))
	cfg.save(FILE)


static func best(song_id: String, level: String) -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(FILE) != OK:
		return {}
	var v = cfg.get_value("best", "%s.%s" % [song_id, level], {})
	return v if typeof(v) == TYPE_DICTIONARY else {}


## The best stars on a song over all difficulties (0: never finished).
static func best_stars(song_id: String) -> int:
	var s := 0
	for level in RhythmDifficulty.LEVELS:
		s = maxi(s, int(best(song_id, level).get("stars", 0)))
	return s


## Records a finished run; true if it's a new best score.
static func record(song_id: String, level: String, score: int, accuracy: float, gold: bool) -> bool:
	var cfg := ConfigFile.new()
	cfg.load(FILE)   # keep anything else in it
	var key := "%s.%s" % [song_id, level]
	var old = cfg.get_value("best", key, {})
	if typeof(old) != TYPE_DICTIONARY:
		old = {}
	var stars := RhythmDifficulty.stars(accuracy)
	var new_best := score > int(old.get("score", -1))
	var rec := {
		"score": maxi(score, int(old.get("score", 0))),
		"accuracy": snappedf(accuracy, 0.1) if new_best else float(old.get("accuracy", 0.0)),
		"stars": maxi(stars, int(old.get("stars", 0))),
		"gold": gold or bool(old.get("gold", false)),
	}
	cfg.set_value("best", key, rec)
	cfg.save(FILE)
	return new_best
