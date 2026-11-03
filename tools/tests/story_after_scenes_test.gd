extends SceneTree
## The scenes after a boss race or a Wheel-Ball match, won or lost (Nov 3,
## Rauel): they play when written ("<scene> (won)" / "(lost)" in the story
## script), on the picture of the scene they follow, and nothing plays there
## until then.
##   godot --headless --path . -s res://tools/tests/story_after_scenes_test.gd
## Prints AFTER_SCENES_RESULT failed=<n>.

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	StoryRacing.scene("")   # (loads the data)
	SocStory.scene("")
	var r_last := str((StoryRacing.BOSSES[0].scenes as Array)[-1])
	var w_last := str((SocStory.MATCHES[0].before as Array)[-1])
	var had_r: Dictionary = StoryRacing._data.duplicate()
	var had_w: Dictionary = SocStory._data.duplicate()
	for how in ["won", "lost"]:
		StoryRacing._data.erase(r_last + "_" + how)
		SocStory._data.erase(w_last + "_" + how)
	_ok(StoryRacing.boss_after(0, "won").is_empty() and SocStory.match_after(0, "lost").is_empty(), "not written yet: nothing plays")
	StoryRacing._data[r_last + "_won"] = {"title": "t", "still": r_last, "lines": [["SAMANTHA", "smug", "Fine. You earned it."]]}
	StoryRacing._data[r_last + "_lost"] = {"title": "t", "still": r_last, "lines": [["SAMANTHA", "laughing", "Again?"]]}
	SocStory._data[w_last + "_lost"] = {"title": "t", "still": w_last, "lines": [["CHASE", "worried", "Rematch?"]]}
	_ok(StoryRacing.boss_after(0, "won") == [{"scene": r_last + "_won"}], "Samantha beaten: her won scene (%s_won)" % r_last)
	_ok(StoryRacing.boss_after(0, "lost") == [{"scene": r_last + "_lost"}], "lost to Samantha: her lost scene")
	_ok(StoryRacing.still(r_last + "_lost") != null and StoryRacing.still(r_last + "_lost") == StoryRacing.still(r_last), "it reuses her boss scene's picture")
	_ok(SocStory.match_after(0, "lost") == [{"scene": w_last + "_lost"}] and SocStory.still(w_last + "_lost") == SocStory.still(w_last), "a Wheel-Ball loss: the other team's scene, on the match's picture")
	StoryRacing._data = had_r
	SocStory._data = had_w
	print("AFTER_SCENES_RESULT failed=%d" % fails)
	quit(fails)
