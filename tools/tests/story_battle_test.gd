extends SceneTree
## BattlesVille Story Mode (Oct 31): a run with Chase from a brand-new save,
## as a player (-- --no-dev): the shared opening and his opening play
## (stepped through with A), then Level 1 of the tour; a win there offers
## STORY: NEXT LEVEL, which goes to Level 2. Then Level 4: beating Eliza
## unlocks her. Then Level 8: the keys still shows under Shen's lines, Shen
## unlocks, and STORY: CONTINUE plays Chase's epilogue and STORY COMPLETE,
## then back to the BattlesVille menu. Also: every scene has a picture, lines
## (but the keys still) and known speakers; every driver has an opening and
## an epilogue; CONTINUE / NEW STORY; driver select's progress text.
##   godot --headless --path . --fixed-fps 60 -s res://tools/tests/story_battle_test.gd -- --no-dev
## Prints PASS / FAIL lines and STORY_BATTLE_RESULT failed=N.

var fails := 0
var f := 0
var step := 0
var wait := 0


func _ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	var P := root.get_node_or_null("Players")
	if P:
		P.call("_ready")
	StoryBattle.reset()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(StoryBattle.SAVE))
	CTTour.reset("user://ct_tour_story_test.json")
	var cfg := ConfigFile.new()
	cfg.save(Roster.UNLOCKS)   # (nobody unlocked)
	Roster.DRIVERS = Roster._available()
	_ok(not Edition.is_dev(), "played as a player (not the developer build)")
	_ok(not Roster.is_available("eliza") and not Roster.is_available("shen"), "Eliza and Shen start locked")
	# The data.
	var missing := []
	var t := FileAccess.get_file_as_string(StoryBattle.DATA)
	var all: Dictionary = (JSON.parse_string(t) as Dictionary).scenes
	for id in all:
		if StoryBattle.still(str(id)) == null or ((all[id].lines as Array).is_empty() and id != StoryBattle.KEYS_STILL):
			missing.append(id)
		for l in all[id].lines:
			var who := str(l[0])
			if not StoryRacing.SPEAKERS.has(who) and not StoryRacing.ROLES.has(who):
				missing.append("%s (speaker %s)" % [id, who])
	_ok(all.size() == 88 and missing.is_empty(), "88 scenes (Nov 8: Grey's, Mr. E's and Winona's 4 each), each with a picture, lines and known speakers (missing: %s)" % [missing])
	for d in Roster.ALL:
		if StoryBattle.intro_of(str(d.id)).is_empty() or StoryBattle.ending_of(str(d.id)).size() < 3:
			missing.append(str(d.id))
	_ok(missing.is_empty(), "every driver (Mr. E and Grey too, Nov 8) has an opening and a 3-scene epilogue (missing: %s)" % [missing])
	# Racing's six new intros (same job).
	var no_intro := []
	for id in ["shen", "eliza", "thenny", "vice_dean", "lucius_jozi", "saint_germain", "winona", "grey", "mr_e"]:
		for s in StoryRacing.INTROS.get(id, ["?"]):
			if StoryRacing.scene(str(s)).is_empty() or StoryRacing.still(str(s)) == null:
				no_intro.append(id)
		if not StoryRacing.INTROS.has(id):
			no_intro.append(id)
	_ok(no_intro.is_empty(), "Racing: the newer drivers' intros (+ Winona, Grey, Mr. E: Nov 8) have lines and pictures (missing: %s)" % [no_intro])
	Roster.choose(Roster.index_of("chase"))
	Garage.choose(Garage.index_of("chase_car"))
	RaceSetup.mode = "battle_story"
	StoryBattle.begin("chase")


func _player() -> Node:
	return current_scene if current_scene and current_scene.name == "StoryPlayer" else null


func _press() -> void:
	var e := InputEventAction.new()
	e.action = "ui_accept"
	e.pressed = true
	root.push_input(e)
	var u := InputEventAction.new()
	u.action = "ui_accept"
	u.pressed = false
	root.push_input(u)


func _through() -> bool:
	var sp := _player()
	if sp == null:
		return true
	var it: Dictionary = sp._items[sp._i] if sp._i >= 0 and sp._i < sp._items.size() else {}
	if it.has("choices"):
		return true
	if f % 3 == 0:
		_press()
	return false


func _button(prefix: String) -> Button:
	for n in root.find_children("*", "Button", true, false):
		if (n as Button).text.strip_edges().to_upper().begins_with(prefix.to_upper()) and (n as Button).is_visible_in_tree():
			return n
	return null


func _mgr() -> BattleManager:
	return get_first_node_in_group("battle_manager") as BattleManager if get_first_node_in_group("battle_manager") else _find_mgr(current_scene)


func _find_mgr(n: Node) -> BattleManager:
	if n == null:
		return null
	if n is BattleManager:
		return n
	for c in n.get_children():
		var m := _find_mgr(c)
		if m:
			return m
	return null


func _in_level(i: int) -> bool:
	return current_scene and current_scene.name != "StoryPlayer" and CTTour.active and CTTour.level == i and _mgr() != null and _mgr().tour != null


func _keys_shown() -> bool:
	var tex := StoryBattle.still(StoryBattle.KEYS_STILL)
	for n in root.find_children("*", "TextureRect", true, false):
		if (n as TextureRect).texture == tex:
			return true
	return false


