extends SceneTree
## Connecticut Tour, Meshomasic Missile Site: the level's secrets and events
## one after another, with the enemy cars parked in a row on the south lane:
## the breakables count, the Missile Malfunction (couplings, panel, the
## missile, the crater) and a drive down the crater into the hall and back
## up, the crane, the access cards to the reader and a drive down into the
## lower silo, plate 2/8 and the cache, Cold Storage (the units, the freeze,
## a drive across the ice into the vault, the special meter), the Mouse
## Hole (the grille, a drive up the duct, the Nuclear Option), Project B16,
## Slippery Situation, the depot doors, a barrel chain, a burst pipe, a
## fence driven through, a steam vent's shove, the checklist and the unlock.
## Prints PASS / FAIL lines and a summary.
## Run: godot --headless --path . --fixed-fps 60 -s res://tools/tests/missile_site_tour_test.gd
var main: Node
var mgr: BattleManager
var lv: Node
var f := 0
var step := 0
var t_step := 0.0
var fails := 0
var car: RCCar
var _drive := {}
var _free := {}
var _pen := {}
var _target: RCCar
var _other: RCCar
var _prop: TourProp
var _maxv := 0.0

const WS := Vector2(-62, 8)
const TUN := -8.0
const ANNEX_X := -76.61
const MAINT_X := 76.61


func _initialize() -> void:
	CTTour.reset("user://ct_tour_test_missile_site.json")
	CTTour.begin(1)
	BattleManager.autopilot = true
	main = load("res://scenes/battle/tour/missile_site.tscn").instantiate()
	root.add_child(main)


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func _place(p: Vector3, face: Vector3) -> void:
	var f2 := Vector3(face.x, 0, face.z).normalized()
	car.warp_to(Transform3D(Basis.looking_at(f2, Vector3.UP), p + Vector3.UP * 0.7))
	car.velocity = Vector3.ZERO


func _place_car(c: RCCar, p: Vector3, face: Vector3) -> void:
	c.warp_to(Transform3D(Basis.looking_at(Vector3(face.x, 0, face.z).normalized(), Vector3.UP), p + Vector3.UP * 0.7))
	c.velocity = Vector3.ZERO


func _item(kind: String, n := 0) -> Node:
	for grp in ["tour_items", "ms_items"]:
		for it in get_nodes_in_group(grp):
			if str(it.get("kind")) == kind and (n == 0 or int(it.get("number")) == n) and not bool(it.get("taken")):
				return it
	return null


## Onto a find (if it's still there: a drive may have taken it already).
func _goto(kind: String, n := 0) -> void:
	var it := _item(kind, n)
	if it:
		_place((it as Node3D).global_position, Vector3.FORWARD)


func _props(kind: String) -> Array:
	var out: Array = []
	for n in get_nodes_in_group("battle_props") + get_nodes_in_group("ms_panel"):
		if n is TourProp and (n as TourProp).kind == kind and not out.has(n):
			out.append(n)
	return out


func _nav_on(id: String) -> bool:
	for m in get_nodes_in_group("battle_nav"):
		if str(m.get_meta("id", "")) == id:
			return true
	return false


func _nearest(kind: String, p: Vector3) -> TourProp:
	var best: TourProp = null
	var bd := INF
	for n in _props(kind):
		var tp := n as TourProp
		if tp.dead:
			continue
		var d := tp.global_position.distance_to(p)
		if d < bd:
			bd = d
			best = tp
	return best


## Enemy cars: parked in a row on the south lane, harmless (except the ones
## a step lets loose).
func _park() -> void:
	for c in mgr.cars:
		if c == car or _free.has(c):
			continue
		c.controls_enabled = false
		(c.battle as BattleRig).invulnerable = true
		if not _pen.has(c):
			var i := _pen.size()
			_pen[c] = true
			_place_car(c, Vector3(-92.0 + (i % 5) * 5.5, 0, 72.0 - (i / 5) * 6.0), Vector3.FORWARD)


func _unpark(c: RCCar) -> void:
	_free[c] = true
	var r := c.battle as BattleRig
	r.invulnerable = false
	r.guard_t = 0.0


