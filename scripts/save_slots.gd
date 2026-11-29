extends Node
## (Nov 22, Rauel: design/nov22-save-slots.md) Nine save slots for a family
## or group. Autoload "SaveSlots" (after SaveHome): counts the loaded save's
## play time; the static functions do the rest.
##
## The loaded save's progress files stay where the game has always kept
## them (user://), so every mode reads and writes them as before. Each slot
## also has a folder, user://saves/slot_N/, holding its copy and meta.json
## (name, play time, total %, last loaded). Switching copies the loaded
## save's files into its folder, clears them, copies the new save's files in
## and resets the game's in-memory progress. user://saves/index.cfg says
## which slot is loaded. user:// always holds the loaded save's latest
## progress, so a crash loses nothing (Q-notes in the design file).

const BasherCareer := preload("res://scripts/stunt/basher_career.gd")
const SLOTS := 9
const NAME_MAX := 9
const DIR := "user://saves"
const INDEX := "user://saves/index.cfg"
## Whole files (and folders) that belong to a save.
const FILES := [
	"records.cfg", "unlocks.cfg", "grand_prix.cfg", "difficulty.cfg", "finale.cfg",
	"cinematics.cfg", "story_racing.json", "story_battle.json", "story_wheelball.json",
	"ct_tour.json", "battlesville.json", "wheelball.json", "basher_park.json",
	"basher_park_counts.json", "basher_career.json",
	"tutorials.cfg",   # (Nov 25: the tutorials' checkmarks)
	"basher_story.json",   # (Nov 25: the Basher Park Story)
	"mode_credits.cfg",   # (Nov 28: which drivers have seen each mode's credits)
]
const FOLDERS := ["rhythm_recordings"]
## Files shared with the computer's settings: these sections are the save's.
const SETTINGS := "settings.cfg"
const SETTINGS_SAVE_SECTIONS := ["garage"]
const RHYTHM := "rhythm.cfg"
const RHYTHM_COMPUTER_SECTIONS := ["timing"]
const META := "meta.json"
const SLOT_PART := "slot.cfg"   # (the save's sections of settings.cfg / rhythm.cfg)

## Set by the save screen after a load: the main menu flashes "Loaded NAME".
static var just_loaded := ""
static var _session := 0.0      # play time not yet written to meta.json
static var _since_write := 0.0
static var _cur := -1           # (the loaded slot, read once from index.cfg)


# ------------------------------------------------------------ where
static func slot_dir(n: int) -> String:
	return "%s/slot_%d" % [DIR, n]


static func current() -> int:
	if _cur < 0:
		var cfg := ConfigFile.new()
		_cur = clampi(int(cfg.get_value("saves", "current", 0)), 0, SLOTS) if cfg.load(INDEX) == OK else 0
	return _cur


static func _set_current(n: int) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var cfg := ConfigFile.new()
	cfg.load(INDEX)
	cfg.set_value("saves", "current", n)
	cfg.save(INDEX)
	_cur = n


static func used(n: int) -> bool:
	return n >= 1 and n <= SLOTS and FileAccess.file_exists(slot_dir(n).path_join(META))


static func meta(n: int) -> Dictionary:
	if not used(n):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(slot_dir(n).path_join(META)))
	return d if d is Dictionary else {}


static func _write_meta(n: int, m: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(slot_dir(n))
	var tmp := slot_dir(n).path_join(META + ".tmp")
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(m, "\t"))
	f.close()
	DirAccess.rename_absolute(tmp, slot_dir(n).path_join(META))


static func name_of(n: int) -> String:
	return str(meta(n).get("name", ""))


## (Nov 23, Rauel Q22-Q24) The character head that stands for save `n`:
## the one picked for it, else the driver that save last drove as.
static func head_of(n: int) -> String:
	var m := meta(n)
	if m.has("head") and str(m.head) != "":
		return str(m.head)
	var cfg := ConfigFile.new()
	if n == current():
		if cfg.load("user://" + SETTINGS) == OK:
			return str(cfg.get_value("garage", "driver", "amelia"))
	elif cfg.load(slot_dir(n).path_join(SLOT_PART)) == OK:
		return str(cfg.get_value("settings.garage", "driver", "amelia"))
	return "amelia"


static func set_head(n: int, id: String) -> bool:
	if not used(n):
		return false
	var m := meta(n)
	m.head = id
	_write_meta(n, m)
	return true


## The loaded save's play time in seconds, this session included.
static func play_time(n: int) -> float:
	var t := float(meta(n).get("play_time", 0.0))
	if n == current():
		t += _session
	return t


static func clock(seconds: float) -> String:
	var m := int(seconds / 60.0)
	return "%dh %02dm" % [m / 60, m % 60]


# ------------------------------------------------------------ boot
## (Q5) The save screen is due after startup: no save loaded, or Save 1 made
## from the old progress still needs its name (Q3).
## (Nov 26, Rauel: the save menu on Android too; the Nov 22 "back burner"
## switch is gone. A phone's old progress becomes Save 1 like the PC's did.)
static func needs_screen() -> bool:
	_migrate()
	var n := current()
	return n == 0 or not used(n) or bool(meta(n).get("needs_name", false))


