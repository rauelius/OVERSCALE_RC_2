extends SceneTree
## Connecticut Tour, Groton Trailer Park: the level's secrets and events,
## one after another, with the enemy cars parked: the 94 breakables, the
## three RC components to the workbench, the pool drained (plate 4/8, the
## Fireproof Shield, fireproof in a fire while an enemy car burns), the
## golden grills (Water Logged), the crawlspace's toolbox (Inferno-Tsunami),
## both weapons used, the porch coming down on a car, fire spreading to a
## fence, a cooler's ice, Eliza arriving (out from under Lot 13), the vents
## and the Great Barbecue (15% of her health, Flame Broiled, the tunnel
## open), drives down the service tunnel and through the drained pool,
## Eliza finished with your special (Well Done), the win's unlocks.
## Prints PASS / FAIL lines and a summary; always exits.
## Run: godot --headless --path . --fixed-fps 60 -s res://tools/tests/trailer_park_tour_test.gd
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
var _enemy: RCCar
var _boss: RCCar
var _vuln := {}
var _guard_health := true
var _miny := 0.0
var _maxx := -INF
var _minx := INF
var _num := 0.0
var _prop: TourProp


func _initialize() -> void:
	CTTour.reset("user://ct_tour_test_trailer_park.json")
	CTTour.begin(3)
	BattleManager.autopilot = true
	main = load("res://scenes/battle/tour/trailer_park.tscn").instantiate()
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


func _warp(c: RCCar, p: Vector3) -> void:
	c.warp_to(Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.7))
	c.velocity = Vector3.ZERO


func _item(kind: String) -> Node3D:
	for it in get_nodes_in_group("tp_items") + get_nodes_in_group("tour_items"):
		if str(it.get("kind")) == kind:
			return it as Node3D
	return null


func _props(kind: String) -> Array:
	var out: Array = []
	for p in get_nodes_in_group("battle_props"):
		if str(p.get("kind")) == kind and not (p as TourProp).dead:
			out.append(p)
	return out


func _named(n: String) -> TourProp:
	return main.find_child(n, true, false) as TourProp


func _nav_on(set_name: String) -> int:
	var on := 0
	for m in get_nodes_in_group("tour_nav_later"):
		if str(m.get_meta("tour_set")) == set_name and (m as Node).is_in_group("battle_nav"):
			on += 1
	return on


func _finish() -> bool:
	print("TRAILER PARK TOUR TEST: %s (%d passed, %d failed)" % ["ok" if fails == 0 else "%d failed" % fails, passes, fails])
	return true


