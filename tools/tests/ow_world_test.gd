extends SceneTree
## Open-world test map (branch open-world, job 1), headless:
##   1. the map loads at the scale in OW_SCALE (story, full or short; default story)
##   2. the ground round the start is built and solid; the car is placed on it
##   3. the car drives (throttle and boost held, steering along the road it
##      starts on, turned round so it heads away from the loading tunnel,
##      which has its own test) for SECS seconds: it stays on the ground,
##      chunks keep coming, and on the full map the world shifts back under it
## Run: OW_SCALE=full godot --headless --path . --fixed-fps 60 -s res://tools/tests/ow_world_test.gd
var world: Node
var f := 0
var fails := 0
var ready_f := -1
var secs := 40.0
var min_y := INF
var start_map := Vector3.ZERO
var far_f := 0
var t0 := 0
var turned := false
var floor_ticks := 0
var ticks := 0
var falls := 0


func _initialize() -> void:
	secs = float(OS.get_environment("SECS")) if OS.has_environment("SECS") else 40.0
	t0 = Time.get_ticks_msec()
	world = load("res://scenes/openworld/ct_world.tscn").instantiate()
	root.add_child(world)


func _ok(c: bool, what: String) -> void:
	print(("PASS  " if c else "FAIL  ") + what)
	if not c:
		fails += 1


func _physics_process(_d: float) -> bool:
	f += 1
	var car: RCCar = world.get("car")
	if car == null:
		return false
	if ready_f < 0:
		if bool(world.get("ready_to_drive")) and not turned:
			# Turn round: away from the tunnel just ahead.
			turned = true
			var c: RCCar = world.get("car")
			var at: Vector3 = world.call("car_map_position")
			world.call("teleport", Transform3D(c.global_basis.rotated(Vector3.UP, PI), at + Vector3.UP * 0.3))
		elif bool(world.get("ready_to_drive")):
			ready_f = f
			_ok(true, "%s map: ground under the start built in %.1f s (%d chunks)" % [world.get("map").scale_name, (Time.get_ticks_msec() - t0) / 1000.0, world.get("terrain").built_count])
			start_map = world.call("car_map_position")
			car.bot = true
			car.bot_input = {"accelerate": 1.0, "boost": 1.0}
			car._set_boost(100.0)
		elif f > 60 * 60:
			_ok(false, "ground under the start never got built")
			quit(1)
		return false
	var t := (f - ready_f) / 60.0
	if t > 1.0:
		ticks += 1
		if car.is_on_floor():
			floor_ticks += 1
		# Nothing solid under the car within 40 units: it's fallen through.
		var q := PhysicsRayQueryParameters3D.create(car.global_position + Vector3.UP * 0.5, car.global_position + Vector3.DOWN * 40.0)
		q.exclude = [car.get_rid()]
		if car.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			falls += 1
	car._set_boost(100.0)
	# Steer along the nearest road ahead.
	var roads: OWRoads = world.get("roads")
	var p: Vector3 = world.call("car_map_position")
	var near := roads.nearest(p.x, p.z, 60.0)
	if not near.is_empty():
		var pts: PackedVector3Array = roads.roads[near[0]].pts
		var fwd := -car.global_basis.z
		var i: int = near[1]
		var ahead_i := mini(i + 6, pts.size() - 1)
		var back_i := maxi(i - 6, 0)
		var a := pts[ahead_i]
		var b := pts[back_i]
		var tgt := a if Vector3(a.x - p.x, 0, a.z - p.z).dot(fwd) > Vector3(b.x - p.x, 0, b.z - p.z).dot(fwd) else b
		var to := Vector3(tgt.x - p.x, 0, tgt.z - p.z).normalized()
		var side := fwd.cross(Vector3.UP).normalized()
		var steer := clampf(to.dot(side) * 3.0, -1.0, 1.0)
		car.bot_input["steer_left"] = maxf(-steer, 0.0)
		car.bot_input["steer_right"] = maxf(steer, 0.0)
	if f % 300 == 0:
		print("  t=%.0fs map %s local %s speed %.1f chunks %d jobs %d shifts %d fps %d" % [t, p.round(), car.global_position.round(), car.velocity.length(), world.get("terrain").get_child_count(), world.get("terrain").pending(), world.get("shifts"), Engine.get_frames_per_second()])
	if t >= secs:
		var dist := Vector2(p.x - start_map.x, p.z - start_map.z).length()
		_ok(dist > secs * 15.0, "drove %.0f units in %.0f s" % [dist, secs])
		_ok(falls == 0 and floor_ticks > ticks * 0.8, "stayed on the ground (on a surface %d%% of the time, never over nothing)" % (100 * floor_ticks / maxi(ticks, 1)))
		var terr: OWTerrain = world.get("terrain")
		_ok(int(terr.get("trees_count")) > 1000, "trees on the near ground (%d)" % int(terr.get("trees_count")))
		_ok(absf(car.global_position.x) < world.SHIFT_AT + 200 and absf(car.global_position.z) < world.SHIFT_AT + 200, "the car stays near the origin (%s), %d world shifts" % [car.global_position.round(), world.get("shifts")])
		print("OW WORLD: %d failed" % fails)
		quit(1 if fails else 0)
	return false
