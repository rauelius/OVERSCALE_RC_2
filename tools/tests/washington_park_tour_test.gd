extends SceneTree
## Connecticut Tour, Washington Park (level 3): the level's secrets and
## events one after another, the enemy cars parked out of the way: the
## breakables counted, the three souvenir tokens (one in the moving model
## train) and the souvenir machine, Tokyo Drift (a jump off the platform
## onto the service beam, into the service box), a Power Missile, a car
## drowned in the fountain and yours driven up the drain ramp, the fixtures,
## the valve, the drain, down the tunnel to the plate; City Hall's doors and
## down its ramp to the raceway, a lap, the turbo motor; the train
## derailed, a speaker, the generator and its sprinklers, a barricade
## rammed; three supports (the tilt), then the overload switch: the surge,
## the fall, two enemies crushed (Two Birds, One Tower), Towering
## Achievement; your car driven along the fallen tower down onto Memorial
## Walk and through the foundation's arch, the Mega Health; the checklist
## and the unlock. Then the level again: the four supports bring it down.
## Prints PASS / FAIL lines and a summary; always exits.
## Run: godot --headless --path . --fixed-fps 60 -s res://tools/tests/washington_park_tour_test.gd
const SCENE := "res://scenes/battle/tour/washington_park.tscn"
const FC := Vector3(-14, 0, 57)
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
var _parked := {}
var _phase := 1
var _shot: BattleShot
var _tmp := 0
var _reload := false


func _initialize() -> void:
	CTTour.reset("user://ct_tour_test_washington_park.json")
	CTTour.begin(2)
	BattleManager.autopilot = true
	_load()


func _load() -> void:
	main = load(SCENE).instantiate()
	root.add_child(main)
	mgr = null
	lv = null
	_parked.clear()
	_victims.clear()


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if ok:
		passes += 1
	else:
		fails += 1


func _place(p: Vector3, face: Vector3, c: RCCar = null) -> void:
	var who := c if c else car
	var f2 := Vector3(face.x, 0, face.z).normalized()
	who.warp_to(Transform3D(Basis.looking_at(f2, Vector3.UP), p + Vector3.UP * 0.7))
	who.velocity = Vector3.ZERO
	who.speed = 0.0


func _find(kind: String, n := 0) -> Node3D:
	for it in get_nodes_in_group("tour_finds"):
		if str(it.get("kind")) == kind and (n == 0 or int(it.get("number")) == n):
			return it as Node3D
	return null


func _item(kind: String) -> TourItem:
	for it in get_nodes_in_group("tour_items"):
		if (it as TourItem).kind == kind:
			return it as TourItem
	return null


func _props(kind: String) -> Array[TourProp]:
	var out: Array[TourProp] = []
	for n in get_nodes_in_group("battle_props"):
		if n is TourProp and (n as TourProp).kind == kind:
			out.append(n as TourProp)
	return out


func _first(g: String) -> Node:
	var l := get_nodes_in_group(g)
	return l[0] if not l.is_empty() else null


## Every enemy car not under test: parked in the car park, harmless.
func _park() -> void:
	var i := 0
	for c in mgr.cars:
		if c == car or c in _victims or not is_instance_valid(c):
			continue
		i += 1
		c.controls_enabled = false
		(c.battle as BattleRig).invulnerable = true
		if not _parked.has(c):
			_parked[c] = true
			_place(Vector3(-82.0 + _parked.size() * 4.5, 0, 66.0), Vector3.FORWARD, c)


## An enemy to hurt: out of the car park, where we want it.
func _victim(at: Vector3) -> RCCar:
	for c in mgr.cars:
		if c == car or c in _victims or not is_instance_valid(c) or (c.battle as BattleRig).wrecked:
			continue
		_victims.append(c)
		var r := c.battle as BattleRig
		r.invulnerable = false
		r.guard_t = 0.0
		r.stun_immune_left = 0.0
		c.controls_enabled = false
		_place(at, Vector3.FORWARD, c)
		return c
	return null


