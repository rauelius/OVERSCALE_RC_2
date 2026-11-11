extends SceneTree
## (Nov 11, Rauel) Cinematics: per driver, per mode and the Finale; only what
## the player has seen (everything in Godot); watching one comes back here.
## Run: godot --headless --path . -s res://tools/tests/cinematics_test.gd -- --no-dev
var f := 0
var failed := 0
var step := 0


func _ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c:
		failed += 1


func _names(gs: Array) -> Array:
	return gs.map(func(g): return str(g.name))


func _initialize() -> void:
	# A fresh player: nothing seen, no story saves.
	StoryRacing.reset("user://cine_test_r.json")
	StoryBattle.reset()
	SocStory.reset()
	DirAccess.remove_absolute(Finale.SAVE)
	Cinematics.reset()
	_ok(Cinematics.groups().is_empty(), "nothing seen: nothing to watch")
	var all := Cinematics.groups(true)
	_ok(_names(all).slice(0, 4) == ["Finale", "Racing Story", "BattlesVille Story", "Wheel-Ball Story"], "the groups start with the Finale and the modes: %s" % str(_names(all).slice(0, 4)))
	_ok(all.size() >= 4 + 20, "and every driver after them (%d groups)" % all.size())
	var scenes := 0
	for g in all:
		for e in g.entries:
			scenes += (e.scenes as Array).size()
	print("  %d groups, %d scenes in all" % [all.size(), scenes])
	var chase: Dictionary = all.filter(func(g): return g.name == Roster.full_name(Roster.driver("chase")))[0]
	_ok(_names(chase.entries) == ["Racing: Intro", "Racing: Ending", "BattlesVille: Intro", "BattlesVille: Ending"], "Chase's: %s" % str(_names(chase.entries)))
	var sam: Dictionary = all.filter(func(g): return g.name == Roster.full_name(Roster.driver("samantha")))[0]
	_ok("Racing: Beaten" in _names(sam.entries), "a cup boss has her boss race scenes: %s" % str(_names(sam.entries)))
	# Watching scenes in the story marks them.
	Cinematics.saw("r_chase_01")
	var gs := Cinematics.groups()
	_ok(_names(gs) == [Roster.full_name(Roster.driver("chase"))] and (gs[0].entries as Array).size() == 1, "Chase's intro seen: only that shows")
	# Progress from before Cinematics: a finished BattlesVille run.
	StoryBattle.run("amelia").intro_seen = true
	StoryBattle.run("amelia").done = true
	Cinematics.reset()
	Cinematics.saw("r_chase_01")
	gs = Cinematics.groups()
	_ok("BattlesVille Story" in _names(gs), "an old BattlesVille save: its opening shows")
	var am: Array = gs.filter(func(g): return g.name == Roster.full_name(Roster.driver("amelia")))
	_ok(not am.is_empty() and _names(am[0].entries) == ["BattlesVille: Intro", "BattlesVille: Ending"], "and Amelia's intro and ending")
	change_scene_to_file(Cinematics.MENU)


func _process(_d: float) -> bool:
	f += 1
	if f % 20 != 0:
		return false
	var cs := current_scene
	match step:
		0:
			var fo := root.gui_get_focus_owner()
			_ok(cs.scene_file_path == Cinematics.MENU and fo is Button, "the Cinematics screen, something to pick")
			var right: VBoxContainer = cs.get("_right")
			(right.get_child(0) as Button).pressed.emit()
		1:
			_ok(cs.scene_file_path == "res://scenes/story.tscn" and Cinematics.active, "watching a scene")
			Cinematics.next()
		2:
			_ok(cs.scene_file_path == Cinematics.MENU, "back to Cinematics after")
			Cinematics.reset()
			StoryBattle.reset()
			print("CINEMATICS_RESULT failed=%d" % failed)
			quit(failed)
	step += 1
	return false
