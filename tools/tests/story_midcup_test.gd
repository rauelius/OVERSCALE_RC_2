extends SceneTree
## (Nov 26, Rauel Q35/Q36) Racing Story saves after every race: after Cup 2
## Race 3, CONTINUE starts Cup 2 Race 4 with the same points, rivals and
## nemesis; after race 5 it goes to the cup's results; the cup's end and a
## new story clear it; the Grand Prix (not story) saves nothing.
##   godot --headless --fixed-fps 60 --path . -s res://tools/tests/story_midcup_test.gd
var fails := 0
var saved := ""


func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _race(n: int) -> void:
	# A finished race, recorded the way the RaceManager does it.
	var rows: Array = [{"id": "you", "name": "You"}]
	for f in GrandPrix.field:
		rows.append({"id": str(f.id), "name": str(f.id)})
	if n % 2 == 1:
		rows.reverse()
	GrandPrix.record_race(rows)
	StoryRacing.save_mid_cup()
	GrandPrix.advance()


func _initialize() -> void:
	if FileAccess.file_exists(StoryRacing.SAVE):
		saved = FileAccess.get_file_as_string(StoryRacing.SAVE)
	StoryRacing.reset(StoryRacing.SAVE)
	StoryRacing._save = {}
	Roster.choose(0)
	Garage.choose(0)
	var id := str(Roster.DRIVERS[0].id)
	StoryRacing.active = true
	StoryRacing.boss_race = false
	StoryRacing.driver = id
	StoryRacing.run().cup = 1
	StoryRacing.write()
	GrandPrix.start(1)
	for n in 3:
		_race(n)
	var pts: Dictionary = GrandPrix.points.duplicate()
	var field: Array = GrandPrix.field.duplicate(true)
	var nem := GrandPrix.nemesis
	# Quit and come back (a fresh read of the save file).
	GrandPrix.active = false
	GrandPrix.points = {}
	StoryRacing._save = {}
	check(StoryRacing.progress_text(id) == "CUP 2 · RACE 4", "driver card says CUP 2 · RACE 4 (%s)" % StoryRacing.progress_text(id))
	check(int(StoryRacing.mid_cup().get("race", 0)) == 3, "saved: next race is race 4 (index 3)")
	StoryRacing._start_run(false)
	var q: Array = StoryRacing.queue
	check(q.size() == 1 and str(q[-1].get("sub", "")).contains("RACE 4 OF 5") and StoryRacing.then == "cup", "CONTINUE: straight to the cup card, RACE 4 OF 5 (no START vignette) %s" % [q.map(func(x): return x.get("sub", x.get("scene", "")))])
	check(StoryRacing._restore_mid_cup(), "restored")
	check(GrandPrix.cup == 1 and GrandPrix.race == 3, "Cup 2, race 4 next (cup %d race %d)" % [GrandPrix.cup, GrandPrix.race])
	var same := pts.size() == GrandPrix.points.size()
	for k in pts:
		same = same and int(pts[k]) == int(GrandPrix.points.get(k, -1))
	check(same, "same points for all %d" % pts.size())
	check(GrandPrix.field.map(func(f): return [str(f.id), int(f.car)]) == field.map(func(f): return [str(f.id), int(f.car)]), "same 11 rivals and cars")
	check(GrandPrix.nemesis == nem, "same nemesis")
	check(GrandPrix.player_rank() >= 1, "standings work")
	# Race 4 and 5: then the results.
	_race(3)
	_race(4)
	StoryRacing._save = {}
	check(int(StoryRacing.mid_cup().get("race", 0)) == 5, "after race 5: saved as all raced (results next)")
	# The cup's end clears it.
	StoryRacing._clear_mid_cup()
	check(StoryRacing.mid_cup().is_empty(), "cup over: cleared")
	# A new story clears it too.
	GrandPrix.start(1)
	_race(0)
	check(not StoryRacing.mid_cup().is_empty(), "saved again")
	StoryRacing.run().erase("gp")
	check(StoryRacing.mid_cup().is_empty(), "new story: cleared")
	# Not the story: nothing saved.
	StoryRacing.active = false
	GrandPrix.start(1)
	_race(0)
	check(StoryRacing.mid_cup().is_empty(), "Grand Prix (not story): nothing saved")
	# Put the player's save back.
	if saved != "":
		var f := FileAccess.open(StoryRacing.SAVE, FileAccess.WRITE)
		f.store_string(saved)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(StoryRacing.SAVE))
	print("STORY MIDCUP: %s (%d fails)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)
