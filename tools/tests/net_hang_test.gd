extends SceneTree
## Online Basher Park Hang-Out (Nov 8) between copies of the game on this
## computer (run by tools/tests/net_hang_test.sh: a host and joiners).
## Env: NET=host|join  PLAYERS  PARK  RUN_SECONDS (the run)  OUT  DRIVER  JOIN_NO
## Each copy drives its car about and banks a combo every 3 s (the host
## 1,000 points, joiner 1 700, joiner 2 400...). Everyone must start and end
## together, agree on every player's final score and the order, see the
## others' cars move smoothly (as ghosts: no collisions), and get the results.

var net: Node
var role := ""
var started := false
var mgr: StuntManager
var hang: Node
var t := 0.0
var max_t := 200.0
var out := ""
var _begun := false
var _bank_t := 0.0
var _each := 1000
var go_seen := -1.0
var end_seen := -1.0
var results_at := -1.0
var last_pos := {}
var hops := {}
var frames := {}
var _steer := 0.0


func _initialize() -> void:
	role = OS.get_environment("NET")
	out = OS.get_environment("OUT")
	if OS.get_environment("MAX") != "":
		max_t = float(OS.get_environment("MAX"))
	StuntManager.test_seconds = float(OS.get_environment("RUN_SECONDS")) if OS.get_environment("RUN_SECONDS") != "" else 40.0
	var drv := OS.get_environment("DRIVER") if OS.get_environment("DRIVER") != "" else ("samantha" if role == "host" else "noah")
	Roster.selected = Roster.index_of(drv)
	Garage.selected = Garage.pool_for(Roster.current())[0]
	Garage.paint = Color(0, 0, 0, 0)
	_each = 1000 if role == "host" else 1000 - 300 * int(OS.get_environment("JOIN_NO") if OS.get_environment("JOIN_NO") != "" else "1")
	net = root.get_node("Net")


func _begin() -> void:
	if role == "host":
		print("NET host: ", error_string(net.host()))
		net.set_options({"mode": "basher", "park": OS.get_environment("PARK") if OS.get_environment("PARK") != "" else "airport"})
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
			net.start_race()
	if mgr == null or not is_instance_valid(mgr):
		mgr = get_first_node_in_group("stunt_manager") as StuntManager
		hang = null
		return false
	if hang == null:
		hang = mgr.get("hang")
		return false
	if hang.get("net") == null:
		return false
	var nh: NetHang = hang.get("net")
	if go_seen < 0.0 and nh.go_time >= 0.0:
		go_seen = nh.go_time
	if mgr.running:
		# Drive about, and bank a combo now and then.
		_steer = clampf(_steer + randf_range(-0.2, 0.2), -0.6, 0.6)
		mgr.car.bot_input = {"accelerate": 0.7, "steer_left": maxf(_steer, 0.0), "steer_right": maxf(-_steer, 0.0)}
		_bank_t += delta
		if _bank_t >= 3.0:
			_bank_t = 0.0
			mgr._on_banked(_each, _each, 1, ["TEST"])
	elif end_seen < 0.0 and go_seen >= 0.0 and mgr.time_left <= 0.0:
		end_seen = float(net.host_time())
	if results_at < 0.0 and hang.get("_results") != null:
		results_at = t
		print("NET results at %.1f s" % t)
	if results_at >= 0.0 and t - results_at > (6.0 if role == "host" else 3.0):
		_report(true)
		return true
	return false


func _physics_process(delta: float) -> bool:
	if hang == null or hang.get("net") == null:
		return false
	var nh: NetHang = hang.get("net")
	for id in nh.cars:
		var c := nh.car_of(id)
		if c == null or not c.net_puppet:
			continue
		var p := c.global_position
		if last_pos.has(id):
			var moved := (p - (last_pos[id] as Vector3)).length()
			var expect := c.velocity.length() * delta
			frames[id] = int(frames.get(id, 0)) + 1
			if moved > expect * 2.5 + 0.35 and moved < NetHang.SNAP_DIST:
				hops[id] = int(hops.get(id, 0)) + 1
		last_pos[id] = p
	return false


func _report(ok: bool) -> void:
	var res := {"role": role, "ok": ok and results_at >= 0.0, "time": t, "go": go_seen, "end": end_seen}
	if hang:
		var order: Array = hang.call("_ranked")
		var rows := []
		for m in order:
			rows.append([hang.call("_name_of", m), int(m.score)])
		res["results"] = rows
		var nh: NetHang = hang.get("net")
		if nh:
			res["me"] = nh.my_id
			res["snaps_in"] = nh.snaps_in
			res["events_in"] = nh.events_in
			var ghosts := {}
			for id in nh.cars:
				var c := nh.car_of(id)
				if c and c.net_puppet:
					ghosts[str(id)] = {"layer": c.collision_layer, "mask": c.collision_mask, "hops": int(hops.get(id, 0)), "frames": int(frames.get(id, 0))}
			res["ghosts"] = ghosts
	print("NET RESULT ", JSON.stringify(res))
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(JSON.stringify(res, "  "))
		f.close()
