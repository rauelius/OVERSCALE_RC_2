extends SceneTree
## Basher Park on the racing controls (Oct 8 rework), on the airport level,
## driven by script.
##  1. jump, double jump, pull back on the stick: a backflip, banked
##  2. jump + steer in the air: a spin, banked
##  3. a flip let go half way round: SLOPPY LANDING, combo lost
##  4. jump onto the baggage cart rail (holding Y): grind it, banked
##  5. backflip, then drift straight out of the landing: POWERSLIDE x2
##  6. up the hangar-door quarter pipe: vert air (straight up, back down
##     into the pipe)
##  7. Y by the hangar-door lip on the way up: grinds along it
##  8. boost in the air with the nose up: flies (climbs)
##  9. Y beside a container's top edge (after a jump): grinds the ledge
## 10. jump, then jump with the stick forward: FRONT DODGE (a burst ahead)
## 11. into a container's side in the air, jump: WALL JUMP away from it
## 12. jump, hold RB: BARREL ROLL
## 13. Y by a quarter pipe's curved side edge: grinds it
## 14. stick back on the ground: a MANUAL, held level with part throttle,
##     banked when the stick goes back to centre
## 15. BACK resets an upside-down car onto its wheels
var main: Node
var mgr: Node
var car: RCCar
var rig: Node
var f := 0
var step := 0
var t0 := 0
var lines: Array[String] = []
var banked: Array = []
var lost: Array = []
var K := 1.8
var max_y := -INF
var vert_seen := false
var grind_seen := false
var y0 := 0.0


func _initialize() -> void:
	main = load("res://scenes/basher/airport.tscn").instantiate()
	root.add_child(main)


func _press(a: String, on := true) -> void:
	car.bot_input[a] = 1.0 if on else 0.0


