extends SceneTree
## (Nov 24, Rauel Q37) The pre-cup comic vignettes and the panning
## level-select backgrounds:
## - every one of the 21 drivers has the right set;
## - the 5 START vignettes come before the cup card (and race 1), every other
##   one plays after race 4, before race 5;
## - each driver gets exactly one vignette per cup;
## - a driver who is the cup's boss still gets the vignette, but no boss race;
## - all 30 pages and 360 voice clips are in the game;
## - the pan's window never leaves the picture;
## - tuning.cfg is read.
##   godot --headless --path . -s res://tools/tests/precup_test.gd
## (Backs up and restores the Racing story save it touches.)
const SAVE := "user://story_racing.json"
const SETS := {
	"study": ["chase", "amelia", "tyrone", "wilson", "grey", "vice_dean", "noah", "thenny"],
	"high": ["samantha", "vincenzo"], "vientos": ["anthony", "lucius_jozi", "olivia"],
	"goofy": ["shen", "eliza"], "uncanny": ["casandra", "mr_e", "winona", "snakes", "tabitha"],
	"stgermain": ["saint_germain"],
}
const SP := preload("res://scripts/story/story_player.gd")
const START := ["pc_vientos_1", "pc_uncanny_2", "pc_stgermain_2"]   # (Nov 27: pc_high_1 and pc_high_4 moved to before race 5, Rauel)
var fails := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		print("FAIL ", what)
		fails += 1


func ok(what: String) -> void:
	print("ok   ", what)


func _initialize() -> void:
	var had := FileAccess.file_exists(SAVE)
	if had:
		DirAccess.copy_absolute(ProjectSettings.globalize_path(SAVE), ProjectSettings.globalize_path(SAVE + ".pctest"))
	_sets()
	_spots()
	_boss_driver()
	_files()
	_pan()
	if had:
		DirAccess.copy_absolute(ProjectSettings.globalize_path(SAVE + ".pctest"), ProjectSettings.globalize_path(SAVE))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + ".pctest"))
	StoryRacing.active = false
	GrandPrix.active = false
	print("PRECUP TEST: ", "ok" if fails == 0 else "%d FAILED" % fails)
	quit(0 if fails == 0 else 1)


func _sets() -> void:
	var n := 0
	for d in Roster.ALL:
		var id := str(d.id)
		var want := ""
		for st in SETS:
			if id in SETS[st]:
				want = str(st)
		check(want != "", "%s is in no set" % id)
		check(StoryRacing.precup_set(id) == want, "%s's set: %s, not %s" % [id, StoryRacing.precup_set(id), want])
		n += 1
	check(n == 21, "21 drivers (found %d)" % n)
	ok("the right set for each of the %d drivers" % n)


## Each driver, each cup: one vignette, at the right spot.
func _spots() -> void:
	StoryRacing.reset("user://pctest_racing.json")
	for d in Roster.ALL:
		var id := str(d.id)
		StoryRacing.driver = id
		StoryRacing.active = true
		for c in 5:
			var v := StoryRacing.vignette(id, c)
			check(v == "pc_%s_%d" % [StoryRacing.precup_set(id), c + 1], "%s cup %d: %s" % [id, c + 1, v])
			# At the cup's start: the vignette (START only) right before the cup card.
			StoryRacing.queue = []
			var r := StoryRacing.run()
			r.cup = c
			r.stage = "cup"
			r.done = false
			StoryRacing._start_run(false)
			var q: Array = StoryRacing.queue
			var card := -1
			var at := -1
			var count := 0
			for k in q.size():
				if (q[k] as Dictionary).has("card"):
					card = k
				if str((q[k] as Dictionary).get("scene", "")).begins_with("pc_"):
					at = k
					count += 1
			if v in START:
				check(count == 1 and at == card - 1, "%s cup %d: %s right before the cup card" % [id, c + 1, v])
			else:
				check(count == 0, "%s cup %d: no vignette at the start" % [id, c + 1])
			# After race 4: the LATE one, then race 5.
			GrandPrix.active = true
			GrandPrix.cup = c
			GrandPrix.race = 4
			StoryRacing.boss_race = false
			StoryRacing.secret_race = false
			var late := StoryRacing.play_late()
			check(late == (not v in START), "%s cup %d: after race 4 %s" % [id, c + 1, "plays" if late else "doesn't play"])
			if late:
				check(StoryRacing.queue.size() == 1 and str(StoryRacing.queue[0].scene) == v and StoryRacing.then == "race5", "%s cup %d: %s, then race 5" % [id, c + 1, v])
			GrandPrix.race = 3
			check(not StoryRacing.play_late(), "%s cup %d: nothing after race 3" % [id, c + 1])
	ok("START vignettes right before the cup card; the rest after race 4, then race 5; one per driver per cup")
	# Racing the cup again: its START vignette again.
	StoryRacing.driver = "anthony"
	StoryRacing.run().cup = 0
	StoryRacing.queue = []
	StoryRacing.next("cup_again")
	check(StoryRacing.queue.size() == 1 and str(StoryRacing.queue[0].scene) == "pc_vientos_1" and StoryRacing.then == "cup", "racing the Initiate Cup again: pc_vientos_1 again")
	ok("racing a cup again plays its START vignette again")


