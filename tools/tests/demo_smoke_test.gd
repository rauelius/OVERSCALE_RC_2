extends SceneTree
## The free Demo's smoke test (Oct 30, 2026): with the Demo's own data (the
## exported pack, so anything tools/release/demo_trim.py left out really is
## missing), visit every screen and play every Demo level for a few seconds,
## as a player would (not the developer build). Then look for "missing file"
## errors in the log.
##   godot --headless --export-pack "Windows Demo" demo.pck
##   godot --headless --main-pack demo.pck -s <repo>/tools/tests/demo_smoke_test.gd -- --demo --no-dev 2> log.txt
##   grep -iE "Cannot open|Failed loading|not found|No loader|DEMO_SMOKE_FAIL" log.txt   (nothing = good)
## It prints DEMO_SMOKE <step> as it goes and DEMO_SMOKE_DONE at the end.

const FRAMES := 150
var f := 0
var step := -1
var plan: Array = [
	["menu", "res://scenes/menu.tscn", ""],
	["driver select", "res://scenes/driver_select.tscn", "race"],
	["drivers page", "res://scenes/drivers.tscn", ""],
	["garage", "res://scenes/garage.tscn", ""],
	["grand prix", "res://scenes/grand_prix_select.tscn", "grand_prix"],
	["tracks", "res://scenes/level_select.tscn", "race"],
	["battlesville", "res://scenes/battle_select.tscn", "battle"],
	["basher park", "res://scenes/basher_select.tscn", "basher"],
	["wheel-ball", "res://scenes/soccar_select.tscn", "soccar"],
	["music lounge", "res://scenes/rhythm/rhythm_band_select.tscn", ""],
	["records", "res://scenes/records.tscn", ""],
	["credits", "res://scenes/credits.tscn", ""],
]


func _initialize() -> void:
	var P := root.get_node_or_null("Players")
	if P:
		P.call("_ready")
	print("DEMO_SMOKE demo=%s dev=%s drivers=%d" % [Edition.is_demo(), Edition.is_dev(), Roster.DRIVERS.size()])
	for t in Edition.DEMO_TRACKS:
		plan.append(["track " + t, "res://scenes/tracks/%s.tscn" % t, "race"])
	for art in Edition.DEMO_LEVELS:
		for id in Edition.DEMO_LEVELS[art]:
			var sc := "res://scenes/%s/%s.tscn" % [{"battle": "battle", "basher": "basher", "soccar": "soccar"}[art], id]
			if art == "soccar" and not ResourceLoader.exists(sc):
				sc = "res://scenes/soccar/trinity.tscn"
			plan.append(["%s %s" % [art, id], sc, {"battle": "battle", "basher": "basher", "soccar": "soccar"}[art]])
	# (Nov 9: Experiment Mode is the editor's only, not in the Demo.)
	for d in Edition.DEMO_DRIVERS:
		plan.append(["garage " + d, "res://scenes/garage.tscn", "garage:" + d])
	# (Oct 31) The Demo's Story Mode: every picture it can show, then the
	# boss race against Samantha, then her unlock (driver select with her in).
	plan.append(["story pictures", "", "story_check"])
	plan.append(["story boss race", "", "story_boss"])
	plan.append(["story: samantha unlocked", "", "story_unlock"])
	plan.append(["story driver select", "res://scenes/driver_select.tscn", "story"])
	# (Nov 9, Rauel's Demo update) BattlesVille's and Wheel-Ball's stories,
	# and the levels opening in order.
	plan.append(["other stories' pictures and cars", "", "stories_check"])
	plan.append(["levels open in order", "", "levels_check"])
	# (Nov 6) The starters the Demo earns: a Battlesville win, a Basher Park
	# target, a Wheel-Ball win.
	plan.append(["demo earns vincenzo, tyrone, anthony", "", "earn"])
	plan.append(["all eight: the Aspirant Cup", "", "aspirant"])
	# (Nov 11, Rauel) No Cinematics and no Finale on the Demo's main menu.
	plan.append(["menu again", "res://scenes/menu.tscn", ""])
	plan.append(["no cinematics or finale", "", "menu_check"])


