extends SceneTree
## Connecticut Tour, Ward Heitmann (level 8): the level's secrets and events
## one after another, with the enemy cars parked (one or two let loose when
## a check needs a victim): the breakables' counts, the cellar's secret wall
## and the drive down the tunnel and up the Tower of Power's ramp, a crate
## rammed, a battery station's blast, the pedestals and the Archivist's
## parts to the assembly bay, the generators and Power Trip, the clock and
## the Final Hour, the archive order and plate 8/8, Shen's surveillance,
## the attic collapse (a car flattened: Historical Damage) and the drive
## down it, The Fall of Power before Shen and the drive up the service
## corridor, then Shen: on his platform, out of the final arena towards
## you, The Fall of Power during his fight (Power Outage), the Final Hour
## and Power Trip against him, and the end (the Archivist, the Overlord on
## Hard, the true ending with all eight plates). Prints PASS / FAIL lines.
## Run: godot --headless --path . --fixed-fps 60 -s res://tools/tests/heitmann_tour_test.gd
var main: Node
var mgr: BattleManager
var lv: Node
var f := 0
var step := 0
var t_step := 0.0
var t_all := 0.0
var fails := 0
var passes := 0
var car: RCCar
var _drive := {}
var _seen := {}
var _loose: Array = []
var _victim: RCCar
var _prop: TourProp
var _num := 0.0
var _boss_d0 := 0.0

const UL := -11.0
const FL := -20.0


func _initialize() -> void:
	CTTour.reset("user://ct_tour_test_heitmann.json")
	CTTour.begin(7)
	BattleManager.autopilot = true
	main = load("res://scenes/battle/tour/heitmann.tscn").instantiate()
	root.add_child(main)


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if ok:
		passes += 1
	else:
		fails += 1


func _place(p: Vector3, face: Vector3) -> void:
	var f2 := Vector3(face.x, 0, face.z).normalized()
	car.warp_to(Transform3D(Basis.looking_at(f2, Vector3.UP), p + Vector3.UP * 0.7))
	car.velocity = Vector3.ZERO


func _props(kind: String) -> Array:
	var out := []
	for n in get_nodes_in_group("battle_props"):
		var p := n as TourProp
		if p and p.kind == kind and not p.dead:
			out.append(p)
	return out


func _hitem(kind: String) -> Node3D:
	for it in get_nodes_in_group("heit_items"):
		if str(it.get("kind")) == kind and not bool(it.get("taken")):
			return it as Node3D
	return null


func _titem(kind: String) -> TourItem:
	for it in get_nodes_in_group("tour_items"):
		if (it as TourItem).kind == kind and not (it as TourItem).taken:
			return it as TourItem
	return null


func _pad(id: String) -> Vector3:
	for m in get_nodes_in_group("heit_pad"):
		if str(m.get_meta("pad")) == id:
			return (m as Node3D).global_position
	return Vector3.ZERO


func _nav_on(id: String) -> bool:
	for m in get_nodes_in_group("battle_nav"):
		if str(m.get_meta("id", "")) == id:
			return true
	return false


