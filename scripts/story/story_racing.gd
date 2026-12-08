class_name StoryRacing
extends RefCounted
## Racing's Story Mode (Oct 31, 2026; Rauel's story, the story session's
## script `claude/orc-story-script.md`, the art studio's 73 stills).
##
## A run, with the driver you pick:
##   1. the opening and 2. your driver's intro (every time you pick them
##      until they've beaten the Initiate Cup, Nov 2; skippable),
##   3. five cups, the Grand Prix's five (GrandPrix.CUPS), in order. A top-3
##      finish (Rauel, Oct 31) opens the cup's boss: their scenes, then a one
##      on one race at the cup's last track (their venue). Win it and the boss
##      is unlocked in every mode (Roster.unlock); lose and race them again.
##   4. after the fifth boss, your driver's ending.
## Progress is saved per driver (user://story_racing.json): pick the same
## driver again and choose CONTINUE (from the cup, or the boss race, you
## reached) or NEW STORY (Oct 31, Rauel). Driver select shows each driver's
## progress on their card (progress_text).
## The Demo (Oct 31, Rauel): the opening, the intro, the Initiate Cup and
## Samantha; beating her unlocks her in the Demo (Edition.DEMO_UNLOCKS).
## (Nov 9, Rauel) Then the Aspirant Cup, once all eight of the Demo's drivers
## are unlocked (a card says who's left and how until then); its boss race
## (Olivia) and the rest are in the full game.
## (Nov 19, Rauel) The secret race against St. Germain: once Racing's,
## BattlesVille's and Wheel-Ball's stories are finished (with any driver) and
## Basher Park's Career is done (gold at the Sam L. Clemens Estate), picking
## any driver (not St. Germain himself) shows the card "TIME TO FACE THE
## COUNT" first. His two scenes, then a one on one boss race at Wadsworth
## Museum, the Elite Cup's last track, to his song "The Seat of Earth"; he's
## quicker than Snakes. Win: he's playable in every mode (and his song in the
## Music Lounge); lose: race again. The card stays. Fully secret until then;
## never in the Demo.
## (Nov 23, Rauel) The Penultimate Challenge: his race has its own button in
## Racing's menu (after Story Mode; hidden until it opens, always there in
## the developer build, never in the Demo) instead of the card at the start
## of Racing Story Mode. Driver screen (anyone but him), his two scenes
## every time, the card "THE PENULTIMATE CHALLENGE", then the race, always
## FREAKIN HARD (your saved difficulty untouched). Win: r_boss_stgermain_02_won
## if it exists, the BEATEN card, back to Racing's menu; lose:
## r_boss_stgermain_02_lost if it exists, RACE AGAIN or RACING MENU. A save
## that opens it sees a one-time card on the main menu (news_check).
##
## (Nov 27, Rauel) After a driver's story ending, until St. Germain is
## beaten: "READY FOR A TRUE CHALLENGE?" YES: his two scenes and his race; NO:
## the chance is gone (finishing the story again, with that driver or another,
## asks again). Until BattlesVille's, Basher Park's and Wheel-Ball's stories
## are done (any driver) he can't be beaten: much faster, teleporting in front
## of you in a gold flash if you catch him; after that, hard as before. Lose
## the story's challenge: his "Still watching" scene, no rematch. His button
## opens once Racing's story is done with every driver but him.
##
## The scenes play in StoryPlayer (scenes/story.tscn): StoryRacing.queue holds
## what to show, then StoryPlayer calls StoryRacing.next() for what comes after.

const DATA := "res://assets/story/racing_story.json"
const STILLS := "res://assets/story/racing/%s.jpg"
const SAVE := "user://story_racing.json"
## Cup to pass: a trophy (Rauel, Oct 31: top 3) opens the boss race.
const PASS_RANK := 3

