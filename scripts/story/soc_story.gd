class_name SocStory
extends RefCounted
## Wheel-Ball's Story Mode (Nov 1, 2026): Lucius & Jozi's story with you
## along for the ride (Rauel's story; the script's Wheel-Ball part in
## `claude/orc-story-script.md`; the art studio's 18 stills).
##   1. wb_open (each new story run),
##   2. twelve 3 v 3 matches in three rounds, Sectionals, Regionals and
##      Nationals (Rauel's doc: easier, medium, harder), one per arena:
##      the scenes before the match, a card (KICK OFF or CHANGE TEAMMATES),
##      the match, and after a win the match's after-scenes,
##   3. wb_ending, then STORY COMPLETE.
## Teams (Rauel, Nov 1): three a side. You drive your driver; you pick the
## other two (TeamPick, scenes/story_team.tscn) and can change them before
## any match. The story's teams are its own people (the HR Express, the
## softball dads...), in garage cars until they have their own (Claude's
## picks: TEAMS). Olivia brings two mini-mes of her car; in the final Lucius
## & Jozi borrow two drivers you didn't pick.
## Unlocks: beat Olivia at Middletown (Sectionals final): Olivia; win the
## final at East Haven: Lucius & Jozi. Lose a match and play it again.
## Saved per driver (user://story_wheelball.json): CONTINUE or NEW STORY,
## "MATCHES 5/12" on driver select. The Demo (Nov 9, Rauel): the first three
## matches, which open their arenas in Matches (Edition.demo_level_open).

const DATA := "res://assets/story/wheelball_story.json"
const STILLS := "res://assets/story/wheelball/%s.jpg"
const SAVE := "user://story_wheelball.json"
const ROUNDS := ["SECTIONALS", "REGIONALS", "NATIONALS"]

## The twelve matches, in order. arena: the Wheel-Ball arena (its scene);
## before / after: scene ids; team: their name; orange: their players
## ([name, garage car]; a driver id instead plays that driver); skill: the
## AI's level (Rookie 0.35, Pro 0.6, All-Star 0.9).
const MATCHES := [
	{"round": 0, "arena": "VIM Stadium", "scene": "res://scenes/soccar/trinity.tscn", "before": ["wb_vim_stadium"], "after": [],
		"team": "THE HR EXPRESS", "orange": [["PATRICIA", "tyrone_car"], ["KAREN", "vincenzo_car"], ["QUABANKA", "casandra_car"]], "skill": 0.3},
	{"round": 0, "arena": "Butternut Hollow Park", "scene": "res://scenes/soccar/butternut_hollow_park.tscn", "before": ["wb_butternut"], "after": [],
		"team": "THE SOFTBALL DADS", "orange": [["GLENNJAMIN", "noah_car"], ["PAUL", "anthony_car"], ["DENNIS", "snakes_car"]], "skill": 0.35},
	{"round": 0, "arena": "Sparkins Field", "scene": "res://scenes/soccar/spartans_field.tscn", "before": ["wb_spartans"], "after": [],
		"team": "THE ORANGESIDE SPARKS", "orange": [["ESTEBAN", "chase_car"], ["ZACK", "samantha_car"], ["SEAN", "thenny_car"]], "skill": 0.4},
	{"round": 0, "arena": "Middletown Industrial", "scene": "res://scenes/soccar/middletown_industrial.tscn", "before": ["wb_middletown"], "after": [],
		"team": "OLIVIA AND HER MINI-MES", "orange": [["olivia", ""], ["MINI-ME", "olivia_car"], ["MINI-ME", "olivia_car"]], "skill": 0.45, "unlock": "olivia"},
	{"round": 1, "arena": "Cresponia Coliseum", "scene": "res://scenes/soccar/cresponia_coliseum.tscn", "before": ["wb_cresponia"], "after": [],
		"team": "THE CRESPOVILLE CRESPOS", "orange": [["RAVEL", "amelia_car"], ["BLOBERT", "tyrone_car"], ["TOMEE", "vincenzo_car"]], "skill": 0.5},
	{"round": 1, "arena": "Neo Canada", "scene": "res://scenes/soccar/neo_canada.tscn", "before": ["wb_neo_canada"], "after": ["wb_neo_canada_after"],
		"team": "NEO-CANADA", "orange": [["LIAM", "vice_dean_car"], ["LEO", "samantha_car"], ["THEODORE", "noah_car"]], "skill": 0.55},
	{"round": 1, "arena": "Meriden Transfer Station", "scene": "res://scenes/soccar/meriden_transfer_station.tscn", "before": ["wb_transfer_station"], "after": ["wb_transfer_photo"],
		"team": "THE JOHNSONS", "orange": [["LEROY", "wilson_car"], ["CLETUS", "snakes_car"], ["MAGRAGOOR", "anthony_car"]], "skill": 0.6},
	{"round": 1, "arena": "Mythic Bay Aquarium", "scene": "res://scenes/soccar/mystic_aquarium.tscn", "before": ["wb_aquarium"], "after": [],
		"team": "THE WOLF FAMILY", "orange": [["JILL", "olivia_car"], ["MIKE", "tabitha_car"], ["MR. SCRUMBLES", "amelia_car"]], "skill": 0.65},
	{"round": 2, "arena": "VanDrek Observatory", "scene": "res://scenes/soccar/vandrek_observatory.tscn", "before": ["wb_observatory", "wb_observatory_02"], "after": ["wb_observatory_after"],
		"team": "THE PAHVAHL SQUAD", "orange": [["KRESHRA", "thenny_car"], ["PINQIN", "chase_car"], ["NUHKS", "casandra_car"]], "skill": 0.7},
	{"round": 2, "arena": "Wallingford Farm", "scene": "res://scenes/soccar/wallingford_farm.tscn", "before": ["wb_farm"], "after": [],
		"team": "WINONA'S TEAM", "orange": [["BUNNY HUNCHES", "amelia_car"], ["WATT-SON", "vice_dean_car"], ["THE APPLE PIE", "tabitha_car"]], "skill": 0.75},
	{"round": 2, "arena": "Secret Temple", "scene": "res://scenes/soccar/secret_temple.tscn", "before": ["wb_temple"], "after": ["wb_temple_after"],
		"team": "THE SHADOWS", "orange": [["SHADOW HAND", "snakes_car"], ["SHADOW VOICE", "casandra_car"], ["SHADOW THOUGHT", "saint_germain_car"]], "skill": 0.8},
	{"round": 2, "arena": "East Haven Beaches", "scene": "res://scenes/soccar/east_haven_beaches.tscn", "before": ["wb_east_haven"], "after": [],
		"team": "LUCIUS & JOZI", "orange": [["lucius_jozi", ""], ["*", ""], ["*", ""]], "skill": 0.9, "unlock": "lucius_jozi"},
]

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


