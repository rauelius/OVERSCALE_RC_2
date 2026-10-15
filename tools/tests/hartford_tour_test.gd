extends SceneTree
## Connecticut Tour, Hartford: the level's secrets and events one after
## another, with the enemy cars parked (some let out of their parking for a
## step: Red Tape, the panel, the load, the collapse): Tinker's Tower (up
## the ramp, the gears wrong then right, the plate and the missiles), the
## badges and the display case, the classified files (the AI can't break
## them; F to A opens the floor: Red Tape), the gold panel and the jump
## over the gap (Golden Parachute), a fall it saves, the drone's wash, the
## control tower (the Drone Incident), Lift A, bridge B, a skylight sat on,
## an electrical panel, a hanging load, the annex ramp and bridge A, the
## helipad ramp, Corporate Downsizing with three opponents on the annex,
## the way across the fallen annex, the Mega Health, a crate rammed.
## Prints PASS / FAIL lines and a summary.
## Run: godot --headless --path . --fixed-fps 60 -s res://tools/tests/hartford_tour_test.gd
var main: Node
var mgr: BattleManager
var lv: Node
var f := 0
var step := 0
var t_step := 0.0
var fails := 0
var passes := 0
var car: RCCar
var _drive := {}
var _live := {}
var _prop: TourProp
var _mark := Vector3.ZERO
var _maxy := -INF
var _miny := INF
var _picked: Array[RCCar] = []
var _n0 := 0
var _waiting := false


func _initialize() -> void:
	CTTour.reset("user://ct_tour_test_hartford.json")
	CTTour.begin(4)
	BattleManager.autopilot = true
	main = load("res://scenes/battle/tour/hartford.tscn").instantiate()
	root.add_child(main)


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if ok:
		passes += 1
	else:
		fails += 1


func _place(p: Vector3, face: Vector3, who: RCCar = null) -> void:
	var c := who if who else car
	var f2 := Vector3(face.x, 0, face.z).normalized()
	c.warp_to(Transform3D(Basis.looking_at(f2, Vector3.UP), p + Vector3.UP * 0.7))
	c.velocity = Vector3.ZERO
	c.speed = 0.0


func _hitem(kind: String, n := 0) -> Node3D:
	for it in get_nodes_in_group("hartford_items"):
		if str(it.get("kind")) == kind and (n == 0 or int(it.get("number")) == n):
			return it as Node3D
	return null


func _titem(kind: String) -> TourItem:
	for it in get_nodes_in_group("tour_items"):
		if (it as TourItem).kind == kind:
			return it as TourItem
	return null


func _props(kind: String, meta := "", value := "") -> Array[TourProp]:
	var out: Array[TourProp] = []
	for n in get_nodes_in_group("battle_props"):
		var p := n as TourProp
		if p and p.kind == kind and not p.dead and (meta == "" or str(p.get_meta(meta, "")) == value):
			out.append(p)
	return out


func _named(nm: String) -> Node:
	return main.find_child(nm, true, false)


func _nav_on(set_name: String) -> int:
	var k := 0
	for m in get_nodes_in_group("battle_nav"):
		if str((m as Node).get_meta("tour_set", "")) == set_name:
			k += 1
	return k


func _enemies() -> Array[RCCar]:
	var out: Array[RCCar] = []
	for c in mgr.cars:
		if c != car and is_instance_valid(c) and not (c.battle as BattleRig).wrecked:
			out.append(c)
	return out


## Let `c` out of its parking (it can be hurt, stunned, wrecked; it still
## doesn't drive).
func _free(c: RCCar) -> void:
	_live[c] = true
	var r := c.battle as BattleRig
	r.invulnerable = false
	r.guard_t = 0.0
	r.stun_immune_left = 0.0