## A parked enemy let loose (it can be hurt; it still doesn't drive).
func _free_one(at: Vector3) -> RCCar:
	for c in mgr.cars:
		if c != car and not c in _loose and not (c.battle as BattleRig).wrecked and not c.has_meta("boss"):
			_loose.append(c)
			var r := c.battle as BattleRig
			r.invulnerable = false
			r.guard_t = 0.0
			r.health = 100.0
			c.warp_to(Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.7))
			c.velocity = Vector3.ZERO
			return c
	return null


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
		if mgr.over:
			check(false, "the round ended early (%s)" % mgr.result)
			return _finish()
		return false
	t_step += delta
	t_all += delta
	if t_all > 600.0:
		check(false, "the test ran out of time at step %d" % step)
		return _finish()
	car.bot_input = _drive
	(car.battle as BattleRig).health = 100.0
	# Park every enemy car as it comes in (and harmless), but the ones let loose.
	for c in mgr.cars:
		if c != car and not _seen.has(c):
			_seen[c] = true
			if not c.has_meta("boss"):
				c.controls_enabled = false
				(c.battle as BattleRig).invulnerable = true
	match step:
		0:
			check(lv != null and lv.get("director") != null, "the level's script is set up")
			var doc := {"furniture": 16, "floorboard": 14, "trunk": 12, "battery_station": 14, "monitor": 10, "crate": 12, "panel": 8, "walkway": 6, "surveillance": 4, "tower_support": 2, "regulator": 2}
			var total := 0
			for k in doc:
				var n := _props(k).size()
				total += n
				check(n == int(doc[k]), "%d %s (the doc: %d)" % [n, k, int(doc[k])])
			var cases := _props("display_case").size() + _props("pedestal").size()
			var barr := _props("barricade").size() + _props("secret_wall").size()
			check(cases == 10, "%d glass display cases (6 the pedestals)" % cases)
			check(barr == 10, "%d mechanical barricades (1 the cellar wall)" % barr)
			total += cases + barr
			check(total == 120, "%d breakables in the doc's kinds (the doc: 120)" % total)
			check(not _nav_on("tu0"), "the facility's routes are closed at the start")
			_prop = _props("secret_wall")[0]
			_prop.battle_hit(2.2, car)
			_prop.battle_blast(30.0, car)
			_next()
		1:
			if t_step > 0.4:
				check(not bool(lv.get("facility_open")), "one explosive hit (and a gun round): the cellar wall holds")
				_prop.battle_blast(30.0, car)
				_next()
		2:
			if t_step > 2.0:
				check(bool(lv.get("facility_open")), "the second hit: Shen's secret wall is open")
				check(_prop.collision_layer == 0, "and out of the way")
				check(_nav_on("tu0") and _nav_on("f2") and _nav_on("c3"), "the facility's on the AI's routes")
				# Down the tunnel from the cellar.
				_place(Vector3(-19, -8, -7), Vector3.RIGHT)
				_drive = {"accelerate": 1.0}
				_next()
		3:
			if t_step > 5.0:
				_drive = {}
				check(car.global_position.x > 17.0 and car.global_position.y < -18.5, "down the tunnel into the workshop (%s)" % car.global_position.round())
				# Up the Tower of Power's ramp onto the deck.
				_place(Vector3(52.5, FL, -21), Vector3.RIGHT)
				_drive = {"accelerate": 1.0}
				_next()
		4:
			if t_step > 4.0:
				_drive = {}
				check(car.global_position.y > -12.5 and car.global_position.x > 74.0, "up the ramp onto the tower's deck (%s)" % car.global_position.round())
				var el := get_first_node_in_group("heit_elevator") as Node3D
				_num = el.position.y
				# A crate in the workshop, rammed.
				_prop = null
				for p: TourProp in _props("crate"):
					if p.global_position.distance_to(Vector3(44.5, FL, -12.8)) < 1.0:
						_prop = p
				_place(Vector3(28.5, FL, -12.8), Vector3.RIGHT)
				_drive = {"accelerate": 1.0, "boost": 1.0}
				_next()
		5:
			if t_step > 3.0:
				_drive = {}
				check(_prop == null or not is_instance_valid(_prop) or _prop.dead, "a supply crate rammed to bits")
				var el := get_first_node_in_group("heit_elevator") as Node3D
				check(absf(el.position.y - _num) > 0.5, "the central elevator moves (y %.1f, then %.1f)" % [_num, el.position.y])
				# A battery station's blast catches a car beside it.
				_victim = _free_one(Vector3(46.5, FL, -17))
				_prop = null
				for p: TourProp in _props("battery_station"):
					if p.global_position.distance_to(Vector3(48.5, FL, -17)) < 1.0:
						_prop = p
				_prop.smash(car)
				_next()
		6:
			if t_step > 0.6:
				check(_victim != null and (_victim.battle as BattleRig).health < 100.0, "a battery station's electrical blast (the car beside it: %d)" % int((_victim.battle as BattleRig).health))
				# The pedestals: a decoy, then the three real ones.
				for p: TourProp in _props("pedestal"):
					if str(p.get_meta("part", "")) == "":
						p.smash(car)
						break
				_next()
		7:
			if t_step > 0.3:
				check(float(lv.get("_ws_alarm_until")) > float(lv.get("_time")), "a decoy wakes the workshop's turrets")
				for p: TourProp in _props("pedestal"):
					if str(p.get_meta("part", "")) != "":
						p.smash(car)
				_next()
		8:
			if t_step > 0.3:
				var shown := 0
				for it in get_nodes_in_group("heit_items"):
					if str(it.get("kind")) == "component" and it.call("shown"):
						shown += 1
				check(shown == 3, "the three real pedestals: three prototype parts (%d)" % shown)
				_next()
		9, 10, 11:
			if t_step > 0.4:
				var it := _hitem("component")
				if it:
					_place(it.global_position, Vector3.FORWARD)
				_next()
		12:
			if t_step > 0.4:
				check(int(lv.get("parts_carried")) == 3, "all three parts carried (%d)" % int(lv.get("parts_carried")))
				_place(_pad("bay"), Vector3.LEFT)
				_next()
		13:
			if t_step > 0.5:
				check(int(lv.get("parts_delivered")) == 3, "into the empty assembly bay: The Archivist")
				var prize := get_first_node_in_group("heit_archivist") as Node3D
				check(prize != null and prize.visible, "the Archivist's on show in the bay")
				# The generators (their grates first).
				for p: TourProp in _props("barricade"):
					if p.global_position.z > 7.0 and p.global_position.y < -15.0 and p.global_position.x > 50.0:
						p.battle_hit(40.0, car)
				for p: TourProp in _props("generator"):
					p.smash(car)
				_next()
		14:
			if t_step > 2.0:
				check(bool(lv.get("chamber_open")), "three generators down: the energy chamber's open")
				var door := get_first_node_in_group("heit_chamber_door") as StaticBody3D
				check(door.collision_layer == 0, "its blast door's down")
				_victim = _free_one(Vector3(36, FL, -9))
				_place(_hitem("power_trip").global_position, Vector3.LEFT)
				_next()
		15:
			if t_step > 0.5:
				var r := _victim.battle as BattleRig
				check(bool(lv.get("power_trip_used")), "Power Trip taken")
				check(r.wrecked or (absf(100.0 - r.health - 75.0 * r.armor) < 1.0 and r.stun_kind == "emp"), "Power Trip: the loose car overloaded (75 x armor %.2f: %d health left, %s)" % [r.armor, int(r.health), r.stun_kind])
				# The clock: chiming, three strikes.
				lv.set("_clock_t", 24.0 - 8.0 + 0.2)
				_prop = _props("pendulum")[0]
				_next()
		16:
			if t_step > 0.2:
				check(bool(lv.call("chiming")), "the grandfather clock chimes")
				_prop.battle_hit(4.0, car)
				_next()
		17, 18:
			if t_step > 0.4:
				_prop.battle_hit(4.0, car)
				_next()
		19:
			if t_step > 1.8:
				check(bool(lv.get("clock_open")), "three strikes while it chimes: the clock slides aside")
				check(_nav_on("k2"), "the passage behind the parlor wall's on the routes")
				_place(Vector3(23.5, 0, 14), Vector3.LEFT)
				_drive = {"accelerate": 1.0}
				_next()
		20:
			if t_step > 1.3:
				_drive = {}
				check(car.global_position.x < 19.8 and car.global_position.y > -1.0, "through the gap behind the clock (%s)" % car.global_position.round())
				_victim = _free_one(Vector3(-30, 0, -50))
				(car.battle as BattleRig).special = 0.0
				_place(_hitem("final_hour").global_position, Vector3.FORWARD)
				_next()
		21:
			if t_step > 0.5:
				var r := _victim.battle as BattleRig
				check(r.stun_kind == "freeze", "the Final Hour: a loose car frozen (%s)" % r.stun_kind)
				check(r.stun_left > 9.0, "for 10 seconds (%.1f left)" % r.stun_left)
				check((car.battle as BattleRig).special >= 100.0, "and your special's full")
				# The archive: a wrong one first.
				_place(_pad("GROTON"), Vector3.FORWARD)
				_next()
		22:
			if t_step > 0.4:
				check((lv.get("seq") as Array).is_empty(), "the archive: GROTON first is wrong (it resets)")
				_place(_pad("MERIDEN"), Vector3.FORWARD)
				_next()
		23:
			if t_step > 0.4:
				_place(_pad("GROTON"), Vector3.FORWARD)
				_next()
		24:
			if t_step > 0.4:
				check(not bool(lv.get("archive_open")), "two of three: still shut")
				_place(_pad("HARTFORD"), Vector3.FORWARD)
				_next()
		25:
			if t_step > 0.6:
				check(bool(lv.get("archive_open")), "MERIDEN, GROTON, HARTFORD: the archive drawer opens")
				var pl := _titem("plate")
				check(pl != null and pl.visible, "plate 8/8 revealed")
				_place(pl.global_position, Vector3.FORWARD)
				_next()
		26:
			if t_step > 0.4:
				check(bool(CTTour.record("heitmann").plate), "plate 8/8 found and saved")
				(car.battle as BattleRig).ammo["missile"] = 0
				_place(_hitem("power_missiles").global_position, Vector3.FORWARD)
				_next()
		27:
			if t_step > 0.4:
				check(int((car.battle as BattleRig).ammo["missile"]) >= 4, "the Power Missile cache (%d missiles)" % int((car.battle as BattleRig).ammo["missile"]))
				# Shen's surveillance: three homing rockets fired.
				lv.set("_surv_cool", 0.0)
				(car.battle as BattleRig).ammo["homing"] = 6
				_next()
		28:
			if t_step > 0.1:
				(car.battle as BattleRig).ammo["homing"] = 3
				_next()
		29:
			if t_step > 0.2:
				check(float(lv.get("_jam_left")) > 0.0, "three homing rockets: Shen's missile jammers come on")
				var k := 0
				for p: TourProp in _props("surveillance"):
					if k < 3:
						p.smash(car)
					k += 1
				_next()
		30:
			if t_step > 0.3:
				check(not bool(lv.get("surveillance_on")), "three surveillance terminals down: surveillance offline")
				# The attic: a loose car in the parlor under it.
				_victim = _free_one(Vector3(31.5, 0, 18))
				(_victim.battle as BattleRig).health = 20.0
				for p: TourProp in _props("attic_beam"):
					p.smash(car)
				_next()
		31:
			if t_step > 5.0:
				check(bool(lv.get("attic_down")), "four beams down: the attic floor comes down")
				check((_victim.battle as BattleRig).wrecked, "the car under it is flattened")
				check(CTTour.has_achievement("historical_damage"), "achievement: Historical Damage")
				var fh: TourItem = null
				for it in get_nodes_in_group("tour_items"):
					if (it as TourItem).kind == "full_health" and (it as Node).get_meta("attic", false):
						fh = it
				check(fh != null and fh.visible, "the hidden full-health kit revealed")
				check(_nav_on("at4") and not _nav_on("bE7"), "the ramp's on the routes (the bedroom's middle points off)")
				_place(Vector3(31.5, 9.0, 4.0), Vector3.BACK)
				_drive = {"accelerate": 1.0}
				_next()
		32:
			if t_step > 3.0:
				_drive = {}
				check(car.global_position.y < 1.5 and car.global_position.z > 18.0, "down the fallen floor into the parlor (%s)" % car.global_position.round())
				# The Fall of Power, before Shen.
				_victim = _free_one(Vector3(58, FL, -9))
				_place(_pad("shutdown"), Vector3.FORWARD)
				_next()
		33:
			if t_step > 0.4:
				check(str(lv.get("fall_done")) == "", "the shutdown terminal's locked till the core overloads")
				for p: TourProp in _props("tower_support"):
					p.smash(car)
				_next()
		34:
			if t_step > 0.3:
				var exposed := 0
				for p: TourProp in _props("regulator"):
					if p.has_meta("exposed") and p.hp < 100.0:
						exposed += 1
				check(exposed == 2, "the supports down: both core regulators exposed (%d)" % exposed)
				for p: TourProp in _props("regulator"):
					p.battle_blast(60.0, car)
				_next()
		35:
			if t_step > 0.3:
				check(bool(lv.get("overloaded")), "the regulators shot: the core's overloading")
				_place(Vector3(63, UL, -46), Vector3.FORWARD)
				_next()
		36:
			if t_step > 0.3:
				_place(_pad("shutdown"), Vector3.FORWARD)
				_next()
		37:
			if t_step > 2.5:
				check(str(lv.get("fall_done")) == "before", "the emergency shutdown: The Fall of Power, before Shen")
				check(_props("walkway").is_empty(), "the suspended walkways have come down")
				check((_victim.battle as BattleRig).health <= 70.0 or (_victim.battle as BattleRig).wrecked, "a car in the tower caught in it (%d health left)" % int((_victim.battle as BattleRig).health))
				var door := get_first_node_in_group("heit_svc_door") as StaticBody3D
				check(door.collision_layer == 0 and _nav_on("sc2"), "the service corridor's open (and on the routes)")
				var mh := _hitem("mega_health")
				check(mh != null and bool(mh.call("shown")), "the Mega Health under the elevator")
				check(int(lv.get("_elev_state")) == 9, "the elevator's wrecked (it comes down and stays)")
				_place(Vector3(26, FL, 11.5), Vector3.RIGHT)
				_drive = {"accelerate": 1.0}
				_next()
		38:
			if t_step > 4.0:
				_drive = {}
				check(car.global_position.y > -12.5 and car.global_position.x > 49.0, "up the service corridor into the control room (%s)" % car.global_position.round())
				# An AI car from the kitchen finds you in the final arena (the
				# parked cars go on its side, so you're the one it hunts).
				for c in mgr.cars:
					if c != car:
						(c.battle as BattleRig).team = 1
				_place(Vector3(70, UL, -30), Vector3.FORWARD)
				_victim = _free_one(Vector3(-30, 0, -12))
				_victim.controls_enabled = true
				(_victim.battle as BattleRig).invulnerable = true
				_num = INF
				step = 100
				t_step = 0.0
		100:
			car.velocity = Vector3.ZERO
			_num = minf(_num, _victim.global_position.distance_to(car.global_position))
			if f % 300 == 0:
				print("    hunter: %s (%.0f m)" % [_victim.global_position.round(), _victim.global_position.distance_to(car.global_position)])
			if _num < 22.0 or t_step > 70.0:
				check(_num < 22.0, "an AI car finds its way from the kitchen down to you in the final arena (%.0f m, %.0f s)" % [_num, t_step])
				_victim.controls_enabled = false
				_victim.warp_to(Transform3D(Basis.IDENTITY, Vector3(-60, 0.8, 40)))
				# Shen comes in (as when the last car's out).
				_place(Vector3(30, FL, -8), Vector3.RIGHT)
				mgr.tour._boss_arrives()
				step = 39
				t_step = 0.0
		39:
			if t_step > 0.5:
				var b := mgr.tour.boss
				var pad := get_first_node_in_group("heit_shen_pad") as Node3D
				check(b != null and b.global_position.distance_to(pad.global_position) < 4.0, "Shen comes up on his platform in the final arena (%s)" % (b.global_position.round() if b else Vector3.ZERO))
				var hot := 0
				for l in get_nodes_in_group("heit_ulights"):
					if (l as OmniLight3D).light_color.r > 0.9 and (l as OmniLight3D).light_color.g < 0.3:
						hot += 1
				check(hot > 5, "the facility's lights go red (%d)" % hot)
				# (Oct 29, Rauel) Shen's own Blood Hornet (it was called the Overlord), twice the size as a boss.
				var mdl = b.get("model")
				check(b.driver_id == "shen" and mdl != null and str(mdl.resource_path).ends_with("shen.glb") and is_equal_approx((b.battle as BattleRig).size_scale, 2.0), "Lord Shen in the Blood Hornet, twice the size (%s, %.2f)" % [str(mdl.resource_path) if mdl else "-", (b.battle as BattleRig).size_scale])
				_boss_d0 = b.global_position.distance_to(car.global_position)
				(b.battle as BattleRig).team = 1
				_num = _boss_d0
				_next()
		40:
			var b := mgr.tour.boss
			if f % 120 == 0:
				var bai := b.get_node_or_null("BattleAI")
				if bai and OS.has_environment("DBG"):
					print("      fwd %s vel %s speed %.1f floor %s rev %.2f stuck %.2f" % [(-b.global_basis.z).snapped(Vector3.ONE * 0.1), b.velocity.round(), b.speed, b.is_on_floor(), float(bai.get("_reverse_t")), float(bai.get("_stuck_t"))])
				print("    shen: %s (%.0f m from you)%s" % [b.global_position.round(), b.global_position.distance_to(car.global_position), ("  ai %s goal %s via %s in %s" % [bai.get("mode"), (bai.get("goal") as Vector3).round(), bai.get("_via"), b.bot_input]) if bai and OS.has_environment("DBG") else ""])
			_num = minf(_num, b.global_position.distance_to(car.global_position))
			if t_step > 35.0 or _num < 20.0:
				check(_num < _boss_d0 - 25.0, "Shen drives out of the final arena after you (to %.0f m, from %.0f)" % [_num, _boss_d0])
				# The Fall of Power during his fight (it's once only: the test
				# resets it).
				lv.set("fall_done", "")
				var br := b.battle as BattleRig
				br.guard_t = 0.0
				br.health = 90.0
				lv.call("_fall_of_power")
				_num = br.health
				_next()
		41:
			if t_step > 0.2:
				var b := mgr.tour.boss
				var br := b.battle as BattleRig
				check(str(lv.get("fall_done")) == "during", "The Fall of Power during Shen's fight")
				check(absf(_num - 70.0) < 0.5, "Shen takes 20%% of his health (90 -> %.1f)" % _num)
				check(CTTour.has_achievement("power_outage"), "achievement: Power Outage")
				br.make_invincible(4.0)
				_next()
		42:
			if t_step > 0.1:
				var b := mgr.tour.boss
				var br := b.battle as BattleRig
				check(br.invincible_left <= 0.0 and float(lv.get("_shields_off")) > 15.0, "his shields stay off (%.1f s left)" % float(lv.get("_shields_off")))
				# The Final Hour and Power Trip against him.
				_num = b.max_speed
				lv.call("_final_hour")
				check(absf(b.max_speed - _num * 0.5) < 0.01, "the Final Hour slows Shen (top speed %.0f -> %.0f)" % [_num, b.max_speed])
				br.health = 80.0
				lv.call("_power_trip")
				check(absf(br.health - (80.0 - 250.0 / 36.0)) < 0.5, "Power Trip: 250 of his 3,600 (80 -> %.1f)" % br.health)
				_next()
		43:
			if t_step > 8.5:
				var b := mgr.tour.boss
				check(absf(b.max_speed - _num) < 0.01, "8 seconds on, Shen's back to speed")
				# The end: on Hard, with all eight plates.
				CTTour.set_difficulty("hard")
				for l in CTTour.LEVELS:
					CTTour.record(str(l.id)).plate = true
				var lines: Array = lv.call("on_won")
				var all := " | ".join(lines)
				print("    on_won: " + all)
				check(all.contains("SEASON TWO: COMING SOON") and all.contains("stop at one tournament"), "all eight plates: the true ending's lines")
				# (Nov 30, Rauel) No promises: recorded quietly; Shen's NEW DRIVER
				# line comes from the tour director, like Eliza's.
				check(not all.contains("COMING IN AN UPDATE") and CTTour.has_achievement("overlord_unlocked"), "on Hard: the Blood Hornet recorded quietly, no promise")
				check(CTTour.has_driver("shen") and not all.contains("ARCHIVIST"), "Shen recorded; no Archivist line")
				var rows: Array = lv.call("checklist")
				var ticked := 0
				for r in rows:
					if bool(r[1]):
						ticked += 1
				check(ticked == rows.size(), "the level's checklist: %d of %d ticked" % [ticked, rows.size()])
				CTTour.set_difficulty("normal")
				return _finish()
	return false


func _finish() -> bool:
	print("HEITMANN TOUR TEST: %s (%d passed, %d failed)" % ["ok" if fails == 0 else "%d failed" % fails, passes, fails])
	return true


func _next() -> void:
	step += 1
	t_step = 0.0
