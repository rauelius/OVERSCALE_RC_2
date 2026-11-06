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
	plan.append(["experiment mode", "res://scenes/openworld/ct_world.tscn", ""])
	for d in Edition.DEMO_DRIVERS:
		plan.append(["garage " + d, "res://scenes/garage.tscn", "garage:" + d])
	# (Oct 31) The Demo's Story Mode: every picture it can show, then the
	# boss race against Samantha, then her unlock (driver select with her in).
	plan.append(["story pictures", "", "story_check"])
	plan.append(["story boss race", "", "story_boss"])
	plan.append(["story: samantha unlocked", "", "story_unlock"])
	plan.append(["story driver select", "res://scenes/driver_select.tscn", "story"])
	# (Nov 6) The starters the Demo earns: a Battlesville win, a Basher Park
	# target, a Wheel-Ball win.
	plan.append(["demo earns vincenzo, tyrone, anthony", "", "earn"])


func _next() -> bool:
	step += 1
	f = 0
	if step >= plan.size():
		print("DEMO_SMOKE_DONE")
		return true
	var s: Array = plan[step]
	print("DEMO_SMOKE ", s[0])
	var m := str(s[2])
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
		if not Roster.is_available("samantha") or str(q[-1].get("card", "")) != "TO BE CONTINUED":
			print("DEMO_SMOKE_FAIL Samantha didn't unlock, or the story didn't stop at her (%s)" % [q.map(func(x): return x.get("card", x.get("scene", "")))])
		return false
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
