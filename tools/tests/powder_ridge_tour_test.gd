extends SceneTree
## Connecticut Tour, Powder Ridge: the level's secrets and events, one after
## another, with the enemy cars parked (and harmless) except the ones a step
## needs: the basin's ice (a tile shot through, a car into the water, the
## AI's no-go boxes, stage 2), the Big Thaw (heaters, valve, three enemies
## on the ice, the walkways and the frozen ramp, Ice Age Over, Icebreaker),
## Blizzard Warning (Snow Blind, the snowbanks), Absolute Zero (the blue
## cannons, the tunnel, the freeze), Lift Ticket to Nowhere (the ride,
## plate 6/8, the Power Missile cache), Tubular Destruction (the hatch, the
## Snowball Effect), Snow Problem (Frostbite), icicles, signs, racks; and
## your car driven up the terrace ramp, carried by the tubing conveyor,
## through the frozen tunnel, along the north walkway and up the frozen
## ramp. Prints PASS / FAIL lines and a summary.
## Run: godot --headless --path . --fixed-fps 60 -s res://tools/tests/powder_ridge_tour_test.gd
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
var _victims: Array = []
var _mark := Vector3.ZERO
var _piece: Node
var _snow: Node3D
var _hp := 0.0
var _t_all := 0.0


func _initialize() -> void:
	CTTour.reset("user://ct_tour_test_powder_ridge.json")
	CTTour.begin(5)
	BattleManager.autopilot = true
	main = load("res://scenes/battle/tour/powder_ridge.tscn").instantiate()
	root.add_child(main)


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if ok:
		passes += 1
	else:
		fails += 1


func _gy(x: float, z: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, 60, z), Vector3(x, -10, z))
	q.collision_mask = 1
	var ex: Array[RID] = []
	for c in get_nodes_in_group("battle_cars"):
		ex.append((c as CollisionObject3D).get_rid())
	q.exclude = ex
	var hit := (main as Node3D).get_world_3d().direct_space_state.intersect_ray(q)
	return float(hit.position.y) if not hit.is_empty() else 0.0


func _place(c: RCCar, p: Vector3, face: Vector3) -> void:
	var f2 := Vector3(face.x, 0, face.z).normalized()
	c.warp_to(Transform3D(Basis.looking_at(f2, Vector3.UP), p + Vector3.UP * 0.7))
	c.velocity = Vector3.ZERO


func _find(kind: String) -> Node3D:
	for it in get_nodes_in_group("pr_finds"):
		if str(it.get("kind")) == kind and is_instance_valid(it):
			return it as Node3D
	return null


func _item(kind: String) -> TourItem:
	for it in get_nodes_in_group("tour_items"):
		if (it as TourItem).kind == kind:
			return it as TourItem
	return null


func _piece_named(n: String) -> Node:
	for p in get_nodes_in_group("pr_ice"):
		if str((p as Node).name) == n:
			return p
	return null


func _props(g: String) -> Array:
	var out: Array = []
	for p in get_nodes_in_group(g):
		if is_instance_valid(p) and not (p as TourProp).dead:
			out.append(p)
	return out


func _enemies() -> Array:
	var out: Array = []
	for c in mgr.cars:
		if c != car and is_instance_valid(c) and not (c.battle as BattleRig).out and not (c.battle as BattleRig).wrecked:
			out.append(c)
	return out


func _in_nav(id: String) -> bool:
	for m in get_nodes_in_group("battle_nav"):
		if str((m as Node).get_meta("id", "")) == id:
			return true
	return false


