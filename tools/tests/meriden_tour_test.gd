extends SceneTree
## Connecticut Tour, Meriden Square: the level's secrets and events, one
## after another, with the enemy cars parked: the items (the batteries, the
## plate...), the workshop, the sign, the dock shutter, the supports and the
## roof coming down; then your car driven down the fallen roof into the
## mall and back up, up the vent, down the dock corridor; a cart rammed, a
## box stack shot. Prints PASS / FAIL lines.
var main: Node
var mgr: BattleManager
var lv: Node
var f := 0
var step := 0
var t_step := 0.0
var fails := 0
var k := 1.6
var car: RCCar
var _drive := {}
var _mark := Vector3.ZERO
var _prop: TourProp


func _initialize() -> void:
	CTTour.reset("user://ct_tour_test.json")
	CTTour.begin(0)
	BattleManager.autopilot = true
	main = load("res://scenes/battle/tour/rooftop.tscn").instantiate()
	root.add_child(main)


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func _place(p: Vector3, face: Vector3) -> void:
	var f2 := Vector3(face.x, 0, face.z).normalized()
	car.warp_to(Transform3D(Basis.looking_at(f2, Vector3.UP), p + Vector3.UP * 0.7))
	car.velocity = Vector3.ZERO


func _item(kind: String, n := 0) -> TourItem:
	for it in get_nodes_in_group("tour_items"):
		var ti := it as TourItem
		if ti.kind == kind and (n == 0 or ti.number == n):
			return ti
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
		return false
	t_step += delta
	car.bot_input = _drive
	(car.battle as BattleRig).health = 100.0
	match step:
		0:
			# Park the enemy cars out of the way (and harmless).
			for c in mgr.cars:
				if c != car:
					c.controls_enabled = false
					(c.battle as BattleRig).invulnerable = true
			check(lv != null and lv.get("director") != null, "the level's script is set up")
			_next()
		1:
			_place(_item("battery", 1).global_position, Vector3.FORWARD)
			_next()
		2:
			if t_step > 0.4:
				_place(_item("battery", 2).global_position, Vector3.FORWARD)
				_next()
		3:
			if t_step > 0.4:
				_place(_item("battery", 3).global_position, Vector3.FORWARD)
				_next()
		4:
			if t_step > 0.4:
				check(int(lv.get("batteries")) == 3, "all three battery packs picked up (%d)" % int(lv.get("batteries")))
				_place(Vector3(-27, 0, -33.8) * k, Vector3.FORWARD)
				_next()
		5:
			if t_step > 0.5:
				check(bool(lv.get("workshop_open")), "the workshop opens with them")
				_place(_item("plate").global_position, Vector3.BACK)
				_next()
		6:
			if t_step > 0.4:
				check(bool(CTTour.record("rooftop").plate), "plate 1/8 found and saved")
				_place(_item("ricochet").global_position, Vector3.BACK)
				_next()
		7:
			if t_step > 0.4:
				check(int((car.battle as BattleRig).ammo["ricochet"]) > 0, "the ricochet missile: %d" % int((car.battle as BattleRig).ammo["ricochet"]))
				var sg := get_nodes_in_group("tour_sign")[0] as TourProp
				check(not _item("full_health").visible, "the full-health kit hidden behind the sign")
				for i in 3:
					sg.battle_blast(60.0, car)
				_next()
		8:
			if t_step > 1.6:
				check(bool(lv.get("sign_down")), "the sign shot down")
				var fh := _item("full_health")
				check(fh != null and fh.visible, "the full-health kit revealed")
				(car.battle as BattleRig).health = 40.0
				_place(fh.global_position, Vector3.BACK)
				_next()
		9:
			if t_step > 0.4:
				check((car.battle as BattleRig).health >= 99.0, "full health taken (%d)" % int((car.battle as BattleRig).health))
				_prop = get_nodes_in_group("tour_shutter")[0] as TourProp
				_prop.battle_hit(2.2, car)
				_prop.battle_blast(30.0, car)
				_next()
		10:
			if t_step > 0.4:
				_prop.battle_blast(30.0, car)
				_next()
		11:
			if t_step > 0.4:
				check(not bool(lv.get("shutter_open")), "two hits (and a gun round): the shutter holds")
				_prop.battle_blast(30.0, car)
				_next()
		12:
			if t_step > 1.8:
				check(bool(lv.get("shutter_open")), "the third explosive hit: the shutter's up")
				var gate := get_nodes_in_group("tour_dock_gate")[0] as StaticBody3D
				check(gate.collision_layer == 0, "and the gate into the mall")
				var on := 0
				for m in get_nodes_in_group("tour_nav_later"):
					if str(m.get_meta("tour_set")) == "dock" and (m as Node).is_in_group("battle_nav"):
						on += 1
				check(on == 4, "the dock corridor's on the AI's routes (%d of 4)" % on)
				for s in get_nodes_in_group("tour_support"):
					(s as TourProp).battle_blast(200.0, car)
				_next()
		13:
			if t_step > 5.0:
				check(bool(lv.get("collapsed")), "three supports down: the roof's fallen in")
				var ramps := 0
				for n in get_nodes_in_group("tour_collapse_after"):
					if n is CollisionObject3D and (n as CollisionObject3D).collision_layer == 1:
						ramps += 1
				check(ramps == 4, "the ramps and their rails are solid (%d)" % ramps)
				var hoard := 0
				for n in get_nodes_in_group("tour_hoarding_w") + get_nodes_in_group("tour_hoarding_e"):
					if n is TourProp and not is_instance_valid(n) or (n is TourProp and (n as TourProp).dead):
						hoard += 1
				check(CTTour.has_achievement("structural_damage"), "achievement: Structural Damage")
				# Down ramp 1 (high in the east) into the mall.
				_place(Vector3(16, 0, -13) * k, Vector3.LEFT)
				_drive = {"accelerate": 1.0}
				_next()
		14:
			if t_step > 5.0:
				_drive = {}
				check(car.global_position.y < -12.0, "down the fallen roof into the mall (y %.1f)" % car.global_position.y)
				# Up ramp 2 (high in the west) from the mall.
				_place(Vector3(17, -9, -7.25) * k, Vector3.LEFT)
				_drive = {"accelerate": 1.0}
				_next()
		15:
			if t_step > 5.0:
				_drive = {}
				check(car.global_position.y > -1.5 and car.global_position.x < -12.0 * k, "back up the other slab to the roof (%s)" % car.global_position.round())
				# Up the vent from the concourse's north end.
				_place(Vector3(27, -9, -38) * k, Vector3.BACK)
				_drive = {"accelerate": 1.0}
				_next()
		16:
			if t_step > 5.0:
				_drive = {}
				check(car.global_position.y > -1.5 and car.global_position.z > -12.0 * k, "up the ventilation duct onto the roof (%s)" % car.global_position.round())
				# In at the dock and down the corridor into the mall.
				_place(Vector3(-26, -3, 56) * k, Vector3.FORWARD)
				_drive = {"accelerate": 1.0}
				_next()
		17:
			if f % 30 == 0:
				print("    corridor: %s speed %.1f floor %s" % [(car.global_position / k).round(), car.speed, car.is_on_floor()])
			if t_step > 7.0:
				_drive = {}
				check(car.global_position.y < -12.0 and car.global_position.z < 4.0 * k, "through the dock and down the corridor into the mall (%s)" % car.global_position.round())
				# A loose cart, rammed.
				_prop = null
				for n in get_nodes_in_group("battle_props"):
					if (n as TourProp).kind == "cart" and not (n as TourProp).dead:
						_prop = n as TourProp
						break
				if _prop == null:
					check(false, "a loose cart to ram")
					return true
				var cp := _prop.global_position
				_place(cp + Vector3(16, 0, 0), Vector3.LEFT)
				_drive = {"accelerate": 1.0, "boost": 1.0}
				_next()
		18:
			if t_step > 3.0:
				_drive = {}
				check(not is_instance_valid(_prop) or _prop.dead, "a cart rammed to bits")
				# A box stack on the dock, shot with a missile.
				_prop = null
				for n in get_nodes_in_group("battle_props"):
					if (n as TourProp).kind == "boxes" and not (n as TourProp).dead:
						_prop = n as TourProp
						break
				var bp := _prop.global_position + Vector3.UP * 1.0
				BattleShot.fire(car, "missile", bp + Vector3(0, 0, -10), Vector3.BACK, 70.0)
				_next()
		19:
			if t_step > 1.5:
				check(not is_instance_valid(_prop) or _prop.dead, "a box stack blown up by a missile")
				print("MERIDEN TOUR TEST: %s" % ("ok" if fails == 0 else "%d failed" % fails))
				return true
	return false


func _next() -> void:
	step += 1
	t_step = 0.0