func _physics_process(delta: float) -> bool:
	f += 1
	if f > 60 * 420:
		check(false, "the test ran out of time at step %d" % step)
		_done()
		return true
	if mgr == null:
		mgr = main.get_node_or_null("BattleManager") as BattleManager
		return false
	if mgr.tour == null or mgr.cars.is_empty():
		return false
	if lv == null:
		lv = mgr.tour.level_script
		car = mgr.player
		var ai := car.get_node_or_null("BattleAI")
		if ai:
			ai.queue_free()
		mgr._countdown = minf(mgr._countdown, 0.05)
		return false
	if not mgr.running:
		if mgr.over:
			check(false, "the round ended early (%s) at step %d" % [mgr.result, step])
			_done()
			return true
		return false
	t_step += delta
	car.bot_input = _drive
	# Park the enemy cars out of the way (harmless, not moving) but those
	# let out for a step.
	for c in mgr.cars:
		if c != car and is_instance_valid(c):
			c.controls_enabled = false
			c.bot_input = {}
			if not _live.has(c):
				(c.battle as BattleRig).invulnerable = true
	var rig := car.battle as BattleRig
	match step:
		0:
			check(lv != null and lv.get("director") != null, "the level's script is set up")
			var kinds := {}
			var total := 0
			for n in get_nodes_in_group("battle_props"):
				var p := n as TourProp
				if p:
					kinds[p.kind] = int(kinds.get(p.kind, 0)) + 1
					total += 1
			print("    breakables: %d %s" % [total, kinds])
			check(total >= 95, "about a hundred breakable things (%d)" % total)
			check(int(kinds.get("cabinet", 0)) == 14 and int(kinds.get("skylight", 0)) == 12 and int(kinds.get("bridge", 0)) == 10 and int(kinds.get("bracket", 0)) == 4, "the doc's counts: 14 cabinets, 12 skylights, 10 bridge sections, 4 brackets")
			_next()
		# ---------------------------------------------------- Tinker's Tower
		1:
			for b in _props("barricade"):
				if b.global_position.x < -80.0:
					b.battle_blast(100.0, car)
			_next()
		2:
			if t_step > 0.4:
				var left := 0
				for b in _props("barricade"):
					if b.global_position.x < -80.0:
						left += 1
				check(left == 0, "Tinker's Tower: the barricades across the ramp broken")
				_place(Vector3(-89.5, 0, -89.0), Vector3.BACK)
				_drive = {"accelerate": 1.0}
				_next()
		3:
			if t_step > 4.0:
				_drive = {}
				var p := car.global_position
				check(p.y > 4.5 and p.z > -71.0 and p.x > -92.5, "up the maintenance ramp onto the clock landing (%s)" % p.round())
				_place(Vector3(-95, 5, -68), Vector3.LEFT)   # III
				_next()
		4:
			if t_step > 0.3:
				check((lv.get("gear_seq") as Array) == [3], "gear III wound (%s)" % str(lv.get("gear_seq")))
				_place(Vector3(-95, 5, -64), Vector3.LEFT)   # VI: wrong
				_next()
		5:
			if t_step > 0.3:
				check((lv.get("gear_seq") as Array).is_empty(), "the wrong gear (VI second) resets the clock")
				_place(Vector3(-95, 5, -68), Vector3.LEFT)
				_next()
		6:
			if t_step > 0.3:
				_place(Vector3(-98.5, 5, -66), Vector3.LEFT)  # IX
				_next()
		7:
			if t_step > 0.3:
				_place(Vector3(-95, 5, -64), Vector3.LEFT)    # VI
				_next()
		8:
			if t_step > 0.5:
				check(bool(lv.get("clock_done")), "III, IX, VI: the clock face opens")
				var door := get_nodes_in_group("tour_clock_door")[0] as StaticBody3D
				check(door.collision_layer == 0, "the clock face is out of the way")
				_place(_titem("plate").global_position, Vector3.LEFT)
				_next()
		9:
			if t_step > 0.4:
				check(bool(CTTour.record("hartford").plate), "plate 5/8 found and saved")
				_place(_hitem("power_missiles").global_position, Vector3.LEFT)
				_next()
		10:
			if t_step > 0.4:
				check(int(rig.ammo["missile"]) >= 3, "three power missiles (%d)" % int(rig.ammo["missile"]))
				_place(_hitem("badge", 1).global_position, Vector3.FORWARD)
				_next()
		# ---------------------------------------------------- Employee of the Month
		11:
			if t_step > 0.4:
				_place(_hitem("badge", 2).global_position, Vector3.FORWARD)
				_next()
		12:
			if t_step > 0.4:
				_place(_hitem("badge", 3).global_position, Vector3.FORWARD)
				_next()
		13:
			if t_step > 0.4:
				check(int(lv.get("badges")) == 3, "all three badges (the annex, the helipad, riding Lift A): %d" % int(lv.get("badges")))
				_place(Vector3(112, 9, 73), Vector3.BACK)
				_next()
		14:
			if t_step > 0.5:
				check(bool(lv.get("badges_delivered")), "delivered to the TownPlace display case")
				check((get_nodes_in_group("tour_display_prize")[0] as Node3D).visible, "the Paper Pusher's on show")
				# Classified: the AI's fire doesn't count on the lettered ones.
				var a := _props("cabinet", "letter", "A")[0]
				a.battle_blast(300.0, _enemies()[0])
				_next()
		15:
			if t_step > 0.3:
				check(not _props("cabinet", "letter", "A").is_empty(), "an opponent's blast doesn't break a lettered cabinet")
				_next()
		16, 17, 18, 19, 20, 21:
			if t_step > 0.25:
				var letter: String = ["F", "E", "D", "C", "B", "A"][step - 16]
				var cab := _props("cabinet", "letter", letter)
				if not cab.is_empty():
					cab[0].battle_blast(300.0, car)
				_next()
		22:
			if t_step > 1.0:
				check(int(lv.get("classified_next")) == 6 and not bool(lv.get("classified_jammed")), "F to A: the files in order")
				var rt := _hitem("red_tape")
				check(rt != null and rt.visible, "the floor compartment's open: Red Tape")
				_picked.clear()
				for c in _enemies().slice(0, 2):
					_free(c)
					_picked.append(c)
				_place(rt.global_position, Vector3.FORWARD)
				_next()
		23:
			if t_step > 0.4:
				check(bool(lv.get("red_tape_found")), "Red Tape taken")
				var frozen := 0
				for c in _picked:
					if (c.battle as BattleRig).stun_kind == "freeze":
						frozen += 1
				check(frozen == 2 and int(lv.get("red_tape_used")) >= 2, "the opponents out there are tied up (%d of 2, %d in all)" % [frozen, int(lv.get("red_tape_used"))])
				for c in _picked:
					_live.erase(c)
				# Golden Parachute: the panel, then the jump.
				_props("gold_panel")[0].battle_blast(100.0, car)
				_next()
		# ---------------------------------------------------- Golden Parachute
		24:
			if t_step > 0.4:
				check(bool(lv.get("corridor_open")), "the $ panel's down: the corridor's open")
				_place(Vector3(110, 9, -12.5), Vector3.FORWARD)
				_drive = {"accelerate": 1.0, "boost": 1.0}
				_maxy = -INF
				_next()
		25:
			if f % 15 == 0:
				print("    jump: %s speed %.1f floor %s" % [car.global_position.snappedf(0.1), car.velocity.length(), car.is_on_floor()])
			_maxy = maxf(_maxy, car.global_position.y)
			if bool(lv.get("parachute_held")) or t_step > 5.0:
				_drive = {}
				check(bool(lv.get("parachute_held")), "through the corridor, over the gap onto the helipad: the Golden Parachute (%s)" % car.global_position.round())
				if not bool(lv.get("parachute_held")):
					lv.set("parachute_held", true)   # (to test what it does anyway)
				_next()
		26:
			if t_step > 1.0:
				rig.health = 50.0
				_place(Vector3(110, 11.0, -54), Vector3.FORWARD)
				_next()
		27:
			if t_step > 2.0:
				check(bool(lv.get("parachute_used")) and not bool(lv.get("parachute_held")), "it caught a fall into the gap")
				check(absf(rig.health - 50.0) < 0.5, "and that fall cost nothing (health %d)" % int(rig.health))
				rig.health = 100.0
				lv.get("_drone").call("land_now")
				_place(Vector3(100, 12, -86), Vector3.RIGHT)
				_next()
		# ---------------------------------------------------- the drone
		28:
			if t_step > 0.6:
				var pad := Vector3(110, 12, -76)
				lv.set("gust_t", 30.0)
				_place(pad + Vector3(4.0, 0, 0), Vector3.FORWARD)
				_mark = pad
				_n0 = 0
				for p in get_nodes_in_group("battle_pickups"):
					if (p as Node3D).global_position.distance_to(pad) < 12.0 and (p as Node).get_meta("once", false):
						_n0 += 1
				_next()
		29:
			if t_step > 1.0:
				var d := Vector2(car.global_position.x - _mark.x, car.global_position.z - _mark.z).length()
				check(d > 6.0, "the drone's rotor wash shoves you off the pad (%.1f m out)" % d)
				check(_n0 >= 2, "it delivered two ammo crates by the pad (%d)" % _n0)
				_place(Vector3(100, 12, -88), Vector3.RIGHT)
				var before := 0
				for p in get_nodes_in_group("battle_pickups"):
					if (p as Node).get_meta("once", false):
						before += 1
				_n0 = before
				_props("control_tower")[0].battle_blast(300.0, car)
				_next()
		30:
			if t_step > 4.0:
				check(bool(lv.get("drone_incident")), "the control tower's down: the Drone Incident")
				check(CTTour.has_achievement("air_traffic_violation"), "achievement: Air Traffic Violation")
				var blk := _named("Block") as StaticBody3D
				check(blk != null and blk.collision_layer == 1, "the crashed drone blocks part of the helipad")
				var now := 0
				for p in get_nodes_in_group("battle_pickups"):
					if (p as Node).get_meta("once", false):
						now += 1
				check(now - _n0 >= 5, "weapon crates scattered (%d)" % (now - _n0))
				for b in _props("barricade", "shortcut", "lift_a"):
					b.battle_blast(100.0, car)
				_waiting = true
				_next()
		# ---------------------------------------------------- Lift A
		31:
			var plat := (_named("LiftA") as Node).get_child(0) as Node3D
			if t_step > 0.4 and plat.global_position.y < 0.3:
				check(_props("barricade", "shortcut", "lift_a").is_empty(), "the shaft's barricades broken")
				_place(plat.global_position + Vector3(0, 0.2, 0), Vector3.FORWARD)
				_maxy = -INF
				_next()
		32:
			_maxy = maxf(_maxy, car.global_position.y)
			if t_step > 8.5:
				check(_maxy > 8.5, "Lift A carries you up to Prime Financial's roof (top %.1f)" % _maxy)
				_props("lift_support", "lift_name", "LiftA")[0].battle_blast(200.0, car)
				_place(Vector3(104, 9, -16), Vector3.BACK)
				_next()
		33:
			if t_step > 3.0:
				var mv := _named("LiftA") as Node3D
				var plat := mv.get_child(0) as Node3D
				check(not mv.is_physics_processing() and plat.global_position.y < 0.5, "its support broken: Lift A stops, at the bottom (y %.1f)" % plat.global_position.y)
				for b in _props("barricade", "shortcut", "bridge_b"):
					b.battle_blast(100.0, car)
				_next()
		# ---------------------------------------------------- bridge B
		34:
			if t_step > 0.4:
				check(_nav_on("bridge_b") == 3, "bridge B's barricades down: it's on the AI's routes (%d)" % _nav_on("bridge_b"))
				_place(Vector3(96, 9, -20), Vector3.BACK)
				_drive = {"accelerate": 1.0}
				_next()
		35:
			if t_step > 4.0:
				_drive = {}
				var p := car.global_position
				check(p.z > 19.0 and p.y > 8.5, "across bridge B to TownPlace (%s)" % p.round())
				var sec := _props("bridge", "bridge", "b")
				sec[2].battle_blast(100.0, car)
				_next()
		36:
			if t_step > 0.4:
				check(_nav_on("bridge_b") == 0 and _props("bridge", "bridge", "b").size() == 4, "a section shot out: bridge B's off the routes")
				lv.set("gust_t", 30.0)   # (no gust blowing you off it)
				_place(Vector3(30, 9, -60), Vector3.FORWARD)
				_next()
		# ---------------------------------------------------- skylight, panel, load
		37:
			if t_step > 3.0:
				var sk := 0
				for s in _props("skylight"):
					if s.global_position.distance_to(Vector3(30, 9, -60)) < 2.0:
						sk += 1
				check(sk == 0 and car.global_position.y < 3.0, "sat on a skylight: it gives way, down into the garage (y %.1f)" % car.global_position.y)
				var e := _enemies()[0]
				_free(e)
				_picked = [e]
				_place(Vector3(80.5, 9, -46), Vector3.FORWARD, e)
				_place(Vector3(40, 9, -20), Vector3.FORWARD)
				_next()
		38:
			if t_step > 0.5:
				for p in _props("electrical"):
					if p.global_position.distance_to(Vector3(82.5, 9, -46)) < 1.0:
						p.battle_blast(100.0, car)
				_next()
		39:
			if t_step > 0.3:
				var e := _picked[0]
				check((e.battle as BattleRig).stun_kind == "emp", "an electrical panel broken: the car by it's scrambled (EMP)")
				_place(Vector3(71, 9, -36), Vector3.FORWARD, e)
				(e.battle as BattleRig).health = 100.0
				_next()
		40:
			if t_step > 0.6:
				for p in _props("load"):
					if p.global_position.distance_to(Vector3(71, 15, -36)) < 1.5:
						_prop = p
						p.battle_blast(100.0, car)
				_next()
		41:
			if t_step > 1.5:
				var e := _picked[0]
				check((e.battle as BattleRig).health < 90.0, "a hanging load shot down onto the car under it (health %d)" % int((e.battle as BattleRig).health))
				check(_prop != null and _prop.global_position.y < 10.0, "it lies on the roof now (y %.1f)" % (_prop.global_position.y if _prop else -1.0))
				_live.erase(e)
				# The annex ramp, then across bridge A to the helipad.
				_place(Vector3(27, 9, -76), Vector3.RIGHT)
				_drive = {"accelerate": 1.0}
				_waiting = true
				_next()
		# ---------------------------------------------------- the routes up
		42:
			var q := car.global_position
			if q.y > 12.5 and q.x > 53.0 and q.x < 75.0 and car.is_on_floor():
				_waiting = false
			if t_step > 3.5:
				_drive = {}
				check(not _waiting, "up the ramp onto the Filing Department (now %s)" % q.round())
				_place(Vector3(55, 13, -75), Vector3.RIGHT)
				_drive = {"accelerate": 1.0}
				_next()
		43:
			if t_step > 4.0:
				_drive = {}
				var p := car.global_position
				check(p.x > 97.0 and p.y > 11.5, "across the annex and bridge A onto the helipad (%s)" % p.round())
				_place(Vector3(78, 9, -87.5), Vector3.RIGHT)
				_drive = {"accelerate": 1.0}
				_next()
		44:
			if t_step > 3.0:
				_drive = {}
				var p := car.global_position
				check(p.x > 97.0 and p.y > 11.5, "up the ramp from the garage roof to the helipad (%s)" % p.round())
				# Corporate Downsizing: three opponents on the annex.
				_picked.clear()
				var spots := [Vector3(58, 13, -72), Vector3(70, 13, -72), Vector3(64.5, 13, -67)]
				for c in _enemies():
					if _picked.size() >= 3:
						break
					_free(c)
					_picked.append(c)
					_place(spots[_picked.size() - 1], Vector3.RIGHT, c)
				_place(Vector3(30, 9, -30), Vector3.FORWARD)
				_next()
		# ---------------------------------------------------- Corporate Downsizing
		45:
			if t_step > 0.6:
				for b in get_nodes_in_group("tour_bracket"):
					(b as TourProp).battle_blast(300.0, car)
				_next()
		46:
			if t_step > 0.5:
				check(int(lv.get("brackets_left")) == 0 and bool(lv.get("collapsing")), "all four support brackets down: it's coming down")
				_next()
		47:
			if t_step > 4.5:
				check(bool(lv.get("collapsed")), "the annex collapsed")
				check(int(lv.get("collapse_kills")) >= 3, "the three opponents on it are out (%d)" % int(lv.get("collapse_kills")))
				var out := 0
				for c in _picked:
					if (c.battle as BattleRig).out:
						out += 1
				check(out == 3, "out for good (%d of 3)" % out)
				check(CTTour.has_achievement("corporate_restructuring"), "achievement: Corporate Restructuring")
				check(CTTour.has_achievement("budget_cuts"), "achievement: Budget Cuts")
				check(_props("bridge", "bridge", "a").is_empty(), "bridge A went with it")
				check(_nav_on("annex") == 0 and _nav_on("bridge_a") == 0, "the annex and bridge A are off the AI's routes")
				var solid := 0
				for n in get_nodes_in_group("tour_collapse_after"):
					if n is CollisionObject3D and (n as CollisionObject3D).collision_layer == 1:
						solid += 1
				check(solid == 3, "the fallen halves and the cabinet pile are solid (%d)" % solid)
				var mh := _titem("full_health")
				check(mh != null and mh.visible, "the Mega Health's exposed")
				for c in _picked:
					_live.erase(c)
				rig.health = 40.0
				_place(Vector3(46, 9, -72), Vector3.RIGHT)
				_drive = {"accelerate": 1.0}
				_next()
		48:
			if f % 20 == 0:
				print("    across: %s floor %s" % [car.global_position.snappedf(0.1), car.is_on_floor()])
			if t_step > 4.0:
				_drive = {}
				var p := car.global_position
				check(p.x > 70.0, "up the fallen deck, over the cabinet pile and down the other side (%s)" % p.round())
				check(rig.health >= 99.0, "the Mega Health picked up on the pile on the way (%d)" % int(rig.health))
				_next()
		49:
			if t_step > 0.2:
				var cr: TourProp = null
				for p in _props("crate"):
					if p.global_position.distance_to(Vector3(98.5, 9, -30)) < 1.0:
						cr = p
				_prop = cr
				_place(cr.global_position + Vector3(0, 0, 16), Vector3.FORWARD)
				_drive = {"accelerate": 1.0, "boost": 1.0}
				_next()
		50:
			if t_step > 3.0:
				_drive = {}
				check(not is_instance_valid(_prop) or _prop.dead, "an office crate rammed to bits")
				var rows: Array = lv.call("checklist")
				print("    checklist: %s" % str(rows))
				check(rows.size() == 5, "the level's checklist rows (%d)" % rows.size())
				_done()
				return true
	return false


func _next() -> void:
	step += 1
	t_step = 0.0


func _done() -> void:
	print("HARTFORD TOUR TEST: %s (%d passed)" % ["ok" if fails == 0 else "%d failed" % fails, passes])
