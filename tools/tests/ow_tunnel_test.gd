extends SceneTree
## The open-world test map's loading tunnel (branch open-world, job 1),
## headless: the car is steered along the tunnel (pure pursuit on its path,
## throttle eased in the spirals) from the start; checks that
##   - driving in starts loading Meriden in the background
##   - Meriden is in before the car reaches the gate (it never has to stop)
##   - the car comes out at the far end, back on the highway, upright
##   - Meriden's streets and buildings are in the world
## Run: OW_SCALE=short godot --headless --path . --fixed-fps 60 -s res://tools/tests/ow_tunnel_test.gd
var world: Node
var tunnel: Node
var f := 0
var fails := 0
var ready_f := -1
var max_i := 0
var stopped_at_gate := false
var through_f := -1
var entered_f := -1
var low_speed_t := 0.0


func _initialize() -> void:
	world = load("res://scenes/openworld/ct_world.tscn").instantiate()
	root.add_child(world)


func _ok(c: bool, what: String) -> void:
	print(("PASS  " if c else "FAIL  ") + what)
	if not c:
		fails += 1


func _physics_process(_d: float) -> bool:
	f += 1
	if ready_f < 0:
		if world.get("ready_to_drive"):
			ready_f = f
			tunnel = world.get("places").get_node_or_null("Tunnel")
			_ok(tunnel != null and bool(tunnel.get("built")), "the tunnel is built on the highway")
			if tunnel == null or not bool(tunnel.get("built")):
				quit(1)
			var car: RCCar = world.get("car")
			car.bot = true
		elif f > 3600:
			_ok(false, "the map never got ready")
			quit(1)
		return false
	var car: RCCar = world.get("car")
	var path: PackedVector3Array = tunnel.get("path")
	var p: Vector3 = world.call("car_map_position")
	# Nearest path point (searching a little ahead of the furthest so far).
	var best := max_i
	var bd := INF
	for k in range(maxi(max_i - 10, 0), mini(max_i + 40, path.size())):
		var d := path[k].distance_to(p)
		if d < bd:
			bd = d
			best = k
	if bd < 12.0:
		max_i = maxi(max_i, best)
	if entered_f < 0 and max_i >= int(tunnel.get("entry_i")):
		entered_f = f
	var look := mini(max_i + 6, path.size() - 1)
	var tgt := path[look]
	if max_i >= path.size() - 2:
		tgt = path[path.size() - 1] + (path[path.size() - 1] - path[path.size() - 5]).normalized() * 30.0
	var fwd := -car.global_basis.z
	var to := Vector3(tgt.x - p.x, 0, tgt.z - p.z).normalized()
	var side := Vector3(fwd.x, 0, fwd.z).normalized().cross(Vector3.UP)
	var steer := clampf(to.dot(side) * 4.0, -1.0, 1.0)
	var in_spiral := max_i > 25 and max_i < path.size() - 25
	var thr := 0.62 if in_spiral else 1.0
	car.bot_input = {"accelerate": thr, "steer_left": maxf(-steer, 0.0), "steer_right": maxf(steer, 0.0)}
	if absf(max_i - int(tunnel.get("gate_i"))) < 8 and car.velocity.length() < 2.0:
		low_speed_t += 1.0 / 60.0
		if low_speed_t > 0.5:
			stopped_at_gate = true
	if f % 300 == 0:
		print("  t=%.0fs path %d/%d dist %.1f speed %.1f loading %s town %s" % [(f - ready_f) / 60.0, max_i, path.size(), bd, car.velocity.length(), tunnel.get("loading"), tunnel.get("town") != null])
	if through_f < 0 and max_i >= path.size() - 1:
		through_f = f
	if through_f > 0 and f > through_f + 90 or f - ready_f > 60 * 120:
		var secs := (through_f - entered_f) / 60.0 if through_f > 0 else -1.0
		_ok(entered_f > 0 and int(tunnel.get("load_ms")) >= 0, "driving in loaded Meriden in the background (%d ms)" % int(tunnel.get("load_ms")))
		_ok(not stopped_at_gate, "Meriden was in before the car reached the gate")
		_ok(through_f > 0, "the car came out the far end (%.0f s underground)" % secs)
		var end := path[path.size() - 1]
		_ok(p.distance_to(end) < 60.0 and car.global_basis.y.y > 0.8 and car.global_position.y > (world.get("map") as OWMap).height_at(p.x, p.z) - 1.0, "out on the highway again, upright and on top of the ground")
		var town: Node = tunnel.get("town")
		_ok(town != null and int(town.get("building_count")) > 0 and (world.get("roads") as OWRoads).roads.any(func(r): return str(r.group).begins_with("town:")), "Meriden's streets and %d buildings are in the world" % (int(town.get("building_count")) if town else 0))
		print("OW TUNNEL TEST: %d failed" % fails)
		quit(1 if fails else 0)
	return false