## Samantha in the Initiate Cup: the vignette (START) and the cup, then no
## boss race.
func _boss_driver() -> void:
	StoryRacing.reset("user://pctest_racing.json")
	StoryRacing.driver = "samantha"
	StoryRacing.active = true
	StoryRacing.run().cup = 0
	StoryRacing.run().stage = "cup"
	check(StoryRacing.vignette("samantha", 0) == "pc_high_1", "Samantha gets pc_high_1")
	StoryRacing.after_cup(1)
	var boss := false
	for it in StoryRacing.queue:
		if str((it as Dictionary).get("card", "")) == "BOSS RACE":
			boss = true
	check(not boss and int(StoryRacing.run().cup) == 1, "Samantha as the Initiate boss: no boss race, cup beaten")
	# Chase in the Initiate Cup: his LATE vignette, and the boss race after.
	StoryRacing.reset("user://pctest_racing.json")
	StoryRacing.driver = "chase"
	StoryRacing.run().cup = 0
	StoryRacing.run().stage = "cup"
	StoryRacing.after_cup(1)
	boss = false
	for it in StoryRacing.queue:
		if str((it as Dictionary).get("card", "")) == "BOSS RACE":
			boss = true
	check(boss, "Chase in the Initiate Cup: Samantha's boss race follows")
	ok("a boss-driver gets the vignette but no boss race")
	for p in ["user://pctest_racing.json"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _files() -> void:
	var pages := 0
	var clips := 0
	for st in SETS:
		for n in range(1, 6):
			var id := "pc_%s_%d" % [st, n]
			if ResourceLoader.exists(StoryRacing.STILLS % id):
				pages += 1
			var lines: Array = StoryRacing.scene(id).get("lines", [])
			check(lines.size() == 12, "%s has %d lines" % [id, lines.size()])
			for k in 12:
				if ResourceLoader.exists(SP.voice_path(id, k)):
					clips += 1
	check(pages == 30, "pages: %d of 30" % pages)
	check(clips == 360, "clips: %d of 360" % clips)
	check(ResourceLoader.exists(str(SP.STORY_FACES["OLD MAN"])), "the old man's face")
	ok("%d pages, %d clips, the old man's face" % [pages, clips])


func _pan() -> void:
	PanBackground.load_tuning()
	check(is_equal_approx(PanBackground.window_width, 0.8) and is_equal_approx(PanBackground.loop_seconds, 20.0) and is_equal_approx(PanBackground.fade_seconds, 0.4) and PanBackground.points.size() == 3, "tuning.cfg read: %s %s %s %s" % [PanBackground.window_width, PanBackground.loop_seconds, PanBackground.fade_seconds, PanBackground.points])
	var pts := PanBackground.parse_points("0,0 ; 1,1 ; nonsense ; 0.5,2")
	check(pts.size() == 3 and pts[2] == Vector2(0.5, 1.0), "points parsed and kept inside 0..1: %s" % [pts])
	var screens := [Vector2(1600, 900), Vector2(1920, 1080), Vector2(2400, 1080)]
	var worst := 0.0
	var n := 0
	for t in TrackCatalog.TRACKS:
		var tex := TrackCatalog.background(t)
		check(tex != null and tex.resource_path.contains("/bg/"), "%s: the no-logo picture" % t.id)
		if tex == null:
			continue
		for sc in screens:
			for w in [0.3, 0.8, 1.0]:
				PanBackground.window_width = w
				for k in 60:
					var r := PanBackground.layout(tex.get_size(), sc, PanBackground.spot(k * 0.37))
					var gap := maxf(maxf(r.position.x, r.position.y), maxf(sc.x - r.end.x, sc.y - r.end.y))
					worst = maxf(worst, gap)
					n += 1
	PanBackground.load_tuning()
	check(worst <= 0.01, "the window left the picture by %.3f px" % worst)
	ok("all 25 backgrounds, %d window spots: never past an edge" % n)