func _physics_process(delta: float) -> bool:
	f += 1
	if f > 60 * 420:
		check(false, "the test ran out of time (step %d, phase %d)" % [step, _phase])
		return _done()
	if _reload:
		if is_instance_valid(main):
			return false
		_reload = false
		_load()
		return false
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
	_park()
	if _phase == 2:
		return _phase_two()
	var rig := car.battle as BattleRig
	match step:
		0:
			check(lv != null and lv.get("director") != null, "the level's script is set up")
			var kinds := {}
			for n in get_nodes_in_group("battle_props"):
				if n is TourProp:
					kinds[(n as TourProp).kind] = int(kinds.get((n as TourProp).kind, 0)) + 1
			print("    breakables: %s" % kinds)
			var want := {"bench": 12, "pedestal": 8, "planter": 10, "booth": 8, "model": 10, "streetlamp": 8, "fountain_fixture": 6,
				"speaker": 6, "tower_support": 4, "barricade": 6, "train_engine": 1, "generator": 1}
			var total := 0
			for k in want:
				check(int(kinds.get(k, 0)) == int(want[k]), "%d %s (want %d)" % [int(kinds.get(k, 0)), k, int(want[k])])
				total += int(kinds.get(k, 0))
			check(total + 1 == 81, "81 destructible objects with the observation deck (%d)" % (total + 1))
			check(not kinds.has("drain_valve"), "the drain valve's hidden under its cover")
			_next()
		# ------------------------------------------------ the souvenir tokens
		1:
			_place(_find("token", 1).global_position, Vector3.FORWARD)
			_next()
		2:
			if t_step > 0.4:
				check(int(lv.get("tokens")) == 1, "token 1 (the bandstand)")
				_place(_find("token", 3).global_position, Vector3.BACK)
				_next()
		3:
			if t_step > 0.4 and _tmp == 0:
				_tmp = 1
				check(int(lv.get("tokens")) == 2, "token 3 (the tower's observation platform)")
			if t_step > 6.0:
				_tmp = 0
				var tr := _first("tour_train")
				check(tr != null and float(tr.get("head")) < -8.7, "the model train's moving (head x %.1f)" % float(tr.get("head")))
				tr.set("wait", 30.0)
				_next()
		4:
			var tok := _find("token", 2)
			if tok == null:
				check(int(lv.get("tokens")) == 3, "token 2 (the model train's last carriage)")
				_place(Vector3(-4.4, 0, 14.5), Vector3.FORWARD)
				_next()
			else:
				_place(tok.global_position + Vector3(0, -0.2, 1.5), Vector3.LEFT)
				if t_step > 2.0:
					check(false, "token 2 (the model train's last carriage)")
					_place(Vector3(-4.4, 0, 14.5), Vector3.FORWARD)
					_next()
		5:
			if t_step > 0.6:
				check(bool(lv.get("deposited")), "three tokens into the souvenir machine")
				var prize := _first("tour_souvenir_prize") as Node3D
				check(prize != null and prize.visible, "the Tourist Trap's on show in the machine")
				_first("tour_train").set("wait", 0.0)
				# Tokyo Drift: off the platform's east edge at speed.
				rig.health = 50.0
				_place(Vector3(4.7, 5.0, 0), Vector3.RIGHT)
				car.speed = 22.0
				car.velocity = Vector3(22, 0, 0)
				_drive = {"accelerate": 1.0}
				_next()
		6:
			if f % 20 == 0:
				print("    drift: %s speed %.1f" % [car.global_position.snapped(Vector3.ONE * 0.1), car.speed])
			if t_step > 3.0:
				_drive = {}
				check(car.global_position.x > 23.0 and car.global_position.y > 4.0, "Tokyo Drift: over the gap onto the service beam and into the box (%s)" % car.global_position.round())
				check(rig.health >= 99.0, "the full health in there (%d)" % int(rig.health))
				check(int(lv.get("power_left")) == 3 and int(rig.ammo["missile"]) >= 3, "and three Power Missiles (%d, ammo %d)" % [int(lv.get("power_left")), int(rig.ammo["missile"])])
				_place(Vector3(-20, 0, 40), Vector3.RIGHT)
				_next()
		7:
			if t_step > 0.5:
				rig.selected = BattleRig.WEAPONS.find("missile")
				rig.fire_weapon()
				_shot = null
				for n in car.get_parent().get_children():
					if n is BattleShot and (n as BattleShot).owner_car == car and (n as BattleShot).kind == "missile":
						_shot = n as BattleShot
				check(_shot != null and _shot.damage > 40.0, "a Power Missile: %.0f damage (a missile does 18)" % (_shot.damage if _shot else 0.0))
				check(int(lv.get("power_left")) == 2, "two Power Missiles left")
				_next()
		# ------------------------------------------------ the fountain
		8:
			if t_step > 0.5:
				var v := _victim(FC + Vector3(-1.5, -2.0, -3.5))
				check(v != null, "an enemy car dropped in the fountain's deep water")
				# And you, at the foot of the drain ramp, in the water.
				_place(FC + Vector3(-3.8, -2.1, 3.2), Vector3.RIGHT)
				_drive = {"accelerate": 1.0}
				_next()
		9:
			if t_step > 3.0:
				_drive = {}
				var v: RCCar = _victims[_victims.size() - 1]
				check((v.battle as BattleRig).wrecked or (v.battle as BattleRig).out, "it drowned")
				var out_of := Vector2(car.global_position.x - FC.x, car.global_position.z - FC.z).length() > 7.9 and car.global_position.y > -0.5
				check(not rig.wrecked and out_of, "you got out up the drain ramp (%s)" % car.global_position.round())
				var fx := _props("fountain_fixture")
				for i in 4:
					fx[i].battle_blast(40.0, car)
				_next()
		10:
			if t_step > 0.5:
				check(int(lv.get("fixtures")) == 4, "four fountain fixtures broken")
				var valve := _first("tour_drain_valve") as TourProp
				check(bool(lv.get("valve_shown")) and valve.visible and valve.collision_layer == 1 and valve.is_in_group("battle_props"), "the drain valve's showing")
				valve.battle_hit(18.0, car)
				_next()
		11:
			if t_step > 4.5:
				check(bool(lv.get("drained")), "the valve shot: the fountain's drained")
				var gr := _first("tour_drain_grate") as StaticBody3D
				check(gr.collision_layer == 0, "the grate's open")
				check(not (_first("tour_fountain_deep") as Node).is_in_group("battle_lethal"), "the AI no longer keeps out of the basin")
				_place(FC + Vector3(-2.5, -2.1, 0), Vector3.LEFT)
				_drive = {"accelerate": 1.0}
				_next()
		12:
			if f % 30 == 0:
				print("    tunnel: %s speed %.1f" % [car.global_position.round(), car.speed])
			if t_step > 4.0:
				_drive = {}
				check(car.global_position.x < -36.0 and car.global_position.y < -1.0, "through the grate and down the tunnel to its end (%s)" % car.global_position.round())
				check(bool(CTTour.record("washington_park").plate), "plate 3/8 found and saved")
				_place(_find("remote_bombs").global_position, Vector3.FORWARD)
				_next()
		13:
			if t_step > 0.5:
				check(int(rig.ammo["mine"]) >= 4, "the Remote Bomb cache (%d)" % int(rig.ammo["mine"]))
				var door := _first("tour_cityhall_door") as TourProp
				door.battle_blast(40.0, car)
				_place(Vector3(-0.5, 0, -51.5), Vector3.LEFT)
				_drive = {"accelerate": 1.0}
				_next()
		# ------------------------------------------------ Little Meriden
		14:
			if f % 30 == 0:
				print("    city hall: %s speed %.1f" % [car.global_position.round(), car.speed])
			if t_step > 3.5:
				_drive = {}
				var door := _first("tour_cityhall_door")
				check(door == null or (door as TourProp).dead, "City Hall's front doors broken")
				check(car.global_position.y < -3.0, "in through them and down the ramp to the raceway (%s)" % car.global_position.round())
				_place(Vector3(-36, -3.6, -60.5), Vector3.FORWARD)
				_next()
		15:
			if t_step > 0.3:
				_place(Vector3(-23, -3.6, -66.5), Vector3.RIGHT)
				_next()
		16:
			if t_step > 0.3:
				_place(Vector3(-10, -3.6, -60.5), Vector3.BACK)
				_next()
		17:
			if t_step > 0.3:
				_place(Vector3(-23, -3.6, -53.0), Vector3.LEFT)
				_next()
		18:
			if t_step > 0.3:
				_place(Vector3(-36, -3.6, -60.5), Vector3.FORWARD)
				_next()
		19:
			if t_step > 1.5:
				check(bool(lv.get("case_open")), "a lap of the raceway inside 45 s (%.1f s): the display case opens" % float(lv.get("lap_best")))
				var tm := _find("turbo_motor")
				check(tm != null and tm.visible, "the prototype turbo motor's out")
				if tm:
					_place(tm.global_position, Vector3.FORWARD)
				_next()
		20:
			if t_step > 0.5:
				check("turbo_motor" in (CTTour.record("washington_park").secrets as Array), "the turbo motor collected and saved")
				# The train: its engine shot to bits.
				var eng := _first("tour_train_engine") as TourProp
				eng.battle_blast(80.0, car)
				_props("speaker")[0].battle_blast(60.0, car)
				_first("tour_generator").battle_blast(80.0, car)
				_props("pedestal")[0].battle_blast(80.0, car)
				_next()
		21:
			if t_step > 1.0:
				check(bool(_first("tour_train").get("off")), "the model train's engine shot: derailed")
				check(float(lv.get("sprinkling")) > 0.0, "the generator broken: the sprinklers are on")
				var b := _first("tour_barricade") as TourProp
				_tmp = b.get_instance_id()
				_place(b.global_position + Vector3(0, 0, -14), Vector3.BACK)
				_drive = {"accelerate": 1.0, "boost": 1.0}
				_next()
		22:
			if t_step > 2.5:
				_drive = {}
				var b := instance_from_id(_tmp) as TourProp
				check(b == null or b.dead, "a wooden barricade rammed open")
				# The tower: three supports (explosive hits, three each).
				var sup := get_nodes_in_group("tour_tower_support")
				for i in 3:
					(sup[i] as TourProp).battle_blast(40.0, car)
				_next()
		23, 24:
			if t_step > 0.4:
				var sup := get_nodes_in_group("tour_tower_support")
				for i in 3:
					if is_instance_valid(sup[i]):
						(sup[i] as TourProp).battle_blast(40.0, car)
				_next()
		25:
			if t_step > 1.2:
				check(int(lv.get("supports_left")) == 1, "three tower supports down (%d left)" % int(lv.get("supports_left")))
				var tw := _first("tour_tower") as Node3D
				var lean := rad_to_deg(Vector3.UP.angle_to(tw.global_basis.y))
				check(lean > 5.0 and lean < 12.0, "and the tower's leaning %.1f°, north-west" % lean)
				check(not bool(lv.get("collapsed")), "it's still up")
				# Two enemies under where it'll fall; you at the overload switch.
				_victim(Vector3(-18, 0, -18))
				_victim(Vector3(-22.5, 0, -22.5))
				_place(Vector3(-4.6, 5.0, 0), Vector3.RIGHT)
				_next()
		26:
			if t_step > 3.6:
				check(bool(lv.get("overload")), "the overload switch thrown")
				var stunned := 0
				for c in _victims.slice(_victims.size() - 2):
					if (c.battle as BattleRig).is_stunned():
						stunned += 1
				check(stunned == 2, "the surge's stunned the two by the base (%d)" % stunned)
				_place(Vector3(0, 0, 40), Vector3.RIGHT)
				_next()
		27:
			if t_step > 5.0:
				check(bool(lv.get("collapsed")), "the tower's come down")
				check(int(lv.get("crushed")) == 2, "two enemies crushed under it (%d)" % int(lv.get("crushed")))
				check(CTTour.has_achievement("two_birds_one_tower"), "achievement: Two Birds, One Tower")
				check(CTTour.has_achievement("towering_achievement"), "achievement: Towering Achievement")
				var solid := 0
				for g in get_nodes_in_group("tour_tower_fallen"):
					for n in (g as Node).find_children("*", "CollisionObject3D", true, false):
						if (n as CollisionObject3D).collision_layer == 1:
							solid += 1
				check(solid >= 5 and (get_nodes_in_group("tour_tower_fallen")[0] as Node3D).visible, "the fallen tower's there and solid (%d bodies)" % solid)
				var left := 0
				for s in get_nodes_in_group("tour_tower_support"):
					if is_instance_valid(s) and not (s as TourProp).dead:
						left += 1
				check(left == 0, "the last support went with it")
				var on := 0
				for m in get_nodes_in_group("tour_nav_later"):
					if (m as Node).is_in_group("battle_nav"):
						on += 1
				check(on == 4, "the arch and the fallen shaft are on the AI's routes (%d of 4)" % on)
				var standing := 0
				for n in get_nodes_in_group("tour_planter"):
					var q := (n as Node3D).global_position
					if not (n as TourProp).dead and (Vector2(q.x + 28.5, q.z + 22).length() < 2.0 or Vector2(q.x + 22, q.z + 28.5).length() < 2.0):
						standing += 1
				check(standing == 0, "it flattened the two planters it fell on (%d left)" % standing)
				# Along the fallen tower: off the platform's corner, down to
				# Memorial Walk.
				rig.health = 40.0
				_place(Vector3(-7, 5.0, -7), Vector3(-1, 0, -1))
				_drive = {"accelerate": 1.0}
				_next()
		28:
			if f % 30 == 0:
				print("    shaft: %s speed %.1f" % [car.global_position.snapped(Vector3.ONE * 0.1), car.speed])
			if t_step > 4.5:
				_drive = {}
				var p := car.global_position
				check(p.x < -40.0 and p.z < -40.0 and p.y < 1.5 and not rig.wrecked, "along the fallen tower and down onto Memorial Walk (%s)" % p.round())
				check(rig.health >= 99.0, "the Mega Health on it, on the way (%d)" % int(rig.health))
				# Through the foundation's arch, west to east.
				_place(Vector3(-17, 0, 0), Vector3.RIGHT)
				_drive = {"accelerate": 1.0}
				_next()
		29:
			if t_step > 2.5:
				_drive = {}
				check(car.global_position.x > 11.0, "through the arch under the foundation (%s)" % car.global_position.round())
				check("weapon_cache" in (CTTour.record("washington_park").secrets as Array) and int(rig.ammo["homing"]) > 0, "the weapon cache in there")
				var rows: Array = lv.call("checklist")
				print("    checklist: %s" % [rows])
				var all_on := true
				for r in rows:
					all_on = all_on and bool(r[1])
				check(rows.size() == 4 and all_on, "the level's four checklist rows all ticked")
				var won: Array = lv.call("on_won")
				check(CTTour.has_driver("tourist_trap") and not str(won).to_upper().contains("COMING IN AN UPDATE"), "on winning: the Tourist Trap quietly recorded, no promise (Nov 30) (%s)" % [won])
				# Again, from the top: the four supports this time.
				main.queue_free()
				_phase = 2
				step = 0
				t_step = 0.0
				_reload = true
	return false


