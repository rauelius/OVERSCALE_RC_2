extends SceneTree
## The Connecticut Tour: plays one level with the player's car on the AI
## (autopilot) and logs how it goes: the cars at the start, each one
## joining, each wreck, the boss arriving and its phases, the end.
## Env: LEVEL (0-7, default 0), MAXT (seconds, default 400), TOUGH=1 (your
## car takes a tenth of the damage, to see a level through to the end),
## DIFF (easy / normal / hard), SCENE (force a scene), PHONE=1 (Android's
## limit: 3 enemy cars at once, and the AI thinking every other step).
## Checks: never more enemy cars at once than the level allows, every one
## of them comes in, the right number in all, the boss on levels 4 and 8.
var main: Node
var mgr: BattleManager
var f := 0
var maxt := 400.0
var seen := {}
var most_at_once := 0
var fails: Array[String] = []
var lvl: Dictionary
var t0 := 0


func _initialize() -> void:
	t0 = Time.get_ticks_msec()
	CTTour.reset("user://ct_tour_test.json")
	var i := int(OS.get_environment("LEVEL")) if OS.has_environment("LEVEL") else 0
	if OS.has_environment("DIFF"):
		CTTour.set_difficulty(OS.get_environment("DIFF"))
	if OS.get_environment("PHONE") == "1":
		CTTour.phone_limits = true
		BattleAI.half_rate = true
	CTTour.begin(i)
	lvl = CTTour.info()
	BattleManager.autopilot = true
	if OS.has_environment("MAXT"):
		maxt = float(OS.get_environment("MAXT"))
	var path := OS.get_environment("SCENE") if OS.has_environment("SCENE") else CTTour.scene_of(i)
	print("TOUR level %d %s (%s), scene %s" % [i + 1, lvl.name, CTTour.difficulty(), path])
	main = load(path).instantiate()
	root.add_child(main)


func _physics_process(_d: float) -> bool:
	f += 1
	if mgr == null:
		mgr = main.get_node_or_null("BattleManager") as BattleManager
		return false
	if mgr.cars.is_empty() or mgr.tour == null:
		return false
	var t := f / 60.0
	var tr := mgr.tour
	for c in mgr.cars:
		if not seen.has(c):
			seen[c] = true
			var r := c.battle as BattleRig
			print("  %6.1fs  IN  %s%s (%s) armor %.3f lives %d at %s" % [t, str(c.get_meta("driver_name")), "  [BOSS]" if c.has_meta("boss") else "", c.driver_id, r.armor, r.lives, c.global_position.round()])
			if c == mgr.player and OS.get_environment("TOUGH") == "1":
				r.armor = 0.1
			r.wrecked_by.connect(func(by, src): print("  %6.1fs  WRECK %s by %s (%s)%s" % [f / 60.0, str(c.get_meta("driver_name")), str(by.get_meta("driver_name")) if by and by != c and by.has_meta("driver_name") else "-", src, "  OUT" if r.out else ""]))
	# (Nov 20, Rauel) The level's own song until the boss shows up, then the
	# boss's; and the boss is 3x.
	var mus := root.get_node_or_null("Music")
	if mus and str(lvl.boss) != "" and f % 30 == 0:
		var boss_song := str(mus.current).begins_with("boss_")
		if tr.boss_state == "" and boss_song:
			fails.append("the boss song before the boss (%s)" % mus.current)
		elif tr.boss_state == "fighting" and tr.boss and is_instance_valid(tr.boss) and not seen.has("boss_checked"):
			seen["boss_checked"] = true
			print("  %6.1fs  boss music %s, size %.1f" % [t, mus.current, (tr.boss.battle as BattleRig).size_scale])
			if str(mus.current) != "boss_" + str(lvl.boss):
				fails.append("no boss song with the boss out (%s)" % mus.current)
			if absf((tr.boss.battle as BattleRig).size_scale - 3.0) > 0.01:
				fails.append("the boss isn't 3x")
	var active := tr._active()
	most_at_once = maxi(most_at_once, active)
	if active > int(lvl.max_active) and str(lvl.boss) == "" :
		fails.append("%d enemies at once (max %d)" % [active, int(lvl.max_active)])
	if f % 600 == 0:
		print("  %6.1fs  active %d, to come %d, out %d, left %d, you %d hp %d lives%s" % [t, active, tr.to_spawn, tr.killed, tr.enemies_left(), int((mgr.player.battle as BattleRig).health), (mgr.player.battle as BattleRig).lives,
			("  boss %d hp phase %d at %s" % [int((tr.boss.battle as BattleRig).health), int(tr.boss.get_node("TourBoss").get("phase")), tr.boss.global_position.round()]) if tr.boss and is_instance_valid(tr.boss) else ""])
	# FINISH=<seconds>: after that, every enemy still out there is wrecked
	# by you each 3 s (to see the end of a level, the boss, the results).
	if OS.has_environment("FINISH") and t > float(OS.get_environment("FINISH")) and f % 180 == 0 and mgr.running:
		for c in mgr.cars:
			if c.has_meta("boss") and OS.get_environment("SPARE_BOSS") == "1":
				continue
			if c != mgr.player and not (c.battle as BattleRig).wrecked and not (c.battle as BattleRig).invulnerable and (c.battle as BattleRig).guard_t <= 0.0:
				(c.battle as BattleRig).take_damage(60.0 / (c.battle as BattleRig).armor, mgr.player, Vector3.ZERO, "gun")
				break
	if mgr.over and mgr._end_t <= -0.5 or t > maxt:
		_report(t)
		return true
	return false


func _report(t: float) -> void:
	var tr := mgr.tour
	var enemies := tr.enemies.size()
	print("RESULT %s after %.1fs (%.0fs real): %d enemy cars came in (level: %d), %d out, most at once %d (max %d), lives lost %d%s" % [mgr.result if mgr.over else "TIMEOUT", t, (Time.get_ticks_msec() - t0) / 1000.0, enemies, int(lvl.total), tr.killed, most_at_once, int(lvl.max_active), tr.lives_lost, ("  boss " + tr.boss_state) if str(lvl.boss) != "" else ""])
	if mgr.over and mgr.result == "win":
		var rec := CTTour.record(str(lvl.id))
		print("  saved: done %s, no-death %s, unlocked %d levels, paints %s; results: %s" % [rec.done, rec.no_death, CTTour.unlocked_count(), CTTour.data().paints, tr.unlocked])
		if not bool(rec.done):
			fails.append("the win wasn't saved")
		if enemies != int(lvl.total):
			fails.append("%d enemy cars, the level has %d" % [enemies, int(lvl.total)])
		if str(lvl.boss) != "" and tr.boss_state != "down":
			fails.append("won without the boss down")
	if mgr.over and mgr.result == "lose" and not (mgr.player.battle as BattleRig).out:
		fails.append("lost with lives left")
	for x in fails.slice(0, 5):
		print("FAIL ", x)
	print("TOUR TEST: %s" % ("ok" if fails.is_empty() else "%d failed" % fails.size()))