const OPENING := ["r_opening_01", "r_opening_02", "r_opening_03", "r_opening_04", "r_opening_05", "r_opening_06"]
const INTROS := {
	"chase": ["r_chase_01", "r_chase_02", "r_shop_01"],
	"amelia": ["r_amelia_01", "r_amelia_02", "r_shop_01"],
	"vincenzo": ["r_vincenzo_01"],
	"noah": ["r_noah_01"],
	"tyrone": ["r_tyrone_01"],
	"anthony": ["r_anthony_01"],
	"tabitha": ["r_tabitha_01", "r_tabitha_02", "r_tabitha_03"],
	# (Oct 31) The six newer drivers' intros.
	"shen": ["r_shen_01"],
	"eliza": ["r_eliza_01"],
	"thenny": ["r_thenny_01"],
	"vice_dean": ["r_vice_dean_01"],
	"lucius_jozi": ["r_lucius_jozi_01"],
	"saint_germain": ["r_stgermain_01"],
	# (Nov 8, Rauel's stories) Winona's new three, and Grey's and Mr. E's.
	"winona": ["r_winona_01", "r_winona_02", "r_winona_03"],
	"grey": ["r_grey_01", "r_grey_02", "r_grey_03"],
	"mr_e": ["r_mr_e_01", "r_mr_e_02"],
	# (Nov 2, Rauel) The five cup bosses have no intro of their own: their
	# boss scenes play as their intro when you pick them.
	"samantha": ["r_boss_samantha_01", "r_boss_samantha_02"],
	"olivia": ["r_boss_olivia_01", "r_boss_olivia_02"],
	"casandra": ["r_boss_casandra_01", "r_boss_casandra_02"],
	"wilson": ["r_boss_wilson_01", "r_boss_wilson_02"],
	"snakes": ["r_boss_snakes_01", "r_boss_snakes_02"],
}
## (Nov 22, Rauel) The five cup bosses' own openings, 3 scenes each
## (claude/story-done-racing-openings-nov22.md). Until all three of a boss's
## pictures are in, their boss scenes (INTROS above) still stand in.
const OWN_INTROS := {
	"samantha": ["r_samantha_01", "r_samantha_02", "r_samantha_03"],
	"olivia": ["r_olivia_01", "r_olivia_02", "r_olivia_03"],
	"casandra": ["r_casandra_01", "r_casandra_02", "r_casandra_03"],
	"wilson": ["r_wilson_01", "r_wilson_02", "r_wilson_03"],
	"snakes": ["r_snakes_01", "r_snakes_02", "r_snakes_03"],
}


## A driver's intro: their own scenes (the cup bosses' openings once their
## pictures are in), else INTROS.
static func intro_of(id: String) -> Array:
	var own: Array = OWN_INTROS.get(id, [])
	if not own.is_empty() and own.all(func(s): return ResourceLoader.exists(STILLS % str(s))):
		return own
	return INTROS.get(id, [])


## One boss per cup (Rauel, Oct 28), raced at the cup's last track.
const BOSSES := [
	{"id": "samantha", "scenes": ["r_boss_samantha_01", "r_boss_samantha_02"]},
	{"id": "olivia", "scenes": ["r_boss_olivia_01", "r_boss_olivia_02"]},
	{"id": "casandra", "scenes": ["r_boss_casandra_01", "r_boss_casandra_02"]},
	{"id": "wilson", "scenes": ["r_boss_wilson_01", "r_boss_wilson_02"]},
	{"id": "snakes", "scenes": ["r_boss_snakes_01", "r_boss_snakes_02"]},
]
## Endings (Chase and Amelia share one).
const ENDINGS := {
	"chase": "chase_amelia", "amelia": "chase_amelia", "saint_germain": "stgermain",
}
## Who's speaking: the driver whose face goes with the text box ("" = a name only).
const SPEAKERS := {
	"AMELIA": "amelia", "ANTHONY": "anthony", "CASANDRA": "casandra", "CHASE": "chase",
	"ELIZA": "eliza", "JOZI": "lucius_jozi", "LUCIUS": "lucius_jozi", "NOAH": "noah",
	"OLIVIA": "olivia", "SAMANTHA": "samantha", "SHEN": "shen", "SNAKES": "snakes",
	"ST. GERMAIN": "saint_germain", "T-HENNY": "thenny", "TABITHA": "tabitha", "TYRONE": "tyrone",
	"VICE DEAN": "vice_dean", "VINCENZO": "vincenzo", "WILSON": "wilson",
	"WINONA": "winona",   # (Nov 3: a driver now, with her reaction art)
	"MR. E": "mr_e", "GREY": "grey",   # (Nov 5: drivers now)
	# (BattlesVille) Shen's dark side: Shen's face, tinted as in the tour.
	"LORD SHEN": "shen",
}
## Shown under a non-driver's name.
const ROLES := {
	"GREY": "Grey Elwin", "WINONA": "Winona White", "ERICA": "Erica Summers", "JEFF": "Jeff",
	"MR. E": "Mr. E", "ERNESTO": "Ernesto Viento",
	# (Nov 8) Mr. E's robot (his face: StoryPlayer.STORY_FACES) and a TV voice.
	"ROB-E": "Rob-E", "REPORTER": "Reporter",
	# (Nov 24) The pre-cup vignettes' old man (Wilson in disguise: his own
	# face and name never show for him; StoryPlayer.STORY_FACES).
	"OLD MAN": "Old Man",
}