func _physics_process(delta: float) -> bool:
	f += 1
	if f > 60 * 420:
		check(false, "the test ran out of time at step %d" % step)
		return _finish()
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
	if not mgr.running and step < 40:
		return false
	t_step += delta
	car.bot_input = _drive
	if _guard_health:
		(car.battle as BattleRig).health = 100.0
	# Everyone else parked (and harmless unless a step wants them hurt).
	for c in mgr.cars:
		if c != car and is_instance_valid(c):
			c.controls_enabled = false
			(c.battle as BattleRig).invulnerable = not _vuln.has(c)
	var tr := mgr.tour
	match step:
		0:
			check(lv != null and lv.get("director") != null, "the level's script is set up")
			var doc := {"grill": 14, "propane": 10, "fence": 12, "picnic": 8, "chair": 12, "skirting": 12, "shed": 4, "electrical": 5,
				"cooler": 8, "porch_support": 4, "pool_wall": 3, "smoker": 1, "dw_support": 1}
			var total := 0
			for k in doc:
				var n := _props(k).size()
				total += n
				check(n == int(doc[k]), "%d %s (the doc: %d)" % [n, k, int(doc[k])])
			check(total == 94, "94 destructible objects in all (%d)" % total)
			check(_props("vent").size() == 4, "four ventilation units")
			var golden := 0
			for g in get_nodes_in_group("tp_grills"):
				if (g as Node).has_meta("golden"):
					golden += 1
			check(golden == 5, "five grills with the golden C (%d)" % golden)
			check(get_nodes_in_group("tp_fires").size() >= 7, "the arena's fires run on the tour's fire script (%d)" % get_nodes_in_group("tp_fires").size())
			_enemy = mgr.cars[1]
			_place(_item("transmitter").global_position, Vector3.FORWARD)
			_next()
		1:
			if t_step > 0.4:
				check((lv.get("parts") as Array).size() == 1, "the transmitter, from Trailer 7")
				for p in _props("picnic"):
					if str((p as Node).get_meta("hides", "")) == "motor":
						(p as TourProp).battle_blast(100.0, car)
				_next()
		2:
			if t_step > 0.5:
				var it := _item("motor")
				check(it != null and it.visible, "the picnic table broken: the motor under it")
				_place(it.global_position + Vector3(0, 0, 1.0), Vector3.FORWARD)
				_next()
		3:
			if t_step > 0.4:
				check((lv.get("parts") as Array).size() == 2, "the motor picked up")
				_named("GardenShed2").battle_blast(200.0, car)
				_next()
		4:
			if t_step > 0.5:
				var it := _item("tire")
				check(it != null and it.visible, "the garden shed broken: the oversized tire")
				_place(it.global_position, Vector3.FORWARD)
				_next()
		5:
			if t_step > 0.4:
				check((lv.get("parts") as Array).size() == 3, "all three RC components")
				check(not bool(lv.get("hobby_open")), "the workbench waits for you")
				_place(Vector3(-69, 0, -75.7), Vector3.FORWARD)
				_next()
		6:
			if t_step > 0.6:
				check(bool(lv.get("hobby_open")), "the hobbyist's shed opens at the workbench")
				_named("PoolWallW").battle_blast(100.0, car)
				_named("PoolWallE").battle_blast(100.0, car)
				_next()
		7:
			if t_step > 0.4:
				check(int(lv.get("pool_walls_left")) == 1 and not bool(lv.get("drained")), "two pool walls down: still full")
				var leth := false
				for n in get_nodes_in_group("battle_lethal"):
					if (n as Node).is_in_group("tp_pool_lethal"):
						leth = true
				check(leth, "the full pool is deadly (a lethal volume)")
				_named("PoolWallS").battle_blast(100.0, car)
				_next()
		8:
			if t_step > 0.6:
				check(bool(lv.get("drained")), "the third wall: the pool drains")
				var leth := false
				for n in get_nodes_in_group("battle_lethal"):
					if (n as Node).is_in_group("tp_pool_lethal"):
						leth = true
				check(not leth, "the basin's not deadly any more")
				check(_nav_on("pool") == 3, "the basin's back on the AI's routes (%d of 3)" % _nav_on("pool"))
				var dc := get_nodes_in_group("tp_drain")[0] as TourProp
				check(dc.visible and dc.collision_layer == 1, "the drainage cover's there")
				dc.battle_blast(60.0, car)
				_next()
		9:
			if t_step > 0.5:
				var pl := _item("plate")
				var fp := _item("fireproof")
				check(pl != null and pl.visible and fp != null and fp.visible, "the cover broken: plate 4/8 and the Fireproof Shield")
				_place(pl.global_position, Vector3.FORWARD)
				_next()
		10:
			if t_step > 0.4:
				check(bool(CTTour.record("trailer_park").plate), "plate 4/8 found and saved")
				_place(_item("fireproof").global_position, Vector3.FORWARD)
				_next()
		11:
			if t_step > 0.4:
				check(car.get_meta("fireproof", false), "the Fireproof Shield on your car")
				# Your car and an enemy car, each in a fire.
				_place(Vector3(0, 0, -40), Vector3.FORWARD)
				_vuln[_enemy] = true
				_warp(_enemy, Vector3(10, 0, -40))
				(_enemy.battle as BattleRig).health = 100.0
				(_enemy.battle as BattleRig).guard_t = 0.0
				_guard_health = false
				(car.battle as BattleRig).health = 100.0
				lv.call("spawn_fire", Vector3(0, 0, -40), 4.0, 2, "burn")
				lv.call("spawn_fire", Vector3(10, 0, -40), 4.0, 2, "burn")
				_next()
		12:
			if t_step > 1.5:
				check((car.battle as BattleRig).health >= 99.9, "fireproof: no harm in the fire (%.1f)" % (car.battle as BattleRig).health)
				check((_enemy.battle as BattleRig).health < 95.0, "an enemy car in a fire burns (%.1f)" % (_enemy.battle as BattleRig).health)
				_guard_health = true
				(_enemy.battle as BattleRig).health = 100.0
				_vuln.erase(_enemy)
				for g in get_nodes_in_group("tp_grills"):
					if (g as Node).has_meta("golden"):
						(g as TourProp).battle_blast(100.0, car)
				_next()
		13:
			if t_step > 1.5:
				check(int(lv.get("golden_left")) == 0 and bool(lv.get("smoker_open")), "five golden grills: the smoker's open")
				var w := _item("water")
				check(w != null and w.visible, "Water Logged by the smoker's firebox")
				var tinted := 0
				for fr in get_nodes_in_group("tp_temp_fires"):
					var tc: Color = fr.get("tint")
					if tc.a > 0.0:
						tinted += 1
				check(tinted >= 4, "coloured flames from the golden grills (%d)" % tinted)
				_place(w.global_position, Vector3.FORWARD)
				_next()
		14:
			if t_step > 0.4:
				check("water" in (lv.get("held") as Array), "Water Logged held")
				_named("Skirting3").battle_blast(40.0, car)
				_named("Toolbox").battle_blast(40.0, car)
				_next()
		15:
			if t_step > 0.5:
				var it := _item("inferno")
				check(it != null and it.visible, "under Lot 13: the toolbox hid Inferno-Tsunami")
				_place(it.global_position, Vector3.FORWARD)
				_next()
		16:
			if t_step > 0.4:
				check("inferno" in (lv.get("held") as Array), "Inferno-Tsunami held")
				_place(Vector3(0, 0, -40), Vector3.FORWARD)
				_vuln[_enemy] = true
				_warp(_enemy, Vector3(-20, 0, -40))
				(_enemy.battle as BattleRig).health = 100.0
				(_enemy.battle as BattleRig).guard_t = 0.0
				lv.call("use_power", "inferno")
				_next()
		17:
			if t_step > 3.0:
				var h := (_enemy.battle as BattleRig).health
				check(h < 97.0 and h > 50.0, "Inferno-Tsunami: the enemy cars burn (%.1f)" % h)
				check(not "inferno" in (lv.get("held") as Array), "and it's gone (once)")
				_num = _enemy.max_speed
				lv.call("use_power", "water")
				check(absf(_enemy.max_speed - _num * 0.55) < 0.01, "Water Logged: the others slowed (%.1f -> %.1f)" % [_num, _enemy.max_speed])
				check(not (lv.get("_burning") as Dictionary).has(_enemy), "and the water puts their fire out")
				var bon := main.find_child("Bonfire", true, false)
				check(bon != null and float(bon.get("doused_left")) > 0.0, "and the arena's fires (the bonfire's out)")
				(_enemy.battle as BattleRig).health = 100.0
				_vuln.erase(_enemy)
				_next()
		18:
			# The porch on an enemy car.
			_vuln[_enemy] = true
			_warp(_enemy, Vector3(42, 0, -70.6))
			(_enemy.battle as BattleRig).health = 100.0
			(_enemy.battle as BattleRig).guard_t = 0.0
			_next()
		19:
			if t_step > 0.3:
				var sup := _props("porch_support")
				(sup[0] as TourProp).battle_blast(50.0, car)
				check(not bool(lv.get("porch_down")), "one porch support: the porch holds")
				(sup[1] as TourProp).battle_blast(50.0, car)
				_next()
		20:
			if t_step > 0.8:
				check(bool(lv.get("porch_down")), "two porch supports: Lot 13's porch comes down")
				check((_enemy.battle as BattleRig).health < 90.0, "on the car under it (%.1f)" % (_enemy.battle as BattleRig).health)
				(_enemy.battle as BattleRig).health = 100.0
				_vuln.erase(_enemy)
				_warp(_enemy, Vector3(-20, 0, -40))
				# Fire spreads: a fire by a fence (and nothing else).
				_prop = _named("Fence11")
				lv.call("spawn_fire", _prop.global_position + Vector3(0, 0, -2.2), 8.0, 0, "burn")
				_next()
		21:
			if t_step > 4.0:
				check(_prop == null or not is_instance_valid(_prop) or _prop.dead, "a fire next to a fence: the fence catches")
				var spread := 0
				for fr in get_nodes_in_group("tp_temp_fires"):
					if int(fr.get("generation")) == 1:
						spread += 1
				check(spread >= 1, "and burns on (a fire one step from the first)")
				# A cooler, rammed: ice.
				_prop = null
				for p in _props("cooler"):
					if (p as Node3D).global_position.y < 0.5:
						_prop = p
						break
				var cz := _prop.global_position.z
				_place(_prop.global_position + Vector3(0, 0, 14.0 if cz < 0.0 else -14.0), Vector3.FORWARD if cz < 0.0 else Vector3.BACK)
				_drive = {"accelerate": 1.0, "boost": 1.0}
				_next()
		22:
			if t_step > 2.5:
				_drive = {}
				check(_prop == null or not is_instance_valid(_prop) or _prop.dead, "a cooler rammed to bits")
				var ice := false
				for n in main.get_children():
					if n.name.begins_with("IcePatch") and str(n.get_meta("surface", "")) == "ice":
						ice = true
				check(ice, "its ice on the ground (an ice surface)")
				# A propane cylinder, shot: it blows.
				var cyl := _props("propane")
				if cyl.is_empty():
					check(false, "a propane cylinder left to shoot")
					return _finish()
				_prop = cyl[0]
				_num = get_nodes_in_group("tp_temp_fires").size()
				_prop.battle_blast(40.0, car)
				_next()
		23:
			if t_step > 0.8:
				check(not is_instance_valid(_prop) or _prop.dead, "a propane cylinder blown")
				check(get_nodes_in_group("tp_temp_fires").size() > int(_num) or get_nodes_in_group("tp_temp_fires").size() >= 12, "and it started a fire")
				# Eliza: the ninth car's out.
				tr.boss_state = "coming"
				_next()
		24:
			if t_step > 0.3:
				check(bool(lv.get("_coming_seen")), "Eliza's coming: lights, music, the smoker rattling")
				tr._boss_arrives()
				_next()
		25:
			if t_step > 0.5:
				_boss = tr.boss
				check(_boss != null and _boss.get_node_or_null("TourBoss") != null, "Eliza's here (TourBoss)")
				if _boss == null:
					return _finish()
				check(_boss.global_position.distance_to(Vector3(42, 0.7, -66.0)) < 3.0, "out from under Lot 13 (%s)" % _boss.global_position.round())
				check(bool(lv.get("transformed")), "Lot 13's yard goes up")
				check(_boss.get_meta("fireproof", false), "her bodywork's heat-proof")
				# (Oct 29, Rauel) Eliza herself, in her own Mr. Lumpy, twice the normal size.
				var mdl = _boss.get("model")
				check(_boss.driver_id == "eliza" and mdl != null and str(mdl.resource_path).ends_with("eliza.glb"), "Eliza drives Mr. Lumpy (%s, %s)" % [_boss.driver_id, str(mdl.resource_path) if mdl else "-"])
				check(is_equal_approx((_boss.battle as BattleRig).size_scale, 2.0), "Mr. Lumpy is twice the size as a boss (%.2f)" % (_boss.battle as BattleRig).size_scale)
				# The smoker shrugs off a hit before it's armed.
				var sm := get_nodes_in_group("tp_smoker")[0] as TourProp
				sm.battle_blast(60.0, car)
				_next()
		26:
			if t_step > 0.4:
				check(not bool(lv.get("barbecue_done")), "the smoker holds before the vents go")
				var vents := _props("vent")
				for k in vents.size():
					(vents[k] as TourProp).battle_blast(100.0, car)
					if k < 3:
						check(not bool(lv.get("smoker_armed")), "vent %d: not yet" % (k + 1))
				_next()
		27:
			if t_step > 0.5:
				check(bool(lv.get("smoker_armed")), "four vents: the smoker's in the red")
				var br := _boss.battle as BattleRig
				br.guard_t = 0.0
				br.invulnerable = false
				_vuln[_boss] = true
				_num = br.health
				_place(Vector3(10, 0, -40), Vector3.FORWARD)
				var sm := get_nodes_in_group("tp_smoker")[0] as TourProp
				sm.battle_blast(60.0, car)
				_next()
		28:
			if t_step > 1.5:
				var br := _boss.battle as BattleRig
				check(bool(lv.get("barbecue_done")), "one explosive hit: the Great Barbecue")
				check(is_equal_approx(br.size_scale, 2.0), "still twice the size a moment later (%.2f)" % br.size_scale)
				check(CTTour.has_achievement("flame_broiled"), "achievement: Flame Broiled")
				check(absf((_num - br.health) - 15.0) < 0.6, "it hits Eliza for 15%% of her health (%.1f -> %.1f)" % [_num, br.health])
				var tb := _boss.get_node("TourBoss")
				check(float((tb.get("_t") as Dictionary).get("recipe", 0.0)) > 8.0, "and knocks out her coffee projector")
				check(bool(lv.get("tunnel_open")), "the service tunnel's blown open")
				check((get_nodes_in_group("tp_hatch")[0] as StaticBody3D).collision_layer == 0, "the hatch is off")
				var ms := get_nodes_in_group("tp_mshed")
				check(ms.is_empty() or (ms[0] as TourProp).dead, "the maintenance shed's down")
				check(_nav_on("tunnel") == 8, "the tunnel's on the AI's routes (%d of 8)" % _nav_on("tunnel"))
				check((get_nodes_in_group("tp_crater")[0] as Node3D).visible, "the scorched crater")
				var near := 0
				for p in get_nodes_in_group("battle_props"):
					var tp := p as TourProp
					if not tp.dead and tp.kind != "smoker" and tp.collision_layer != 0 and Vector2(tp.global_position.x - 62, tp.global_position.z + 76.5).length() - tp.radius < 14.0:
						near += 1
				check(near == 0, "everything near it flattened (%d left)" % near)
				_vuln.erase(_boss)
				# Down the service tunnel: in at the Maintenance Yard, east.
				_place(Vector3(-67, 0, -70), Vector3.RIGHT)
				_drive = {"accelerate": 1.0}
				_miny = 0.0
				_maxx = -INF
				_next()
		29:
			_miny = minf(_miny, car.global_position.y)
			_maxx = maxf(_maxx, car.global_position.x)
			if f % 60 == 0:
				print("    tunnel: %s speed %.1f" % [car.global_position.round(), car.speed])
			if t_step > 11.0 or car.global_position.x > 74.0:
				_drive = {}
				check(_miny < -4.5, "down into the service tunnel (lowest y %.1f)" % _miny)
				check(car.global_position.x > 70.0 and car.global_position.y > -0.6, "and up beside the smoker in Barbecue Row (%s)" % car.global_position.round())
				# Through the drained pool: in at the east end, west.
				_place(Vector3(-31, 0, 50), Vector3.LEFT)
				_drive = {"accelerate": 1.0}
				_miny = 0.0
				_minx = INF
				_next()
		30:
			_miny = minf(_miny, car.global_position.y)
			_minx = minf(_minx, car.global_position.x)
			if f % 60 == 0:
				print("    pool: %s speed %.1f" % [car.global_position.round(), car.speed])
			if t_step > 6.0 or car.global_position.x < -72.0:
				_drive = {}
				check(_miny < -3.5, "down into the drained basin (lowest y %.1f)" % _miny)
				check(car.global_position.x < -66.0 and car.global_position.y > -0.6, "and out over the broken west wall (%s)" % car.global_position.round())
				# Eliza, finished with your special.
				(car.battle as BattleRig).special_fired.emit("TEST")
				var br := _boss.battle as BattleRig
				br.guard_t = 0.0
				br.invulnerable = false
				_vuln[_boss] = true
				br.take_damage(200.0 / br.armor, car, Vector3.ZERO, "gun")
				step = 40
				t_step = 0.0
		40:
			if t_step > 0.5:
				check(tr.boss_state == "down", "Eliza's down")
				check(CTTour.has_achievement("well_done"), "achievement: Well Done (finished with your special)")
				var won: Array = lv.call("on_won")
				check(CTTour.has_driver("mike") and not str(won).contains("MIKE"), "Child Support: Mike Jenkins quietly recorded, no promise (Nov 30) (%s)" % str(won))
				var rows: Array = lv.call("checklist")
				var all := true
				for r in rows:
					all = all and bool(r[1])
				check(rows.size() == 4 and all, "the level's checklist all ticked (%d rows)" % rows.size())
				return _finish()
	return false


func _next() -> void:
	step += 1
	t_step = 0.0
