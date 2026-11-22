extends SceneTree
## Out of bounds and the rescue drone (Oct 11, scripts/rescue_drone.gd).
##   timeout 590 $G --headless --path . --fixed-fps 60 --script res://tools/tests/oob_test.gd
## env TRACKS (default "backyard_canyon,hammonasset_beach"), PARKS (default
## "daffodil,airport"); "none" for either skips it.
## Racing, on each track (a race against the AI):
##   1. off the road: the car is put down on open ground well beside the
##      main road, moving -> the drone is on its way within 2 s (Nov 21: it
##      waits 1.5 s on the ground off the road), the car is
##      put back (2.0 - 3.4 s later) at its respawn point, on the road
##   2. fell onto an earlier part: after driving 200 m on the main road
##      (no rescue meanwhile), the car is dropped onto the road 100 m back
##      -> rescued within 1.2 s
##   3. two at once: drones for you and an AI racer together -> both put
##      back, once each, and the drones gone
## Basher Park, on each park:
##   4. after driving off from the start, over the edge on the ground (open
##      ground outside the bounds) -> rescued within 0.5 s, put back in
##      bounds at the latest breadcrumb well inside, the clock still running
##   5. into the void (beyond the edge, nothing below) -> rescued before it
##      falls to the kill height (skipped if there's ground everywhere)
##   6. a park with a DropReset (East Haven's water): dropped into it -> the
##      splash and its reset, no drone
## Ends with "OOB TEST: n passed, m failed".

const RescueDrone := preload("res://scripts/rescue_drone.gd")

var tracks: PackedStringArray
var parks: PackedStringArray
var main: Node
var car: RCCar
var rm: Node
var mgr: Node
var f := 0
var step := ""
var t0 := 0
var passed := 0
var failed := 0
var level_i := -1
var racing := true
var respawns := 0
var drone_f := -1
var release_f := -1
var mark := 0.0
var bot: RCCar
var bot_respawns := 0
var clock0 := 0.0
var lowest := 0.0
var expect := Vector3.ZERO
var black := 0.0


func _initialize() -> void:
	var tv := OS.get_environment("TRACKS")
	var pv := OS.get_environment("PARKS")
	tracks = (tv if tv != "" else "backyard_canyon,hammonasset_beach").split(",", false)
	parks = (pv if pv != "" else "daffodil,airport").split(",", false)
	if tv == "none":
		tracks = PackedStringArray()
	if pv == "none":
		parks = PackedStringArray()
	OS.set_environment("INTRO", "0")
	OS.set_environment("NO_REPLAY", "1")
	_next_level()


func _ok(cond: bool, what: String) -> void:
	if cond:
		passed += 1
		print("  PASS ", what)
	else:
		failed += 1
		print("  FAIL ", what)


func _next_level() -> void:
	if main:
		main.queue_free()
		main = null
	level_i += 1
	var n := tracks.size() + parks.size()
	if level_i >= n:
		step = "done"
		return
	racing = level_i < tracks.size()
	if racing:
		RaceSetup.mode = "race"
		var id := tracks[level_i]
		print("== %s (race)" % id)
		main = (load("res://scenes/tracks/%s.tscn" % id) as PackedScene).instantiate()
		root.add_child(main)
		car = main.get_node("Car")
		rm = main.get_node("RaceManager")
		step = "wait_go"
	else:
		var id := parks[level_i - tracks.size()]
		print("== %s (Basher Park)" % id)
		main = (load("res://scenes/basher/%s.tscn" % id) as PackedScene).instantiate()
		root.add_child(main)
		car = null
		step = "wait_run"
	t0 = f


func _go(s: String) -> void:
	step = s
	t0 = f


func _on_respawned() -> void:
	respawns += 1
	if release_f < 0:
		release_f = f


func _drones() -> int:
	return main.find_children("RescueDrone*", "", true, false).size()


