extends SceneTree
## Driver SPECIAL TRICKS (Oct 15) on the airport park, driven through the
## real Input (pad events), not the bot inputs:
##  1. airborne, D-pad LEFT, LEFT + B (Anthony): 540 CHASSIS SPIN fires,
##     turns the car ~540 degrees, scores 3,000 and banks on landing
##  2. airborne, left-stick flicks UP, UP + B (Tabitha): DOUBLE FRONTFLIP
##  3. diagonal stick flicks + B: nothing fires
##  4. grinding a rail, D-pad LEFT, DOWN + Y (Tyrone): REAR BUMPER SLIDE
##     (nose up on the rail, scored, no TRANSFER), banked after
##  5. B held in the air doesn't boost (X still does)
##  6. existing tricks: stick back in the air is still a BACKFLIP, banked
##  7. the data: 12 drivers x 3, every name unique, inputs distinct per driver
##  8. the pause menu lists the driver's specials
## Run: timeout 900 ~/bin/godot --headless --path . --fixed-fps 60 -s res://tools/tests/basher_specials_test.gd
var main: Node
var mgr: Node
var car: RCCar
var rig: Node
var f := 0
var step := 0
var t0 := 0
var K := 1.8
var banked: Array = []
var lost: Array = []
var tricks: Array = []
var started: Array = []
var fails := 0
var yaw_turned := 0.0
var last_fwd := Vector3.ZERO
var max_pitch := 0.0
var boost0 := 0.0
var rail: Path3D = null
var was_grinding := false
var score0 := 0
var pause_menu: ModePause = null


func _initialize() -> void:
	main = load("res://scenes/basher/airport.tscn").instantiate()
	root.add_child(main)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func _pad(button: int, on: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = 0
	e.button_index = button as JoyButton
	e.pressed = on
	Input.parse_input_event(e)


func _stick(x: float, y: float) -> void:
	for a in [[JOY_AXIS_LEFT_X, x], [JOY_AXIS_LEFT_Y, y]]:
		var m := InputEventJoypadMotion.new()
		m.device = 0
		m.axis = a[0]
		m.axis_value = a[1]
		Input.parse_input_event(m)


## Tap a pad button: down on frame `at`, up two frames later.
func _tap(t: int, at: int, button: int) -> void:
	if t == at:
		_pad(button, true)
	if t == at + 2:
		_pad(button, false)


func _air_start(driver: String, height: float) -> void:
	car.driver_id = driver
	car.warp_to(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-10 * K, 0.6 + height, 6 * K)))
	car.velocity = Vector3.ZERO
	car.speed = 0.0
	yaw_turned = 0.0
	last_fwd = Vector3.ZERO


func _track_yaw() -> void:
	var fw := -car.global_basis.z
	fw.y = 0.0
	if fw.length() < 0.2:
		return
	fw = fw.normalized()
	if last_fwd != Vector3.ZERO:
		yaw_turned += last_fwd.signed_angle_to(fw, Vector3.UP)
	last_fwd = fw


func _next() -> void:
	step += 1
	t0 = f
	banked.clear()
	lost.clear()
	tricks.clear()
	started.clear()
	max_pitch = 0.0
	score0 = int(mgr.get("score"))
	Input.action_release("stunt_lock")
	Input.action_release("steer_left")
	Input.action_release("steer_right")


