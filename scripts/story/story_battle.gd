class_name StoryBattle
extends RefCounted
## BattlesVille's Story Mode (Oct 31, 2026; Rauel's story, the story
## session's script `claude/orc-story-script-battlesville.md`, the art
## studio's 76 stills). The Connecticut Tour as it is, with story panels
## before and after it (Rauel, Oct 31):
##   1. the shared opening, Shen and Eliza announce the tournament (the first
##      story run only): bv_open_01..03,
##   2. your driver's opening (the first time with that driver): bv_<id>_01,
##   3. the tour's eight levels in order (CTTour, the same levels, voices and
##      bosses; a level won here counts in the tour too),
##   4. on the Level 8 win, the still of Shen holding out the keys
##      (bv_shen_final) under his voiced lines, then the game's ending as it
##      is (Lord Shen drives off with your car),
##   5. your driver's epilogue: bv_end_<id>_01..03, then STORY COMPLETE.
## Progress is saved per driver (user://story_battle.json): pick the same
## driver again and choose CONTINUE (from the level you reached) or NEW STORY.
## Driver select shows each driver's progress ("LEVELS 3/8").
## The Demo (Nov 9, Rauel): the first three levels (Merry Den Mall,
## Meshomasic, Washington Park); each win opens the next in Arenas and the
## tour too (Edition.demo_level_open), and the rest is in the full game.
## The unlocks (beat Eliza: Eliza; beat Level 8: Shen) happen in TourDirector,
## so they count in the tour as well.
##
## The scenes play in StoryPlayer (scenes/story.tscn), as Racing's do.

const DATA := "res://assets/story/battlesville_story.json"
const STILLS := "res://assets/story/battlesville/%s.jpg"
const SAVE := "user://story_battle.json"
const OPENING := ["bv_open_01", "bv_open_02", "bv_open_03"]
## The still under Shen's voiced ending lines (no lines of its own).
const KEYS_STILL := "bv_shen_final"
## Driver ids whose scene ids differ.
const KEY := {"saint_germain": "stgermain"}

static var active := false
static var driver := ""
static var queue: Array = []
static var then := ""
static var _data := {}
static var _save := {}


# ------------------------------------------------------------ data
static func scene(id: String) -> Dictionary:
	if _data.is_empty():
		var t := FileAccess.get_file_as_string(DATA)
		var d = JSON.parse_string(t) if t != "" else null
		_data = (d.get("scenes", {}) if d is Dictionary else {})
	return _data.get(id, {})


static func still(id: String) -> Texture2D:
	var p := STILLS % id
	return load(p) if ResourceLoader.exists(p) else null


static func _key(id: String) -> String:
	return str(KEY.get(id, id))


## The driver's opening scenes (bv_<id>_01, _02 if there is one).
static func intro_of(id: String) -> Array:
	var out: Array = []
	for k in range(1, 3):
		var s := "bv_%s_%02d" % [_key(id), k]
		if not scene(s).is_empty():
			out.append(s)
	return out


## The driver's epilogue scenes (bv_end_<id>_01 onward).
static func ending_of(id: String) -> Array:
	var out: Array = []
	for k in range(1, 5):
		var s := "bv_end_%s_%02d" % [_key(id), k]
		if not scene(s).is_empty():
			out.append(s)
	return out


static func save_data() -> Dictionary:
	if _save.is_empty():
		var t := FileAccess.get_file_as_string(SAVE) if FileAccess.file_exists(SAVE) else ""
		var d = JSON.parse_string(t) if t != "" else null
		_save = d if d is Dictionary else {}
		if not _save.has("runs"):
			_save["runs"] = {}
	return _save


static func write() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(save_data(), "  "))


static func run(id := "") -> Dictionary:
	var runs: Dictionary = save_data().runs
	var k := id if id != "" else driver
	if not runs.has(k):
		runs[k] = {"intro_seen": false, "level": 0, "done": false}
	return runs[k]