static var active := false
static var driver := ""
static var boss_race := false
## (Nov 19) The boss race is St. Germain's secret race.
static var secret_race := false
## (Nov 27, Rauel) St. Germain's race came from a driver's story ending (YES
## to "Ready for a true challenge?"): lose it and there's no rematch.
static var true_challenge := false
## (Nov 27, Rauel) Until BattlesVille's, Basher Park's and Wheel-Ball's
## stories are done (any driver), he can't be beaten: much faster, and he
## teleports in front of you if you catch him (RaceManager).
static var secret_impossible := false
const SECRET_BOSS := "saint_germain"
const SECRET_SCENES := ["r_boss_stgermain_01", "r_boss_stgermain_02"]
const SECRET_TRACK := "wadsworth_museum"
const SECRET_CUP := 4   # (the Elite Cup: its last track is Wadsworth Museum)
## How much quicker than the cup's own boss pace he is (Snakes: 1.0).
const SECRET_PACE := 1.05
## What StoryPlayer shows next: [{"scene": id} or {"card": title, "sub": text,
## "choices": [[label, token], ...]}]. After the last one, StoryPlayer calls
## next() with the token picked (or "" ).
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
	# (Nov 4) Its own picture first: a won / lost scene's new one is painted
	# as "r_boss_<id>_won" (without the "_02" of the scene it follows); else
	# (Nov 3) the still a won / lost / after scene names, the one it reuses.
	var tries := [id]
	for how in ["_won", "_lost"]:
		if id.ends_with(how):
			var base := id.trim_suffix(how)
			tries.append(base.left(base.rfind("_")) + how)
	tries.append(str(scene(id).get("still", id)))
	for t in tries:
		var p := STILLS % str(t)
		if ResourceLoader.exists(p):
			return load(p)
	return null


## (Nov 3, Rauel) The scene after winning or losing boss race `c` (`how`:
## "won" or "lost"): "<the boss's last scene>_<how>", written in the story
## script as "### r_boss_<id>_02 (won): ..." on that scene's picture. Empty
## until it's written (then nothing plays there).
static func boss_after(c: int, how: String) -> Array:
	var id := "%s_%s" % [str((BOSSES[c].scenes as Array)[-1]), how]
	return [{"scene": id}] if not (scene(id).get("lines", []) as Array).is_empty() else []


static func ending_of(id: String) -> Array:
	var key := str(ENDINGS.get(id, id))
	var out: Array = []
	for k in range(1, 5):
		var s := "r_end_%s_%02d" % [key, k]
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
		runs[k] = {"intro_seen": false, "cup": 0, "stage": "cup", "done": false}
	if not runs[k].has("stage"):
		runs[k]["stage"] = "cup"
	return runs[k]


## How far `id` got, for driver select: "" (not started), "CUPS 2/5",
## "BOSS: OLIVIA" (the cup's won, the boss race is next) or "STORY DONE".
static func progress_text(id: String) -> String:
	var runs: Dictionary = save_data().runs
	if not runs.has(id):
		return ""
	var r: Dictionary = runs[id]
	if bool(r.get("done", false)):
		return "STORY DONE"
	var c := int(r.get("cup", 0))
	if str(r.get("stage", "cup")) == "boss" and c < BOSSES.size():
		return "BOSS: %s" % _name(str(BOSSES[c].id)).to_upper()
	var g = r.get("gp", {})
	if g is Dictionary and not g.is_empty() and int(g.get("cup", -1)) == c and int(g.get("race", 0)) in range(1, 5):
		return "CUP %d · RACE %d" % [c + 1, int(g.race) + 1]
	return "CUPS %d/5" % c if c > 0 else ""


## For tests: start from nothing.
static func reset(path := SAVE) -> void:
	_save = {"runs": {}}
	if path != SAVE:
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f:
			f.store_string("{}")


# ------------------------------------------------------------ the run
## Driver select picked `id` (and their car): with a story under way, ask
## whether to carry on or start again; else start.
static func begin(id: String) -> void:
	active = true
	StoryBattle.active = false
	SocStory.active = false
	boss_race = false
	secret_race = false
	driver = id
	# (Nov 23, Rauel Q14, Q32) No St. Germain card here any more: his race
	# is the Penultimate Challenge, in Racing's menu.
	_begin_story()


## (Nov 23, Rauel) The Penultimate Challenge's button, after the driver
## screen: his two scenes, the card, then his race.
static func begin_challenge(id: String) -> void:
	active = true
	StoryBattle.active = false
	SocStory.active = false
	boss_race = false
	secret_race = false
	driver = id
	_queue_secret()
	_show()


## The button shows once his race is open; the developer build always has
## it; never the Demo (Q18).
static func challenge_open() -> bool:
	if Edition.is_demo():
		return false
	return Edition.is_dev() or secret_open()


## (Q22-Q30) Once per save, on reaching the main menu after his race opens
## (old saves that already had it open too): a card saying where it is.
## True if it's showing (the menu stops building).
static func news_check() -> bool:
	if not secret_open() or bool(save_data().get("challenge_told", false)):
		return false
	save_data()["challenge_told"] = true
	write()
	active = true
	driver = ""
	queue = [{"card": "THE PENULTIMATE CHALLENGE", "sub": "A mysterious man waits in the Racing menu. Only someone proven in every kind of RC driving may face him."}]
	then = "menu"
	(Engine.get_main_loop() as SceneTree).change_scene_to_file.call_deferred("res://scenes/story.tscn")
	return true