func _physics_process(_d: float) -> bool:
	f += 1
	if car == null:
		mgr = main.get_node_or_null("StuntManager")
		car = main.get_node_or_null("Car1") as RCCar
		if car:
			rig = car.get_node("StuntRig")
			rig.combo_banked.connect(func(p, _b, _m, n): banked.append([p, n]))
			rig.combo_lost.connect(func(r): lost.append(r))
			rig.trick_done.connect(func(l, p): tricks.append([l, p]))
			rig.special_started.connect(func(l, p, k): started.append([l, p, k]))
		return false
	if not bool(mgr.get("running")):
		return false
	if step == 0:
		_data_checks()
		_next()
		_air_start("anthony", 45.0)
	var t := f - t0
	match step:
		1:
			# D-pad LEFT, LEFT, then B, in the air.
			_tap(t, 20, JOY_BUTTON_DPAD_LEFT)
			_tap(t, 26, JOY_BUTTON_DPAD_LEFT)
			_tap(t, 32, JOY_BUTTON_B)
			if t > 32 and t < 90:
				_track_yaw()
			if t == 200:
				var got := tricks.filter(func(x): return x[0] == "540 CHASSIS SPIN")
				_check(started.size() == 1 and started[0][0] == "540 CHASSIS SPIN", "1. D-pad LEFT,LEFT + B in the air starts Anthony's 540 Chassis Spin %s" % [started])
				_check(got.size() == 1 and got[0][1] == 3000, "1. it scores 3000 through trick_done %s" % [got])
				_check(absf(rad_to_deg(yaw_turned)) > 500.0 and absf(rad_to_deg(yaw_turned)) < 580.0, "1. the car turned %.0f degrees (540 expected)" % rad_to_deg(yaw_turned))
				var bank_ok: bool = banked.size() == 1 and "540 CHASSIS SPIN" in banked[0][1]
				_check(bank_ok and lost.is_empty(), "1. banked on landing %s lost %s" % [banked, lost])
				_check(int(mgr.get("score")) - score0 >= 3000, "1. manager score +%d" % (int(mgr.get("score")) - score0))
				_next()
				_air_start("tabitha", 55.0)
		2:
			# Left stick flicks UP, UP, then B.
			if t == 20: _stick(0.0, -1.0)
			if t == 23: _stick(0.0, 0.0)
			if t == 27: _stick(0.0, -0.9)
			if t == 30: _stick(0.0, 0.0)
			_tap(t, 33, JOY_BUTTON_B)
			if t == 220:
				var got := tricks.filter(func(x): return x[0] == "DOUBLE FRONTFLIP")
				_check(started.size() == 1 and started[0][0] == "DOUBLE FRONTFLIP", "2. stick flicks UP,UP + B start Tabitha's Double Frontflip %s" % [started])
				_check(got.size() == 1 and got[0][1] == 4500, "2. it scores 4500 %s" % [got])
				_check(banked.size() == 1 and "DOUBLE FRONTFLIP" in banked[0][1] and lost.is_empty(), "2. banked on landing %s lost %s" % [banked, lost])
				_next()
				_air_start("tabitha", 40.0)
		3:
			# Diagonal flicks (up-right twice) + B: ignored.
			if t == 20: _stick(0.8, -0.8)
			if t == 23: _stick(0.0, 0.0)
			if t == 27: _stick(0.8, -0.8)
			if t == 30: _stick(0.0, 0.0)
			_tap(t, 33, JOY_BUTTON_B)
			# ...and a slow pair (0.8 s apart) + B: too slow.
			_tap(t, 45, JOY_BUTTON_DPAD_UP)
			_tap(t, 93, JOY_BUTTON_DPAD_UP)
			_tap(t, 96, JOY_BUTTON_B)
			if t == 200:
				_check(started.is_empty(), "3. diagonal flicks and slow taps fire nothing %s" % [started])
				_next()
				car.driver_id = "tyrone"
				rail = _longest_rail()
				var o := 2.0
				car.global_transform = Transform3D(Basis.IDENTITY, rail.to_global(rail.curve.sample_baked(o, true)) + Vector3.UP * 0.5)
				car.start_grind_on(rail, o, 1.0, 12.0, 0.05)
		4:
			# Balance like a player (gently: under the flick threshold).
			if car.is_grinding:
				var b := car.grind_balance
				Input.action_press("steer_right", clampf(b * 2.5, 0.0, 0.5))
				Input.action_press("steer_left", clampf(-b * 2.5, 0.0, 0.5))
			_tap(t, 20, JOY_BUTTON_DPAD_LEFT)
			_tap(t, 25, JOY_BUTTON_DPAD_DOWN)
			_tap(t, 30, JOY_BUTTON_Y)
			if t > 30 and t < 95 and car.is_grinding:
				max_pitch = maxf(max_pitch, rad_to_deg((-car.global_basis.z).angle_to(Vector3(-car.global_basis.z.x, 0, -car.global_basis.z.z))) * signf(-car.global_basis.z.y))
			if t == 100:
				var got := tricks.filter(func(x): return x[0] == "REAR BUMPER SLIDE")
				_check(started.size() == 1 and started[0][0] == "REAR BUMPER SLIDE", "4. on a rail, D-pad LEFT,DOWN + Y starts Tyrone's Rear Bumper Slide %s (grinding %s, rail %s %.0f m)" % [started, car.is_grinding, rail.name, rail.curve.get_baked_length()])
				_check(got.size() == 1 and got[0][1] == 3500, "4. it scores 3500 %s" % [got])
				_check(max_pitch > 40.0, "4. the car rode up on its rear bumper (nose up %.0f deg)" % max_pitch)
				_check(not tricks.any(func(x): return x[0] == "TRANSFER"), "4. that Y didn't transfer %s" % [tricks])
				Input.action_release("steer_left")
				Input.action_release("steer_right")
				Input.action_press("jump")
			if t == 102:
				Input.action_release("jump")
			# (Nov 28: rails catch a player only with Y now, so the jump off the
			# lip can fly higher before it lands; give the landing time to bank.)
			if t == 400:
				_check(banked.size() >= 1 and banked.any(func(x): return "REAR BUMPER SLIDE" in x[1]), "4. banked after the rail %s lost %s" % [banked, lost])
				_next()
				_air_start("anthony", 40.0)
				car._set_boost(100.0)
		5:
			# B held in the air: no boost.
			if t == 20:
				boost0 = car.boost
				_pad(JOY_BUTTON_B, true)
			if t == 50:
				_check(not bool(rig.get("_flying")) and not car.is_boosting and car.boost >= boost0 - 0.01, "5. B held in the air doesn't boost (flying %s, meter %.1f -> %.1f)" % [rig.get("_flying"), boost0, car.boost])
				_pad(JOY_BUTTON_B, false)
				boost0 = car.boost
				_pad(JOY_BUTTON_X, true)
			if t == 65:
				_check(bool(rig.get("_flying")) and car.boost < boost0, "5. X still boosts (flying %s, meter %.1f -> %.1f)" % [rig.get("_flying"), boost0, car.boost])
				_pad(JOY_BUTTON_X, false)
				_check(not ("B" in str(car.action_alias)) and not car.action_alias.has("boost"), "5. no B boost alias in Basher %s" % [car.action_alias])
			if t == 200:
				_next()
				_air_start("anthony", 25.0)
		6:
			# Plain stick-back backflip still works and banks.
			if t == 20: _stick(0.0, 1.0)
			if t > 20 and "BACKFLIP" in rig.get("combo_names"):
				_stick(0.0, 0.0)
			if t == 180:
				_stick(0.0, 0.0)
				_check(banked.size() == 1 and "BACKFLIP" in banked[0][1] and lost.is_empty() and started.is_empty(), "6. stick-back BACKFLIP still banks, no special %s lost %s" % [banked, lost])
				_next()
				car.driver_id = "noah"
				pause_menu = ModePause.open(mgr, "Restart the run", "Basher Park", "res://scenes/basher_select.tscn")
		7:
			# The pause menu lists the driver's specials.
			if t == 3:
				var panel := pause_menu.find_child("SpecialsPanel", true, false)
				var text := ""
				if panel:
					for l in panel.find_children("*", "Label", true, false):
						text += (l as Label).text + " | "
				_check(panel != null and "SIDEWALL SLIDE" in text.to_upper() and "DOWN, RIGHT + Y" in text, "8. pause menu shows Noah's specials: %s" % text)
				pause_menu.close()
				print("SPECIALS_TEST_RESULT failed=%d" % fails)
				return true
	if f > 4000:
		print("TIMEOUT at step %d" % step)
		print("SPECIALS_TEST_RESULT failed=%d" % (fails + 1))
		return true
	return false