## How far `id` got, for driver select: "" (not started), "LEVELS 3/8" or
## "STORY DONE".
static func progress_text(id: String) -> String:
	var runs: Dictionary = save_data().runs
	if not runs.has(id):
		return ""
	var r: Dictionary = runs[id]
	if bool(r.get("done", false)):
		return "STORY DONE"
	var n := int(r.get("level", 0))
	return "LEVELS %d/%d" % [n, CTTour.LEVELS.size()] if n > 0 else ""


## For tests: start from nothing.
static func reset() -> void:
	_save = {"runs": {}}


# ------------------------------------------------------------ the run
## Driver select picked `id` (and their car): with a story under way, ask
## whether to carry on or start again; else start.
static func begin(id: String) -> void:
	active = true
	StoryRacing.active = false
	SocStory.active = false
	driver = id
	var r := run()
	var n := int(r.level)
	if n > 0 and not bool(r.done):
		var where := "the epilogue" if n >= CTTour.LEVELS.size() else "Level %d, %s" % [n + 1, str(CTTour.LEVELS[n].name)]
		queue = [{"card": "%s'S STORY" % _name(id).to_upper(), "sub": "Levels beaten so far: %d of %d. Carry on from %s, or start again from Level 1?" % [n, CTTour.LEVELS.size(), where],
			"choices": [["CONTINUE", "continue"], ["NEW STORY", "new"]]}]
		_show()
		return
	_start_run(bool(r.done))


## Starts (fresh: from Level 1, the driver's opening again) or carries on.
static func _start_run(fresh: bool) -> void:
	var r := run()
	if fresh:
		r.level = 0
		r.done = false
		r.intro_seen = false
	queue = []
	# (Nov 2, Rauel) The opening and the driver's intro play every time
	# until this driver has beaten Level 1 (still skippable).
	if int(r.level) == 0:
		# (Nov 9, Rauel) Skip in the shared opening skips only it: the
		# driver's intro comes next (its own skip).
		for s in OPENING:
			queue.append({"scene": s, "part": "opening"})
		for s in intro_of(driver):
			queue.append({"scene": s, "part": "intro"})
		save_data()["opening_seen"] = true
		r.intro_seen = true
	write()
	var n := int(r.level)
	if Edition.is_demo() and n >= demo_levels():
		_demo_end()
		return
	if n >= CTTour.LEVELS.size():
		_queue_epilogue()
	else:
		# (Nov 24, Rauel Q5/Q6) The group vignette before Levels 1, 3, 5 and 7:
		# after the intro at Level 1 (every time until it's beaten); CONTINUE
		# at Level 3/5/7 plays it again (no interlude replay).
		queue.append_array(_vignette_items(n))
		queue.append(_level_card(n))
		then = "level"
	_show()


static func _level_card(n: int) -> Dictionary:
	var l: Dictionary = CTTour.LEVELS[n]
	return {"card": "LEVEL %d OF %d" % [n + 1, CTTour.LEVELS.size()], "sub": "%s  ·  \"%s\"  ·  %s" % [str(l.name), str(l.title), str(l.place)]}


static func _name(id: String) -> String:
	var d := Roster.driver(id)
	return str(d.first) if str(d.get("first", "")) != "" else str(d.last)


static func _show() -> void:
	(Engine.get_main_loop() as SceneTree).change_scene_to_file("res://scenes/story.tscn")


## StoryPlayer is done with the queue. `pick`: the card choice's token, if any.
static func next(pick := "") -> void:
	var step := pick if pick != "" else then
	match step:
		"continue":
			_start_run(false)
		"new":
			_start_run(true)
		"level":
			start_level()
		"credits":
			quit(false, true)
		_:
			quit()


## Fights the run's current level (the tour's own scene).
static func start_level() -> void:
	RaceSetup.mode = "battle_tour"
	var n := clampi(int(run().level), 0, CTTour.LEVELS.size() - 1)
	CTTour.begin(n)
	(Engine.get_main_loop() as SceneTree).change_scene_to_file(CTTour.scene_of(n))


## TourDirector: level `i` was won (saved at once, so quitting from the
## results screen carries on from the next one).
static func won(i: int) -> void:
	var r := run()
	r.level = maxi(int(r.level), i + 1)
	write()