## (Nov 27, Rauel) His own button (the Penultimate Challenge) opens once
## Racing's story is finished with every driver but him. Saves that had it
## open under the old rule (Nov 19: every story with any driver and Basher
## Park's Career) keep it, and so does beating him.
static func secret_open() -> bool:
	if Edition.is_demo():
		return false
	_migrate_nov27()
	return bool(save_data().get("beaten", {}).get(SECRET_BOSS, false)) or bool(save_data().get("challenge_kept", false)) \
		or all_drivers_done()


## Racing's story finished with every driver but St. Germain.
static func all_drivers_done() -> bool:
	var runs: Dictionary = save_data().get("runs", {})
	for d in Roster.ALL:
		var id := str(d.id)
		if id == SECRET_BOSS:
			continue
		var r = runs.get(id)
		if not (r is Dictionary and bool(r.get("done", false))):
			return false
	return true


## (Nov 27) BattlesVille's, Basher Park's and Wheel-Ball's stories each done
## with any driver: St. Germain can be beaten (hard, as before).
static func others_done() -> bool:
	return _any_done(StoryBattle.save_data()) and _any_done(SocStory.save_data()) and BasherStory.story_done_any()


## (Nov 27) The story ending's offer: not in the Demo, not for St. Germain
## himself, and only until he's beaten.
static func _offer_challenge() -> bool:
	return not Edition.is_demo() and driver != SECRET_BOSS \
		and not bool(save_data().get("beaten", {}).get(SECRET_BOSS, false))


## (Nov 27, Rauel Q29) Keep what old saves earned: the first time this
## version reads a save, the old rule's open button stays open.
static func _migrate_nov27() -> void:
	var sd := save_data()
	if sd.has("rules_nov27"):
		return
	sd["rules_nov27"] = true
	if _any_done(sd) and _any_done(StoryBattle.save_data()) and _any_done(SocStory.save_data()) \
			and BasherCareerScript.career_done_any():
		sd["challenge_kept"] = true
	write()


static func _any_done(save: Dictionary) -> bool:
	for r in (save.get("runs", {}) as Dictionary).values():
		if r is Dictionary and bool(r.get("done", false)):
			return true
	return false


const BasherCareerScript := preload("res://scripts/stunt/basher_career.gd")


static func _queue_secret() -> void:
	queue = []
	for s in SECRET_SCENES:
		queue.append({"scene": s})
	queue.append({"card": "THE PENULTIMATE CHALLENGE", "sub": "%s  ·  one on one at %s" % [_name(SECRET_BOSS), TrackCatalog.card_name(TrackCatalog.find(SECRET_TRACK))]})
	then = "count_race"


## St. Germain's race (a one-race Grand Prix at Wadsworth Museum, like the
## cup bosses' races).
static func start_secret() -> void:
	boss_race = true
	secret_race = true
	RaceSetup.mode = "grand_prix"
	GrandPrix.active = true
	GrandPrix.cup = SECRET_CUP
	GrandPrix.race = 4
	GrandPrix.points = {"you": 0, SECRET_BOSS: 0}
	var d := Roster.driver(SECRET_BOSS)
	var ci := Garage.index_of(str(d.cars[0]))
	GrandPrix.field = [{"id": SECRET_BOSS, "rival": true, "nemesis": true, "car": ci, "paint": Garage.CARS[ci].paint, "pace": SECRET_PACE}]
	GrandPrix.nemesis = SECRET_BOSS
	GrandPrix.last_results = []
	RaceDifficulty.forced = RaceDifficulty.FREAKIN   # (Nov 23, Q9/Q13/Q21: always, not saved)
	secret_impossible = not others_done()
	var tree := Engine.get_main_loop() as SceneTree
	tree.change_scene_to_file(TrackCatalog.scene_path(TrackCatalog.find(SECRET_TRACK)))


