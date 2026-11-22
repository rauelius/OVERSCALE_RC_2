extends SceneTree
## (Nov 22: design/nov22-save-slots.md) The save slots' data: old progress
## becomes Save 1; new, load, copy, rename and delete; the loaded save's
## files move in and out of user://; the computer's settings stay put.
## Works on a scratch copy: everything in user:// is moved aside first and
## put back at the end.
##   godot --headless --path . -s res://tools/tests/save_slots_test.gd
const SS := preload("res://scripts/save_slots.gd")
const ASIDE := "user://../_save_slots_test_aside"
var fails := 0


func _check(ok: bool, what: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		fails += 1


func _put(file: String, text: String) -> void:
	var f := FileAccess.open("user://" + file, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _read(file: String) -> String:
	return FileAccess.get_file_as_string("user://" + file) if FileAccess.file_exists("user://" + file) else "<none>"


func _cfg_get(file: String, sec: String, key: String) -> Variant:
	var c := ConfigFile.new()
	c.load("user://" + file)
	return c.get_value(sec, key, null)


func _cfg_set(file: String, sec: String, key: String, v: Variant) -> void:
	var c := ConfigFile.new()
	c.load("user://" + file)
	c.set_value(sec, key, v)
	c.save("user://" + file)


func _initialize() -> void:
	var real := ProjectSettings.globalize_path("user://").trim_suffix("/")
	var aside := real.get_base_dir().path_join("_save_slots_test_aside")
	DirAccess.make_dir_recursive_absolute(aside)
	for f in DirAccess.get_files_at(real):
		DirAccess.rename_absolute(real.path_join(f), aside.path_join(f))
	for d in DirAccess.get_directories_at(real):
		DirAccess.rename_absolute(real.path_join(d), aside.path_join(d))
	SS._cur = -1
	_run()
	SS._cur = 0   # (so the autoload has nothing to write back at exit)
	# put everything back
	SS._remove_tree(real)
	DirAccess.make_dir_recursive_absolute(real)
	for f in DirAccess.get_files_at(aside):
		DirAccess.rename_absolute(aside.path_join(f), real.path_join(f))
	for d in DirAccess.get_directories_at(aside):
		DirAccess.rename_absolute(aside.path_join(d), real.path_join(d))
	DirAccess.remove_absolute(aside)
	print("SAVE SLOTS TEST: %s" % ("ok" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails else 0)


func _run() -> void:
	print("old progress becomes Save 1")
	_put("story_racing.json", '{"tag": "OLD"}')
	_put("records.cfg", "[x]\na=1\n")
	_cfg_set("settings.cfg", "audio", "master", 0.5)
	_cfg_set("settings.cfg", "garage", "car", "old_car")
	_cfg_set("rhythm.cfg", "timing", "offset_ms", 12)
	_cfg_set("rhythm.cfg", "best", "song_a", {"stars": 4})
	_check(SS.needs_screen(), "the save screen is due (Save 1 needs a name)")
	_check(SS.current() == 1 and SS.used(1), "Save 1 is loaded")
	_check(bool(SS.meta(1).get("needs_name", false)), "Save 1 asks for a name")
	var ss: GDScript = load("res://scripts/ui/save_screen.gd")
	_check(ss.must_name(), "the save screen opens the name keyboard for it")
	_check(ss.after_boot() == "res://scenes/save_screen.tscn", "startup goes to the save screen")
	SS.rename(1, "rauel!!x")
	_check(SS.name_of(1) == "RAUELX", "name cleaned to capitals: %s" % SS.name_of(1))
	_check(not SS.needs_screen(), "named: straight to the menu next time")

	print("a new save in slot 2")
	_check(SS.create(2, ""), "created")
	_check(SS.name_of(2) == "PLAYER 2", "blank name is PLAYER 2")
	_check(SS.current() == 2, "slot 2 is loaded")
	_check(_read("story_racing.json") == "<none>", "fresh progress (Save 1's racing file moved out)")
	_check(_cfg_get("settings.cfg", "audio", "master") == 0.5, "the computer's audio setting stayed")
	_check(_cfg_get("settings.cfg", "garage", "car") == null, "Save 1's garage car is not in Save 2")
	_check(_cfg_get("rhythm.cfg", "timing", "offset_ms") == 12, "the rhythm timing stayed")
	_check(_cfg_get("rhythm.cfg", "best", "song_a") == null, "Save 1's song stars are not in Save 2")
	_put("story_racing.json", '{"tag": "TWO"}')
	_cfg_set("settings.cfg", "garage", "car", "two_car")

	print("load Save 1 again")
	_check(SS.load_slot(1), "loaded")
	_check(_read("story_racing.json") == '{"tag": "OLD"}', "Save 1's racing file is back")
	_check(_cfg_get("settings.cfg", "garage", "car") == "old_car", "Save 1's garage car is back")
	_check(_cfg_get("rhythm.cfg", "best", "song_a") is Dictionary, "Save 1's stars are back")
	_check(_cfg_get("settings.cfg", "audio", "master") == 0.5, "audio still there")
	_check(FileAccess.get_file_as_string(SS.slot_dir(2) + "/story_racing.json") == '{"tag": "TWO"}', "Save 2 was kept in its folder")

	print("copy and delete")
	_check(SS.copy(1, 5), "copied 1 to 5")
	_check(not SS.copy(1, 2), "can't copy onto a used slot")
	_check(SS.name_of(5) == "RAUELX", "same name on the copy")
	_check(FileAccess.get_file_as_string(SS.slot_dir(5) + "/story_racing.json") == '{"tag": "OLD"}', "the copy has the progress")
	_check(SS.delete(2), "deleted slot 2 (not loaded)")
	_check(not SS.used(2) and SS.current() == 1, "slot 2 empty, Save 1 still loaded")
	_check(SS.delete(1), "deleted the loaded save")
	_check(SS.current() == 0 and SS.needs_screen(), "nothing loaded: the save screen is due")
	_check(_read("story_racing.json") == "<none>", "its progress left user://")
	_check(SS.load_slot(5), "loaded the copy")
	_check(_read("story_racing.json") == '{"tag": "OLD"}', "the copy's progress is in play")
	_check(SS.percent_now() >= 0.0, "total %% works (%.1f)" % SS.percent_now())