## (Q3, once) No slots yet but progress on the computer: it becomes Save 1,
## named the first time the save screen shows.
static func _migrate() -> void:
	if FileAccess.file_exists(INDEX):
		return
	DirAccess.make_dir_recursive_absolute(DIR)
	var any := false
	for f in FILES:
		any = any or FileAccess.file_exists("user://" + f)
	if any:
		_write_meta(1, {"name": "", "needs_name": true, "play_time": 0.0, "percent": 0.0, "last_loaded": Time.get_unix_time_from_system()})
		_set_current(1)
		flush()
	else:
		_set_current(0)


# ------------------------------------------------------------ files
static func _copy_tree(from: String, to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	for f in DirAccess.get_files_at(from):
		DirAccess.copy_absolute(from.path_join(f), to.path_join(f))
	for d in DirAccess.get_directories_at(from):
		_copy_tree(from.path_join(d), to.path_join(d))


static func _remove_tree(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	for d in DirAccess.get_directories_at(path):
		_remove_tree(path.path_join(d))
	DirAccess.remove_absolute(path)


## The save's sections of the two shared files, from user:// into one cfg.
static func _shared_out() -> ConfigFile:
	var out := ConfigFile.new()
	var s := ConfigFile.new()
	if s.load("user://" + SETTINGS) == OK:
		for sec in SETTINGS_SAVE_SECTIONS:
			if s.has_section(sec):
				for k in s.get_section_keys(sec):
					out.set_value("settings." + sec, k, s.get_value(sec, k))
	var r := ConfigFile.new()
	if r.load("user://" + RHYTHM) == OK:
		for sec in r.get_sections():
			if not sec in RHYTHM_COMPUTER_SECTIONS:
				for k in r.get_section_keys(sec):
					out.set_value("rhythm." + sec, k, r.get_value(sec, k))
	return out


## Clears the save's sections from the two shared files, then (if `part` is
## given) puts that save's sections in.
static func _shared_in(part: ConfigFile) -> void:
	var s := ConfigFile.new()
	s.load("user://" + SETTINGS)
	for sec in SETTINGS_SAVE_SECTIONS:
		if s.has_section(sec):
			s.erase_section(sec)
	var r := ConfigFile.new()
	var had_r := r.load("user://" + RHYTHM) == OK
	for sec in r.get_sections():
		if not sec in RHYTHM_COMPUTER_SECTIONS:
			r.erase_section(sec)
	if part:
		for sec in part.get_sections():
			for k in part.get_section_keys(sec):
				if sec.begins_with("settings."):
					s.set_value(sec.trim_prefix("settings."), k, part.get_value(sec, k))
				elif sec.begins_with("rhythm."):
					r.set_value(sec.trim_prefix("rhythm."), k, part.get_value(sec, k))
					had_r = true
	s.save("user://" + SETTINGS)
	if had_r:
		r.save("user://" + RHYTHM)


## Copies the loaded save's progress (user://) into its slot folder, with its
## total % and play time (switching, copying, quitting).
static func flush() -> void:
	var n := current()
	if not used(n):
		return
	var dir := slot_dir(n)
	var m := meta(n)
	for f in FILES:
		DirAccess.remove_absolute(dir.path_join(f))
		if FileAccess.file_exists("user://" + f):
			DirAccess.copy_absolute("user://" + f, dir.path_join(f))
	for d in FOLDERS:
		_remove_tree(dir.path_join(d))
		if DirAccess.dir_exists_absolute("user://" + d):
			_copy_tree("user://" + d, dir.path_join(d))
	_shared_out().save(dir.path_join(SLOT_PART))
	m.percent = percent_now()
	m.play_time = float(m.get("play_time", 0.0)) + _session
	_session = 0.0
	_write_meta(n, m)


## Clears the loaded progress from user:// (the computer's settings stay).
static func _clear_live() -> void:
	for f in FILES:
		DirAccess.remove_absolute("user://" + f)
	for d in FOLDERS:
		_remove_tree("user://" + d)
	_shared_in(null)


static func _bring_in(n: int) -> void:
	var dir := slot_dir(n)
	for f in FILES:
		if FileAccess.file_exists(dir.path_join(f)):
			DirAccess.copy_absolute(dir.path_join(f), "user://" + f)
	for d in FOLDERS:
		if DirAccess.dir_exists_absolute(dir.path_join(d)):
			_copy_tree(dir.path_join(d), "user://" + d)
	var part := ConfigFile.new()
	_shared_in(part if part.load(dir.path_join(SLOT_PART)) == OK else null)


## Forgets everything the game holds in memory about the old save's
## progress, so the next look reads the new save's files.
static func reset_memory() -> void:
	StoryRacing._save = {}
	StoryBattle._save = {}
	SocStory._save = {}
	Cinematics._seen = {}
	Cinematics._loaded = false
	CTTour._data = {}
	CTTour._loaded = false
	BasherCareer.reload_save()
	Tutorial.reload_save()
	BasherStory.reload_save()
	Garage.selected = -1
	Garage.paint = Color(0, 0, 0, 0)
	Roster.DRIVERS = Roster._available()
	Roster.selected = -1


# ------------------------------------------------------------ actions
## Loads slot `n` (Q7: it becomes "last played"). True if it worked.
static func load_slot(n: int) -> bool:
	if not used(n):
		return false
	if n != current():
		flush()
		_clear_live()
		_bring_in(n)
		_set_current(n)
		reset_memory()
	var m := meta(n)
	m.last_loaded = Time.get_unix_time_from_system()
	_write_meta(n, m)
	return true


## A new save in empty slot `n`, loaded at once (fresh progress).
static func create(n: int, nm: String) -> bool:
	if n < 1 or n > SLOTS or used(n):
		return false
	flush()
	_clear_live()
	_remove_tree(slot_dir(n))
	_write_meta(n, {"name": clean_name(nm, n), "play_time": 0.0, "percent": 0.0, "last_loaded": Time.get_unix_time_from_system()})
	_set_current(n)
	reset_memory()
	flush()
	return true


## (Q23/Q24) Copies used slot `from` into empty slot `to`, same name.
static func copy(from: int, to: int) -> bool:
	if not used(from) or used(to) or to < 1 or to > SLOTS:
		return false
	if from == current():
		flush()
	_remove_tree(slot_dir(to))
	_copy_tree(slot_dir(from), slot_dir(to))
	var m := meta(to)
	m.erase("needs_name")
	_write_meta(to, m)
	return true


## (Q25/Q26) Deletes slot `n`. Deleting the loaded save clears the progress
## in play: a save must be loaded or made before leaving the screen.
static func delete(n: int) -> bool:
	if not used(n):
		return false
	if n == current():
		_session = 0.0
		_clear_live()
		_set_current(0)
		reset_memory()
	_remove_tree(slot_dir(n))
	return true


static func rename(n: int, nm: String) -> bool:
	if not used(n):
		return false
	var m := meta(n)
	m.name = clean_name(nm, n)
	m.erase("needs_name")
	_write_meta(n, m)
	return true


## (Q27/Q29) Capitals, numbers and spaces, at most 9; blank is PLAYER N.
static func clean_name(nm: String, n: int) -> String:
	var out := ""
	for c in nm.to_upper():
		if (c >= "A" and c <= "Z") or (c >= "0" and c <= "9") or c == " ":
			out += c
	out = out.strip_edges().left(NAME_MAX)
	return out if out != "" else "PLAYER %d" % n


# ------------------------------------------------------------ progress
## (Q22) The loaded save's total, 0-100: an equal share each for Racing,
## BattlesVille, Basher Park, Wheel-Ball, the Music Lounge and the Finale.
static func percent_now() -> float:
	var parts: Array[float] = [_best_run(StoryRacing.save_data(), "cup", StoryRacing.BOSSES.size()),
		_best_run(StoryBattle.save_data(), "level", CTTour.LEVELS.size()),
		_basher(), _best_run(SocStory.save_data(), "match", SocStory.MATCHES.size()),
		_lounge(), 1.0 if Finale.beaten() else 0.0]
	var sum := 0.0
	for p in parts:
		sum += clampf(p, 0.0, 1.0)
	return roundf(sum / parts.size() * 1000.0) / 10.0


static func _best_run(save: Dictionary, key: String, total: int) -> float:
	var best := 0.0
	for r in (save.get("runs", {}) as Dictionary).values():
		if r is Dictionary:
			best = maxf(best, 1.0 if bool(r.get("done", false)) else float(r.get(key, 0)) / maxf(total, 1.0))
	return best


static func _basher() -> float:
	var best := 0.0
	for d in BasherCareer.data():
		if BasherCareer.data()[d] is Dictionary:
			var drv := str(d)
			best = maxf(best, 1.0 if BasherCareer.complete(drv) else float(BasherCareer.unlocked_count(drv) - 1) / BasherCareer.PARKS.size())
	return best


static func _lounge() -> float:
	var ids := RhythmSession.song_ids()
	if ids.is_empty():
		return 0.0
	var stars := 0.0
	for id in ids:
		stars += clampf(RhythmSave.best_stars(str(id)), 0, 5)
	return stars / (ids.size() * 5.0)


# ------------------------------------------------------------ play time
func _process(delta: float) -> void:
	if current() == 0 or not DisplayServer.window_is_focused():
		return
	_session += delta
	_since_write += delta
	if _since_write >= 60.0:   # (written once a minute, so a crash loses little)
		_since_write = 0.0
		var n := current()
		if used(n):
			var m := meta(n)
			m.play_time = float(m.get("play_time", 0.0)) + _session
			_session = 0.0
			_write_meta(n, m)


func _notification(what: int) -> void:
	# (Nov 26) Phones: Android often stops a paused app without a close, so
	# the play time is written when it's paused too.
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE or what == NOTIFICATION_APPLICATION_PAUSED:
		if used(current()):
			flush()