## A scene's picture (an "after" scene reuses its match's still).
static func still(id: String) -> Texture2D:
	# (Nov 4) A won / lost scene's own picture when it's painted, else the
	# match's picture it reuses.
	for t in [id, str(scene(id).get("still", id))]:
		var p := STILLS % str(t)
		if ResourceLoader.exists(p):
			return load(p)
	return null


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
		runs[k] = {"open_seen": false, "match": 0, "done": false, "mates": []}
	return runs[k]


## (Nov 9) The most matches any driver has won in a story run (kept when a
## run starts again): the Demo's arenas open with it (Edition).
static func matches_won() -> int:
	var n := int(save_data().get("best", 0))
	for r in (save_data().runs as Dictionary).values():
		if r is Dictionary:
			n = maxi(n, int(r.get("match", 0)))
	return n


## (Nov 9, Rauel's Demo update) The Demo's story: the first three matches
## (their arenas then open in Matches); the rest is in the full game.
static func demo_matches() -> int:
	return Edition.DEMO_LEVELS.soccar.size()


## How far `id` got, for driver select: "", "MATCHES 5/12" or "STORY DONE".
static func progress_text(id: String) -> String:
	var runs: Dictionary = save_data().runs
	if not runs.has(id):
		return ""
	var r: Dictionary = runs[id]
	if bool(r.get("done", false)):
		return "STORY DONE"
	var n := int(r.get("match", 0))
	return "MATCHES %d/%d" % [n, MATCHES.size()] if n > 0 else ""


## For tests: start from nothing.
static func reset() -> void:
	_save = {"runs": {}}


## Your two team-mates (picked, or two others to start with).
static func mates() -> Array:
	var r := run()
	var out: Array = []
	for id in r.get("mates", []):
		if Roster.is_available(str(id)) and str(id) != driver and not out.has(str(id)):
			out.append(str(id))
	for d in Roster.DRIVERS:
		if out.size() >= 2:
			break
		if str(d.id) != driver and not out.has(str(d.id)):
			out.append(str(d.id))
	return out


static func set_mates(ids: Array) -> void:
	run().mates = ids.duplicate()
	write()


