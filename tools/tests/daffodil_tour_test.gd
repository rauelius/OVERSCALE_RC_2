extends SceneTree
## Connecticut Tour, Level 7 (the Daffodil Festival): the level's secrets
## and events one after another, with the enemy cars parked: the layout
## (no breakable inside the arena's solid things), Around and Around (the
## booth, the switch, the lift car up the wheel with your car on it, off
## onto the maintenance platform: plate 7/8, the missiles), Flower Power
## (a wrong order, then the right one, the vault, the Pollen Apocalypse
## fired), Pop Goes the Weasel (the Kernel Panic fired), the ribbons to
## Best in Show (driven up to it), the speakers, a tent, the lemonade, the
## train, the teacups, the bandshell, a picnic table rammed, then the Grand
## Finale with a weakened wheel (the stray firework brings it down on two
## enemy cars: Wheel of Unfortune, Flowerworks), driven into the wreck and
## the tunnel, Chaos Pressure, the win's unlocks. Prints PASS / FAIL lines.
## Run: godot --headless --path . --fixed-fps 60 -s res://tools/tests/daffodil_tour_test.gd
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
var _keep_health := true
var _mark := Vector3.ZERO
var _prop: TourProp
var _enemies: Array[RCCar] = []
var _vals := {}

const MAX_FRAMES := 60 * 420


func _initialize() -> void:
	CTTour.reset("user://ct_tour_test_daffodil.json")
	CTTour.begin(6)
	BattleManager.autopilot = true
	main = load("res://scenes/battle/tour/daffodil.tscn").instantiate()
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


func _park(c: RCCar, p: Vector3) -> void:
	c.warp_to(Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.7))
	c.velocity = Vector3.ZERO


func _group(g: String) -> Array:
	return get_nodes_in_group(g)


func _prop_in(g: String, i := 0) -> TourProp:
	var l := _group(g)
	return l[i] as TourProp if i < l.size() else null


func _ditem(kind: String, n := 0) -> Area3D:
	for it in get_nodes_in_group("daffodil_items"):
		if str(it.get("kind")) == kind and (n == 0 or int(it.get("number")) == n):
			return it as Area3D
	return null


func _titem(kind: String, n := 0) -> TourItem:
	for it in get_nodes_in_group("tour_items"):
		var ti := it as TourItem
		if ti.kind == kind and (n == 0 or ti.number == n):
			return ti
	return null


func _hp() -> float:
	return (car.battle as BattleRig).health


func _flower(order: int) -> TourProp:
	for fl in _group("tour_golden_flower"):
		if int(fl.get_meta("order")) == order:
			return fl as TourProp
	return null