func _release_all() -> void:
	for a in ["accelerate", "brake", "steer_left", "steer_right", "boost", "jump"]:
		Input.action_release(a)


func _autopilot() -> void:
	var route := rm.get("main_route") as Path3D
	var c := route.curve
	var off := c.get_closest_offset(route.to_local(car.global_position))
	var target := route.to_global(c.sample_baked(fposmod(off + maxf(16.0, car.velocity.length() * 0.45), c.get_baked_length())))
	var fwd := -car.global_basis.z
	var to := target - car.global_position
	var up := car.global_basis.y
	to -= up * to.dot(up)
	var ang := fwd.signed_angle_to(to.normalized(), up)
	var s := clampf(ang * 2.5, -1.0, 1.0)
	Input.action_press("accelerate")
	Input.action_release("steer_left")
	Input.action_release("steer_right")
	if s > 0.05:
		Input.action_press("steer_left", s)
	elif s < -0.05:
		Input.action_press("steer_right", -s)


## Open ground well beside the main road (not a road, about road level).
func _off_road_spot() -> Variant:
	var route := rm.get("main_route") as Path3D
	var c := route.curve
	var len := c.get_baked_length()
	var space := car.get_world_3d().direct_space_state
	var d := 40.0
	while d < len - 40.0:
		var p := route.to_global(c.sample_baked(d))
		var q := route.to_global(c.sample_baked(d + 2.0))
		var side := (q - p).cross(Vector3.UP).normalized()
		var half := float(route.call("width_at", d)) * 0.5 if route.has_method("width_at") else 6.0
		for sgn in [1.0, -1.0]:
			var at: Vector3 = p + side * sgn * (half + 16.0)   # (Nov 21: the off-road margin is 8 m)
			var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 6.0, at + Vector3.DOWN * 6.0)
			var hit := space.intersect_ray(ray)
			if hit.is_empty() or (hit.normal as Vector3).y < 0.9:
				continue
			var hp: Vector3 = hit.position
			var spot := hp + Vector3.UP * 0.4
			if not rm.call("_far_from_roads", spot):
				continue
			var n := hit.collider as Node
			var on_road := false
			while n:
				if String(n.name) == "Roads":
					on_road = true
				n = n.get_parent()
			if on_road:
				continue
			# Nothing solid in the way just above (a car fits there).
			var box := PhysicsShapeQueryParameters3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(2.0, 1.0, 3.0)
			box.shape = bs
			box.transform = Transform3D(Basis.IDENTITY, hp + Vector3.UP * 0.9)
			if not space.intersect_shape(box, 1).is_empty():
				continue
			return [spot, side * sgn]
		d += 37.0
	return null