# ------------------------------------------------------------ the run
## Driver select picked `id`: with a story under way, ask whether to carry
## on or start again; else start.
static func begin(id: String) -> void:
	active = true
	StoryRacing.active = false
	StoryBattle.active = false
	driver = id
	var r := run()
	var n := int(r.match)
	if n > 0 and not bool(r.done):
		var where := "the ending" if n >= MATCHES.size() else "%s, match %d: %s" % [ROUNDS[int(MATCHES[n].round)].capitalize(), n % 4 + 1, str(MATCHES[n].arena)]
		queue = [{"card": "%s'S STORY" % _name(id).to_upper(), "sub": "Matches won so far: %d of %d. Carry on from %s, or start again from Sectionals?" % [n, MATCHES.size(), where],
			"choices": [["CONTINUE", "continue"], ["NEW STORY", "new"]]}]
		_show()
		return
	_start_run(bool(r.done) or n == 0)


static func _start_run(fresh: bool) -> void:
	var r := run()
	if fresh:
		r.match = 0
		r.done = false
		r.open_seen = false
	queue = []
	# (Nov 2, Rauel) The opening plays every time until this driver has won
	# the first match (still skippable).
	if int(r.get("match", 0)) == 0:
		queue.append({"scene": "wb_open"})
		r.open_seen = true
	write()
	if Edition.is_demo() and int(r.match) >= demo_matches():
		_demo_end()
		return
	_queue_match(int(r.match))
	_show()


## The scenes before match `n` (and its round's card), then the match card.
static func _queue_match(n: int) -> void:
	if n >= MATCHES.size():
		_queue_ending()
		return
	var m: Dictionary = MATCHES[n]
	if n % 4 == 0:
		queue.append({"card": ROUNDS[int(m.round)], "sub": ["Four matches. The easy ones. Probably.", "Four matches against the best of Connecticut, and further.", "Four matches. The last one is for the title."][int(m.round)]})
	for s in m.before:
		queue.append({"scene": s})
	queue.append(match_card(n))
	then = "match"


static func match_card(n: int) -> Dictionary:
	var m: Dictionary = MATCHES[n]
	var names := []
	for id in mates():
		names.append(_name(id))
	return {"card": "VS %s" % str(m.team), "sub": "%s  ·  MATCH %d OF 4  ·  %s\nYour team: you, %s and %s." % [ROUNDS[int(m.round)], n % 4 + 1, str(m.arena), names[0], names[1]],
		"choices": [["KICK OFF", "match"], ["CHANGE TEAMMATES", "team"]]}


static func _queue_ending() -> void:
	queue.append({"scene": "wb_ending"})
	run().done = true
	write()
	queue.append({"card": "STORY COMPLETE", "sub": "Wheel-Ball is a national sport. Thanks for playing!"})
	then = "credits"   # (Nov 28, Rauel: WheelBall's credits, then the menu)


## "MR. SCRUMBLES" -> "Mr. Scrumbles", "WATT-SON" -> "Watt-son".
static func _title_case(t: String) -> String:
	var words := []
	for w in t.split(" "):
		words.append(w.substr(0, 1).to_upper() + w.substr(1).to_lower())
	return " ".join(words)


static func _is_driver(id: String) -> bool:
	for d in Roster.ALL:
		if str(d.id) == id:
			return true
	return false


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
		"match":
			start_match()
		"team":
			(Engine.get_main_loop() as SceneTree).change_scene_to_file("res://scenes/story_team.tscn")
		"credits":
			quit(false, true)
		_:
			quit()


## The team picker is done (`ids` its two picks, [] if backed out): the
## match card again.
static func team_picked(ids: Array) -> void:
	if ids.size() == 2:
		set_mates(ids)
	queue = [match_card(clampi(int(run().match), 0, MATCHES.size() - 1))]
	then = "match"
	_show()


## The teams for match `n`: {"blue": [your two], "orange": [three]}.
## (Nov 5, Rauel) When the other team scores in the story, all three of
## them celebrate in one picture, if it's in: assets/ui/soccar/goal/teams/
## <the team's name, lower case, words joined by _>.png (e.g.
## the_hr_express.png). Until then the scorer's own picture, as before.
static func team_art(n: int) -> String:
	var name := str(MATCHES[clampi(n, 0, MATCHES.size() - 1)].team).to_lower()
	var slug := ""
	for ch in name:
		slug += ch if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") else "_"
	while slug.contains("__"):
		slug = slug.replace("__", "_")
	return "res://assets/ui/soccar/goal/teams/%s.png" % slug.strip_edges().trim_prefix("_").trim_suffix("_")


## The match being played (its index in MATCHES).
static func current() -> int:
	return clampi(int(run().match), 0, MATCHES.size() - 1)