func _phase_two() -> bool:
	match step:
		0:
			check(lv != null, "the level again")
			_victim(Vector3(-24, 0, -24))
			_victim(Vector3(-40, 0, -40))
			for s in get_nodes_in_group("tour_tower_support"):
				(s as TourProp).battle_blast(40.0, null)
			_next()
		1, 2:
			if t_step > 0.4:
				for s in get_nodes_in_group("tour_tower_support"):
					if is_instance_valid(s):
						(s as TourProp).battle_blast(40.0, null)
				_next()
		3:
			if t_step > 0.5:
				check(int(lv.get("supports_left")) == 0 and bool(lv.get("collapsing")), "four supports down: the siren, Shen, it's going")
				_next()
		4:
			if t_step > 7.0:
				check(bool(lv.get("collapsed")), "and down it comes")
				var out := 0
				for c in _victims:
					if (c.battle as BattleRig).wrecked or (c.battle as BattleRig).out:
						out += 1
				check(out == 2, "the cars under it are wrecked (%d)" % out)
				var sh := _first("tour_arch_shutter") as StaticBody3D
				check(sh.collision_layer == 0, "the foundation's shutters are off")
				return _done()
	return false


func _done() -> bool:
	print("WASHINGTON PARK TOUR TEST: %d passed, %s" % [passes, "ok" if fails == 0 else "%d failed" % fails])
	return true


func _next() -> void:
	step += 1
	t_step = 0.0
