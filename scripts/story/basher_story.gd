class_name BasherStory
extends RefCounted
## (Nov 25, 2026) The Basher Park Story (the story session's script,
## claude/basher-story-script.md; handoff claude/game-handoff-basher-story-nov25.md):
## the opening (4 painted stills), then the nine parks in Career's order,
## each with 3D characters giving missions (BasherStoryPark), a comic page
## after each park from the high school on, and the ending page after the
## Estate. Its own mode next to Career, first on Basher Park's menu (Rauel Q2).
## Progress is per driver, like Career (Q3), saved after every mission (Q27):
## user://basher_story.json {driver: {"opening": bool, "parks": {park:
## {"done": [mission ids], "opt": bool, "finished": bool, "cameo": bool}}}}
## ("cameo", Nov 26, Rauel Q29: the park's cameo was heard; old saves read false).
## After a park's ending and page, the next park loads (Q25); the park list
## (scenes/basher_story.tscn) replays finished ones (Q26). The Demo plays up
## to the mall and page bpv_02, then "To be continued" (Q32).
## Lines: assets/story/basher_story.json (tools/story/basher_story_to_json.py),
## voices assets/sfx/voice/basher/ and story/.

const BasherCareer := preload("res://scripts/stunt/basher_career.gd")
const DATA := "res://assets/story/basher_story.json"
const STILLS := "res://assets/story/basher/%s.jpg"
const SAVE := "user://basher_story.json"
const LIST := "res://scenes/basher_story.tscn"
const OPENING := ["bp_opening_01", "bp_opening_02", "bp_opening_03", "bp_opening_04"]
## The parks in Career's order.
const ORDER := ["airport", "high_school", "mall", "meriden_skatepark", "east_haven", "daffodil", "cheshire_skatepark", "orange", "twain"]
const SCENES := {
	"airport": "res://scenes/basher/airport.tscn", "high_school": "res://scenes/basher/high_school.tscn",
	"mall": "res://scenes/basher/mall.tscn", "meriden_skatepark": "res://scenes/basher/meriden_skatepark.tscn",
	"east_haven": "res://scenes/basher/east_haven.tscn", "daffodil": "res://scenes/basher/daffodil.tscn",
	"cheshire_skatepark": "res://scenes/basher/cheshire_skatepark.tscn", "orange": "res://scenes/basher/orange.tscn",
	"twain": "res://scenes/basher/twain.tscn",
}
## The comic page after each park (the Estate's is the ending).
const PAGES := {"high_school": "bpv_01", "mall": "bpv_02", "meriden_skatepark": "bpv_03", "east_haven": "bpv_04",
	"daffodil": "bpv_05", "cheshire_skatepark": "bpv_06", "orange": "bpv_07", "twain": "bpv_08"}
## (Rauel Q13/Q14) Each page's lines by panel: the line (from 0) each panel
## after the first starts on (the handoff's table).
const PANEL_STARTS := {
	"bpv_01": [3, 8, 14], "bpv_02": [3, 7, 13], "bpv_03": [2, 7, 12], "bpv_04": [3, 5, 7],
	"bpv_05": [3, 6, 10], "bpv_06": [6, 10, 14], "bpv_07": [3, 7, 11], "bpv_08": [5, 9, 15],
}
## The opening line that shows the player's driver's name (Q15).
const NAME_CARD := ["bp_opening_04", 2]
const DEMO_PARKS := ["airport", "high_school", "mall"]

static var active := false
static var driver := ""
static var park_id := ""
## Playing a finished park again (from the list): its missions start over,
## and after its ending (and page) it's back to the list.
static var replay := false
## (A boss's competition) The mission whose competition run is loading or
## running ("" none), and the result to bring back to the park.
static var comp_mission := ""
static var comp_result := {}
static var queue: Array = []
static var then := ""
static var save_path := SAVE
static var _data := {}
static var _save := {}
static var _loaded := false


# ------------------------------------------------------------ data
static func moments() -> Dictionary:
	if _data.is_empty():
		var t := FileAccess.get_file_as_string(DATA)
		var d = JSON.parse_string(t) if t != "" else null
		_data = (d.get("moments", {}) if d is Dictionary else {})
	return _data