## St. Germain's race is over.
static func _after_secret(won: bool) -> void:
	secret_race = false
	RaceDifficulty.forced = -1
	secret_impossible = false
	if not won and true_challenge:
		# (Nov 27, Rauel) The story ending's challenge: no rematch. He'll keep
		# watching; maybe another racer will surprise him.
		true_challenge = false
		queue = [{"scene": "r_stgermain_true_lost"}] if not (scene("r_stgermain_true_lost").get("lines", []) as Array).is_empty() else []
		then = "menu"
		if queue.is_empty():
			next()
		else:
			_show()
		return
	true_challenge = false
	if not won:
		var lost := "%s_lost" % str(SECRET_SCENES[-1])
		queue = ([{"scene": lost}] if not (scene(lost).get("lines", []) as Array).is_empty() else []) + [{"card": "%s WINS" % _name(SECRET_BOSS).to_upper(), "sub": "Race him again, or come back later: he waits in the Racing menu.",
			"choices": [["RACE AGAIN", "count_race"], ["RACING MENU", "racing_menu"]]}]
		_show()
		return
	var cfg := ConfigFile.new()
	cfg.load(Roster.UNLOCKS)
	var newly := not bool(cfg.get_value("drivers", SECRET_BOSS, false))
	if not save_data().has("beaten"):
		save_data()["beaten"] = {}
	save_data().beaten[SECRET_BOSS] = true
	write()
	Roster.unlock(SECRET_BOSS)
	# (Nov 23, Q38) His win scene, once the story chat's delivered it.
	var won_id := "%s_won" % str(SECRET_SCENES[-1])
	queue = ([{"scene": won_id}] if not (scene(won_id).get("lines", []) as Array).is_empty() else []) + [{"card": "%s BEATEN" % _name(SECRET_BOSS).to_upper(), "sub": ("%s is now playable in every mode." % _name(SECRET_BOSS)) if newly else "You beat the Count again."}]
	if not bool(save_data().get("mirror_told", false)):
		# (Dec 7, Rauel Q35) Mirror Mode opens with him beaten: its card next.
		save_data()["mirror_told"] = true
		write()
		queue.append(MirrorView.card())
	then = "racing_menu"
	_show()


## (The story's own start: carry on or start again.)
static func _begin_story() -> void:
	var r := run()
	var c := int(r.cup)
	var started := c > 0 or str(r.stage) == "boss"
	if started and not bool(r.done):
		var where := "the boss race against %s" % _name(str(BOSSES[c].id)) if str(r.stage) == "boss" else "the %s" % str(GrandPrix.CUPS[c].name)
		queue = [{"card": "%s'S STORY" % _name(driver).to_upper(), "sub": "Cups beaten so far: %d of 5. Carry on from %s, or start again from the Initiate Cup?" % [c, where],
			"choices": [["CONTINUE", "continue"], ["NEW STORY", "new"]]}]
		_show()
		return
	_start_run(bool(r.done))


## Starts (fresh: from the Initiate Cup, the intro again) or carries on.
static func _start_run(fresh: bool) -> void:
	var r := run()
	if fresh:
		r.erase("gp")
		r.cup = 0
		r.stage = "cup"
		r.done = false
		r.intro_seen = false
	queue = []
	# (Nov 2, Rauel) The opening and the driver's intro play every time
	# until this driver has beaten the Initiate Cup (still skippable).
	if int(r.cup) == 0:
		# (Nov 9, Rauel) Skip in the shared opening skips only it: the
		# driver's intro comes next (its own skip).
		for s in OPENING:
			queue.append({"scene": s, "part": "opening"})
		for s in intro_of(driver):
			queue.append({"scene": s, "part": "intro"})
		save_data()["opening_seen"] = true
		r.intro_seen = true
	write()
	var c := int(r.cup)
	if Edition.is_demo() and c >= 1 and _demo_stop(c):
		return
	if str(r.stage) == "boss":
		_queue_boss(c)
	elif not mid_cup().is_empty():
		# (Nov 26) Back mid-cup: no START vignette, straight to the race.
		var card := _cup_card(c)
		var nr := int(mid_cup().race)
		card["sub"] = ("CUP %d OF 5  ·  RACE %d OF 5" % [c + 1, nr + 1]) if nr < 5 else ("CUP %d OF 5  ·  RESULTS" % (c + 1))
		queue.append(card)
		then = "cup"
	else:
		queue.append_array(_cup_start(c))
		queue.append(_cup_card(c))
		then = "cup"
	_show()


## The Demo's story stops after the Aspirant Cup.
static func _demo_end() -> void:
	queue.append({"card": "TO BE CONTINUED", "sub": "Olivia's boss race and the rest of the story are in the full game."})
	then = "menu"
	_show()


## (Nov 9) The Demo, from cup `c` on: past the Aspirant Cup, the end; at it,
## the drivers still to unlock until all eight are. True when it stopped.
static func _demo_stop(c: int) -> bool:
	if c >= 2:
		_demo_end()
		return true
	if not Edition.demo_all_unlocked():
		queue.append({"card": "UNLOCK ALL EIGHT DRIVERS", "sub": "The Aspirant Cup opens when the Demo's eight drivers are all unlocked. Still to go:\n" + "\n".join(Edition.demo_still_locked())})
		then = "menu"
		_show()
		return true
	return false