func _physics_process(delta: float) -> bool:
	f += 1
	if f > 60 * 300:
		print("MISSILE SITE TOUR TEST: timed out at step %d" % step)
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
	(car.battle as BattleRig).health = 100.0
	_park()
	match step:
		0:
			check(lv != null and lv.get("director") != null, "the level's script is set up")
			var counts := {}
			for n in get_nodes_in_group("battle_props") + get_nodes_in_group("ms_panel"):
				if n is TourProp:
					var k := (n as TourProp).kind
					counts[k] = int(counts.get(k, 0)) + 1
			print("    breakables: %s" % counts)
			var want := {"barrel": 12, "crate": 14, "terminal": 8, "fence": 10, "pipe": 6, "beacon": 8, "depot_door": 2, "coolant": 3, "camera": 5, "crane": 1, "blast_door": 1}
			var total := 0
			for k in want:
				total += int(counts.get(k, 0))
				check(int(counts.get(k, 0)) == int(want[k]), "%s: %d (the doc: %d)" % [k, int(counts.get(k, 0)), int(want[k])])
			check(total == 70, "the doc's 70 destructible objects: %d" % total)
			check(counts.get("coupling", 0) == 3 and counts.get("panel", 0) == 1 and counts.get("rack", 0) == 1, "the event's couplings, panel and the ammunition rack")
			_next()
		1:
			if t_step > 0.5:
				for p in _props("coupling"):
					(p as TourProp).battle_blast(100.0, car)
				_next()
		2:
			if t_step > 1.2:
				check(int(lv.get("couplings_left")) == 0, "three couplings down")
				var pnl := _props("panel")[0] as TourProp
				check(bool(lv.get("panel_exposed")) and pnl.collision_layer == 1 and pnl.is_in_group("battle_props"), "the emergency panel's exposed (shootable)")
				pnl.battle_blast(100.0, car)
				_next()
		3:
			if t_step > 0.3 and _maxv == 0.0:
				_maxv = 1.0
				check(bool(lv.get("malfunction")), "the panel shot: the Missile Malfunction starts")
			if t_step > 7.5:
				check(bool(lv.get("crater_open")), "the missile's come down: the crater's open")
				var lid := get_nodes_in_group("ms_lid")[0] as StaticBody3D
				check(lid.collision_layer == 0, "the cordon slab is gone")
				var on := 0
				for n in get_nodes_in_group("ms_crater_after"):
					if n is CollisionObject3D and (n as CollisionObject3D).collision_layer == 1:
						on += 1
				check(on == 5, "the crater ramp, its rail and the lips are solid (%d of 5)" % on)
				check(CTTour.has_achievement("going_ballistic"), "achievement: Going Ballistic")
				check(_nav_on("cr_top") and _nav_on("cr_bot") and not _nav_on("hne"), "the crater's on the AI's routes (the hall corner under it is off)")
				check(int(lv.get("thawed")) >= 6, "black ice thawed round it (%d patches)" % int(lv.get("thawed")))
				check(not (get_nodes_in_group("ms_missile")[0] as Node3D).visible, "the missile's gone (blown up)")
				# Down the crater into the hall.
				_place(Vector3(22, 0, -36), Vector3.BACK)
				_drive = {"accelerate": 1.0}
				_next()
		4:
			if t_step > 5.0:
				_drive = {}
				check(car.global_position.y < -6.0, "down the crater into the junction hall (%s)" % car.global_position.round())
				_place(Vector3(22, TUN, 4), Vector3.FORWARD)
				_drive = {"accelerate": 1.0}
				_next()
		5:
			if t_step > 5.0:
				_drive = {}
				check(car.global_position.y > -1.0 and car.global_position.z < -28.0, "up the crater from the hall to the pad (%s)" % car.global_position.round())
				var cr := _props("crane")[0] as TourProp
				cr.battle_blast(200.0, car)
				_next()
		6:
			if t_step > 2.0:
				check(bool(lv.get("crane_down")) and (_props("crane")[0] as TourProp).collision_layer == 0, "the loading crane's down")
				_goto("card", 1)
				_next()
		7:
			if t_step > 0.4:
				_goto("card", 2)
				_next()
		8:
			if t_step > 0.4:
				_goto("card", 3)
				_next()
		9:
			if t_step > 0.4:
				check(int(lv.get("cards")) == 3, "three access cards (%d)" % int(lv.get("cards")))
				var plate := _item("plate")
				check(plate != null and not plate.visible, "plate 2/8 hidden till the elevator's on")
				_place(Vector3(-25.5, 0, -64), Vector3.LEFT)
				_next()
		10:
			if t_step > 1.6:
				check(bool(lv.get("elevator_open")), "the cards at the reader: the silo elevator's on")
				check(bool(lv.get("lower_open")) and (get_nodes_in_group("ms_blast_door")[0] as CollisionObject3D).collision_layer == 0, "the lower silo's door is open")
				var plate := _item("plate")
				check(plate != null and plate.visible and _item("cache").visible, "plate 2/8 and the Power Missile cache shown")
				# Down the lower silo ramp from the west silo's door.
				_place(Vector3(ANNEX_X, TUN, 27.6), Vector3.BACK)
				_drive = {"accelerate": 1.0}
				_next()
		11:
			if t_step > 4.0:
				_drive = {}
				check(car.global_position.y < -12.0 and car.global_position.z > 48.0, "down into the lower silo (%s)" % car.global_position.round())
				_goto("plate")
				_next()
		12:
			if t_step > 0.4:
				check(bool(CTTour.record("missile_site").plate), "plate 2/8 found and saved")
				_goto("cache")
				_next()
		13:
			if t_step > 0.4:
				var r := car.battle as BattleRig
				check(int(r.ammo["missile"]) >= 6 and int(r.ammo["homing"]) >= 4, "the Power Missile cache: %d missiles, %d homing" % [int(r.ammo["missile"]), int(r.ammo["homing"])])
				check(get_nodes_in_group("ms_flood_hazard")[0].is_in_group("battle_lethal"), "the flooded channel's deadly")
				for p in _props("coolant"):
					(p as TourProp).battle_blast(100.0, car)
				_next()
		14:
			if t_step > 2.0:
				check(bool(lv.get("frozen")), "three cooling units down: the channel's frozen")
				var ice := get_nodes_in_group("ms_flood_ice")[0] as CollisionObject3D
				check(ice.collision_layer == 1 and not get_nodes_in_group("ms_flood_hazard")[0].is_in_group("battle_lethal"), "solid ice over it, not deadly any more")
				check((get_nodes_in_group("ms_vault_door")[0] as CollisionObject3D).collision_layer == 0, "the vault door's open")
				_place(Vector3(MAINT_X, TUN, 44.5), Vector3.BACK)
				_drive = {"accelerate": 1.0}
				_next()
		15:
			if t_step > 2.5:
				_drive = {}
				check(car.global_position.z > 56.0 and car.global_position.y > TUN - 0.8, "across the ice into the vault (%s)" % car.global_position.round())
				var cold := _item("cold")
				if cold:
					_place(cold.global_position, Vector3.FORWARD)
				_next()
		16:
			if t_step > 0.4:
				check(float(lv.get("cold_left")) > 40.0, "Cold Storage: the special meter's maxed (%.0f s)" % float(lv.get("cold_left")))
				(car.battle as BattleRig).special = 0.0
				_next()
		17:
			if t_step > 0.1:
				check((car.battle as BattleRig).special >= 100.0, "and it stays full")
				var gr := _props("grille")[0] as TourProp
				gr.battle_hit(20.0, car)
				_place(Vector3(-27.35, 0, -57.5), Vector3.BACK)
				_drive = {"accelerate": 1.0}
				_next()
		18:
			if t_step > 3.5:
				_drive = {}
				check(car.global_position.y > 3.0 and car.global_position.z > -43.5, "through the grille and up the duct to the overlook (%s)" % car.global_position.round())
				_goto("nuke")
				_next()
		19:
			if t_step > 0.4:
				check(bool(lv.get("nuke_armed")), "the Nuclear Option picked up")
				var enemies: Array = []
				for c in mgr.cars:
					if c != car and not (c.battle as BattleRig).wrecked:
						enemies.append(c)
				_target = enemies[0]
				_other = enemies[1]
				_unpark(_target)
				_unpark(_other)
				_place_car(_target, Vector3(-10, 0, -36), Vector3.FORWARD)
				# (On the special button: the meter's full from Cold Storage,
				# the nuke goes and the car's own special doesn't.)
				_maxv = float((car.battle as BattleRig).specials_used)
				_drive = {"battle_special": 1.0}
				_next()
		20:
			if t_step > 0.3:
				_drive = {}
			if t_step > 2.5:
				check(float((car.battle as BattleRig).specials_used) == _maxv, "the special button fired the nuke, not the car's own special")
				check((_target.battle as BattleRig).wrecked, "the Nuclear Option wrecks an opponent 16 m away")
				check(not (_other.battle as BattleRig).wrecked, "and not one out of its reach")
				check(not bool(lv.get("nuke_armed")) and bool(lv.get("nuke_used")), "one use")
				_free.erase(_other)
				_prop = _props("rack")[0] as TourProp
				_prop.battle_blast(100.0, car)
				_next()
		21:
			if t_step > 0.5:
				check(bool(lv.get("rack_down")), "the ammunition rack's down")
				var chip := _item("chip")
				check(chip != null and chip.visible, "the control chip shown under the loading crane")
				_place(chip.global_position, Vector3.FORWARD)
				_next()
		22:
			if t_step > 0.4:
				check(bool(lv.get("chip_found")), "the B16's control chip found")
				# Slippery Situation: one you've just hit, into the west silo.
				_other = null
				for c in mgr.cars:
					if c != car and not (c.battle as BattleRig).wrecked:
						_other = c
						break
				_unpark(_other)
				var r := _other.battle as BattleRig
				r.last_hit_by = car
				r.last_hit_time = Time.get_ticks_msec() / 1000.0
				_place_car(_other, Vector3(WS.x + 5.5, -3.5, WS.y), Vector3.FORWARD)
				_next()
		23:
			if t_step > 2.0:
				check((_other.battle as BattleRig).wrecked, "an opponent you hit goes into the silo: wrecked")
				check(CTTour.has_achievement("slippery_situation"), "achievement: Slippery Situation")
				var lock := _props("lock")[0] as TourProp
				lock.battle_hit(20.0, car)
				_next()
		24:
			if t_step > 1.5:
				check(bool(lv.get("depot_w")) and _nav_on("d_w") and _nav_on("d_in"), "the depot's lock shot: the west door's open (and on the routes)")
				_prop = null
				for p in _props("depot_door"):
					if str(p.get_meta("side")) == "s":
						_prop = p
				_prop.battle_blast(40.0, car)
				_next()
		25:
			if t_step > 0.4:
				_prop.battle_blast(40.0, car)
				_next()
		26:
			if t_step > 0.4:
				check(not bool(lv.get("depot_s")), "two hits: the south door holds")
				_prop.battle_blast(40.0, car)
				_next()
		27:
			if t_step > 1.5:
				check(bool(lv.get("depot_s")) and _prop.collision_layer == 0, "the third: the depot's south door's open")
				_prop = _nearest("barrel", Vector3(90.6, 0, -38.9))
				_prop.battle_blast(40.0, car)
				_next()
		28:
			if t_step > 1.2:
				var left := 0
				for p in _props("barrel"):
					if not (p as TourProp).dead and (p as TourProp).global_position.distance_to(Vector3(90.6, 0, -38.5)) < 3.0:
						left += 1
				check(left == 0, "a fuel barrel goes: the cluster goes with it (%d left)" % left)
				_prop = _nearest("pipe", Vector3(94.7, 0, -38))
				_prop.battle_blast(100.0, car)
				_next()
		29:
			if t_step > 0.4:
				check(get_nodes_in_group("ms_slick").size() > 0, "a burst pipe leaves a slick")
				_prop = _nearest("fence", Vector3(72, 0, -52))
				_place(_prop.global_position + Vector3(-12, 0, 0), Vector3.RIGHT)
				_drive = {"accelerate": 1.0}
				_next()
		30:
			if t_step > 2.5:
				_drive = {}
				check(_prop == null or not is_instance_valid(_prop) or _prop.dead, "a fence panel driven through")
				_place(Vector3(-6, 0, -18), Vector3.FORWARD)
				_maxv = 0.0
				_next()
		31:
			_maxv = maxf(_maxv, car.velocity.x)
			if t_step > 5.5:
				check(_maxv > 1.0, "a steam vent shoves the car sideways (%.1f m/s)" % _maxv)
				var rows: Array = lv.call("checklist")
				for r in rows:
					print("    checklist: %s  %s" % [r[0], "yes" if r[1] else "no"])
				check(rows.size() == 4 and bool(rows[0][1]) and bool(rows[1][1]) and bool(rows[2][1]) and bool(rows[3][1]), "the checklist: all four done")
				var won: Array = lv.call("on_won")
				check(not str(won).contains("BENJI") and CTTour.has_driver("benji"), "the win quietly records Benji Owens, no promise (Nov 30): %s" % str(won))
				print("MISSILE SITE TOUR TEST: %s" % ("ok" if fails == 0 else "%d failed" % fails))
				return true
	return false


func _next() -> void:
	step += 1
	t_step = 0.0
