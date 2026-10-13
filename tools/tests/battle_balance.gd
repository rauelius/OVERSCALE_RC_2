extends SceneTree
## Balance runs for the specials (specials v2): one autopilot AI match on
## the rooftop, then one summary line per match and per car, prefixed
## BAL, for a script to collect. Env as battle_test.gd: DRIVER (the
## player's driver), MAXT (seconds, default 360), TEAMS=1.
## Many matches: for d in noah tyrone ...; do DRIVER=$d godot --headless
##   --path . -s tools/tests/battle_balance.gd --fixed-fps 60 | grep BAL; done
## Lines:
##   BAL match <seconds> <result> <winner id>
##   BAL car <id> lives <left>/<max> kills <n> specials <n> dmg <total> <source>=<dmg>...
##   BAL wreck <victim id> <by id> <source>
##   BAL stun <id> <kind>

var main: Node
var mgr: Node
var f := 0
var hooked := false
var maxt := 360.0


func _initialize() -> void:
	BattleManager.autopilot = true
	if OS.get_environment("TEAMS") == "1":
		BattleManager.match_mode = "teams"
	if OS.has_environment("DRIVER"):
		Roster.selected = Roster.index_of(OS.get_environment("DRIVER"))
	if OS.has_environment("MAXT"):
		maxt = float(OS.get_environment("MAXT"))
	main = load("res://scenes/battle/rooftop.tscn").instantiate()
	root.add_child(main)


func _physics_process(_d: float) -> bool:
	f += 1
	if mgr == null:
		mgr = main.get_node_or_null("BattleManager")
		return false
	var cars: Array = mgr.get("cars")
	if cars.is_empty():
		return false
	if not hooked:
		hooked = true
		for c in cars:
			var r: BattleRig = c.battle
			var id: String = c.driver_id
			r.wrecked_by.connect(func(by, src):
				print("BAL wreck %s %s %s" % [id, by.driver_id if by and by != c else "-", src]))
			r.stunned.connect(func(kind, _s): print("BAL stun %s %s" % [id, kind]))
	var t := f / 60.0
	var done := bool(mgr.get("over"))   # (not the results screen's timer: a lost match waits on it)
	if done or t > maxt:
		var w: Node = mgr.get("winner")
		print("BAL match %.1f %s %s" % [t, mgr.get("result") if done else "timeout", w.driver_id if w else "-"])
		for c in cars:
			var r: BattleRig = c.battle
			var parts: Array[String] = []
			for k in r.damage_by_source:
				parts.append("%s=%d" % [k, int(r.damage_by_source[k])])
			print("BAL car %s lives %d/%d kills %d specials %d dmg %d %s" % [c.driver_id, r.lives, r.max_lives, r.kills, r.specials_used, int(r.damage_dealt), " ".join(parts)])
		return true
	return false
