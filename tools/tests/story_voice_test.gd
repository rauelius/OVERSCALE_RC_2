extends SceneTree
## Story voices (Nov 6, Rauel's recordings): every file in
## assets/sfx/voice/story/ is "<scene id>_<NN>.ogg" for a real scene of the
## Racing, BattlesVille or Wheel-Ball story with at least NN text boxes, and
## the box is said by a speaker who has recordings (so a file never plays
## over someone else's line).
##   godot --headless --path . -s res://tools/tests/story_voice_test.gd
## Prints STORY_VOICE_RESULT failed=<n>.

const DIR := "res://assets/sfx/voice/story/"
var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _init() -> void:
	await process_frame
	StoryRacing.scene("")
	StoryBattle.scene("")
	SocStory.scene("")
	var bad := []
	var speakers := {}
	var n := 0
	for f in DirAccess.get_files_at(DIR):
		if not f.ends_with(".ogg"):
			continue
		n += 1
		var base := f.get_basename()
		var id := base.substr(0, base.rfind("_"))
		var box := int(base.substr(base.rfind("_") + 1)) - 1
		var s := {}
		for st in [StoryRacing, StoryBattle, SocStory]:
			var got: Dictionary = st.scene(id)
			if not got.is_empty():
				s = got
		var lines: Array = s.get("lines", [])
		if box < 0 or box >= lines.size():
			bad.append(f)
			continue
		var who := str(lines[box][0])
		speakers[who] = int(speakers.get(who, 0)) + 1
	_ok(n > 0 and bad.is_empty(), "all %d story recordings land on a text box (not: %s)" % [n, bad.slice(0, 8)])
	_ok(speakers.keys().all(func(w): return w in ["JOZI", "LUCIUS"]), "each is said by Jozi or Lucius, whose lines were recorded (%s)" % [speakers])
	_ok(load("res://scripts/story/story_player.gd").voice_path("wb_farm", 4) == DIR + "wb_farm_05.ogg", "box 5 of wb_farm plays wb_farm_05")
	print("STORY_VOICE_RESULT failed=%d" % fails)
	quit(fails)