func _longest_rail() -> Path3D:
	var best: Path3D = null
	var bl := 0.0
	for n in main.get_tree().get_nodes_in_group("grind_rails"):
		var r := n as Path3D
		if r == null or r.curve == null or r.curve.point_count < 2:
			continue
		var a := r.to_global(r.curve.sample_baked(0.0))
		var b := r.to_global(r.curve.sample_baked(r.curve.get_baked_length()))
		var ln := r.curve.get_baked_length()
		# A long, fairly level, fairly straight one.
		if absf(a.y - b.y) < ln * 0.15 and a.distance_to(b) > ln * 0.9 and ln > bl:
			bl = ln
			best = r
	return best


func _data_checks() -> void:
	var names := {}
	var all_ok := StuntSpecials.DRIVERS.size() == 12
	for d in Roster.DRIVERS:
		if d.has("stand_in"):
			continue   # (Oct 29: the new drivers borrow a launch driver's three)
		var list := StuntSpecials.for_driver(d.id)
		if list.size() != 3:
			all_ok = false
			print("   %s has %d specials" % [d.id, list.size()])
		var mine := {}
		for sp: Dictionary in list:
			var key := str(sp.dirs) + str(sp.button)
			if names.has(sp.name) or mine.has(key) or int(sp.points) < 2500 or int(sp.points) > 5000:
				all_ok = false
				print("   bad: %s %s" % [d.id, sp])
			names[sp.name] = true
			mine[key] = true
			if StuntSpecials.is_air(sp):
				# Air specials end upright (or spun about the vertical).
				var up := StuntSpecials.air_turn(sp, 1.0).y
				if up.y < 0.99:
					all_ok = false
					print("   %s doesn't end upright" % sp.name)
			elif not StuntSpecials.slide_pose(sp, 1.0).is_equal_approx(Basis.IDENTITY):
				all_ok = false
				print("   %s doesn't end in the grinding pose" % sp.name)
	_check(all_ok and names.size() == 36, "7. 12 drivers x 3 specials, 36 unique names, distinct inputs per driver, 2500-5000 pts, all end upright")