func _physics_process(delta: float) -> bool:
	f += 1
	if f > MAX_FRAMES:
		check(false, "the test finished in time (stuck at step %d)" % step)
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
		return false
	t_step += delta
	car.bot_input = _drive
	if _keep_health:
		(car.battle as BattleRig).health = 100.0
	match step:
		0:
			check(lv != null and lv.get("director") != null, "the level's script is set up")
			for c in mgr.cars:
				if c != car:
					c.controls_enabled = false
					(c.battle as BattleRig).invulnerable = true
					_enemies.append(c)
			check(_enemies.size() == 4, "four enemy cars at the start, of nine (%d)" % _enemies.size())
			for e in _enemies:
				var r := e.battle as BattleRig
				r.wrecked_by.connect(func(by, src): print("    %6.1fs  WRECK %s by %s (%s) at %s" % [f / 60.0, e.name, by.name if by else "-", src, e.global_position.round()]))
			# Park them along the south wall of the parking, out of the way.
			for i in _enemies.size():
				_park(_enemies[i], Vector3(-140 + i * 6.0, 0, 88.5) if i < 5 else Vector3(-138 + (i - 5) * 6.0, 0, 82.0))
			var counts := {}
			for p in _group("battle_props"):
				var k := str((p as TourProp).kind)
				counts[k] = int(counts.get(k, 0)) + 1
			print("    breakables: %s" % counts)
			var main_kinds := ["tent_support", "planter", "stall", "picnic", "barricade", "balloons", "trash", "speaker", "ride_panel", "craft_case", "lemonade", "ferris_support", "fw_switch", "bandshell_support"]
			var total := 0
			for k in main_kinds:
				total += int(counts.get(k, 0))
			check(total == 114, "114 festival breakables (%d)" % total)
			_next()
		1:
			if t_step > 0.3:
				_layout()
				_next()
		# ---------------------------------------------------- Around and Around
		2:
			# The booth's panel, then in to the switch.
			_prop = _prop_in("tour_booth_panel")
			_prop.battle_blast(60.0, car)
			check(_prop.dead, "the control booth's loose panel breaks")
			var sw := _group("tour_maint_switch")[0] as Node3D
			_place(sw.global_position + Vector3(0, 0, 1.2), Vector3.FORWARD)
			_next()
		3:
			if t_step > 0.5:
				check(str(lv.get("ride")) == "stopping", "the maintenance switch thrown: the wheel's stopping (%s)" % lv.get("ride"))
				_place(Vector3(9.6, 4.0, -26.0), Vector3.BACK)
				_next()
		4:
			if str(lv.get("ride")) == "boarding":
				var lift := _group("tour_ferris_lift")[0] as Node3D
				check(absf(lift.global_position.y - 4.05) < 0.15, "an empty car's down on the deck (floor y %.2f)" % lift.global_position.y)
				_place(lift.global_position + Vector3(0, 0.1, 0.4), Vector3.FORWARD)
				_next()
			elif t_step > 16.0:
				check(false, "the empty car comes down (ride %s)" % lv.get("ride"))
				_skip_to(8)
		5:
			if str(lv.get("ride")) == "top":
				print("    at the top after %.1fs: car %s" % [t_step, car.global_position.round()])
				check(car.global_position.y > 30.0, "carried up the wheel in the car (y %.1f)" % car.global_position.y)
				_drive = {"accelerate": 0.7}
				_next()
			elif t_step > 20.0:
				check(false, "the car rides to the top (ride %s, car %s)" % [lv.get("ride"), car.global_position.round()])
				_skip_to(8)
			elif f % 60 == 0:
				print("    riding: ride %s car %s" % [lv.get("ride"), car.global_position.snapped(Vector3.ONE * 0.1)])
		6:
			if t_step > 3.5:
				_drive = {}
				var p := car.global_position
				check(p.y > 33.0 and p.z < -31.0, "off the car onto the maintenance platform (%s)" % p.round())
				check(bool(CTTour.record("daffodil").plate), "plate 7/8 found and saved")
				check(int((car.battle as BattleRig).ammo["missile"]) >= 3, "three missiles (%d)" % int((car.battle as BattleRig).ammo["missile"]))
				_next()
		7:
			# Back on the car: it takes you down.
			if t_step > 0.2 and t_step < 0.3:
				var lift := _group("tour_ferris_lift")[0] as Node3D
				_place(lift.global_position + Vector3(0, 0.1, 0.3), Vector3.BACK)
			if str(lv.get("ride")) in ["down", "run"] or t_step > 14.0:
				check(str(lv.get("ride")) in ["down", "run"], "back on the car: it goes down again (%s)" % lv.get("ride"))
				_next()
		8:
			# ---------------------------------------------------- Flower Power
			_place(Vector3(95, 0, -60), Vector3.RIGHT)
			_flower(2).battle_hit(40.0, car)
			_next()
		9:
			if t_step > 0.3 and not _vals.has("wrong"):
				_vals["wrong"] = true
				check(int(lv.get("next_flower")) == 1 and _flower(2).dead, "a golden flower out of order: back to the start")
			if t_step > 3.2:
				check(not _flower(2).dead, "and it grows back")
				_flower(1).battle_hit(40.0, car)
				_next()
		10:
			if t_step > 0.25:
				var o := int(lv.get("next_flower")) - 1
				if o < 5:
					_flower(o + 1).battle_hit(40.0, car)
					t_step = 0.0
				else:
					check(bool(lv.get("flowers_done")), "the five in the sign's order: Flower Power")
					_next()
		11:
			if t_step > 3.2:
				var v := _group("tour_irrigation")[0] as Node3D
				check(absf(v.position.y) < 0.05, "the irrigation vault's up (y %.2f)" % v.position.y)
				var it := _ditem("pollen")
				check(it != null and it.visible, "the Pollen Apocalypse inside")
				if it:
					_place(it.global_position, Vector3.RIGHT)
				_next()
		12:
			if t_step > 0.5:
				check("pollen" in (lv.get("held") as Array), "the Pollen Apocalypse held")
				check(CTTour.record("daffodil").secrets.has("flower_power"), "Flower Power saved")
				_vulnerable(true)
				lv.call("fire_level_weapon", "pollen")
				check(float(lv.get("pollen_left")) > 14.0 and not ("pollen" in (lv.get("held") as Array)), "let loose (one use)")
				_next()
		13:
			if t_step > 2.2:
				var hurt := 0
				for e in _enemies:
					if (e.battle as BattleRig).health < 99.0:
						hurt += 1
				check(hurt == _enemies.size(), "every enemy in the pollen's taking damage (%d)" % hurt)
				var ai := _enemies[0].get_node_or_null("BattleAI")
				check(ai != null and float(ai.get("skill")) < float(lv.get("_base_skill")[_enemies[0]]) - 0.2, "and aiming worse")
				lv.set("pollen_left", 0.01)
				_next()
		14:
			if t_step > 0.3:
				_vulnerable(false)
				var ai := _enemies[0].get_node_or_null("BattleAI")
				check(ai != null and absf(float(ai.get("skill")) - float(lv.get("_base_skill")[_enemies[0]])) < 0.01, "the pollen's gone: their aim's back")
				# ---------------------------------------------------- Pop Goes the Weasel
				for l in _group("tour_popcorn_link"):
					(l as TourProp).battle_blast(60.0, car)
				_next()
		15:
			if t_step > 0.4:
				check(int(lv.get("links_left")) == 0, "the popcorn machine's three connections cut")
				_prop_in("tour_popcorn_switch").battle_hit(20.0, car)
				_next()
		16:
			if t_step > 0.5:
				check(bool(lv.get("popcorn_open")), "its switch shot: it erupts")
				var it := _ditem("kernel")
				check(it != null and it.visible, "the Kernel Panic inside")
				if it:
					_place(it.global_position, Vector3.FORWARD)
				_next()
		17:
			if t_step > 0.5:
				check("kernel" in (lv.get("held") as Array), "the Kernel Panic held")
				_vulnerable(true)
				lv.call("fire_level_weapon", "kernel")
				_next()
		18:
			if t_step > 3.5:
				var hurt := 0
				for e in _enemies:
					if (e.battle as BattleRig).health < 99.0:
						hurt += 1
				check(hurt >= 2, "popcorn coming down on them (%d hit)" % hurt)
				lv.set("kernel_left", 0.0)
				_next()
		19:
			if t_step > 1.2:
				_vulnerable(false)
				# ---------------------------------------------------- Best in Show
				check(not _ditem("ribbon", 2).visible, "a ribbon hidden in a craft case")
				for c in _group("tour_craft_case"):
					if str(c.get_meta("contents")) == "ribbon":
						(c as TourProp).battle_blast(40.0, car)
				_next()
		20:
			if t_step > 0.3:
				check(_ditem("ribbon", 2) != null and _ditem("ribbon", 2).visible, "the case broken: the ribbon")
				_place(_ditem("ribbon", 1).global_position, Vector3.FORWARD)
				_next()
		21:
			if t_step > 0.4:
				_place(_ditem("ribbon", 2).global_position, Vector3.FORWARD)
				_next()
		22:
			if t_step > 0.4:
				_place(_ditem("ribbon", 3).global_position, Vector3.FORWARD)
				_next()
		23:
			if t_step > 0.4:
				check(int(lv.get("ribbons")) == 3, "all three ribbons (%d)" % int(lv.get("ribbons")))
				_place(Vector3(-30, 0, 66), Vector3.BACK)
				_drive = {"accelerate": 1.0}
				_next()
		24:
			if bool(lv.get("show_open")) or t_step > 5.0:
				_drive = {}
				check(bool(lv.get("show_open")), "driven up to the Best in Show booth: it opens (%s)" % car.global_position.round())
				var sh := _group("tour_show_shutter")[0] as StaticBody3D
				check(sh.collision_layer == 0, "its shutter's up")
				# ---------------------------------------------------- speakers
				var sp := _prop_in("tour_speaker", 4)
				_place(sp.global_position + Vector3(0, 0, 6.0) if sp.global_position.z < 80 else sp.global_position + Vector3(0, 0, -6.0), Vector3.LEFT)
				_prop = sp
				_next()
		25:
			if t_step > 0.4:
				_mark = car.global_position
				_prop.smash(null)
				_next()
		26:
			if t_step > 0.6:
				var moved := car.global_position.distance_to(_mark)
				check(moved > 3.0, "a speaker cabinet's shockwave throws you back (%.1f m)" % moved)
				# ---------------------------------------------------- a tent
				var tent := _group("tour_tent")[0] as Node3D
				_place(tent.global_position + Vector3(0, 0, 0.5), Vector3.FORWARD)
				for c in tent.get_children():
					if c is TourProp:
						_prop = c
						break
				_next()
		27:
			if t_step > 0.4:
				_prop.battle_hit(30.0, _enemies[0])
				_next()
		28:
			if t_step > 0.1:
				check(str((car.battle as BattleRig).stun_kind) == "pin", "a tent support down: the canopy pins you (%s)" % (car.battle as BattleRig).stun_kind)
				# ---------------------------------------------------- lemonade
				_prop = _prop_in("tour_lemonade")
				_mark = _prop.global_position
				_prop.battle_hit(40.0, car)
				_next()
		29:
			if t_step > 2.5:
				_place(_mark + Vector3(0.0, 0, 1.0), Vector3.LEFT)
				_next()
		30:
			if t_step > 0.4:
				check(float(car.get("_slip_left")) > 0.0 or bool(car.get("_slip_seen")), "spilled lemonade: you skid")
				# ---------------------------------------------------- the train
				var loco := _group("tour_train_car")[0] as Node3D
				_vals["loco"] = loco.global_position
				_next()
		31:
			if t_step > 1.0:
				var loco := _group("tour_train_car")[0] as Node3D
				check(loco.global_position.distance_to(_vals["loco"]) > 4.0, "the miniature train runs (%.1f m in a second)" % loco.global_position.distance_to(_vals["loco"]))
				# On the track ahead of it.
				var a := float(lv.get("train_a")) + 0.9 / 15.0
				var p := Vector3(cos(a) * 17.0, 0, -4.0 + sin(a) * 14.5)
				_keep_health = false
				(car.battle as BattleRig).health = 100.0
				(car.battle as BattleRig).guard_t = 0.0
				_place(p, Vector3(p.x, 0, p.z + 4.0))
				_next()
		32:
			if t_step > 2.5:
				check(_hp() < 99.0, "the train knocks you aside (%d hp)" % int(_hp()))
				_keep_health = true
				# ---------------------------------------------------- the teacups
				for p in _group("tour_ride_panel"):
					if str(p.get_meta("ride")) == "teacups":
						(p as TourProp).battle_blast(60.0, car)
						break
				_next()
		33:
			if t_step > 0.3:
				var tc := main.find_child("TeacupRide", true, false)
				check(tc != null and int(tc.get("_state")) != 0, "a teacup control panel smashed: the cups spin up")
				# ---------------------------------------------------- the bandshell
				_prop_in("tour_bandshell_support").battle_blast(200.0, car)
				_next()
		34:
			if t_step > 1.6:
				var sh := _group("tour_bandshell_shell")[0] as Node3D
				check(bool(lv.get("_shell_down")) and sh.position.y < 6.0, "the bandshell's main support: its canopy comes down (y %.1f)" % sh.position.y)
				# ---------------------------------------------------- a picnic table rammed
				_prop = main.find_child("PicnicTable12", true, false) as TourProp
				_place(_prop.global_position + Vector3(0, 0, -22), Vector3.BACK)
				_drive = {"accelerate": 1.0, "boost": 1.0}
				_next()
		35:
			if t_step > 3.0:
				_drive = {}
				check(not is_instance_valid(_prop) or _prop.dead, "a picnic table rammed to bits")
				# ---------------------------------------------------- the Grand Finale
				for c in _group("tour_fw_cover"):
					(c as TourProp).battle_blast(60.0, car)
				_next()
		36:
			if t_step > 0.3:
				check((lv.get("covers_off") as Dictionary).size() == 3, "the three control boxes' covers off")
				_vals["box"] = 1
				_next()
		37:
			if t_step > 0.4:
				var i := int(_vals["box"])
				if i <= 3:
					var sw := lv.call("_box_switch", i) as Node3D
					_place(sw.global_position + sw.global_basis.z * -1.6 + Vector3.DOWN * 1.0, -sw.global_basis.z * -1.0)
					_vals["box"] = i + 1
					t_step = 0.0
				else:
					check((lv.get("boxes_on") as Dictionary).size() == 3 and bool(lv.get("armed")), "the three switches thrown: the fireworks are live")
					# Weaken the wheel first (one support down), and put two
					# enemy cars under it, a third out in the open.
					_prop_in("tour_ferris_support").battle_blast(200.0, car)
					for k in 3:
						var e := _enemies[k]
						(e.battle as BattleRig).invulnerable = false
						(e.battle as BattleRig).guard_t = 0.0
						(e.battle as BattleRig).health = 60.0 if k < 2 else 100.0
					_park(_enemies[0], Vector3(13, 0, -8))
					_park(_enemies[1], Vector3(11.5, 0, 1))
					_park(_enemies[2], Vector3(-60, 0, 60))
					_place(Vector3(-26, 0, -48), Vector3.BACK)
					_prop_in("tour_fw_switch").battle_hit(20.0, car)
					_next()
		38:
			if t_step > 0.5:
				check(float(lv.get("finale_left")) > 20.0, "the station switch shot: THE GRAND FINALE")
				check(CTTour.has_achievement("festival_disaster"), "achievement: Festival Disaster")
				check(_debris_count() >= 3, "burning debris across three lanes (%d)" % _debris_count())
				_next()
		39:
			# Keep the two under the wheel (they're parked).
			if t_step > 4.0 and not _vals.has("stalls"):
				var dead := 10
				for s in _group("tour_stall"):
					if is_instance_valid(s) and not (s as TourProp).dead:
						dead -= 1
				_vals["stalls"] = dead
				check(dead >= 3, "three stalls burst (%d down)" % dead)
				# A third enemy out during the finale (yours).
				BattleFX.hurt(_enemies[2], 500.0, car, Vector3.ZERO, "gun")
			if str(lv.get("wheel_state")) == "down":
				_next()
			elif t_step > 18.0:
				check(false, "the stray firework brings the weakened wheel down (%s)" % lv.get("wheel_state"))
				_skip_to(41)
		40:
			if t_step > 0.5:
				check(true, "a stray firework brought the weakened wheel down")
				check((_enemies[0].battle as BattleRig).out and (_enemies[1].battle as BattleRig).out, "the two under it are out")
				check(CTTour.has_achievement("wheel_of_unfortune"), "achievement: Wheel of Unfortune")
				check(CTTour.has_achievement("flowerworks"), "achievement: Flowerworks (%d in the finale)" % int(lv.get("finale_kills")))
				var rims := 0
				for w in _group("tour_wheel_wreck"):
					for b in (w as Node).find_children("*", "StaticBody3D", true, false):
						if (b as CollisionObject3D).collision_layer == 1:
							rims += 1
				check(rims > 15, "the wreck's a ring barricade (%d pieces)" % rims)
				var on := 0
				for m in get_nodes_in_group("tour_nav_later"):
					if str(m.get_meta("tour_set")) == "wheel" and (m as Node).is_in_group("battle_nav"):
						on += 1
				check(on == 4, "the wreck and the tunnel are on the AI's routes (%d of 4)" % on)
				var he := main.find_child("Nav_cHE", true, false)
				check(he != null and not he.is_in_group("battle_nav"), "the route point under the wreck is closed")
				var door := _group("tour_tunnel_door")[0] as StaticBody3D
				check(door.collision_layer == 0, "the tunnel's open")
				# Into the wreck from the west gap.
				_place(Vector3(-16, 0, -6), Vector3.RIGHT)
				_drive = {"accelerate": 1.0}
				_next()
		41:
			if t_step > 2.5:
				_drive = {}
				check(car.global_position.x > -9.0 and car.global_position.y < 3.0, "driven in through the wreck's west gap (%s)" % car.global_position.round())
				# Into the tunnel from inside the wreck.
				_place(Vector3(3, 0, -13), Vector3.FORWARD)
				_drive = {"accelerate": 0.8}
				_next()
		42:
			if t_step > 3.0:
				_drive = {}
				check(car.global_position.z < -24.0 and car.global_position.y < 2.0, "through the north gap into the tunnel under the deck (%s)" % car.global_position.round())
				check(_titem("full_health", 1) == null or _titem("full_health", 1).taken, "the tunnel's full-health kit")
				_next()
		43:
			if t_step > 26.0 or float(lv.get("finale_left")) <= 0.0:
				check(bool(lv.get("finale_done")), "the Grand Finale's over")
				var left: int = mgr.tour.enemies_left()
				check(int(lv.get("chaos_level")) == 1, "Chaos Pressure: %d left, escalation (level %d)" % [left, int(lv.get("chaos_level"))])
				var e := _enemies[3]
				var ai := e.get_node_or_null("BattleAI")
				check(ai != null and absf(float(ai.get("skill")) - (float(lv.get("_base_skill")[e]) + 0.06)) < 0.01, "their skill's up 0.06 (%.2f)" % float(ai.get("skill")))
				lv.set("show_open", true)
				var out: Array = lv.call("on_won")
				check(CTTour.has_driver("myra") and not str(out).to_upper().contains("COMING IN AN UPDATE"), "the win quietly records Myra Rackham, no promise (Nov 30): %s" % [out])
				check((lv.call("checklist") as Array).size() == 5, "the checklist's five rows")
				_done()
				return true
	return false