## (Nov 22, Rauel) Eliza and Shen's interlude after level `n` (1 to 7): two
## scenes, bv_interlude_<n>_01 and _02 (claude/story-done-bv-interludes-nov22.md).
## Story Mode only (not the Connecticut Tour); the same for every driver.
static func interlude_of(n: int) -> Array:
	var out: Array = []
	for k in ["01", "02"]:
		var id := "bv_interlude_%d_%s" % [n, k]
		if not (scene(id).get("lines", []) as Array).is_empty():
			out.append(id)
	return out


## The results screen's "STORY" button after a win: the interlude and the
## next level, or after Level 8 the epilogue.
static func carry_on() -> void:
	var n := int(run().level)
	if Edition.is_demo() and n >= demo_levels():
		queue = []
		_demo_end()
		return
	if n < CTTour.LEVELS.size():
		var between := interlude_of(n)
		if between.is_empty() and _vignette_items(n).is_empty():
			start_level()
			return
		queue = []
		for s in between:
			queue.append({"scene": s, "part": "interlude"})
		queue.append_array(_vignette_items(n))   # (Nov 24: after the interlude)
		queue.append(_level_card(n))
		then = "level"
		_show()
		return
	queue = []
	_queue_epilogue()
	_show()


## (Nov 24, Rauel) The group vignettes: one comic page before Levels 1, 3, 5
## and 7 (level index 0, 2, 4, 6), picked by the driver's group, the same
## groups as Racing's pre-cup vignettes (StoryRacing.PRECUP_SETS):
## bvg_<set>_<1..4>. Story Mode only; a retry after a loss doesn't play it
## (TourDirector restarts the level itself). claude/game-handoff-bv-group-vignettes-nov24.md
const VIGNETTE_LEVELS := [0, 2, 4, 6]


## The driver's vignette before level index `n`, "" if none (not a vignette
## level, or not in this build: the Demo has only _1 and _2 of four groups).
static func group_vignette(id: String, n: int) -> String:
	var k := VIGNETTE_LEVELS.find(n)
	var st := StoryRacing.precup_set(id)
	if k < 0 or st == "":
		return ""
	var v := "bvg_%s_%d" % [st, k + 1]
	if (scene(v).get("lines", []) as Array).is_empty() or not ResourceLoader.exists(STILLS % v):
		return ""
	return v


## The queue items for level `n`'s vignette (its own part, so B skips just it).
static func _vignette_items(n: int) -> Array:
	var v := group_vignette(driver, n)
	return [{"scene": v, "part": "vignette"}] if v != "" else []


## (Nov 9) The Demo's levels: its story stops after them.
static func demo_levels() -> int:
	return Edition.DEMO_LEVELS.battle.size()


static func _demo_end() -> void:
	queue.append({"card": "THREE LEVELS OPEN", "sub": "Merry Den Mall, Meshomasic Missile Site and Washington Park are open in Arenas and the Connecticut Tour. The other five levels, and the rest of the story, are in the full game."})
	then = "menu"
	_show()


static func _queue_epilogue() -> void:
	for s in ending_of(driver):
		queue.append({"scene": s})
	run().done = true
	write()
	queue.append({"card": "STORY COMPLETE", "sub": "%s won BattlesVille. Thanks for playing!" % _name(driver)})
	then = "credits"   # (Nov 28, Rauel: BattlesVille's credits, then the menu)


## Leaves the story for the BattlesVille menu.
## (Nov 9, Rauel) `to_main`: "Main menu" goes to the game's main menu, not
## the mode's.
static func quit(to_main := false, credits := false) -> void:
	active = false
	CTTour.stop()
	var mm = load("res://scripts/menu.gd")
	mm.set("_open_sub", "" if to_main else "battle")
	mm.set("back_to_sub", not to_main)
	if credits and ModeCredits.play_if_new("battle", driver):
		return
	(Engine.get_main_loop() as SceneTree).change_scene_to_file("res://scenes/menu.tscn")
