extends SceneTree
## Online BattlesVille between copies of the game on this computer (run by
## tools/tests/net_battle_test.sh: a host and joiners). Nov 7, part 1.
## Env: NET=host|join  PLAYERS  ARENA  BOTS  MAX  OUT  DRIVER
## Every copy's car drives itself (BattleAI). To get to an end without
## cross-computer damage (part 2), each copy wrecks its own cars on a
## timer: the joiners their car (all its lives) from WRECK_AT seconds into
## the match; the host its computer cars from WRECK_AT too. The host's car
## is left: everyone must agree it won, on every car's lives and wrecks,
## and the other cars must have moved smoothly.
## FIGHT=1 (part 2): no timer; the cars fight it out across computers
## (shots, missiles, mines). Everyone must agree on the winner, every car's
## lives, kills and damage, and cars must have been hurt by other computers.

var net: Node
var role := ""
var started := false
var mgr: BattleManager
var t := 0.0
var max_t := 200.0
var out := ""
var over_at := -1.0
var fight_t := 0.0
var wreck_at := 8.0
var last_pos := {}
var hops := {}
var frames := {}
var wrecks_sent := 0
var _begun := false
var fight := false


func _initialize() -> void:
	role = OS.get_environment("NET")
	out = OS.get_environment("OUT")
	if OS.get_environment("MAX") != "":
		max_t = float(OS.get_environment("MAX"))
	fight = OS.get_environment("FIGHT") == "1"
	if OS.get_environment("WRECK_AT") != "":
		wreck_at = float(OS.get_environment("WRECK_AT"))
	var drv := OS.get_environment("DRIVER") if OS.get_environment("DRIVER") != "" else ("samantha" if role == "host" else "noah")
	Roster.selected = Roster.index_of(drv)
	Garage.selected = Garage.pool_for(Roster.current())[0]
	Garage.paint = Color(0, 0, 0, 0)
	BattleManager.autopilot = true
	if OS.get_environment("LIVES") != "":
		BattleManager.net_lives_override = int(OS.get_environment("LIVES"))
	net = root.get_node("Net")


func _begin() -> void:
	if role == "host":
		print("NET host: ", error_string(net.host()))
		net.set_options({"mode": "battle", "arena": OS.get_environment("ARENA") if OS.get_environment("ARENA") != "" else "rooftop",
			"bots": int(OS.get_environment("BOTS")) if OS.get_environment("BOTS") != "" else 2})
	else:
		print("NET join: ", error_string(net.join("127.0.0.1")))
	net.session_ended.connect(func(why): print("NET session ended: ", why))


func _process(delta: float) -> bool:
	if not _begun:
		_begun = true
		_begin()
		return false
	t += delta
	if t > max_t:
		print("NET TIMEOUT at %.0f s" % t)
		_report(false)
		return true
	if role == "host" and not started:
		var want := int(OS.get_environment("PLAYERS")) if OS.get_environment("PLAYERS") != "" else 2
		if net.players.size() >= want:
			started = true
			print("NET players in: ", net.players.size(), " -> starting")
			net.start_race()
	if mgr == null or not is_instance_valid(mgr) or not mgr.is_inside_tree():
		mgr = get_first_node_in_group("battle_manager") as BattleManager
	if mgr == null or mgr.net == null:
		return false
	if mgr.running:
		fight_t += delta
		if fight_t > wreck_at and not fight:
			_wreck_mine()
	if mgr.over:
		if over_at < 0.0:
			over_at = t
			print("NET match over at %.1f s: %s" % [t, mgr.result])
		elif t - over_at > 2.0 and _final.is_empty():
			_final = _result(true)   # (before anyone leaves: a car that left counts as out)
		elif (role == "host" and t - over_at > 7.0) or (role != "host" and t - over_at > 4.0):
			_write(_final)
			return true
	return false


## Our cars, wrecked one life at a time (the joiner: its player; the host:
## its computer cars).
func _wreck_mine() -> void:
	for c in mgr.cars:
		if not mgr.net.is_mine(c):
			continue
		if role == "host" and c == mgr.player:
			continue
		var rig := c.battle as BattleRig
		if rig.wrecked or rig.out or rig.guard_t > 0.0:
			continue
		if rig.instant_wreck(null, "test"):
			wrecks_sent += 1


func _physics_process(delta: float) -> bool:
	if mgr == null or not is_instance_valid(mgr) or mgr.net == null or not mgr.running:
		return false
	var nb: NetBattle = mgr.net
	for i in nb.cars.size():
		var c := nb.cars[i] as RCCar
		if not is_instance_valid(c) or not c.net_puppet or not c.is_inside_tree() or (c.battle as BattleRig).wrecked:
			last_pos.erase(i)
			continue
		var p := c.global_position
		if last_pos.has(i):
			var moved := (p - (last_pos[i] as Vector3)).length()
			var expect := c.velocity.length() * delta
			frames[i] = int(frames.get(i, 0)) + 1
			if moved > expect * 2.5 + 0.35 and moved < NetBattle.SNAP_DIST:
				hops[i] = int(hops.get(i, 0)) + 1
		last_pos[i] = p
	return false


var _final := {}


func _report(ok: bool) -> void:
	_write(_result(ok))


func _write(res: Dictionary) -> void:
	print("NET RESULT ", JSON.stringify(res))
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(JSON.stringify(res, "  "))
		f.close()


func _result(ok: bool) -> Dictionary:
	var res := {"role": role, "ok": ok and mgr != null and mgr.over, "time": t, "wrecks_sent": wrecks_sent}
	if mgr and mgr.net:
		var nb: NetBattle = mgr.net
		res["result"] = mgr.result
		res["winner"] = nb.id_of(mgr.winner) if mgr.winner else -1
		res["me"] = nb.id_of(mgr.player)
		res["shots_in"] = nb.shots_in
		var cars := []
		for i in nb.cars.size():
			var c := nb.cars[i] as RCCar
			var rig := c.battle as BattleRig
			cars.append({"id": i, "name": str(net.roster[i].name), "mine": nb.mine(i), "lives": rig.lives, "out": rig.out,
				"kills": rig.kills, "dealt": snappedf(rig.damage_dealt, 0.1), "hops": int(hops.get(i, 0)), "frames": int(frames.get(i, 0))})
		res["cars"] = cars
		res["snaps_in"] = nb.snaps_in
		res["events_in"] = nb.events_in.duplicate()
	return res