static func _cup_card(c: int) -> Dictionary:
	var cup: Dictionary = GrandPrix.CUPS[c]
	if Edition.is_demo() and c >= 1:
		return {"card": str(cup.name).to_upper(), "sub": "CUP %d OF 5  ·  The Demo's last cup." % (c + 1)}
	return {"card": str(cup.name).to_upper(), "sub": "CUP %d OF 5  ·  Finish in the top %d to face %s." % [c + 1, PASS_RANK, _name(str(BOSSES[c].id))]}


# ------------------------------------------------------------ pre-cup vignettes
## (Nov 24, Rauel) One comic-page vignette per cup, picked by the driver's
## group ("set"): pc_<set>_<cup 1..5>. Five play when their cup starts
## (before the cup card, then the difficulty and race 1); the rest after race
## 4, before race 5. Playing as the cup's boss: the vignette and race 5 still
## play, then no boss race (as before). Racing a cup again plays its vignette
## again. Each page is 4 panels, 3 lines each (StoryPlayer's comic mode).
const PRECUP_SETS := {
	"study": ["chase", "amelia", "tyrone", "wilson", "grey", "vice_dean", "noah", "thenny"],
	"high": ["samantha", "vincenzo"],
	"vientos": ["anthony", "lucius_jozi", "olivia"],
	"goofy": ["shen", "eliza"],
	"uncanny": ["casandra", "mr_e", "winona", "snakes", "tabitha"],
	"stgermain": ["saint_germain"],
}
## (Nov 27, Rauel: the Orangeside High Crew's Cup 1 and Cup 4 vignettes play
## before race 5, not race 1, like the rest. pc_high_1 and pc_high_4 are LATE
## now; these three stay START because their lines are set before the cup.)
const PRECUP_START := ["pc_vientos_1", "pc_uncanny_2", "pc_stgermain_2"]
## Cinematics' names for the sets (Rauel, Nov 24: Q25).
const PRECUP_SET_NAMES := {
	"study": "Orangeside Study Crew", "high": "Orangeside High Crew", "vientos": "Good/Cool Vientos",
	"goofy": "Goofy Vientos", "uncanny": "The Uncanny Crew", "stgermain": "St. Germain",
}


static func precup_set(id: String) -> String:
	for k in PRECUP_SETS:
		if id in PRECUP_SETS[k]:
			return str(k)
	return ""


## The driver's vignette for cup `c` (0..4), "" if none (or it isn't in this
## build: the Demo has only some).
static func vignette(id: String, c: int) -> String:
	var st := precup_set(id)
	if st == "":
		return ""
	var v := "pc_%s_%d" % [st, c + 1]
	if (scene(v).get("lines", []) as Array).is_empty() or not ResourceLoader.exists(STILLS % v):
		return ""
	return v


static func is_comic(id: String) -> bool:
	return id.begins_with("pc_") or id.begins_with("bvg_")   # (Nov 24: BattlesVille's too)


## The items before cup `c`'s card: its START vignette, if it has one.
static func _cup_start(c: int) -> Array:
	var v := vignette(driver, c)
	return [{"scene": v}] if v != "" and v in PRECUP_START else []


## RaceManager, after race 4's results (NEXT): the cup's LATE vignette, then
## race 5. False if there's none (race 5 loads as usual).
static func play_late() -> bool:
	if not active or boss_race or secret_race or not GrandPrix.active or GrandPrix.race != 4:
		return false
	var v := vignette(driver, GrandPrix.cup)
	if v == "" or v in PRECUP_START:
		return false
	queue = [{"scene": v}]
	then = "race5"
	_show()
	return true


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
		"cup_again":
			_clear_mid_cup()
			# (Nov 24, Rauel Q8) Racing a cup again plays its START vignette
			# again (skippable), then the difficulty and race 1.
			var again := _cup_start(int(run().cup))
			if again.is_empty():
				next("cup")
			else:
				queue = again
				then = "cup"
				_show()
		"race5":
			# (Nov 24) After a LATE vignette: on to the cup's last race.
			var tree5 := Engine.get_main_loop() as SceneTree
			tree5.change_scene_to_file(TrackCatalog.scene_path(TrackCatalog.find(GrandPrix.track_id())))
		"cup":
			# (Nov 18) The difficulty first, before each cup and boss race.
			RaceDifficulty.pick_then(Engine.get_main_loop() as SceneTree, func(): start_cup())
		"boss":
			RaceDifficulty.pick_then(Engine.get_main_loop() as SceneTree, func(): start_boss())
		"count":
			_queue_secret()
			_show()
		"count_race":
			true_challenge = false
			start_secret()   # (Nov 23, Q9: no difficulty pick, always FREAKIN HARD)
		"true_challenge":
			# (Nov 27) YES after a story ending: his scenes, then his race.
			_queue_secret()
			then = "true_race"
			_show()
		"true_race":
			true_challenge = true
			start_secret()
		"racing_menu":
			# (Q10, Q11) Back to Racing's menu, on the Penultimate Challenge.
			load("res://scripts/menu.gd").set("focus_label", "Penultimate Challenge")
			quit()
		"story":
			_begin_story()
		"story_screen":
			begin(driver)
		"menu":
			# (Nov 28, Rauel) The story done: Racing's credits first, for a
			# driver who hasn't seen them.
			quit(true, bool(run().get("done", false)))
		_:
			quit()


