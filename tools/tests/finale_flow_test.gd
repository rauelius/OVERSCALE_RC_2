extends SceneTree
## The Finale's flow (Nov 10): the unlock, Ernesto's scenes (every line has
## its picture and voice), the race, losing (the TRY AGAIN card), winning
## (beaten, then the True Credits) and the menu button.
## Run: godot --headless --path . -s res://tools/tests/finale_flow_test.gd
var failed := 0
var step := 0
var wait := 0


func _ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c:
		failed += 1


func _initialize() -> void:
	OS.set_environment("NO_REPLAY", "1")
	DirAccess.remove_absolute(Finale.SAVE)
	# The unlock: nothing done, then every story but Basher Park's.
	StoryRacing.reset("user://finale_test_r.json")
	StoryBattle.reset()
	SocStory.reset()
	var m := Finale.missing()
	_ok(m.size() == Roster.ALL.size() * 2 + 2, "nothing done: %d things to do" % m.size())
	for d in Roster.ALL:
		StoryRacing.run(str(d.id)).done = true
		StoryBattle.run(str(d.id)).done = true
	SocStory.run("chase").done = true
	m = Finale.missing()
	_ok(m == ["basher"], "every story but Basher Park's done: %s" % str(m))
	StoryRacing.run("amelia").done = false
	_ok(Finale.missing() == ["racing:amelia", "basher"], "one driver short: %s" % str(Finale.missing()))
	_ok(Finale.unlocked(), "always open in Godot")
	# Every line: a picture and a recording.
	var lines := 0
	var voiced := 0
	for id in Finale.OPENING + Finale.WON + Finale.LOST:
		_ok(Finale.still(str(id)) != null, "%s has its picture" % id)
		var ls: Array = Finale.scene(str(id)).get("lines", [])
		for i in ls.size():
			lines += 1
			if ResourceLoader.exists("res://assets/sfx/voice/story/%s_%02d.ogg" % [id, i + 1]):
				voiced += 1
	_ok(lines == 18 and voiced == 18, "Ernesto's 18 lines all voiced (%d/%d)" % [voiced, lines])
	Roster.choose(Roster.index_of("chase"))
	Garage.choose(Garage.index_of("chase_car"))
	Finale.begin(self)


func _process(_d: float) -> bool:
	wait += 1
	if wait < 20:
		return false
	wait = 0
	var cs := current_scene
	match step:
		0:
			_ok(cs != null and cs.scene_file_path == "res://scenes/story.tscn", "the challenge plays in the story player")
			_ok(Finale.story and cs.call("_story") == Finale, "Ernesto's scenes: %s" % str(Finale.queue))
			Finale.next()
		1:
			_ok(cs != null and cs.scene_file_path == Finale.SCENE and Finale.active, "then the race")
			Finale.after_race(false)
		2:
			var last: Dictionary = Finale.queue[-1]
			_ok(cs.scene_file_path == "res://scenes/story.tscn" and (last.get("choices", []) as Array).size() == 2, "lost: his scenes, then TRY AGAIN / MAIN MENU")
			_ok(not Finale.beaten(), "not beaten yet")
			_ok(str(root.get_node("Music").current) == "menu", "losing: the menu's song")
			Finale.next("race")
		3:
			_ok(cs.scene_file_path == Finale.SCENE, "TRY AGAIN: straight back to the race")
			Finale.after_race(true)
		4:
			_ok(Finale.beaten(), "won: Ernesto's beaten (saved)")
			_ok(Finale.queue.size() == 3 and str(Finale.then) == "credits", "his blessing, then the credits")
			_ok(str(root.get_node("Music").current) == "hard_won", "his blessing has its own song (Hard-Won Friendship), not the menu's")
			Finale.next()
		5:
			_ok(cs.scene_file_path == Finale.CREDITS, "the True Credits roll")
			change_scene_to_file("res://scenes/menu.tscn")
		6:
			var names: Array = []
			for b in cs.get("_buttons"):
				names.append((b as Button).text.strip_edges())
			_ok("FINALE" in names and "CINEMATICS" in names, "FINALE and CINEMATICS on the main menu: %s" % str(names))
			_ok(not Finale.active, "the menu ends the Finale")
			Cinematics.play({"name": "Ernesto's Blessing", "scenes": Finale.WON})
		7:
			_ok(cs.scene_file_path == "res://scenes/story.tscn" and Cinematics.active, "Cinematics: Ernesto's blessing again")
			_ok(str(root.get_node("Music").current) == "hard_won", "and its song again")
			Cinematics.next()
		8:
			_ok(cs.scene_file_path == Cinematics.MENU, "then back to Cinematics")
			DirAccess.remove_absolute(Finale.SAVE)
			print("FINALE_FLOW_RESULT failed=%d" % failed)
			quit(failed)
	step += 1
	return false
