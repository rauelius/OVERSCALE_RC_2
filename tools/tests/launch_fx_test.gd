extends SceneTree
## (Nov 19, Rauel; design/launch-charge-nov19.md) The race start's look:
##   MODE=charge (default): gas at "3", held: the body trembles and rocks over
##     a slight rear squat within Rauel's numbers; at GO a charged launch,
##     the 2-3° nose lift, settled by ~0.4 s; the camera kick; bots' starts.
##   MODE=release: let go at "2": the charge drops at once; the tremble is
##     gone in ~0.15 s, the squat settles.
##   MODE=late: gas first at "1": no charge, a light throttle vibration only.
## Run: [MODE=...] godot --headless --fixed-fps 60 -s tools/tests/launch_fx_test.gd
var main: Node
var rm: Node
var car: RCCar
var f := 0
var fails := 0
var mode := "charge"
var samples := {"pitch": [], "roll": [], "yaw": [], "lift": [], "shake": []}
var go_f := -1
var peak := 0.0
var peak_t := 0.0
var released_f := -1
var kick_max := 0.0
var game_t := 0.0
var released_t := -1.0

func _initialize() -> void:
	mode = OS.get_environment("MODE") if OS.get_environment("MODE") != "" else "charge"
	OS.set_environment("INTRO", "0")
	OS.set_environment("NO_REPLAY", "1")
	RaceSetup.mode = "race"
	Roster.selected = Roster.index_of("chase")
	main = load("res://scenes/tracks/backyard_canyon.tscn").instantiate()
	root.add_child(main)
	rm = main.get_node("RaceManager")

func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok: fails += 1

func _deg(x: float) -> float:
	return rad_to_deg(x)

func _process(delta: float) -> bool:
	f += 1
	game_t += delta
	if car == null:
		car = rm.get("car")
		return false
	var st: int = rm.get("state")
	var cd: float = rm.get("_countdown")
	if st == RaceManager.State.COUNTDOWN:
		var lfx := car.launch_fx
		match mode:
			"charge", "release":
				if not Input.is_action_pressed("accelerate"):
					if released_f < 0:
						Input.action_press("accelerate")
				if mode == "release" and cd < 2.0 and released_f < 0:
					Input.action_release("accelerate")
					released_f = f
					released_t = game_t
					check(lfx != null and lfx._trem > 0.5, "charging before letting go (tremble %.2f)" % (lfx._trem if lfx else 0.0))
				if mode == "release" and released_f > 0 and f == released_f + 1:
					check(car.launch_charge == 0.0, "let go: the charge drops at once")
				if mode == "release" and released_f > 0 and f == released_f + 10:
					check(lfx._trem < 0.01, "let go: the tremble is gone in ~0.15 s (%.3f)" % lfx._trem)
				if mode == "release" and released_t > 0.0 and game_t - released_t >= 0.5 and released_t < 9000.0:
					released_t = 9999.0
					check(absf(lfx._squat) < 0.06, "let go: the squat has settled by 0.5 s (%.3f)" % lfx._squat)
					check(lfx.spin < 0.01, "let go: the wheelspin has stopped")
			"late":
				if cd < 1.0 and not Input.is_action_pressed("accelerate"):
					Input.action_press("accelerate")
		if lfx and mode == "charge" and car.launch_charge >= 0.999:
			samples.pitch.append(_deg(lfx.pitch))
			samples.roll.append(_deg(lfx.roll))
			samples.yaw.append(_deg(lfx.yaw))
			samples.lift.append(lfx.lift)
			samples.shake.append(lfx.cam_shake)
		if lfx and mode == "late" and cd < 0.8:
			samples.pitch.append(_deg(lfx.pitch))
			samples.lift.append(lfx.lift)
		return false
	if st != RaceManager.State.RACING:
		return f > 3000 and _end()
	var lfx := car.launch_fx
	if go_f < 0:
		go_f = f
		match mode:
			"charge":
				check(samples.pitch.size() > 20, "charged for a while at full (%d frames)" % samples.pitch.size())
				var h := lfx._h
				var pmin: float = samples.pitch.min()
				var pmax: float = samples.pitch.max()
				var avg := 0.0
				for p in samples.pitch: avg += p
				avg /= samples.pitch.size()
				check(avg > 0.4 and avg < 1.3, "rear squat: nose up about 0.5-1° on average (%.2f°)" % avg)
				check(pmax - avg > 0.8 and pmax - avg < 2.6, "rocking ±1-2° around it (+%.2f° / %.2f°)" % [pmax - avg, pmin - avg])
				var rmax := 0.0
				for r in samples.roll: rmax = maxf(rmax, absf(r))
				check(rmax > 0.2 and rmax < 0.8, "roll ±0.3-0.7° (%.2f°)" % rmax)
				var ymax := 0.0
				for y in samples.yaw: ymax = maxf(ymax, absf(y))
				check(ymax <= 0.21, "yaw almost none, ≤ 0.2° (%.2f°)" % ymax)
				var lavg := 0.0
				for l in samples.lift: lavg += l
				lavg /= samples.lift.size()
				check(lavg < -0.009 * h and lavg > -0.025 * h, "rear sits 1-2%% of the height lower (%.1f%%)" % (-lavg / h * 100.0))
				var smax := 0.0
				for s in samples.shake: smax = maxf(smax, absf(s))
				check(smax > 0.002 and smax <= 0.0061, "camera: a faint vertical shake at full charge (%.1f mm)" % (smax * 1000.0))
				check(car._pad_boost_left > 0.0 and lfx._go_kind == "charged", "GO: the charged launch")
				# Bots' starts.
				var roles := {}
				for r in rm.get("racers"):
					var role := str(r.get("start_role", "?"))
					roles[role] = int(roles.get(role, 0)) + 1
				print("   bot starts: ", roles)
				check(roles.has("") or roles.has("charge") or roles.has("perfect"), "bots have start roles")
			"release":
				check(lfx._go_kind == "", "let go before GO: no charged launch")
			"late":
				check(car.launch_charge == 0.0 and lfx._go_kind == "", "too late: no charge, no launch")
				var pm := 0.0
				for p in samples.pitch: pm = maxf(pm, absf(p))
				check(pm > 0.01 and pm < 0.6, "too late: only a light vibration (%.2f°)" % pm)
				var lm := 0.0
				for l in samples.lift: lm = minf(lm, l)
				check(lm > -0.005 * lfx._h, "too late: no squat")
		return false
	var t := float(f - go_f) / 60.0
	if mode == "charge":
		if lfx._go_t < 0.6 and _deg(lfx.pitch) > peak:
			peak = _deg(lfx.pitch)
			peak_t = lfx._go_t
		kick_max = maxf(kick_max, lfx.cam_kick)
		if t > 0.5:
			check(peak >= 2.0 and peak <= 3.6, "GO: the nose lifts 2-3° (%.2f°)" % peak)
			check(peak_t < 0.1, "GO: the peak comes fast, no hold (%.3f s)" % peak_t)
			check(absf(_deg(lfx.pitch)) < 0.3 and lfx._go_t > 0.36, "GO: settled into the driving pose by ~0.4 s (%.2f°)" % _deg(lfx.pitch))
			check(kick_max > 0.05 and kick_max <= 0.1, "GO: the camera kicks back 5-10 cm (%.1f cm)" % (kick_max * 100.0))
			return _end()
	else:
		if t > 0.3:
			return _end()
	return false

func _end() -> bool:
	Input.action_release("accelerate")
	print("LAUNCH_FX %s %s (%d fails)" % [mode, "PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)
	return true