## A moment's lines: [speaker, mood, line, voice id ("basher/x_01")].
static func lines(moment: String) -> Array:
	return moments().get(moment, [])


static func scene(id: String) -> Dictionary:
	return {"lines": lines(id)}


static func still(id: String) -> Texture2D:
	var p := STILLS % id
	return load(p) if ResourceLoader.exists(p) else null


static func is_page(id: String) -> bool:
	return id.begins_with("bpv_")


## Built in the game so far (stage 1, Rauel Q1: the opening and parks 1-3).
static func built(park: String) -> bool:
	return BasherStoryPark.PARKS.has(park)


## A park's main missions ([] until it's built).
static func load_missions(park: String) -> Array:
	return (BasherStoryPark.PARKS.get(park, {}) as Dictionary).get("missions", [])


# ------------------------------------------------------------ save
static func _file() -> Dictionary:
	if not _loaded:
		_loaded = true
		var t := FileAccess.get_file_as_string(save_path)
		var d = JSON.parse_string(t) if t != "" else null
		_save = d if d is Dictionary else {}
	return _save


static func reload_save() -> void:
	_loaded = false
	_save = {}


static func write() -> void:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_file(), "\t"))


static func run(who := "") -> Dictionary:
	var id := who if who != "" else (driver if driver != "" else str(Roster.current().id))
	var s := _file()
	if not (s.get(id) is Dictionary):
		s[id] = {"opening": false, "parks": {}}
	var r: Dictionary = s[id]
	if not (r.get("parks") is Dictionary):
		r["parks"] = {}
	return r


static func park_rec(park: String, who := "") -> Dictionary:
	var p: Dictionary = run(who).parks
	if not (p.get(park) is Dictionary):
		p[park] = {"done": [], "opt": false, "finished": false}
	return p[park]


## (Nov 27) The whole story (the Estate) finished with any driver.
static func story_done_any() -> bool:
	for d in _file().values():
		if d is Dictionary and d.get("parks") is Dictionary:
			var est = (d.parks as Dictionary).get(ORDER[-1])
			if est is Dictionary and bool(est.get("finished", false)):
				return true
	return false


static func finished(park: String, who := "") -> bool:
	return bool(park_rec(park, who).get("finished", false))


## The park the story is up to (the first one not finished).
static func current_park(who := "") -> String:
	for p in ORDER:
		if not finished(p, who):
			return p
	return ""


## A park is open when the one before it is finished.
static func is_open(park: String, who := "") -> bool:
	var i := ORDER.find(park)
	return i == 0 or (i > 0 and finished(str(ORDER[i - 1]), who))


## (Nov 26) The park's chatter cameo: heard (Rauel Q4, Q29).
static func cameo_heard(park: String) -> bool:
	return bool(park_rec(park).get("cameo", false))


static func set_cameo(park: String) -> void:
	park_rec(park)["cameo"] = true
	write()


static func mission_done(park: String, mission: String) -> void:
	var r := park_rec(park)
	if mission == "opt":
		r["opt"] = true
	elif not mission in (r.done as Array):
		(r.done as Array).append(mission)
	write()


# ------------------------------------------------------------ flow
## From driver select: the opening the first time, else the park list.
static func begin(id: String) -> void:
	active = true
	driver = id
	StoryRacing.active = false
	StoryBattle.active = false
	SocStory.active = false
	if not bool(run().get("opening", false)):
		queue = []
		for s in OPENING:
			queue.append({"scene": s})
		then = "after_opening"
		_show()
		return
	(Engine.get_main_loop() as SceneTree).change_scene_to_file(LIST)


static func _show() -> void:
	(Engine.get_main_loop() as SceneTree).change_scene_to_file("res://scenes/story.tscn")