func _physics_process(_d: float) -> bool:
	f += 1
	if car == null:
		mgr = main.get_node_or_null("StuntManager")
		car = main.get_node_or_null("Car1") as RCCar
		if car:
			car.bot = true
			car.bot_input = {}
			rig = car.get_node("StuntRig")
			rig.combo_banked.connect(func(p, b, m, n): banked.append([p, b, m, n]); lines.append("   f=%d BANKED %d (%d x%d) %s" % [f, p, b, m, n]))
			rig.combo_lost.connect(func(r): lost.append(r); lines.append("   f=%d LOST: %s" % [f, r]))
		return false
	if not bool(mgr.get("running")):
		return false
	if step == 0:
		step = 1
		t0 = f
		_lane()
	var t := f - t0
	if OS.has_environment("DBG") and t % 6 == 0 and step == int(OS.get_environment("DBG")):
		print("  s%d t=%d pos %s vel %s floor %s grind %s pitch %.2f up.y %.2f spd %.1f combo %s" % [step, t, car.global_position.snapped(Vector3.ONE * 0.1), car.velocity.snapped(Vector3.ONE * 0.1), car.is_on_floor(), car.is_grinding, car._trick_pitch, car.global_basis.y.y, car.speed, rig.get("combo_names")])
	_press("accelerate", true)
	match step:
		1:
			if t == 40: _press("jump")
			if t == 43: _press("jump", false)
			if t == 56: _press("jump")
			if t == 59: _press("jump", false)
			# Pull back until the flip's round, then let go (as a player would).
			if t == 60: _press("pitch_up")
			if t > 60 and "BACKFLIP" in rig.get("combo_names"): _press("pitch_up", false)
			if t == 260:
				lines.append("1. backflip: banked %s, lost %s, score %d" % [banked, lost, int(mgr.get("score"))])
				_next()
		2:
			if t == 30: _press("jump")
			if t == 33: _press("jump", false)
			if t == 46: _press("jump")
			if t == 49: _press("jump", false)
			if t == 50: _press("steer_left")
			if t > 50 and ("LEFT 360" in rig.get("combo_names") or car.is_on_floor()): _press("steer_left", false)
			if t == 240:
				lines.append("2. spin: banked %s, lost %s, score %d" % [banked, lost, int(mgr.get("score"))])
				_next()
		3:
			if t == 30: _press("jump")
			if t == 33: _press("jump", false)
			if t == 34: _press("pitch_up")
			if t == 52: _press("pitch_up", false)
			if t == 200:
				lines.append("3. half flip: banked %s, lost %s" % [banked, lost])
				_next()
				car.warp_to(Transform3D(Basis.IDENTITY, Vector3(-76 * K, 0.6, 62)))
		4:
			_press("stunt_lock", t > 10 and t < 120)
			if car.is_grinding:
				# Balance like a player: lean back against the wobble.
				var b := car.grind_balance
				car.bot_input["steer_right"] = clampf(b * 2.5, 0.0, 1.0)
				car.bot_input["steer_left"] = clampf(-b * 2.5, 0.0, 1.0)
			if t == 30: _press("jump")
			if t == 33: _press("jump", false)
			if t == 60:
				lines.append("   grinding: %s" % car.is_grinding)
			if t == 300:
				lines.append("4. baggage rail: banked %s, lost %s, score %d" % [banked, lost, int(mgr.get("score"))])
				_next()
				_lane()
		5:
			if t == 40: _press("jump")
			if t == 43: _press("jump", false)
			if t == 56: _press("jump")
			if t == 59: _press("jump", false)
			if t == 60: _press("pitch_up")
			# (Let go once it's nearly round: held into the landing it's a
			# manual, which takes the place of the powerslide.)
			if t > 60 and ("BACKFLIP" in rig.get("combo_names") or absf(car._trick_pitch) > 5.6): _press("pitch_up", false)
			# Drift as soon as the wheels are down.
			if t > 125 and t < 200 and car.is_on_floor():
				_press("drift")
				_press("steer_left", true)
			if t >= 200:
				_press("drift", false)
				_press("steer_left", false)
			if t == 320:
				lines.append("5. flip + powerslide: banked %s, lost %s, score %d" % [banked, lost, int(mgr.get("score"))])
				_next()
				car.warp_to(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-160, 0.6, 0)))
		6:
			# Full speed up the hangar-door quarter pipe and back.
			max_y = maxf(max_y, car.global_position.y)
			vert_seen = vert_seen or bool(rig.get("_vert"))
			if t == 420:
				lines.append("6. quarter pipe: vert %s, top %.1f, pos %s, heading %s, banked %s" % [vert_seen, max_y, car.global_position.round(), (-car.global_basis.z).snapped(Vector3.ONE * 0.1), banked])
				_next()
				max_y = -INF
				car.warp_to(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-160, 0.6, 0)))
		7:
			# The same run, Y as the car nears the top: grind the lip.
			if not grind_seen and car.global_position.y > 6.0 and car.velocity.y > 0.0:
				_press("stunt_lock")
			if car.is_grinding:
				grind_seen = true
				var b := car.grind_balance
				car.bot_input["steer_right"] = clampf(b * 2.5, 0.0, 1.0)
				car.bot_input["steer_left"] = clampf(-b * 2.5, 0.0, 1.0)
			if t == 6 + 0 and grind_seen: _press("stunt_lock", false)
			if t == 330:
				lines.append("7. lip grab: grinding %s, banked %s" % [grind_seen, banked])
				_next()
				_lane()
				max_y = -INF
				grind_seen = false
		8:
			# Jump, nose up, boost: climbs.
			if t == 1:
				y0 = car.global_position.y
				lines.append("   meter at the start: %.0f" % car.boost)
			if t == 30: _press("jump")
			if t == 33: _press("jump", false)
			if t >= 40 and t < 140: _press("boost")
			if t == 40: _press("pitch_up")
			if t == 58: _press("pitch_up", false)
			if t == 140: _press("boost", false)
			max_y = maxf(max_y, car.global_position.y)
			if t == 300:
				lines.append("8. boost flight: rose %.1f m (a plain jump: about 3), meter now %.0f" % [max_y - y0, car.boost])
				_next()
				# Beside the ULD pyramid's lower container, heading along it.
				car.warp_to(Transform3D(Basis.IDENTITY, Vector3(0, 0.6, 0)))
		9:
			if t == 2:
				var e := main.find_child("Edge*", true, false) as Path3D
				if e:
					var a := e.to_global(e.curve.get_point_position(0))
					var b := e.to_global(e.curve.get_point_position(1))
					var dir := (b - a).normalized()
					car.warp_to(Transform3D(Basis.looking_at(Vector3(dir.x, 0, dir.z).normalized(), Vector3.UP), a.lerp(b, 0.3) + Vector3.UP * 1.2))
			if t == 8: _press("stunt_lock")
			if t == 12: _press("stunt_lock", false)
			if car.is_grinding:
				grind_seen = true
			if t == 120:
				lines.append("9. edge grab: grinding %s (%s)" % [grind_seen, rig.get("combo_names")])
				_next()
				_lane()
				grind_seen = false
		10:
			if t == 30: _press("jump")
			if t == 33: _press("jump", false)
			if t == 46:
				y0 = Vector2(car.velocity.x, car.velocity.z).length()
				_press("pitch_down")
				_press("jump")
			if t == 49:
				_press("jump", false)
				_press("pitch_down", false)
			if t == 52:
				lines.append("10. dodge: speed %.1f -> %.1f, combo %s" % [y0, Vector2(car.velocity.x, car.velocity.z).length(), rig.get("combo_names")])
			if t == 200:
				_next()
				# The hangar's south wall, driving at it from inside.
				var wall := main.find_child("WallS", true, false) as Node3D
				var start := Vector3(wall.global_position.x + 20.0, 0.6, wall.global_position.z - 34.0)
				car.warp_to(Transform3D(Basis.looking_at(Vector3(0, 0, 1), Vector3.UP), start))
				y0 = wall.global_position.z - 1.5
		11:
			if not grind_seen and car.global_position.z > y0 - 7.0 and car.is_on_floor():
				_press("jump")
			if car.is_on_wall() and not grind_seen and not car.is_on_floor():
				grind_seen = true
				_press("jump", false)
			if grind_seen and t % 2 == 0:
				_press("jump", grind_seen and not car.is_on_floor() and int(rig.get("_wall_jumps")) == 0)
			if t == 150:
				lines.append("11. wall jump: touched %s, vel %s, combo %s" % [grind_seen, car.velocity.round(), rig.get("combo_names")])
				_press("jump", false)
				_next()
				_lane()
				grind_seen = false
		12:
			if t == 30: _press("jump")
			if t == 33: _press("jump", false)
			if t == 46: _press("jump")
			if t == 49: _press("jump", false)
			if t >= 50 and t < 140:   # (Nov 25: RB held + the stick rolls)
				_press("stunt_spin_right")
				_press("steer_right")
			if t == 140:
				_press("stunt_spin_right", false)
				_press("steer_right", false)
			if t == 141:
				lines.append("12. air roll: combo %s" % [rig.get("combo_names")])
			if t == 260:
				_next()
				var pipe := main.find_child("HangarDoor", true, false) as Node3D
				var edges := main.find_children("Edge*", "Path3D", true, false)
				var best: Path3D = null
				for e in edges:
					if str(e.get("display")) == "PIPE EDGE":
						best = e
						break
				if best:
					var mid := best.to_global(best.curve.sample_baked(best.curve.get_baked_length() * 0.4))
					car.warp_to(Transform3D(Basis.IDENTITY, mid + Vector3(0, 1.5, 0) + Vector3(1.5, 0, 1.5)))
				var _p := pipe
		13:
			if t == 3: _press("stunt_lock")
			if t == 6: _press("stunt_lock", false)
			if car.is_grinding:
				grind_seen = true
			if t == 60:
				lines.append("13. curved edge: grinding %s (%s)" % [grind_seen, rig.get("combo_names")])
				_next()
				_lane()
		14:
			# A manual: gas up, stick back, hold it level with part throttle,
			# let go: banked with MANUAL in it.
			if t == 1: _press("accelerate")
			if t == 70:
				_press("pitch_up")
				car.bot_input["accelerate"] = 0.35
			if t > 70 and t < 160:
				# (A player balancing it: more gas as it tips forward.)
				car.bot_input["accelerate"] = clampf(0.35 - float(rig.get("_man_b")) * 1.2 - float(rig.get("_man_v")) * 0.5, 0.0, 1.0)
				car.bot_input["brake"] = clampf(-(0.35 - float(rig.get("_man_b")) * 1.2 - float(rig.get("_man_v")) * 0.5), 0.0, 1.0)
			if t == 100:
				lines.append("14. manual: on %s, combo %s, pitch %.2f" % [bool(rig.get("_manual")), rig.get("combo_names"), car.body_pitch_extra])
			if t == 160:
				_press("pitch_up", false)
			if t == 220:
				lines.append("    manual banked %s, lost %s" % [banked, lost])
				_next()
				_lane()
		15:
			# BACK resets the car on its wheels where it is.
			if t == 1:
				car.global_transform = Transform3D(Basis(Vector3.FORWARD, PI), car.global_position + Vector3(0, 0.5, 0))
			if t == 40:
				Input.action_press("reset")
			if t == 41:
				Input.action_release("reset")
			if t == 70:
				lines.append("15. reset: upright %s at %s" % [car.global_basis.y.y > 0.9, car.global_position.round()])
				for l in lines:
					print(l)
				return true
	if f > 5000:
		for l in lines:
			print(l)
		print("TIMEOUT at step %d" % step)
		return true
	return false


## The taxiway, heading east, clear of everything.
func _lane() -> void:
	car.warp_to(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-10 * K, 0.6, 6 * K)))


func _next() -> void:
	if step <= 2:
		_lane()
	step += 1
	t0 = f
	banked.clear()
	lost.clear()
	car.bot_input = {}