func _debris_count() -> int:
	var n := 0
	for c in main.get_children():
		if c is StaticBody3D and str(c.name).contains("BurningDebris"):
			n += 1
	return n


func _vulnerable(on: bool) -> void:
	for e in _enemies:
		var r := e.battle as BattleRig
		if r.out:
			continue
		r.invulnerable = not on
		r.guard_t = 0.0
		r.health = 100.0


## Every breakable clear of the arena's solid things (a physics query with
## its box, a little smaller), and how close each comes to the AI's routes.
func _layout() -> void:
	var space := (main as Node3D).get_world_3d().direct_space_state
	var bad: Array[String] = []
	var near: Array[String] = []
	var links: Array = []
	var ids := {}
	for m in get_nodes_in_group("battle_nav"):
		ids[str(m.get_meta("id"))] = (m as Node3D).global_position
	for m in get_nodes_in_group("battle_nav"):
		for l in m.get_meta("links", PackedStringArray()):
			if ids.has(l):
				links.append([(m as Node3D).global_position, ids[l], "%s-%s" % [m.get_meta("id"), l]])
	for p in get_nodes_in_group("battle_props"):
		var tp := p as TourProp
		var cs: CollisionShape3D = null
		for c in tp.get_children():
			if c is CollisionShape3D:
				cs = c
				break
		if cs == null or not (cs.shape is BoxShape3D):
			continue
		var q := PhysicsShapeQueryParameters3D.new()
		var bs := BoxShape3D.new()
		var size: Vector3 = (cs.shape as BoxShape3D).size
		bs.size = (size - Vector3(0.2, 0.3, 0.2)).max(Vector3.ONE * 0.05)
		q.shape = bs
		q.transform = cs.global_transform.translated(Vector3.UP * 0.1)
		q.collision_mask = 1
		q.exclude = [tp.get_rid()]
		for hit in space.intersect_shape(q, 8):
			var o: Object = hit["collider"]
			if o is RCCar or o is TourProp:
				continue
			bad.append("%s in %s" % [tp.name, (o as Node).get_path()])
		# The routes: the nearest a link gets to its box (flat).
		var inv := cs.global_transform.affine_inverse()
		var best := INF
		var which := ""
		for l in links:
			var a: Vector3 = l[0]
			var b: Vector3 = l[1]
			var n := maxi(int(a.distance_to(b) / 0.5), 1)
			for i in n + 1:
				var w := a.lerp(b, float(i) / n)
				if absf(w.y - cs.global_position.y) > size.y * 0.5 + 1.5:
					continue
				var lp := inv * w
				var dx := maxf(absf(lp.x) - size.x * 0.5, 0.0)
				var dz := maxf(absf(lp.z) - size.z * 0.5, 0.0)
				var d := sqrt(dx * dx + dz * dz)
				if d < best:
					best = d
					which = str(l[2])
		if best < 1.0 and not tp.kind in ["golden_flower"]:
			near.append("%s (%s) %.1f m from %s" % [tp.name, tp.kind, best, which])
	for b in bad:
		print("    overlap: " + b)
	for n in near:
		print("    near a route: " + n)
	check(bad.is_empty(), "no breakable inside the arena's solid things (%d)" % bad.size())
	check(near.size() <= 4, "breakables clear of the AI's routes (%d within 1 m)" % near.size())


func _skip_to(s: int) -> void:
	_drive = {}
	step = s
	t_step = 0.0


func _next() -> void:
	step += 1
	t_step = 0.0


func _done() -> void:
	print("DAFFODIL TOUR TEST: %s (%d passed, %d failed)" % ["ok" if fails == 0 else "%d failed" % fails, passes, fails])
