extends SceneTree
## Battlesville: four AI cars (the player's too: autopilot) fight it out on
## the rooftop until one is left. Logs wrecks, specials, damage, and where
## everyone is every few seconds (are they stuck? did they find pickups?).
## Env: ARENA (scene), MAXT (seconds, default 300), DRIVER (player's id),
## TEAMS=1 (2 v 2).
var main: Node
var mgr: Node
var f := 0
var hooked := false
var maxt := 300.0
var events: Array[String] = []
var last_pos := {}
var still := {}


func _initialize() -> void:
	BattleManager.autopilot = true
	if OS.get_environment("TEAMS") == "1":
		BattleManager.match_mode = "teams"
	if OS.has_environment("DRIVER"):
		Roster.selected = Roster.index_of(OS.get_environment("DRIVER"))
	if OS.has_environment("MAXT"):
		maxt = float(OS.get_environment("MAXT"))
	main = load(OS.get_environment("ARENA") if OS.has_environment("ARENA") else "res://scenes/battle/rooftop.tscn").instantiate()
	root.add_child(main)


func _physics_process(_d: float) -> bool:
	f += 1
	if mgr == null:
		mgr = main.get_node_or_null("BattleManager")
		return false
	var cars: Array = mgr.get("cars")
	if cars.is_empty():
		return false
	var t := f / 60.0
	if not hooked:
		hooked = true
		for c in cars:
			var r: Node = c.battle
			var nm := str(c.get_meta("driver_name"))
			r.connect("wrecked_by", func(by, src):
				if src == "drop" and OS.has_environment("BAI_TRACE"):
					var ai: Node = c.get_node_or_null("BattleAI")
					if ai:
						print("TRACE %s:" % nm)
						for l in ai.get("trace").slice(-24 if OS.get_environment("BAI_TRACE") != "drop" else -60):
							print("    ", l)
				events.append("%6.1fs  WRECK %s by %s (%s) at %s" % [t_now(), nm, str(by.get_meta("driver_name")) if by and by != c else "-", src, (c as Node3D).global_position.round()]))
			r.connect("special_fired", func(n): events.append("%6.1fs  %s fires %s" % [t_now(), nm, n]))
			print("  %s (%s) team %d armor %.2f mass %.2f max %.1f at %s" % [nm, c.driver_id, int(r.get("team")), float(r.get("armor")), c.mass, c.max_speed, (c as Node3D).global_position.round()])
	if OS.has_environment("DBG") and f % int(OS.get_environment("DBGN") if OS.has_environment("DBGN") else "30") == 0 and t > float(OS.get_environment("DBG0") if OS.has_environment("DBG0") else "6") and t < float(OS.get_environment("DBG")):
		for c in cars:
			if OS.has_environment("DBGC") and str(c.get_meta("driver_name")) != OS.get_environment("DBGC") and cars.find(c) != int(OS.get_environment("DBGC")):
				continue
			var ai: Node = c.get_node_or_null("BattleAI")
			print("  %5.1f %s %s spd %.1f in %s via %s goal %s up %.2f floor %s" % [t, str(c.get_meta("driver_name")).substr(0, 5), c.global_position.round(), c.speed, c.bot_input, ai.get("_via"), (ai.get("goal") as Vector3).round(), c.global_basis.y.y, c.is_on_floor()])
	if f % 300 == 0:
		var line := "%5.0fs " % t
		for c in cars:
			var r: Node = c.battle
			var p := (c as Node3D).global_position
			var moved := p.distance_to(last_pos.get(c, p + Vector3.ONE * 99))
			last_pos[c] = p
			if not bool(r.get("wrecked")):
				still[c] = int(still.get(c, 0)) + (1 if moved < 3.0 else 0)
			var ai: Node = c.get_node_or_null("BattleAI")
			if moved < 3.0 and not bool(r.get("wrecked")) and OS.has_environment("BAI_TRACE") and int(still.get(c, 0)) == 3:
				var ai2: Node = c.get_node_or_null("BattleAI")
				print("STUCK %s:" % str(c.get_meta("driver_name")))
				for l in ai2.get("trace").slice(-8):
					print("    ", l)
			line += " | %s %3d hp %s %s %s" % [str(c.get_meta("driver_name")).substr(0, 6), int(r.get("health")), p.round(), ai.get("mode") if ai else "", "WRECK" if bool(r.get("wrecked")) else ("STILL" if moved < 3.0 else "")]
		print(line)
		for e in events:
			print(e)
		events.clear()
	if bool(mgr.get("over")) and float(mgr.get("_end_t")) <= 0.0:
		for e in events:
			print(e)
		print("RESULT: %s  winner %s  finisher %s  at %.1fs" % [mgr.get("result"), str(mgr.get("winner").get_meta("driver_name")) if mgr.get("winner") else "-", mgr.get("finisher"), t])
		for c in mgr.call("placings"):
			var r: Node = c.battle
			print("   %-10s kills %d  damage %4d  specials %d  health %d  still-checks %d" % [str(c.get_meta("driver_name")), int(r.get("kills")), int(r.get("damage_dealt")), int(r.get("specials_used")), int(r.get("health")), int(still.get(c, 0))])
		return true
	if t > maxt:
		for e in events:
			print(e)
		print("TIMEOUT at %.0fs" % t)
		return true
	return false


func t_now() -> float:
	return f / 60.0
