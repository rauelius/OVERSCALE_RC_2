extends SceneTree
## Rauel's Basher Park notes of Oct 14 (his airport video), on the airport
## level with a test deck built high above it (flat floor, two facing walls,
## a long wall, two parallel rails and two rails meeting at a corner):
##   1. the edge is the fence: grass inside the fence is in, past it is out
##   2. no speed kick coming out of a powerslide
##   3. Y while grinding: TRANSFER to the rail beside it
##   4. a rail ending at a corner carries you on round onto the next one
##   5. vert air at full speed arcs back toward the ramp; the stick spins you
##      about the vertical on the way up (and it scores)
##   6. jump onto a wall: WALL PLANT (stick, climb a little); A: wall jump to
##      the facing wall, plant, jump back... climbing; not the same wall twice
##   7. skim a wall fast in the air: WALL RIDE along it, then drop off
##   8. hover (A held): the stick flies it like a drone, no flips; it comes to
##      rest with nothing pressed; turns are gentle
##   9. the meter drains faster the higher above the take-off you fly
## Run: godot --headless --path . --fixed-fps 60 -s res://tools/tests/basher_oct14_test.gd
var main: Node
var mgr: StuntManager
var car: RCCar
var rig: StuntRig
var f := 0
var t := 0
var phase := "wait"
var fails := 0
var kicks := 0
var data := {}
var rail_a: StuntRail
var rail_b: StuntRail
var rail_c: StuntRail
var rail_d: StuntRail
const Y := 80.0      # the test deck's floor


func _initialize() -> void:
	main = load("res://scenes/basher/airport.tscn").instantiate()
	root.add_child(main)
	var deck := Node3D.new()
	deck.name = "TestDeck"
	main.add_child(deck)
	_box(deck, Vector3(0, Y - 0.5, 0), Vector3(300, 1, 300))
	_box(deck, Vector3(-4.5, Y + 15, 30), Vector3(1, 30, 40))     # wall A (face +x at x -4)
	_box(deck, Vector3(4.5, Y + 15, 30), Vector3(1, 30, 40))      # wall B (face -x at x 4)
	_box(deck, Vector3(-99.5, Y + 6, -50), Vector3(1, 12, 100))   # the long wall (face +x at x -99)
	rail_a = _rail(deck, "a", [Vector3(20, Y + 1, -40), Vector3(20, Y + 1, 0)])
	rail_b = _rail(deck, "b", [Vector3(26, Y + 1.5, -40), Vector3(26, Y + 1.5, 0)])
	rail_c = _rail(deck, "c", [Vector3(40, Y + 1, -40), Vector3(40, Y + 1, -20)])
	rail_d = _rail(deck, "d", [Vector3(41, Y + 1, -20), Vector3(60, Y + 1, -20)])


func _box(parent: Node, at: Vector3, size: Vector3) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	b.position = at
	parent.add_child(b)


func _rail(parent: Node, id: String, pts: Array) -> StuntRail:
	var r := StuntRail.new()
	r.name = "TestRail_" + id
	r.rail_id = "test_" + id
	r.display = "TEST RAIL " + id.to_upper()
	r.curve = Curve3D.new()
	for p: Vector3 in pts:
		r.curve.add_point(p)
	parent.add_child(r)
	return r


func _ok(c: bool, what: String) -> void:
	print(("PASS  " if c else "FAIL  ") + what)
	if not c:
		fails += 1


func _go(p: String) -> void:
	phase = p
	t = 0
	car.bot_input = {}


func _press(a: String, on := true) -> void:
	car.bot_input[a] = 1.0 if on else 0.0


func _place(at: Vector3, fwd: Vector3, vel: Vector3) -> void:
	car.global_transform = Transform3D(Basis.looking_at(fwd, Vector3.UP), at)
	car.velocity = vel
	car.speed = Vector2(vel.x, vel.z).length()
	car.up_direction = Vector3.UP
	car.reset_physics_interpolation()
	# (As after a landing: a fresh start for the rig.)
	rig._vert = false
	rig._stick_left = 0.0
	rig._last_stick_n = Vector3.ZERO
	rig._last_jump_n = Vector3.ZERO
	rig._wall_jumps = 0