## StoryPlayer is done with the queue.
static func next(_pick := "") -> void:
	var step := then
	then = ""
	if step == "after_opening":
		run()["opening"] = true
		write()
		play_park(current_park() if current_park() != "" else "airport")
	elif step.begins_with("park:"):
		play_park(step.trim_prefix("park:"))
	elif step == "list":
		(Engine.get_main_loop() as SceneTree).change_scene_to_file(LIST)
	elif step == "credits":
		if not ModeCredits.play_if_new("basher", driver, LIST):
			(Engine.get_main_loop() as SceneTree).change_scene_to_file(LIST)
	else:
		quit()


## Loads park `id` with its story (Free Play's scene, BasherStoryPark on top).
static func play_park(id: String) -> void:
	active = true
	park_id = id
	comp_mission = ""
	comp_result = {}
	replay = finished(id)
	if replay:
		park_rec(id)["done"] = []
		park_rec(id)["cameo"] = false   # (Rauel Q27: the cameo talks again)
		write()
	RaceSetup.mode = "basher"
	BasherCareer.stop()
	(Engine.get_main_loop() as SceneTree).change_scene_to_file(str(SCENES[id]))


## (Rauel Q18) A boss mission's judged competition: the park again as a
## competition run, the boss on its board.
static func start_comp(park: String, mission: String) -> void:
	comp_mission = mission
	comp_result = {}
	active = true
	park_id = park
	BasherCareer.begin(park, BasherCareer.COMPETITION)
	(Engine.get_main_loop() as SceneTree).change_scene_to_file(str(SCENES[park]))


## StuntManager's competition results in the Story: won = Gold and above the
## boss. The boss joins (BasherCareer.unlock_boss); returns its line.
static func comp_done(park: String, score: int, medal: String) -> String:
	var won := medal == "gold" and score > BasherCareer.boss_score(park)
	comp_result = {"mission": comp_mission, "won": won}
	return BasherCareer.unlock_boss(park) if won else ""


## Back to the park from the results: the boss's lines, then on.
static func back_to_park() -> void:
	comp_mission = ""
	BasherCareer.stop()
	(Engine.get_main_loop() as SceneTree).change_scene_to_file(str(SCENES[park_id]))


## Is the story running in this park? (StuntManager asks.)
static func here(level_id: String) -> bool:
	return active and park_id == level_id and built(level_id)


## StuntManager's _ready: the park's story on top.
static func attach(sm: Node, level_id: String) -> void:
	if not here(level_id):
		return
	var p := BasherStoryPark.new()
	p.name = "BasherStoryPark"
	p.sm = sm
	p.park = level_id
	sm.add_child(p)


## The park's ending has played: its page, then the next park (the Demo:
## after the mall's page, "To be continued").
static func finish_park(id: String) -> void:
	var r := park_rec(id)
	r["finished"] = true
	write()
	queue = []
	if PAGES.has(id):
		queue.append({"scene": str(PAGES[id])})
	var i := ORDER.find(id)
	var nxt := str(ORDER[i + 1]) if i + 1 < ORDER.size() else ""
	if replay:
		then = "list"
	elif Edition.is_demo() and not nxt in DEMO_PARKS:
		queue.append({"card": "TO BE CONTINUED", "sub": "The rest of the Basher Park Story is in the full game."})
		then = "menu"
	elif nxt == "":
		queue.append({"card": "STORY COMPLETE", "sub": "The Basher Park Story is done. Every park stays open to replay."})
		then = "credits"   # (Nov 28, Rauel: Basher Park's credits, then the list)
	elif not built(nxt):
		# (Nov 30, Rauel Q13) A promise: behind CTTour.PROMISES (all 9 parks
		# are built today, so it never shows anyway).
		if CTTour.PROMISES:
			queue.append({"card": "TO BE CONTINUED", "sub": "%s is coming in the next update." % name_of(nxt)})
		then = "list"
	else:
		then = "park:" + nxt
	if queue.is_empty():
		next()
		return
	_show()


static func name_of(id: String) -> String:
	for p in BasherCareer.PARKS:
		if str(p.id) == id:
			return str(p.name)
	return id


## Leaves the story (pause menu, list's Back).
static func quit() -> void:
	active = false
	comp_mission = ""
	comp_result = {}
	park_id = ""
	(Engine.get_main_loop() as SceneTree).change_scene_to_file("res://scenes/menu.tscn")
