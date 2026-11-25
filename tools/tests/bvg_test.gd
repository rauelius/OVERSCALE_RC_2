extends SceneTree
## (Nov 24, Rauel Q21/Q38) The BattlesVille group vignettes:
## - each of the 21 drivers gets their set's vignette before Levels 1, 3, 5
##   and 7, and none before the others;
## - a new story: opening, intro, vignette 1, then the Level 1 card;
## - after a win: the interlude, then (before 3/5/7) the vignette, then the card;
## - exactly 4 vignettes in a whole run;
## - CONTINUE at Level 3/5/7 plays the vignette (no interlude), at other
##   levels nothing; a retry after a loss reloads the level (no vignette);
## - B skips just the vignette (its own part);
## - all 24 pages and 288 clips are in the game, 12 lines each, every
##   speaker known; StoryPlayer shows them as comic pages;
## - Cinematics: "BattlesVille: Level 1/3/5/7" after each set's Racing ones,
##   St. Germain's between his BattlesVille intro and ending;
## - the Demo presets leave out _3, _4, Goofy Vientos and St. Germain.
##   godot --headless --path . -s res://tools/tests/bvg_test.gd
## (Backs up and restores the BattlesVille story save it touches.)
const SETS := {
	"study": ["chase", "amelia", "tyrone", "wilson", "grey", "vice_dean", "noah", "thenny"],
	"high": ["samantha", "vincenzo"], "vientos": ["anthony", "lucius_jozi", "olivia"],
	"goofy": ["shen", "eliza"], "uncanny": ["casandra", "mr_e", "winona", "snakes", "tabitha"],
	"stgermain": ["saint_germain"],
}
const SP := preload("res://scripts/story/story_player.gd")
var fails := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		print("FAIL ", what)
		fails += 1


func ok(what: String) -> void:
	print("ok   ", what)


func _initialize() -> void:
	var save := StoryBattle.SAVE
	var had := FileAccess.file_exists(save)
	if had:
		DirAccess.copy_absolute(ProjectSettings.globalize_path(save), ProjectSettings.globalize_path(save + ".bvgtest"))
	_per_level()
	_runs()
	_files()
	_cinematics()
	_demo()
	_retry()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save))
	if had:
		DirAccess.copy_absolute(ProjectSettings.globalize_path(save + ".bvgtest"), ProjectSettings.globalize_path(save))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save + ".bvgtest"))
	StoryBattle.reset()
	StoryBattle.active = false
	print("BVG TEST: ", "ok" if fails == 0 else "%d FAILED" % fails)
	quit(0 if fails == 0 else 1)


func _set_of(id: String) -> String:
	for st in SETS:
		if id in SETS[st]:
			return str(st)
	return ""


func _per_level() -> void:
	var n := 0
	for d in Roster.ALL:
		var id := str(d.id)
		var st := _set_of(id)
		check(st != "", "%s is in no set" % id)
		for lvl in CTTour.LEVELS.size():
			var k := [0, 2, 4, 6].find(lvl)
			var want := "bvg_%s_%d" % [st, k + 1] if k >= 0 else ""
			var got := StoryBattle.group_vignette(id, lvl)
			check(got == want, "%s before Level %d: %s, not %s" % [id, lvl + 1, got, want])
		n += 1
	check(n == 21, "21 drivers (found %d)" % n)
	ok("%d drivers: their set's vignette before Levels 1, 3, 5 and 7 only" % n)


func _scenes(q: Array) -> Array:
	var out: Array = []
	for it in q:
		if (it as Dictionary).has("scene"):
			out.append(str(it.scene))
		elif (it as Dictionary).has("card"):
			out.append("CARD " + str(it.card))
	return out


func _runs() -> void:
	for d in Roster.ALL:
		var id := str(d.id)
		var st := _set_of(id)
		StoryBattle.reset()
		StoryBattle.driver = id
		StoryBattle.active = true
		# A new story.
		StoryBattle._start_run(true)
		var q := _scenes(StoryBattle.queue)
		var want: Array = StoryBattle.OPENING + StoryBattle.intro_of(id) + ["bvg_%s_1" % st, "CARD LEVEL 1 OF 8"]
		check(q == want, "%s new story: %s" % [id, q])
		var vig := (StoryBattle.queue as Array).filter(func(it): return str(it.get("scene", "")).begins_with("bvg_"))
		check(vig.size() == 1 and str(vig[0].get("part", "")) == "vignette", "%s: the vignette is its own part (B skips just it)" % id)
		var count := q.filter(func(s): return str(s).begins_with("bvg_")).size()
		# Each win: the interlude, the vignette (before 3, 5, 7), the card.
		for lvl in range(1, CTTour.LEVELS.size()):
			StoryBattle.won(lvl - 1)
			StoryBattle.carry_on()
			q = _scenes(StoryBattle.queue)
			var k := [0, 2, 4, 6].find(lvl)
			want = StoryBattle.interlude_of(lvl) + (["bvg_%s_%d" % [st, k + 1]] if k >= 0 else []) + ["CARD LEVEL %d OF 8" % (lvl + 1)]
			check(q == want, "%s after Level %d: %s" % [id, lvl, q])
			count += q.filter(func(s): return str(s).begins_with("bvg_")).size()
		check(count == 4, "%s: %d vignettes in a run, not 4" % [id, count])
		# CONTINUE at each level.
		for lvl in range(1, CTTour.LEVELS.size()):
			StoryBattle.run().level = lvl
			StoryBattle._start_run(false)
			q = _scenes(StoryBattle.queue)
			var k := [0, 2, 4, 6].find(lvl)
			want = (["bvg_%s_%d" % [st, k + 1]] if k >= 0 else []) + ["CARD LEVEL %d OF 8" % (lvl + 1)]
			check(q == want, "%s CONTINUE at Level %d: %s" % [id, lvl + 1, q])
		# Level 1 not beaten yet: the opening, intro and vignette 1 every time.
		StoryBattle.run().level = 0
		StoryBattle._start_run(false)
		q = _scenes(StoryBattle.queue)
		check(q.has("bvg_%s_1" % st) and q.has(str(StoryBattle.OPENING[0])), "%s CONTINUE at Level 1: %s" % [id, q])
	ok("21 drivers: new story, every win, every CONTINUE; 4 vignettes a run")


