extends SceneTree
## (Nov 9, Rauel's fixes list, job 2) Into a story from driver select: a fade
## to black while the driver's pick line finishes, then the story. And Skip:
## in the shared opening it skips only the opening (the driver's intro
## comes next); a second Skip skips the intro.
##   godot --headless --path . -s res://tools/tests/story_flow_test.gd
## env: MODE (story | battle_story; default story), DRIVER (default amelia)
var t := 0.0
var failed := 0
var step := 0
var picked_at := -1.0
var story_at := -1.0
var spoke_until := -1.0
var mode := "story"
var driver := "amelia"
var _wait := 0.0


func _initialize() -> void:
	mode = OS.get_environment("MODE") if OS.get_environment("MODE") != "" else "story"
	driver = OS.get_environment("DRIVER") if OS.get_environment("DRIVER") != "" else "amelia"
	RaceSetup.mode = mode
	root.get_node("Players").call("solo")
	# (A fresh story: the opening and the intro play.)
	if mode == "story":
		StoryRacing.save_data()["runs"] = {}
	change_scene_to_file("res://scenes/driver_select.tscn")


func _ok(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond:
		failed += 1


func _skip() -> void:
	var e := InputEventAction.new()
	e.action = "ui_cancel"
	e.pressed = true
	Input.parse_input_event(e)
	var u := InputEventAction.new()
	u.action = "ui_cancel"
	u.pressed = false
	Input.parse_input_event(u)


func _item(p: Node) -> Dictionary:
	var items: Array = p.get("_items")
	var i := int(p.get("_i"))
	return items[i] if i >= 0 and i < items.size() else {}


func _process(delta: float) -> bool:
	t += delta
	if t > 40.0:
		print("TIMEOUT at step %d" % step)
		failed += 1
		print("STORY_FLOW_RESULT failed=%d" % failed)
		quit(failed)
		return true
	var cs := current_scene
	if cs == null:
		return false
	if DriverVoice.speaking():
		spoke_until = t
	match step:
		0:
			if cs.has_method("_to_cars") and t > 1.0:
				cs.call("_to_cars", Roster.index_of(driver))
				picked_at = t
				step = 1
		1:
			if cs.scene_file_path.ends_with("story.tscn"):
				story_at = t
				var waited := story_at - picked_at
				_ok(waited >= 0.6, "the story waits for the fade (%.2f s)" % waited)
				_ok(waited <= 4.8, "but not long (%.2f s)" % waited)
				_ok(spoke_until < 0.0 or spoke_until <= story_at + 0.05, "the pick line was over when the story began (spoke until %.2f, story at %.2f)" % [spoke_until, story_at])
				print("(pick line heard: %s)" % (spoke_until >= 0.0))
				step = 2
				_wait = 0.0
		2:
			_wait += delta
			if _wait > 1.2:
				var it := _item(cs)
				_ok(str(it.get("part", "")) == "opening", "the story opens on the shared opening: %s" % [it])
				_skip()
				step = 3
				_wait = 0.0
		3:
			_wait += delta
			if _wait > 0.6:
				var it := _item(cs)
				_ok(it.has("scene") and str(it.get("part", "")) == "intro", "Skip in the opening goes to the driver's intro: %s" % [it])
				_skip()
				step = 4
				_wait = 0.0
		4:
			_wait += delta
			if _wait > 0.6:
				var it := _item(cs)
				_ok(it.has("card") or not cs.scene_file_path.ends_with("story.tscn"), "a second Skip skips the intro: %s" % [it])
				print("STORY_FLOW_RESULT failed=%d" % failed)
				quit(failed)
				return true
	return false
