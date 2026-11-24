extends SceneTree
## (Nov 24, Rauel Q34) The Android build's smoke test, on the PC, with the
## Android build's own data (its exported pack: the smaller pictures, music
## and models from tools/release/android_build.sh):
## - every picture, sound, model and scene in the pack loads;
## - the main menu, a comic vignette (pc_study_1, its panels) and a story
##   still open and run for a moment.
##   godot --headless --export-pack "Android Early Access" check.pck
##   godot --headless --main-pack check.pck -s <tree>/tools/tests/android_smoke_test.gd -- --no-dev 2> log.txt
## Prints ANDROID_SMOKE_DONE loaded=N failed=N; then grep the log for
## "Cannot open|Failed loading|No loader|SCRIPT ERROR" (nothing = good).

var loaded := 0
var failed: Array = []
var _step := 0
var _f := 0


func _initialize() -> void:
	for d in ["res://assets", "res://scenes"]:
		_walk(d)
	print("ANDROID_SMOKE loaded %d, failed %d %s" % [loaded, failed.size(), failed.slice(0, 20)])
	change_scene_to_file("res://scenes/menu.tscn")


func _walk(dir: String) -> void:
	var da := DirAccess.open(dir)
	if da == null:
		return
	for sub in da.get_directories():
		_walk(dir.path_join(sub))
	for f in da.get_files():
		var path := ""
		if f.ends_with(".import"):
			path = dir.path_join(f.trim_suffix(".import"))
		elif f.ends_with(".tscn") or f.ends_with(".tres") or f.ends_with(".res"):
			path = dir.path_join(f)
		else:
			continue
		var r := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
		if r == null:
			failed.append(path)
		else:
			loaded += 1


func _process(_d: float) -> bool:
	_f += 1
	match _step:
		0:
			if _f == 60:
				print("ANDROID_SMOKE menu ok: %s" % (current_scene.name if current_scene else "none"))
				Cinematics.queue = [{"scene": "pc_study_1"}, {"scene": "r_opening_01"}]
				Cinematics.active = true
				change_scene_to_file("res://scenes/story.tscn")
				_step = 1
				_f = 0
		1:
			if _f == 30:
				var sp := current_scene
				var page: Texture2D = sp.get("_page") if sp else null
				print("ANDROID_SMOKE vignette page: %s" % (str(page.get_size()) if page else "none"))
				if page == null:
					failed.append("pc_study_1 page")
				else:
					for k in 4:
						var t: AtlasTexture = sp.call("_panel_tex", k)
						if t.region.end.x > page.get_width() + 0.5 or t.region.end.y > page.get_height() + 0.5:
							failed.append("panel %d outside the page" % (k + 1))
				sp.set("_li", 2)
				sp.call("_next_line")
			if _f == 90:
				print("ANDROID_SMOKE_DONE loaded=%d failed=%d %s" % [loaded, failed.size(), failed.slice(0, 20)])
				return true
	return false