func _next() -> bool:
	step += 1
	f = 0
	if step >= plan.size():
		print("DEMO_SMOKE_DONE")
		return true
	var s: Array = plan[step]
	print("DEMO_SMOKE ", s[0])
	var m := str(s[2])
	if m == "menu_check":
		var names: Array = []
		if current_scene and current_scene.get("_buttons") != null:
			for b in current_scene.get("_buttons"):
				names.append((b as Button).text.strip_edges())
		if names.is_empty() or "CINEMATICS" in names or "FINALE" in names:
			print("DEMO_SMOKE_FAIL the Demo's main menu: %s" % str(names))
		return false
	if m == "story_check":
		var shown := []
		for d in Edition.DEMO_DRIVERS + Edition.DEMO_EARNED.values():
			StoryRacing._save = {"runs": {}}
			StoryRacing.driver = d
			StoryRacing._start_run(true)
			for it in StoryRacing.queue:
				if (it as Dictionary).has("scene"):
					shown.append(str(it.scene))
		for b in StoryRacing.BOSSES[0].scenes:
			shown.append(str(b))
		for id in shown:
			if StoryRacing.still(str(id)) == null:
				print("DEMO_SMOKE_FAIL story picture missing: ", id)
		print("DEMO_SMOKE story pictures checked: %d" % shown.size())
		return _next()
	if m == "story_boss":
		Roster.choose(Roster.index_of("amelia"))
		StoryRacing._save = {"runs": {}}
		StoryRacing.active = true
		StoryRacing.driver = "amelia"
		StoryRacing.start_boss()
		return false
	if m == "earn":
		var cfg := ConfigFile.new()
		cfg.load(Roster.UNLOCKS)
		if cfg.has_section("demo"):
			cfg.erase_section("demo")
			cfg.save(Roster.UNLOCKS)
		var before: bool = Edition.driver_allowed("vincenzo") or Edition.driver_allowed("tyrone") or Edition.driver_allowed("anthony")
		var got := [Edition.earn("battle"), Edition.earn("basher"), Edition.earn("soccar"), Edition.earn("battle")]
		if before or got != ["vincenzo", "tyrone", "anthony", ""] or not (Edition.driver_allowed("vincenzo") and Edition.driver_allowed("tyrone") and Edition.driver_allowed("anthony")):
			print("DEMO_SMOKE_FAIL the Demo's earned drivers (%s, open before: %s)" % [got, before])
		return false
	if m == "story_unlock":
		StoryRacing.after_boss(true)
		var q: Array = StoryRacing.queue
		if not Roster.is_available("samantha") or str(q[-1].get("card", "")) != "UNLOCK ALL EIGHT DRIVERS":
			print("DEMO_SMOKE_FAIL Samantha didn't unlock, or the story didn't stop at her (%s)" % [q.map(func(x): return x.get("card", x.get("scene", "")))])
		return false
	if m == "stories_check":
		var n := 0
		for d in Edition.DEMO_DRIVERS + Edition.DEMO_EARNED.values() + Edition.DEMO_UNLOCKS:
			for id in StoryBattle.OPENING + StoryBattle.intro_of(str(d)):
				n += 1
				if StoryBattle.still(str(id)) == null:
					print("DEMO_SMOKE_FAIL BattlesVille story picture missing: ", id)
		for k in SocStory.demo_matches():
			var mt: Dictionary = SocStory.MATCHES[k]
			for id in ["wb_open"] + (mt.before as Array):
				n += 1
				if SocStory.still(str(id)) == null:
					print("DEMO_SMOKE_FAIL Wheel-Ball story picture missing: ", id)
			for o in mt.orange:
				var car := str(o[1])
				var ci := Garage.index_of(car) if car != "" else -1
				if car != "" and (ci < 0 or not ResourceLoader.exists(str(Garage.CARS[ci].get("model", "")))):
					print("DEMO_SMOKE_FAIL Wheel-Ball story car missing: ", car)
		print("DEMO_SMOKE other stories' pictures checked: %d" % n)
		return _next()
	if m == "levels_check":
		var bad := []
		for art in Edition.DEMO_LEVELS:
			var ids: Array = Edition.DEMO_LEVELS[art]
			if not Edition.level_allowed(art, str(ids[0])) or Edition.level_allowed(art, str(ids[1])):
				bad.append(art)
		if bad.size() > 0:
			print("DEMO_SMOKE_FAIL levels not opening in order (fresh save): ", bad)
		if Edition.cup_allowed("aspirant") or Edition.track_allowed("dirt_stadium"):
			print("DEMO_SMOKE_FAIL the Aspirant Cup is open before all eight drivers")
		return _next()
	if m == "aspirant":
		if not Edition.demo_all_unlocked() or not Edition.cup_allowed("aspirant") or not Edition.track_allowed("powder_ridge"):
			print("DEMO_SMOKE_FAIL all eight unlocked, but the Aspirant Cup isn't open: ", Edition.demo_still_locked())
		StoryRacing.driver = "amelia"
		StoryRacing.active = true
		StoryRacing.run().cup = 1
		StoryRacing.run().stage = "cup"
		StoryRacing.queue = []
		StoryRacing._start_run(false)
		var q: Array = StoryRacing.queue
		if str(q[-1].get("card", "")) != "ASPIRANT CUP":
			print("DEMO_SMOKE_FAIL the story doesn't go on to the Aspirant Cup: ", q.map(func(x): return x.get("card", x.get("scene", ""))))
		StoryRacing.queue = []
		StoryRacing.after_cup(1)
		q = StoryRacing.queue
		if str(q[-1].get("card", "")) != "TO BE CONTINUED":
			print("DEMO_SMOKE_FAIL the Demo's story doesn't stop after the Aspirant Cup: ", q.map(func(x): return x.get("card", x.get("scene", ""))))
		return _next()
	if m.begins_with("garage:"):
		Roster.choose(Roster.index_of(m.trim_prefix("garage:")))
	elif m != "":
		RaceSetup.mode = m
	if not ResourceLoader.exists(str(s[1])):
		push_error("DEMO_SMOKE missing scene " + str(s[1]))
		return _next()
	change_scene_to_file(str(s[1]))
	return false


func _process(_d: float) -> bool:
	if step < 0:
		return _next()
	f += 1
	if f >= FRAMES:
		return _next()
	return false