## Races the run's current cup (a Grand Prix with the story's driver).
static func start_cup() -> void:
	boss_race = false
	RaceSetup.mode = "grand_prix"
	var tree := Engine.get_main_loop() as SceneTree
	if _restore_mid_cup():
		# (Nov 26) Back mid-cup: the cup's LATE vignette before race 5 again
		# (skippable); the results screen if all five were raced.
		if GrandPrix.race >= 5:
			GrandPrix.race = 4
			tree.change_scene_to_file("res://scenes/grand_prix_results.tscn")
			return
		if play_late():
			return
	else:
		GrandPrix.start(int(run().cup))
	tree.change_scene_to_file(TrackCatalog.scene_path(TrackCatalog.find(GrandPrix.track_id())))


# ------------------------------------------------------------ mid-cup saves
## (Nov 26, Rauel Q35/Q36) Racing Story saves after every race, not only per
## cup: quit after Cup 2 Race 3 and CONTINUE starts Cup 2 Race 4, with the
## points, the standings, the same eleven rivals and the nemesis as you left
## them. Saved as the run's "gp" ({cup, race (the next one, 5 = all raced),
## points, field, nemesis}); cleared when the cup's over (after_cup) or the
## story starts again. Story only: the Grand Prix itself starts every cup
## from race 1.
static func save_mid_cup() -> void:
	if not active or boss_race or secret_race or not GrandPrix.active:
		return
	run()["gp"] = {"cup": GrandPrix.cup, "race": GrandPrix.race + 1, "points": GrandPrix.points.duplicate(),
		"field": GrandPrix.field.duplicate(true), "nemesis": GrandPrix.nemesis}
	write()


static func mid_cup() -> Dictionary:
	var g = run().get("gp", {})
	if not (g is Dictionary) or g.is_empty() or int(g.get("cup", -1)) != int(run().cup) or str(run().stage) != "cup":
		return {}
	return g


static func _clear_mid_cup() -> void:
	if run().has("gp"):
		run().erase("gp")
		write()


static func _restore_mid_cup() -> bool:
	var g := mid_cup()
	if g.is_empty() or int(g.get("race", 0)) < 1:
		return false
	GrandPrix.active = true
	GrandPrix.cup = int(g.cup)
	GrandPrix.race = clampi(int(g.race), 0, 5)
	GrandPrix.points = {}
	for k in (g.points as Dictionary):
		GrandPrix.points[str(k)] = int(g.points[k])
	GrandPrix.field = []
	for f in (g.field as Array):
		GrandPrix.field.append({"id": str(f.id), "rival": bool(f.rival), "nemesis": bool(f.nemesis), "fodder": bool(f.get("fodder", false)), "car": int(f.car), "paint": f.paint})
	GrandPrix.nemesis = str(g.nemesis)
	GrandPrix.last_results = []
	return true


## The cup is over (the results screen): `rank` your final place.
static func after_cup(rank: int) -> void:
	_clear_mid_cup()
	var c := int(run().cup)
	var boss := str(BOSSES[c].id)
	queue = []
	if rank > PASS_RANK:
		queue.append({"card": "%s FINISHED %s" % [_name(driver).to_upper(), RaceHUD.ordinal(rank).to_upper()], "sub": "Finish in the top %d to face %s." % [PASS_RANK, _name(boss)],
			"choices": [["RACE THE CUP AGAIN", "cup_again"], ["MAIN MENU", "menu"]]})
		_show()
		return
	if Edition.is_demo() and c >= 1:
		# (Nov 9) The Demo: no boss race after the Aspirant Cup (Olivia is in
		# the full game).
		queue.append({"card": "ASPIRANT CUP DONE", "sub": "%s finished %s." % [_name(driver), RaceHUD.ordinal(rank)]})
		_demo_end()
		return
	if boss == driver:
		# (You're driving the boss: no race against yourself.)
		_boss_beaten(c)
		return
	# (Saved: coming back later goes straight to the boss.)
	run().stage = "boss"
	write()
	_queue_boss(c)
	_show()


static func _queue_boss(c: int) -> void:
	var boss := str(BOSSES[c].id)
	for s in BOSSES[c].scenes:
		queue.append({"scene": s})
	queue.append({"card": "BOSS RACE", "sub": "%s  ·  one on one at %s" % [_name(boss), TrackCatalog.card_name(TrackCatalog.find(str(GrandPrix.CUPS[c].tracks[4])))]})
	then = "boss"