func _files() -> void:
	var pages := 0
	var clips := 0
	for st in SETS:
		for n in range(1, 5):
			var id := "bvg_%s_%d" % [st, n]
			if ResourceLoader.exists(StoryBattle.STILLS % id):
				pages += 1
			check(StoryRacing.is_comic(id), "%s is a comic page" % id)
			var lines: Array = StoryBattle.scene(id).get("lines", [])
			check(lines.size() == 12, "%s has %d lines" % [id, lines.size()])
			for k in lines.size():
				var who := str(lines[k][0])
				check(StoryRacing.SPEAKERS.has(who) or StoryRacing.ROLES.has(who), "%s line %d: unknown speaker %s" % [id, k + 1, who])
				if ResourceLoader.exists(SP.voice_path(id, k)):
					clips += 1
			check(Cinematics.still(id) != null and (Cinematics.scene(id).get("lines", []) as Array).size() == 12, "%s through Cinematics" % id)
	check(pages == 24, "pages: %d of 24" % pages)
	check(clips == 288, "clips: %d of 288" % clips)
	check(SP.mode_song(Cinematics, [{"scene": "bvg_study_1"}]) == "theme_battlesville", "a vignette in Cinematics: the BattlesVille menu song")
	ok("%d pages, %d clips, every speaker known" % [pages, clips])


func _cinematics() -> void:
	var gs := Cinematics.groups(true)
	var names := {"study": "Orangeside Study Crew", "high": "Orangeside High Crew", "vientos": "Good/Cool Vientos", "goofy": "Goofy Vientos", "uncanny": "The Uncanny Crew"}
	for st in names:
		var g: Dictionary = {}
		for x in gs:
			if str(x.name) == names[st]:
				g = x
		check(not g.is_empty(), "group %s" % names[st])
		if g.is_empty():
			continue
		var en: Array = (g.entries as Array).map(func(e): return str(e.name))
		check(en.slice(-4) == ["BattlesVille: Level 1", "BattlesVille: Level 3", "BattlesVille: Level 5", "BattlesVille: Level 7"], "%s entries: %s" % [st, en])
		check(en.size() == 9, "%s: 5 Racing + 4 BattlesVille (%d)" % [st, en.size()])
		check(str((g.entries[-1].scenes as Array)[0]) == "bvg_%s_4" % st, "%s's last entry plays bvg_%s_4" % [st, st])
	var sg: Dictionary = {}
	for x in gs:
		if str(x.name) == Roster.full_name(Roster.driver("saint_germain")):
			sg = x
	var en: Array = (sg.get("entries", []) as Array).map(func(e): return str(e.name))
	var i := en.find("BattlesVille: Intro")
	check(i >= 0 and en.slice(i, i + 6) == ["BattlesVille: Intro", "BattlesVille: Level 1", "BattlesVille: Level 3", "BattlesVille: Level 5", "BattlesVille: Level 7", "BattlesVille: Ending"], "St. Germain: %s" % [en])
	var bv := gs.filter(func(x): return str(x.name) == "BattlesVille Story")
	check(bv.size() == 1 and not (bv[0].entries as Array).any(func(e): return str(e.scenes[0]).begins_with("bvg_")), "not repeated in the BattlesVille Story group")
	ok("Cinematics: 5 set groups and St. Germain's, in story order")


func _demo() -> void:
	var cfg := ConfigFile.new()
	check(cfg.load("res://export_presets.cfg") == OK, "export_presets.cfg")
	var want := ["assets/story/battlesville/bvg_*_3.jpg", "assets/story/battlesville/bvg_*_4.jpg", "assets/story/battlesville/bvg_goofy_*", "assets/story/battlesville/bvg_stgermain_*",
		"assets/sfx/voice/story/bvg_*_3_*", "assets/sfx/voice/story/bvg_*_4_*", "assets/sfx/voice/story/bvg_goofy_*", "assets/sfx/voice/story/bvg_stgermain_*"]
	var demos := 0
	for sec in cfg.get_sections():
		if not sec.begins_with("preset.") or sec.ends_with(".options"):
			continue
		var name := str(cfg.get_value(sec, "name", ""))
		var ex: Array = Array(str(cfg.get_value(sec, "exclude_filter", "")).split(",")).map(func(s): return str(s).strip_edges())
		var has := want.filter(func(w): return w in ex).size()
		if name.contains("Demo"):
			demos += 1
			check(has == want.size(), "%s leaves out %d of %d" % [name, has, want.size()])
		else:
			check(has == 0, "%s leaves out vignettes" % name)
	check(demos == 3, "3 Demo presets (%d)" % demos)
	ok("the Demo presets keep vignettes 1 and 2 of four sets; the full game keeps all")


## The results screen's Retry in Story Mode reloads the level itself.
func _retry() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/battle/tour/tour_director.gd")
	var at := src.find("if StoryBattle.active:")
	var part := src.substr(at, src.find("return root", at) - at)
	check(at >= 0 and part.contains("again_s.pressed.connect(func(): get_tree().reload_current_scene())"), "Story Mode Retry reloads the level")
	ok("a retry after a loss: no vignette")