func _process(_d: float) -> bool:
	f += 1
	wait += 1
	match step:
		0:
			if _player() and wait > 5:
				var q: Array = StoryBattle.queue
				var ids := q.filter(func(x): return x.has("scene")).map(func(x): return str(x.scene))
				_ok(ids == ["bv_open_01", "bv_open_02", "bv_open_03", "bv_chase_01", "bvg_study_1"] and str(q[-1].card) == "LEVEL 1 OF 8", "the shared opening, Chase's opening, his group's vignette (Nov 24), then the Level 1 card (%s)" % [ids])
				step = 1
				wait = 0
		1:
			if _through() and _in_level(0) and wait > 30:
				_ok(RaceSetup.mode == "battle_tour" and StoryBattle.active, "A through it all: Level 1 of the tour (%s)" % current_scene.name)
				_mgr().end_tour(true, "TEST WIN")
				step = 2
				wait = 0
		2:
			var b := _button("STORY: NEXT LEVEL")
			if b and wait > 10:
				_ok(_button("Quit the story") != null and _button("Tour map") == null and int(StoryBattle.run().level) == 1 and StoryBattle.progress_text("chase") == "LEVELS 1/8", "won: STORY: NEXT LEVEL and Quit the story; saved at 1/8")
				b.pressed.emit()
				step = 3
				wait = 0
		3:
			if _in_level(1) and wait > 30:
				_ok(true, "STORY: NEXT LEVEL: Level 2 (%s)" % str(CTTour.info().name))
				# On to Level 4 (Eliza).
				StoryBattle.run().level = 3
				StoryBattle.start_level()
				step = 4
				wait = 0
		4:
			if _in_level(3) and wait > 30:
				_mgr().end_tour(true, "TEST WIN")
				step = 5
				wait = 0
		5:
			if _button("STORY: NEXT LEVEL") and wait > 10:
				_ok(Roster.is_available("eliza") and not Roster.is_available("shen"), "Level 4 won: Eliza unlocked (Shen not yet)")
				StoryBattle.run().level = 7
				StoryBattle.start_level()
				step = 6
				wait = 0
		6:
			if _in_level(7) and wait > 30:
				_mgr().end_tour(true, "TEST WIN")
				step = 7
				wait = 0
		7:
			if _button("STORY: CONTINUE") and wait > 10:
				step = 8
				wait = 0
		8:
			if _keys_shown():
				_ok(true, "Level 8 won: the keys still under Shen's lines")
				step = 9
				wait = 0
			elif wait > 60 * 20:
				_ok(false, "Level 8 won: the keys still under Shen's lines")
				step = 9
				wait = 0
		9:
			if wait > 5:
				_ok(Roster.is_available("shen") and int(StoryBattle.run().level) == 8, "Shen unlocked; the run is at 8/8")
				_button("STORY: CONTINUE").pressed.emit()
				step = 10
				wait = 0
		10:
			if _player() and wait > 5:
				var q: Array = StoryBattle.queue
				var ids := q.filter(func(x): return x.has("scene")).map(func(x): return str(x.scene))
				_ok(ids == ["bv_end_chase_01", "bv_end_chase_02", "bv_end_chase_03"] and str(q[-1].card) == "STORY COMPLETE" and bool(StoryBattle.run().done), "STORY: CONTINUE: Chase's epilogue, then STORY COMPLETE (%s)" % [ids])
				step = 11
				wait = 0
		11:
			if _through() and current_scene and current_scene.name != "StoryPlayer" and wait > 10:
				_ok(not StoryBattle.active and current_scene.scene_file_path == "res://scenes/menu.tscn" and StoryBattle.progress_text("chase") == "STORY DONE", "the story ends on the menu; Chase's card says STORY DONE")
				step = 12
		12:
			# Coming back to a story under way.
			StoryBattle._save = {"opening_seen": true, "runs": {"amelia": {"intro_seen": true, "level": 2, "done": false}}}
			_ok(StoryBattle.progress_text("amelia") == "LEVELS 2/8" and StoryBattle.progress_text("noah") == "", "driver select shows the progress (LEVELS 2/8)")
			StoryBattle.begin("amelia")
			var q: Array = StoryBattle.queue
			_ok(q.size() == 1 and (q[0].choices as Array).map(func(c): return c[1]) == ["continue", "new"], "picking Amelia again asks: CONTINUE or NEW STORY")
			StoryBattle.next("continue")
			q = StoryBattle.queue
			_ok(q.size() == 1 and str(q[0].card) == "LEVEL 3 OF 8" and StoryBattle.then == "level", "CONTINUE: the Level 3 card")
			StoryBattle.begin("amelia")
			StoryBattle.next("new")
			q = StoryBattle.queue
			var has_intro := func(qq: Array) -> bool: return qq.any(func(x): return str(x.get("scene", "")) == "bv_amelia_01")
			_ok(has_intro.call(q) and str(q[-1].card) == "LEVEL 1 OF 8" and int(StoryBattle.run().level) == 0, "NEW STORY: her opening again, from Level 1")
			# (Nov 2, Rauel) Picked again before beating Level 1: her opening plays again.
			StoryBattle.begin("amelia")
			if StoryBattle.queue.size() == 1 and StoryBattle.queue[0].has("choices"):
				StoryBattle.next("continue")
			_ok(has_intro.call(StoryBattle.queue), "Level 1 not beaten: her opening plays every time she's picked")
			StoryBattle.begin("saint_germain")
			_ok(StoryBattle.queue.any(func(x): return str(x.get("scene", "")) == "bv_stgermain_01"), "St. Germain's scenes are found (bv_stgermain_*)")
			DirAccess.remove_absolute(ProjectSettings.globalize_path(Roster.UNLOCKS))
			DirAccess.remove_absolute(ProjectSettings.globalize_path(StoryBattle.SAVE))
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://ct_tour_story_test.json"))
			print("STORY_BATTLE_RESULT failed=%d" % fails)
			quit(fails)
	if f > 60 * 240:
		_ok(false, "timed out at step %d" % step)
		print("STORY_BATTLE_RESULT failed=%d" % fails)
		quit(fails + 1)
	return false