func _balance() -> void:
	var b := car.grind_balance
	car.bot_input["steer_right"] = clampf(b * 2.5, 0.0, 1.0)
	car.bot_input["steer_left"] = clampf(-b * 2.5, 0.0, 1.0)


func _physics_process(_d: float) -> bool:
	f += 1
	t += 1
	if car and absf(car.global_basis.y.length() - 1.0) > 0.0005 and not data.has("warned_" + phase):
		data["warned_" + phase] = true
		print("  (car basis off unit in %s at t=%d: up %s len %.4f)" % [phase, t, car.global_basis.y, car.global_basis.y.length()])
	match phase:
		"wait":
			mgr = main.get_node_or_null("StuntManager") as StuntManager
			car = main.get_node_or_null("Car1") as RCCar
			if car == null or not mgr.running:
				return false
			rig = car.get_node("StuntRig") as StuntRig
			car.bot = true
			car.drift_kicked.connect(func(_tier): kicks += 1)
			mgr.time_left = 9999.0
			# 1. the edge.
			_ok(mgr.in_bounds(Vector3(200, 0, 250)) and mgr.in_bounds(Vector3(-238, 0, -265)), "grass inside the airport's fence is in bounds (corners)")
			_ok(not mgr.in_bounds(Vector3(240, 0, 0)) and not mgr.in_bounds(Vector3(0, 0, 280)), "past the fence is out of bounds")
			_go("drift_setup")
		"drift_setup":
			_place(Vector3(-120, Y + 0.6, 100), Vector3.RIGHT, Vector3.ZERO)
			_go("drift")
		"drift":
			_press("accelerate")
			if t > 60:
				_press("drift", t < 150)
				_press("steer_left", t < 150)
			if t == 149:
				data["before"] = car.speed
			if t == 153:
				_ok(kicks == 0 and car.speed <= float(data["before"]) + 0.5, "no speed kick out of a powerslide (%.1f -> %.1f m/s, %d kicks)" % [data["before"], car.speed, kicks])
				_go("transfer")
		"transfer":
			if t == 1:
				_place(rail_a.point_at(5.0) + Vector3.UP * 0.4, Vector3.BACK, Vector3.BACK * 14.0)
				car.start_grind_on(rail_a, 5.0, 1.0, 14.0)
			if car.is_grinding:
				_balance()
			_press("stunt_lock", t >= 25 and t < 28)
			if t == 24:
				_ok(car.is_grinding and car._grind_rail == rail_a, "grinding the first rail")
			if t == 60:
				_ok(car.is_grinding and car._grind_rail == rail_b and "TRANSFER" in rig.combo_names, "Y while grinding hops to the rail beside it (%s, %s)" % [car._grind_rail.name if car._grind_rail else "none", rig.combo_names])
				_ok(car.velocity.z > 5.0, "...carrying on the same way (%.1f m/s)" % car.velocity.z)
				_go("corner")
		"corner":
			if t == 1:
				_place(rail_c.point_at(15.0) + Vector3.UP * 0.4, Vector3.BACK, Vector3.BACK * 12.0)
				car.start_grind_on(rail_c, 15.0, 1.0, 12.0)
			if car.is_grinding:
				_balance()
				if car._grind_rail == rail_d and car.velocity.x > 5.0:
					data["on_d"] = true
			if t == 70:
				_ok(data.get("on_d", false), "off a rail's end at a corner: carried on round onto the next, the way it turns")
				car._end_grind(Vector3.ZERO)
				_go("vert")
		"vert":
			if t == 1:
				var lip: StuntRail = null
				for n in root.get_tree().get_nodes_in_group("stunt_rails"):
					var r := n as StuntRail
					if r.kind == "lip" and r.outward != Vector3.ZERO and r.length() > 10.0 and main.is_ancestor_of(r) and not main.get_node("TestDeck").is_ancestor_of(r):
						lip = r
						break
				var o := lip.outward.normalized()
				var q := lip.point_at(lip.length() * 0.5)
				data["lip"] = q
				data["o"] = o
				_place(q - o * 1.2 - Vector3.UP * 0.8, Vector3.UP.cross(o.cross(Vector3.UP)).normalized(), o * 3.0 + Vector3.UP * car.max_speed)
				car.global_basis = Basis.looking_at(Vector3.UP, -o).orthonormalized()
				data["spins"] = 0
				data["out"] = -INF
			var o: Vector3 = data["o"]
			if t == 3:
				var back := -Vector3(car.velocity.x, 0, car.velocity.z).dot(o)
				_ok(rig._vert and back > 0.5, "a full-speed quarter pipe: vert air arcing back toward the ramp (%.1f m/s back)" % back)
			if t > 3 and rig._vert:
				data["out"] = maxf(float(data["out"]), (car.global_position - (data["lip"] as Vector3)).dot(o))
			_press("steer_left", t > 6 and t < 40)
			if t == 40:
				var names := " ".join(rig.combo_names)
				_ok(names.contains("LEFT"), "the stick spins it round on the way up (%s; nose %.2f up)" % [names, -car.global_basis.z.y])
			if t == 150 or (t > 40 and car.is_on_floor()):
				_ok(float(data["out"]) < 0.6, "it doesn't sail out past the lip toward the wall (furthest %.1f m out)" % data["out"])
				_go("plant")
		"plant":
			if t == 1:
				_place(Vector3(0, Y + 3.0, 30), Vector3.LEFT, Vector3(-12, 3, 0))
				data["y0"] = car.global_position.y
				data["planted"] = -1
				data["jumps"] = 0
				data["top"] = -INF
			data["top"] = maxf(float(data["top"]), car.global_position.y)
			if OS.has_environment("DBG") and t < 60:
				print("  plant t=%d pos %s vel %s up %s updir %s wall %s floor %s air %s stick %.2f" % [t, car.global_position.snapped(Vector3.ONE * 0.01), car.velocity.snapped(Vector3.ONE * 0.1), car.global_basis.y.snapped(Vector3.ONE * 0.01), car.up_direction.snapped(Vector3.ONE * 0.01), car.is_on_wall(), car.is_on_floor(), rig._air, rig._stick_left])
			if int(data["planted"]) < 0 and rig._stick_left > 0.0:
				data["planted"] = t
				data["vy"] = car.velocity.y
			var p := int(data["planted"])
			if p > 0 and t == p + 6:
				_ok("WALL PLANT" in rig.combo_names and car.velocity.y > 0.0 and absf(car.velocity.x) < 2.0, "jumping onto a wall plants on it, climbing a little (vy %.1f)" % car.velocity.y)
			# A as soon as it's planted on each wall.
			_press("jump", rig._stick_left > 0.0 and rig._stick_left < WALL_STICK_TIME_EARLY())
			if t == 200:
				_ok(rig._wall_jumps >= 3 and float(data["top"]) > float(data["y0"]) + 2.0, "wall to wall: %d wall jumps, up %.1f m" % [rig._wall_jumps, float(data["top"]) - float(data["y0"])])
				var na := Vector3.RIGHT
				rig._last_jump_n = na
				_ok(not rig._new_wall(na) and rig._new_wall(-na), "not the same wall twice in a row, the facing one yes")
				_go("ride")
		"ride":
			if t == 1:
				car._end_grind(Vector3.ZERO)
				rig._last_stick_n = Vector3.ZERO
				rig._last_jump_n = Vector3.ZERO
				rig._wall_jumps = 0
				_place(Vector3(-97.6, Y + 7.0, -10), Vector3.FORWARD, Vector3(-3, 1.5, -22))
				data["rode"] = false
				data["minx"] = 0.0
			if car.wall_ride_left > 0.0:
				data["rode"] = true
			if OS.has_environment("DBG") and t % 3 == 0 and t < 90:
				print("  ride t=%d pos %s vel %s up %s wr %.2f slam %.2f floor %s wall %s mag %s spd %.1f" % [t, car.global_position.snapped(Vector3.ONE * 0.01), car.velocity.snapped(Vector3.ONE * 0.1), car.global_basis.y.snapped(Vector3.ONE * 0.01), car.wall_ride_left, car._slam_left, car.is_on_floor(), car.is_on_wall(), car.on_magnetic, car.speed])
			if t == 30:
				_ok(bool(data["rode"]) and car.global_basis.y.dot(Vector3.RIGHT) > 0.8, "skimming a wall fast: wheels onto it, riding it (up %s)" % car.global_basis.y.snapped(Vector3.ONE * 0.1))
			if t == 70:
				_ok(car.wall_ride_left > 0.0 and absf(car.global_position.x + 98.6) < 1.5 and car.global_position.y > Y + 3.0 and "WALL RIDE" in rig.combo_names, "...along it for a while (at %s)" % car.global_position.snapped(Vector3.ONE * 0.1))
			if t == 200:
				_ok(car.wall_ride_left <= 0.0 and car.global_basis.y.y > 0.8, "then it drops off, back on its wheels (up.y %.2f)" % car.global_basis.y.y)
				_go("hover")
		"hover":
			if t == 1:
				_place(Vector3(60, Y + 0.6, 100), Vector3.RIGHT, Vector3.ZERO)
				car._set_boost(100.0)
			_press("jump", (t > 20 and t < 24) or (t > 36 and t < 240))
			if t == 40:
				data["hy"] = car.global_position.y
			_press("pitch_down", t > 40 and t < 120)
			if t == 119:
				var fwd := -car.global_basis.z
				var h := Vector3(car.velocity.x, 0, car.velocity.z)
				_ok(car.is_hovering and h.dot(fwd) > 10.0 and absf(car._trick_pitch) < 0.01, "hovering, the stick flies it forward like a drone, no flip (%.1f m/s)" % h.dot(fwd))
				_ok(car.global_position.y > float(data["hy"]) - 0.5, "...holding its height (%.1f m)" % (car.global_position.y - float(data["hy"])))
				data["yaw0"] = car.global_basis.get_euler().y
			_press("steer_left", t > 120 and t < 150)
			if t == 150:
				var turned := absf(angle_difference(float(data["yaw0"]), car.global_basis.get_euler().y))
				_ok(turned > 0.5 and turned < 2.0, "...turning gently (%.1f rad in 0.5 s)" % turned)
			if t == 235:
				var h := Vector3(car.velocity.x, 0, car.velocity.z).length()
				_ok(h < 8.0, "nothing pressed: it comes slowly to rest (%.1f m/s)" % h)
				_go("alt")
		"alt":
			if t == 1:
				rig._base_y = Y
				car.global_position = Vector3(0, Y + 3.0, -100)
				data["f_low"] = rig._alt_factor()
				car.global_position = Vector3(0, Y + 14.0, -100)
				data["f_high"] = rig._alt_factor()
				_ok(absf(float(data["f_low"]) - 1.0) < 0.01 and float(data["f_high"]) > 2.5, "meter drain x%.1f near the take-off, x%.1f 14 m above it" % [data["f_low"], data["f_high"]])
				data["peak_new"] = _climb(false)
				data["peak_old"] = _climb(true)
				_ok(float(data["peak_new"]) < float(data["peak_old"]) * 0.75, "a full meter of boost straight up: %.0f m up now, %.0f m with the old drain" % [data["peak_new"], data["peak_old"]])
				_finish()
	return false