static func lineup_for(n: int) -> Dictionary:
	var m: Dictionary = MATCHES[n]
	var blue: Array = []
	for id in mates():
		blue.append(Roster.driver(id))
	var taken: Array = [driver] + mates()
	var spare: Array = []
	for d in Roster.DRIVERS:
		if not taken.has(str(d.id)) and str(d.id) != "lucius_jozi":
			spare.append(d)
	var orange: Array = []
	for o: Array in m.orange:
		var who := str(o[0])
		if who == "*":
			# (The final: a driver you didn't pick.)
			orange.append(spare.pop_front() if not spare.is_empty() else Roster.driver("chase"))
		elif _is_driver(who):
			orange.append((Roster.driver(who) as Dictionary).duplicate())
		else:
			var base: Dictionary = Roster.driver("noah")
			orange.append({"id": "", "first": _title_case(who), "last": "", "car": str(o[1]),
				"control": base.control, "drift": base.drift, "boost": base.boost, "speed": base.speed})
	return {"blue": blue, "orange": orange}


static func start_match() -> void:
	var n := clampi(int(run().match), 0, MATCHES.size() - 1)
	var m: Dictionary = MATCHES[n]
	RaceSetup.mode = "soccar"
	SocManager.practice = false
	SocManager.team_size = 3
	SocManager.skill = float(m.skill)
	SocManager.lineup = lineup_for(n)
	(Engine.get_main_loop() as SceneTree).change_scene_to_file(str(m.scene))


## SocManager: the match is over. A win is saved (and unlocks) at once.
static func after_match(won: bool) -> void:
	# (The teams stay set, for Retry.)
	if not won:
		return
	var r := run()
	var n := clampi(int(r.match), 0, MATCHES.size() - 1)
	var m: Dictionary = MATCHES[n]
	r.match = n + 1
	save_data()["best"] = maxi(int(save_data().get("best", 0)), n + 1)
	var who := str(m.get("unlock", ""))
	r["unlocked"] = ""
	if who != "":
		r["unlocked"] = who if not Roster.is_available(who) else ""
		Roster.unlock(who)
	write()


## The results' STORY button: the match's after-scenes (and any unlock),
## then the next match.
static func carry_on() -> void:
	SocManager.lineup = {}
	var r := run()
	var n := int(r.match) - 1
	queue = []
	if n >= 0 and n < MATCHES.size():
		queue += match_after(n, "won")
		for s in MATCHES[n].after:
			queue.append({"scene": s})
		var who := str(r.get("unlocked", ""))
		if who != "":
			queue.append({"card": "%s UNLOCKED" % _name(who).to_upper(), "sub": "%s is now playable in every mode." % _name(who)})
		if Edition.is_demo() and n + 1 < demo_matches():
			var arena := str(MATCHES[n + 1].arena)
			queue.append({"card": "ARENA OPEN: %s" % arena.to_upper(), "sub": "%s is open in Wheel-Ball Matches too." % arena})
	if Edition.is_demo() and int(r.match) >= demo_matches():
		_demo_end()
		return
	_queue_match(int(r.match))
	_show()


## (Nov 9) The Demo's story ends after its third match.
static func _demo_end() -> void:
	queue.append({"card": "THREE ARENAS OPEN", "sub": "VIM Stadium, Butternut Hollow Park and Spartan's Field are open in Wheel-Ball Matches. The rest of the story, and the other nine arenas, are in the full game."})
	then = "menu"
	_show()


## (Nov 3, Rauel) The scene after winning or losing match `n` (`how`: "won"
## or "lost"): "<the match's last before-scene>_<how>", written in the
## story script as "### wb_vim_stadium (lost): ..." on that scene's picture.
## Empty until it's written.
static func match_after(n: int, how: String) -> Array:
	var id := "%s_%s" % [str((MATCHES[n].before as Array)[-1]), how]
	return [{"scene": id}] if not (scene(id).get("lines", []) as Array).is_empty() else []


## The results' STORY button after a loss: the other team's scene (another
## chance), then the match card again.
static func after_loss() -> void:
	SocManager.lineup = {}
	var n := clampi(int(run().match), 0, MATCHES.size() - 1)
	queue = match_after(n, "lost") + [match_card(n)]
	then = "match"
	_show()


## Leaves the story for the Wheel-Ball menu.
## (Nov 9, Rauel) `to_main`: "Main menu" goes to the game's main menu, not
## the mode's.
static func quit(to_main := false, credits := false) -> void:
	active = false
	SocManager.lineup = {}
	var mm = load("res://scripts/menu.gd")
	mm.set("_open_sub", "" if to_main else "soccar")
	mm.set("back_to_sub", not to_main)
	if credits and ModeCredits.play_if_new("soccar", driver):
		return
	(Engine.get_main_loop() as SceneTree).change_scene_to_file("res://scenes/menu.tscn")