func _physics_process(_d: float) -> bool:
	f += 1
	var e := f - t0
	match step:
		"done":
			print("OOB TEST: %d passed, %d failed" % [passed, failed])
			return true
		# ---------------------------------------------------- racing
		"wait_go":
			if int(rm.get("state")) == 1 and e > 30:
				car.respawned.connect(_on_respawned)
				_go("drive_in")
			elif e > 60 * 20:
				_ok(false, "race started")
				_next_level()
		"drive_in":
			_autopilot()
			if e > 150:
				_release_all()
				var spot: Variant = _off_road_spot()
				if spot == null:
					_ok(false, "found open ground beside the road")
					_go("fell_setup")
					return false
				var at: Vector3 = spot[0]
				var dir: Vector3 = spot[1]
				respawns = 0
				release_f = -1
				drone_f = -1
				car.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), at)
				car.velocity = dir * 4.0   # (Nov 21: was 20; it bounced off barriers back into the 8 m margin)
				car.speed = 4.0
				car.reset_physics_interpolation()
				print("  put off the road at %s" % at.round())
				_go("off_wait")
		"off_wait":
			if drone_f < 0 and RescueDrone.busy(car):
				drone_f = f
			if release_f >= 0 and e > release_f - t0 + 30:
				_ok(drone_f >= 0 and drone_f - t0 <= 120, "off the road: drone sent after %.2f s" % ((drone_f - t0) / 60.0))
				var took := (release_f - drone_f) / 60.0
				_ok(took >= 2.0 and took <= 3.4, "off the road: car put back %.2f s after the drone came" % took)
				var near := car.global_position.distance_to(car.respawn_point().origin)
				_ok(respawns == 1, "off the road: one respawn (%d)" % respawns)
				_ok(not rm.call("_far_from_roads", car.global_position), "off the road: back on the road (%.1f m from its respawn point at %s)" % [near, car.respawn_point().origin.round()])
				_go("fell_setup")
			elif e > 60 * 6:
				_ok(false, "off the road: rescued within 6 s (drone %s, respawns %d)" % [drone_f >= 0, respawns])
				_go("fell_setup")
		"fell_setup":
			mark = rm.call("_offset_of", car.global_position)
			respawns = 0
			_go("fell_drive")
		"fell_drive":
			_autopilot()
			var route := rm.get("main_route") as Path3D
			var len := route.curve.get_baked_length()
			var off: float = rm.call("_offset_of", car.global_position)
			var gone := fposmod(off - mark, len)
			if gone > len * 0.8:
				gone = 0.0
			if gone > 200.0 or e > 60 * 25:
				_release_all()
				_ok(respawns == 0, "driving the main road: no rescue (%d, %.0f m driven)" % [respawns, gone])
				var back := fposmod(off - 100.0, len)
				var p := route.to_global(route.curve.sample_baked(back))
				var q := route.to_global(route.curve.sample_baked(fposmod(back + 2.0, len)))
				car.global_transform = Transform3D(Basis.looking_at((q - p).normalized(), Vector3.UP), p + Vector3.UP * 2.5)
				car.velocity = (q - p).normalized() * 15.0
				car.speed = 15.0
				car.reset_physics_interpolation()
				print("  dropped onto the road 100 m back at %s" % p.round())
				respawns = 0
				release_f = -1
				drone_f = -1
				_go("fell_wait")
		"fell_wait":
			if drone_f < 0 and RescueDrone.busy(car):
				drone_f = f
			if drone_f >= 0 and release_f >= 0 and e > release_f - t0 + 30:
				_ok(drone_f - t0 <= 72, "fell back: drone sent after %.2f s" % ((drone_f - t0) / 60.0))
				_ok(respawns == 1, "fell back: put back once (%d)" % respawns)
				_go("two_start")
			elif e > 60 * 6:
				_ok(false, "fell back: rescued within 6 s (drone %s)" % (drone_f >= 0))
				_go("two_start")
		"two_start":
			bot = null
			for r in rm.get("racers"):
				var c := r.car as RCCar
				if c != car and c.since_respawn() > 2.0 and c.is_on_floor():
					bot = c
					break
			if bot == null:
				_ok(false, "two at once: a bot to fetch")
				_next_level()
				return false
			bot_respawns = 0
			bot.respawned.connect(func(): bot_respawns += 1)
			respawns = 0
			var a: Node = RescueDrone.rescue(car)
			var b: Node = RescueDrone.rescue(bot)
			var again: Node = RescueDrone.rescue(car)
			_ok(a != null and b != null and again == null, "two at once: two drones sent (a second for the same car refused)")
			_go("two_wait")
		"two_wait":
			_autopilot()
			if e == 60 * 5:
				_release_all()
				_ok(respawns == 1 and bot_respawns == 1, "two at once: both put back once (you %d, bot %d)" % [respawns, bot_respawns])
				_ok(car.collision_layer != 0 and bot.collision_layer != 0, "two at once: both solid again")
			if e == 60 * 7:
				_ok(_drones() == 0, "two at once: the drones are gone (%d left)" % _drones())
				_next_level()
		# ---------------------------------------------------- Basher Park
		"wait_run":
			if mgr == null or not is_instance_valid(mgr) or not main.is_ancestor_of(mgr):
				mgr = main.get_tree().get_first_node_in_group("stunt_manager")
			if mgr and bool(mgr.get("running")) and e > 30:
				car = mgr.get("car")
				car.respawned.connect(_on_respawned)
				var b: PackedVector2Array = mgr.get("bounds")
				print("  bounds: %d points%s" % [b.size(), " (set in the scene)" if (mgr.get("bounds_polygon") as PackedVector2Array).size() >= 3 else " (worked out)"])
				_ok(b.size() >= 3 and mgr.call("in_bounds", car.global_position), "park: has bounds, the start is inside")
				_go("bp_drive")
			elif e > 60 * 12:
				_ok(false, "park: run started")
				_next_level()
		"bp_drive":
			Input.action_press("accelerate")
			if e > 200:
				_release_all()
				var spot: Variant = _outside_spot(true)
				if spot == null:
					# (Oct 14: the edge is the fence now; Mark Twain Manor has
					# no ground past its fence, only the void.)
					print("  (no open ground past this park's edge; skipped)")
					_go("bp_void")
					return false
				var at: Vector3 = spot[0]
				var dir: Vector3 = spot[1]
				respawns = 0
				release_f = -1
				drone_f = -1
				clock0 = mgr.get("time_left")
				var safe: Transform3D = mgr.call("_safe_spot")
				expect = safe.origin
				print("  breadcrumbs: %d, back to %s (%s)" % [(mgr.get("_crumbs") as Array).size(), expect.round(), "the start" if safe == car.respawn_point() else "the latest one well inside"])
				car.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), at)
				car.velocity = dir * 15.0
				car.speed = 15.0
				car.reset_physics_interpolation()
				print("  put outside the edge at %s" % at.round())
				_go("bp_wait")
		"bp_wait":
			if drone_f < 0 and RescueDrone.busy(car):
				drone_f = f
				black = 0.0
			if RescueDrone.busy(car):
				var d: Node = car.get_meta("rescue_drone")
				var cr: Variant = d.get("_black")
				if cr is ColorRect:
					black = maxf(black, (cr as ColorRect).color.a)
			if release_f >= 0 and e > release_f - t0 + 40:
				_ok(drone_f >= 0 and drone_f - t0 <= 30, "park ground: drone sent after %.2f s" % ((drone_f - t0) / 60.0))
				_ok(respawns == 1, "park ground: put back once (%d) %.2f s after the drone came" % [respawns, (release_f - drone_f) / 60.0])
				_ok(mgr.call("in_bounds", car.global_position), "park ground: back in bounds at %s (%.0f m inside), on the ground: %s" % [car.global_position.round(), mgr.call("inset", car.global_position), car.is_on_floor()])
				_ok(black > 0.99, "park ground: the screen faded to black (%.2f) and back" % black)
				_ok(car.global_position.distance_to(expect) < 12.0, "park ground: put down at the safe spot (%.1f m from it after 0.7 s)" % car.global_position.distance_to(expect))
				_ok(float(mgr.get("time_left")) < clock0 - 2.0, "park ground: the run clock kept going (%.1f -> %.1f)" % [clock0, mgr.get("time_left")])
				_go("bp_void")
			elif e > 60 * 6:
				_ok(false, "park ground: rescued within 6 s (drone %s, respawns %d)" % [drone_f >= 0, respawns])
				_go("bp_void")
		"bp_void":
			var spot: Variant = _outside_spot(false)
			if spot == null:
				print("  (no void beside this park: ground all round; skipped)")
				_next_level()
				return false
			var at: Vector3 = spot[0]
			respawns = 0
			release_f = -1
			drone_f = -1
			lowest = at.y
			car.global_transform = Transform3D(Basis.looking_at(spot[1], Vector3.UP), at)
			car.velocity = Vector3.ZERO
			car.speed = 0.0
			car.reset_physics_interpolation()
			print("  dropped into the void at %s (kill height %s)" % [at.round(), car.kill_height])
			_go("bp_void_wait")
		"bp_void_wait":
			if drone_f < 0:
				lowest = minf(lowest, car.global_position.y)
				if RescueDrone.busy(car):
					drone_f = f
			if release_f >= 0 and e > release_f - t0 + 40:
				_ok(drone_f >= 0 and lowest > car.kill_height, "park void: drone sent after %.2f s, before the kill height (fell to %.1f, kill %.1f)" % [(drone_f - t0) / 60.0, lowest, car.kill_height])
				_ok(respawns == 1 and mgr.call("in_bounds", car.global_position), "park void: put back once (%d), in bounds at %s" % [respawns, car.global_position.round()])
				_go("bp_water")
			elif e > 60 * 8:
				_ok(false, "park void: rescued within 8 s (drone %s, respawns %d)" % [drone_f >= 0, respawns])
				_go("bp_water")
		"bp_water":
			var drops := RescueDrone.drop_resets(main)
			if drops.is_empty():
				_next_level()
				return false
			var a := drops[0] as Area3D
			var sz: Vector3 = a.get("size")
			var at := a.global_transform * Vector3(0.0, sz.y * 0.5 + 3.0, 0.0)
			respawns = 0
			release_f = -1
			drone_f = -1
			car.global_transform = Transform3D(Basis.IDENTITY, at)
			car.velocity = Vector3.DOWN * 2.0
			car.speed = 0.0
			car.reset_physics_interpolation()
			print("  dropped into %s at %s" % [a.name, at.round()])
			_go("bp_water_wait")
		"bp_water_wait":
			if RescueDrone.busy(car):
				drone_f = f
			if release_f >= 0 and e > release_f - t0 + 10:
				_ok(drone_f < 0 and respawns == 1, "park water: the splash reset, no drone (respawns %d, drone %s)" % [respawns, drone_f >= 0])
				_next_level()
			elif e > 60 * 8:
				_ok(false, "park water: reset within 8 s (drone %s, respawns %d)" % [drone_f >= 0, respawns])
				_next_level()
	return false