func _physics_process(delta: float) -> bool:
	f += 1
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
		return false
	t_step += delta
	_t_all += delta
	if _t_all > 600.0:
		check(false, "the test ran out of time at step %d" % step)
		_done()
		return true
	car.bot_input = _drive
	if step < 33:
		(car.battle as BattleRig).health = maxf((car.battle as BattleRig).health, 60.0)
	# Every enemy parked and harmless (newcomers too), but this step's victims.
	for c in mgr.cars:
		if c != car and is_instance_valid(c):
			c.controls_enabled = false
			if not c in _victims:
				(c.battle as BattleRig).invulnerable = true
	match step:
		0:
			check(lv != null and lv.get("director") != null, "the level's script is set up")
			check(get_nodes_in_group("pr_ice").size() == 67, "the Frozen Basin: %d ice pieces (66 + the centre)" % get_nodes_in_group("pr_ice").size())
			var kinds := {}
			for p in get_nodes_in_group("pr_ice"):
				kinds[str(p.get("kind"))] = int(kinds.get(str(p.get("kind")), 0)) + 1
			check(int(kinds.get("tile", 0)) == 48 and int(kinds.get("bridge", 0)) == 12 and int(kinds.get("large", 0)) == 6, "48 tiles, 12 bridges, 6 large platforms (%s)" % kinds)
			var n := 0
			for p in get_nodes_in_group("battle_props"):
				if p is TourProp and not str((p as TourProp).kind) in ["cover", "heater_switch", "lift_switch"]:
					n += 1
			check(n == 109, "109 breakables round the resort (%d)" % n)
			check(int(lv.get("stage")) == 1 and absf(float(lv.call("ice_left")) - 1.0) < 0.001, "stage 1, Frozen Solid, all the ice")
			# The terrace ramp (a new route).
			_place(car, Vector3(44, _gy(44, -45), -45), Vector3.RIGHT)
			_drive = {"accelerate": 1.0}
			_next()
		1:
			var p := car.global_position
			if (p.y > 2.6 and p.x > 64.5 and p.x < 82.0) or t_step > 6.0:
				_drive = {}
				check(p.y > 2.6 and p.x > 64.5 and p.x < 82.0, "up the ramp onto the Lodge Terrace (%s)" % p.round())
				# The tubing conveyor carries a car uphill.
				_mark = Vector3(-126, _gy(-126, -41.5), -41.5)
				_place(car, _mark, Vector3.FORWARD)
				_next()
		2:
			if t_step > 3.0:
				var p := car.global_position
				check(p.x < _mark.x - 12.0 and p.y > _mark.y + 2.0, "the tubing conveyor carried it up (%.1f m west, %.1f m up)" % [_mark.x - p.x, p.y - _mark.y])
				# A tile shot through.
				_piece = _piece_named("IceT30")
				_piece.call("battle_blast", 30.0, car)
				_next()
		3:
			if t_step > 0.3:
				check(int(_piece.get("state")) == 0 and (_piece.get_node("Cracks1") as Node3D).visible, "a tile hit: cracked, still holding")
				_piece.call("battle_blast", 40.0, car)
				_next()
		4:
			if t_step > 0.4:
				check(int(_piece.get("state")) == 1, "hit again: it's cracking (the warning)")
				_next()
		5:
			if t_step > 2.6:
				check(int(_piece.get("state")) >= 2, "and it's gone in")
				check(int(lv.call("no_go_count")) > 0, "the AI keeps off it (%d no-go boxes)" % int(lv.call("no_go_count")))
				# An enemy over the hole: into the water.
				var e: RCCar = _enemies()[0]
				_victims.append(e)
				(e.battle as BattleRig).invulnerable = false
				var r: Rect2 = _piece.get("rect")
				_place(e, Vector3(r.get_center().x, 0.5, r.get_center().y), Vector3.RIGHT)
				_piece = e
				_next()
		6:
			if t_step > 2.0:
				check((_piece.battle as BattleRig).wrecked, "an enemy into the freezing water: wrecked")
				# Stage 2.
				lv.call("force_stage", 2)
				_next()
		7:
			if t_step > 11.0:
				var gone := 0
				var all := 0
				for p in get_nodes_in_group("pr_ice"):
					if int(p.get("stage")) == 2:
						all += 1
						if int(p.get("state")) >= 2:
							gone += 1
				check(gone == all and all == 20, "Stress Fractures: the 20 outer tiles went in (%d of %d)" % [gone, all])
				var keep := true
				for n in ["IceCentre", "IceL1", "IceL2", "IceB1", "IceB2"]:
					if int(_piece_named(n).get("state")) != 0:
						keep = false
				check(keep, "the centre and the west / east spine still there")
				check(float(lv.call("ice_left")) < 0.95, "the basin's ice: %d%%" % roundi(float(lv.call("ice_left")) * 100.0))
				# The heaters.
				for p in _props("pr_cover"):
					(p as TourProp).battle_blast(80.0, car)
				_next()
		8:
			if t_step > 0.5:
				check(_props("pr_cover").is_empty(), "the three heater covers broken")
				check(_valve().hp > 100000.0, "the valve can't be hurt yet")
				for p in _props("pr_heater_switch"):
					(p as TourProp).battle_blast(5.0, car)
				_next()
		9:
			if t_step > 0.5:
				check(int(lv.get("heaters")) == 3 and bool(lv.get("valve_open")), "the three heater switches on: the valve's exposed")
				check(_valve().hp <= 60.0, "the valve can be broken now")
				# Three enemies out on the ice that'll go.
				var spots := ["IceL3", "IceL4", "IceL5"]
				var es := _enemies()
				for k in mini(3, es.size()):
					var e: RCCar = es[k]
					_victims.append(e)
					(e.battle as BattleRig).invulnerable = false
					var r: Rect2 = _piece_named(spots[k]).get("rect")
					_place(e, Vector3(r.get_center().x, 0.2, r.get_center().y), Vector3.RIGHT)
				_place(car, Vector3(98, 0.1, 8), Vector3.FORWARD)
				_next()
		10:
			if t_step > 1.0:
				_valve().battle_blast(200.0, car)
				_next()
		11:
			if t_step > 0.5:
				check(bool(lv.get("thawed")), "the valve's broken: the Big Thaw")
				check(CTTour.has_achievement("ice_age_over"), "achievement: Ice Age Over")
				_next()
		12:
			if t_step > 10.5:
				var left := 0
				for p in get_nodes_in_group("pr_ice"):
					if bool(p.get("thaw")) and int(p.get("state")) < 2:
						left += 1
				check(left == 0, "every piece the thaw takes went in (%d left)" % left)
				var hold := true
				for n in ["IceCentre", "IceL1", "IceL2"]:
					if int(_piece_named(n).get("state")) != 0:
						hold = false
				check(hold, "the centre and the west and east platforms hold")
				check(int(lv.get("thaw_outs")) >= 3, "three enemies on the ice went in (%d)" % int(lv.get("thaw_outs")))
				check(CTTour.has_achievement("icebreaker"), "achievement: Icebreaker")
				var up := 0
				for w in get_nodes_in_group("pr_walkway"):
					if (w as StaticBody3D).collision_layer == 1 and absf((w as Node3D).position.y) < 0.05:
						up += 1
				check(up == 3, "the three maintenance walkways are up (%d)" % up)
				var ramp := get_nodes_in_group("pr_thaw_ramp")[0] as StaticBody3D
				check(ramp.collision_layer == 1 and ramp.visible, "the frozen ramp to the Lodge Terrace")
				check(_in_nav("iwn") and _in_nav("fr_b") and not _in_nav("il3") and _in_nav("il1"), "the AI's routes: the walkway and the ramp on, the sunk platforms off")
				# Along the north walkway onto the centre.
				_place(car, Vector3(98, 0.1, -26), Vector3.BACK)
				_drive = {"accelerate": 0.6}
				_next()
		13:
			if car.global_position.z > 0.0:
				_drive = {"brake": 1.0}
			if t_step > 4.0:
				_drive = {}
				var p := car.global_position
				check(p.y > -0.3 and p.z > -6.0 and p.z < 12.0 and absf(p.x - 98.0) < 8.0 and not (car.battle as BattleRig).wrecked, "along the north walkway onto the centre (%s)" % p.round())
				# Up the frozen ramp to the terrace.
				_place(car, Vector3(73, 0.1, -19), Vector3.FORWARD)
				_drive = {"accelerate": 1.0}
				_next()
		14:
			if t_step > 3.5:
				_drive = {}
				var p := car.global_position
				check(p.y > 2.6 and p.z < -39.0 and p.z > -50.5, "up the frozen ramp onto the Lodge Terrace (%s)" % p.round())
				# Blizzard Warning.
				(get_nodes_in_group("pr_generator")[0] as TourProp).battle_blast(300.0, car)
				_next()
		15:
			if t_step > 2.0:
				check(float(lv.get("storm_t")) > 20.0, "the generator's down: Blizzard Warning (%.0f s)" % float(lv.get("storm_t")))
				var on := 0
				for d in get_nodes_in_group("pr_storm_drift"):
					if (d as StaticBody3D).collision_layer == 1:
						on += 1
				check(on == get_nodes_in_group("pr_storm_drift").size(), "the snowdrifts pile up (%d)" % on)
				var we := main.get_node("WorldEnvironment") as WorldEnvironment
				check(we.environment.fog_density > 0.004, "the whiteout (fog %.4f)" % we.environment.fog_density)
				# An enemy wrecked by you in it.
				var es := _enemies()
				var e: RCCar = null
				for c in es:
					if (c.battle as BattleRig).guard_t <= 0.0:
						e = c
						break
				if e:
					_victims.append(e)
					(e.battle as BattleRig).invulnerable = false
					(e.battle as BattleRig).take_damage(500.0, car, Vector3.ZERO, "gun")
				_next()
		16:
			if t_step > 1.0:
				check(CTTour.has_achievement("snow_blind"), "achievement: Snow Blind")
				_next()
		17:
			if float(lv.get("storm_t")) <= 0.0 and t_step > 1.0:
				var banks := 0
				for b in get_nodes_in_group("pr_storm_bank"):
					if (b as StaticBody3D).collision_layer == 1:
						banks += 1
				check(banks == 2, "the blizzard's over: two snowbanks stay in the alley")
				# Absolute Zero: the three blue cannons.
				for c in _props("pr_cannon"):
					if bool((c as TourProp).get_meta("blue", false)):
						(c as TourProp).battle_blast(100.0, car)
				_next()
		18:
			if t_step > 0.5:
				check(bool(lv.get("tunnel_frozen")), "the three blue cannons down: the tunnel's frozen")
				var plug := get_nodes_in_group("pr_tunnel_ice")[0] as StaticBody3D
				check(plug.collision_layer == 1, "its flood is ice you can drive on")
				_place(car, Vector3(110, _gy(110, 42.5), 42.5), Vector3.RIGHT)
				_drive = {"accelerate": 0.8}
				_next()
		19:
			if t_step > 5.0 or bool(lv.get("az_taken")):
				_drive = {}
				check(bool(lv.get("az_taken")) and "absolute_zero" in (lv.get("weapons_held") as Array), "up the ramp, through the frozen tunnel: Absolute Zero (%s)" % car.global_position.round())
				for c in _enemies():
					(c.battle as BattleRig).invulnerable = false
				lv.call("fire_secret", "absolute_zero")
				_next()
		20:
			if t_step > 0.3:
				var frozen := 0
				var all := 0
				for c in _enemies():
					all += 1
					if (c.battle as BattleRig).stun_kind == "freeze":
						frozen += 1
				check(frozen > 0 and frozen >= all - 1, "Absolute Zero: %d of %d enemies frozen" % [frozen, all])
				check(not "absolute_zero" in (lv.get("weapons_held") as Array), "and it's used up")
				for c in _enemies():
					if not c in _victims:
						(c.battle as BattleRig).invulnerable = true
				# Lift Ticket to Nowhere: the grille off, in through it.
				(get_nodes_in_group("pr_grille")[0] as TourProp).battle_blast(50.0, car)
				_place(car, Vector3(138, _gy(138, -24), -24), Vector3.RIGHT)
				_drive = {"accelerate": 0.7}
				_next()
		21:
			if not _drive.is_empty() and (int(lv.get("lift_switches")) >= 1 or t_step > 4.0):
				_drive = {}
				check(int(lv.get("lift_switches")) >= 1, "in through the vent grille: a lift switch rammed (%s)" % car.global_position.round())
				for p in _props("pr_lift_switch"):
					(p as TourProp).battle_blast(5.0, car)
				t_step = 0.0
			elif _drive.is_empty() and t_step > 0.5:
				check(bool(lv.get("lift_ready")), "the three lift switches: the basket's on")
				var b := get_nodes_in_group("pr_basket")[0] as Node3D
				_place(car, b.global_position - Vector3.UP * 0.4, Vector3.LEFT)
				_next()
		22:
			if t_step > 1.0 and _mark != Vector3.ONE:
				_mark = Vector3.ONE
				check(bool(lv.get("riding")), "onto the basket: it's moving")
			if t_step > 2.0 and not bool(lv.get("riding")):
				check(bool(lv.get("ride_done")) and car.global_position.y > 9.0, "carried over the basin to the hidden platform (%s)" % car.global_position.round())
				_place(car, _item("plate").global_position, Vector3.LEFT)
				_next()
			elif t_step > 30.0:
				check(false, "the basket ride never finished")
				_next()
		23:
			if t_step > 0.5:
				check(bool(CTTour.record("powder_ridge").plate), "plate 6/8 found and saved")
				var pc := _find("power")
				if pc:
					_place(car, pc.global_position, Vector3.LEFT)
				_next()
		24:
			if t_step > 0.5:
				check(int((car.battle as BattleRig).ammo["missile"]) >= 4 and int((car.battle as BattleRig).ammo["homing"]) >= 3, "the Power Missile cache")
				# Tubular Destruction.
				for p in _props("pr_star_tube"):
					(p as TourProp).battle_blast(50.0, car)
				_next()
		25:
			if t_step > 0.5:
				check(int(lv.get("stars")) == 5, "five star tubes")
				_place(car, Vector3(-130, _gy(-130, -41.5), -41.5), Vector3.BACK)
				_next()
		26:
			if t_step > 1.0:
				check(bool(lv.get("hatch_open")), "back to the tubing conveyor: the hatch opens")
				var sb := _find("snowball")
				check(sb != null and sb.visible, "the Snowball Effect under it")
				if sb:
					_place(car, sb.global_position, Vector3.RIGHT)
				_next()
		27:
			if t_step > 0.6:
				check("snowball" in (lv.get("weapons_held") as Array), "the Snowball Effect picked up")
				_place(car, Vector3(-150, _gy(-150, -30), -30), Vector3.RIGHT)
				_next()
		28:
			if t_step > 0.5:
				lv.call("fire_secret", "snowball")
				for n in main.get_children():
					if n.get_script() == load("res://scripts/battle/tour/powder_ridge_snowball.gd"):
						_snow = n as Node3D
				check(_snow != null, "the Snowball Effect let go")
				if _snow:
					_mark = _snow.global_position
				_next()
		29:
			if t_step > 2.0:
				check(_snow == null or not is_instance_valid(_snow) or _snow.global_position.distance_to(_mark) > 15.0, "it rolls off downhill (%.0f m)" % (_snow.global_position.distance_to(_mark) if is_instance_valid(_snow) else -1.0))
				# Snow Problem: the three parts to the workshop.
				for k in ["tires", "battery", "chassis"]:
					var it := _find(k)
					if it:
						_place(car, it.global_position, Vector3.RIGHT)
						# (one per frame would be tidier; three warps in a row
						# all register: the area sees the last one, so wait)
						break
				_next()
		30:
			if t_step > 0.5:
				var it: Node3D = null
				for k in ["tires", "battery", "chassis"]:
					it = _find(k)
					if it and not bool(it.get("taken")):
						break
					it = null
				if it:
					_place(car, it.global_position, Vector3.RIGHT)
					t_step = 0.0
				else:
					check((lv.get("parts") as Array).size() == 3, "the snow tires, the thermal battery, the chassis plate")
					(get_nodes_in_group("pr_workshop_door")[0] as TourProp).battle_blast(80.0, car)
					_next()
		31:
			if t_step > 0.5:
				check(bool(lv.get("workshop_open")), "the workshop's frozen door broken")
				_place(car, Vector3(78, 3.2, -47.5), Vector3.FORWARD)
				_next()
		32:
			if t_step > 0.6:
				check(bool(lv.get("delivered")), "the parts delivered: Snow Problem")
				var won: Array = lv.call("on_won")
				check(CTTour.has_driver("frostbite") and not str(won).to_upper().contains("COMING IN AN UPDATE"), "on the win: Frostbite quietly recorded, no promise (Nov 30) (%s)" % [won])
				# An icicle over your car.
				_hp = (car.battle as BattleRig).health
				_place(car, Vector3(94, _gy(94, -34.4), -34.4), Vector3.RIGHT)
				_next()
		33:
			if t_step > 2.0:
				var gone := true
				for n in get_nodes_in_group("pr_icicle"):
					if (n as TourProp).global_position.distance_to(Vector3(94, 4.2, -35.1)) < 1.0 and not (n as TourProp).dead:
						gone = false
				check(gone and (car.battle as BattleRig).health < _hp, "an icicle dropped on the car under it (%d -> %d)" % [int(_hp), int((car.battle as BattleRig).health)])
				var s := _props("pr_sign")[0] as TourProp
				s.battle_blast(50.0, car)
				_piece = s
				var r := _props("pr_rack")[0] as TourProp
				r.battle_blast(50.0, car)
				var sm: TourProp = null
				for m in _props("pr_snowmobile"):
					if bool((m as TourProp).get_meta("boom", false)):
						sm = m
						break
				sm.battle_blast(60.0, car)
				_next()
		34:
			if t_step > 1.5:
				check(is_instance_valid(_piece) and (_piece as TourProp).dead and (_piece as StaticBody3D).collision_layer == 0 and (_piece as Node3D).basis.orthonormalized().y.y < 0.4, "an ice sign comes down across the way")
				var rows: Array = lv.call("checklist")
				var all := true
				for row in rows:
					if not bool(row[1]):
						all = false
				check(rows.size() == 5 and all, "the level's checklist: all five ticked")
				_done()
				return true
	return false


func _valve() -> TourProp:
	return get_nodes_in_group("pr_valve")[0] as TourProp


func _done() -> void:
	print("POWDER RIDGE TOUR TEST: %s (%d passed, %d failed)" % ["ok" if fails == 0 else "%d failed" % fails, passes, fails])


func _next() -> void:
	step += 1
	t_step = 0.0