## Hold boost from a standing start straight up (nose up, 20 m/s, full meter)
## for 4 s of simulated flight, the rig's jet as in play. Returns the peak.
func _climb(old: bool) -> float:
	car.set_physics_process(false)
	rig.set_physics_process(false)
	car.global_transform = Transform3D(Basis.looking_at(Vector3.UP, Vector3.BACK), Vector3(0, Y + 1.0, -100))
	car.velocity = Vector3.UP * 20.0
	car._set_boost(100.0)
	rig._base_y = 1e9 if old else Y
	rig._flying = false
	rig._vert = false
	car._bot_now = {"boost": 1.0}
	var peak := 0.0
	var dt := 1.0 / 60.0
	for i in 240:
		rig._jet(dt)
		car.velocity.y -= car.gravity * dt   # (the car's own gravity, as in flight)
		car.move_and_slide()
		peak = maxf(peak, car.global_position.y - (Y + 1.0))
		if car.velocity.y < 0.0 and car.boost <= 0.0:
			break
	car._bot_now = {}
	car.velocity = Vector3.ZERO
	car.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, Y + 0.6, -100))
	car.set_physics_process(true)
	rig.set_physics_process(true)
	return peak


func WALL_STICK_TIME_EARLY() -> float:
	return StuntRig.WALL_STICK_TIME - 0.15


func _finish() -> void:
	print("BASHER OCT14: %d failed" % fails)
	quit(1 if fails else 0)