## The boss race: one lap set at the cup's last track, you against the boss
## (a one-race Grand Prix, so the race runs as a cup race does).
static func start_boss() -> void:
	var c := int(run().cup)
	var boss := str(BOSSES[c].id)
	var d := Roster.driver(boss)
	boss_race = true
	RaceSetup.mode = "grand_prix"
	GrandPrix.active = true
	GrandPrix.cup = c
	GrandPrix.race = 4
	GrandPrix.points = {"you": 0, boss: 0}
	var ci := Garage.index_of(str(d.cars[0]))
	GrandPrix.field = [{"id": boss, "rival": true, "nemesis": true, "car": ci, "paint": Garage.CARS[ci].paint}]
	GrandPrix.nemesis = boss
	GrandPrix.last_results = []
	var tree := Engine.get_main_loop() as SceneTree
	tree.change_scene_to_file(TrackCatalog.scene_path(TrackCatalog.find(GrandPrix.track_id())))


## The boss race is over (RaceManager): `won` if you crossed the line first.
static func after_boss(won: bool) -> void:
	boss_race = false
	GrandPrix.active = false
	if secret_race:
		_after_secret(won)
		return
	var c := int(run().cup)
	if not won:
		# (Nov 3) The boss's after-the-race scene (giving you another chance), then the card.
		queue = boss_after(c, "lost") + [{"card": "%s WINS" % _name(str(BOSSES[c].id)).to_upper(), "sub": "Race them again, or come back later: you'll start from this boss race's cup.",
			"choices": [["RACE AGAIN", "boss"], ["MAIN MENU", "menu"]]}]
		_show()
		return
	_boss_beaten(c)


static func _boss_beaten(c: int) -> void:
	var boss := str(BOSSES[c].id)
	var newly := not Roster.is_available(boss) or not bool(save_data().get("beaten", {}).get(boss, false))
	if not save_data().has("beaten"):
		save_data()["beaten"] = {}
	save_data().beaten[boss] = true
	Roster.unlock(boss)
	var r := run()
	r.cup = c + 1
	r.stage = "cup"
	# (Nov 3) The scene after beating them first.
	queue = boss_after(c, "won")
	if boss != driver:
		var where := "in the Demo" if Edition.is_demo() else "in every mode"
		queue.append({"card": "%s BEATEN" % _name(boss).to_upper(), "sub": ("%s is now playable %s." % [_name(boss), where]) if newly else "%s complete." % str(GrandPrix.CUPS[c].name)})
	if Edition.is_demo():
		write()
		if Edition.demo_all_unlocked():
			queue.append({"card": "ASPIRANT CUP OPEN", "sub": "All eight drivers are unlocked: the Aspirant Cup is open, here and in Grand Prix and Arcade."})
		if not _demo_stop(int(r.cup)):
			queue.append_array(_cup_start(int(r.cup)))
			queue.append(_cup_card(int(r.cup)))
			then = "cup"
			_show()
		return
	# (Nov 5, Rauel) A cup won with Casandra or Vincenzo: their secret driver joins.
	var joined := Roster.cup_won(driver)
	if joined != "":
		queue.append({"card": "SECRET DRIVER: %s" % _name(joined).to_upper(), "sub": JOIN_LINES.get(joined, "")})
	if int(r.cup) >= BOSSES.size():
		for s in ending_of(driver):
			queue.append({"scene": s})
		r.done = true
		queue.append({"card": "STORY COMPLETE", "sub": "%s won all five cups. Thanks for playing!" % _name(driver)})
		then = "menu"
		# (Nov 27, Rauel) Then St. Germain's challenge, every time a driver
		# finishes the story, until he's beaten.
		if _offer_challenge():
			queue.append({"card": "READY FOR A TRUE CHALLENGE?", "sub": "Someone has been watching you race.",
				"choices": [["YES", "true_challenge"], ["NO", "menu"]]})
	else:
		queue.append_array(_cup_start(int(r.cup)))
		queue.append(_cup_card(int(r.cup)))
		then = "cup"
	write()
	_show()


const JOIN_LINES := {"mr_e": "Mr. E and the Rob-E RC join the race.", "grey": "Grey Elwin and the StiltPlays join the race."}


## Leaves the story for the Racing menu.
## (Nov 9, Rauel) `to_main`: "Main menu" goes to the game's main menu, not
## the mode's.
static func quit(to_main := false, credits := false) -> void:
	active = false
	boss_race = false
	RaceDifficulty.forced = -1
	GrandPrix.active = false
	var mm = load("res://scripts/menu.gd")
	mm.set("_open_sub", "" if to_main else "racing")
	mm.set("back_to_sub", not to_main)
	if credits and ModeCredits.play_if_new("racing", driver):
		return
	(Engine.get_main_loop() as SceneTree).change_scene_to_file("res://scenes/menu.tscn")