## Outside the park's edge: open ground (`ground`), or nothing at all below.
func _outside_spot(ground: bool) -> Variant:
	var b: PackedVector2Array = mgr.get("bounds")
	var c := Vector2.ZERO
	for v in b:
		c += v
	c /= float(b.size())
	var space := car.get_world_3d().direct_space_state
	var y0 := car.global_position.y
	var drops := RescueDrone.drop_resets(main)
	for v in b:
		var out := (v - c).normalized()
		var dist := 12.0
		while dist < 600.0:
			var q := v + out * dist
			if mgr.call("in_bounds", Vector3(q.x, 0.0, q.y)):
				dist += 10.0   # (past a corner of an L-shaped edge: still inside)
				continue
			var top := Vector3(q.x, 400.0, q.y)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(top, Vector3(q.x, -400.0, q.y)))
			var dir := Vector3(out.x, 0.0, out.y)
			if ground and not hit.is_empty() and (hit.normal as Vector3).y > 0.9:
				var hp: Vector3 = hit.position
				var box := PhysicsShapeQueryParameters3D.new()
				var bs := BoxShape3D.new()
				bs.size = Vector3(2.0, 1.0, 3.0)
				box.shape = bs
				box.transform = Transform3D(Basis.IDENTITY, hp + Vector3.UP * 0.9)
				if space.intersect_shape(box, 1).is_empty() and absf(hp.y - y0) < 30.0:
					return [hp + Vector3.UP * 0.4, dir]
			if not ground and hit.is_empty() and not RescueDrone.over_drop(drops, Vector3(q.x, y0, q.y)):
				return [Vector3(q.x, maxf(y0, 2.0) + 2.0, q.y), dir]
			dist += 10.0 if ground else 20.0
	return null
