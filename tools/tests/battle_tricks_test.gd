extends SceneTree
## godot --headless --path . --fixed-fps 60 -s res://tools/tests/battle_tricks_test.gd
## Rauel's BattlesVille list of Nov 20:
##   the rev-up: gas at "3" held = a charged launch (a small burst, no
##     boost), shaking REV_SHAKE x racing's; gas at "2" = nothing
##   the camera ~15% closer; the HUD's racing gauges and digits; the radar
##   Y in the air: a trick, no special; each finished trick +1 missile,
##     +1 homing rocket, +12.5 boost, +10 special; Y on the ground: special
##   the boss song only once the boss is in (tour_test checks that)
## Tour level 1 (the rooftop). Prints BATTLE TRICKS: <n> failed.

var main: Node
var mgr: BattleManager
var car: RCCar
var rig: BattleRig
var fails := 0


func _initialize() -> void:
	CTTour.reset("user://ct_tour_tricks_test.json")
	CTTour.begin(0)
	main = load(CTTour.scene_of(0)).instantiate()
	root.add_child(main)
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	for i in 300:
		await physics_frame
		mgr = main.get_node_or_null("BattleManager") as BattleManager
		if mgr and mgr.player:
			break
	car = mgr.player
	rig = car.battle as BattleRig
	# The rev-up: gas down while "3" is up, held to FIGHT.
	var ip := car.input_prefix + "accelerate"
	for i in 1200:
		if mgr._countdown <= 2.8 and mgr._countdown < 900.0:
			break
		await physics_frame
	Input.action_press(ip)
	await _frames(20)
	_ok(car.launch_charge > 0.1, "gas at \"3\" and held: the car revs (%.2f)" % car.launch_charge)
	var shake := 0.0
	var tilt := 0.0
	for i in 40:
		await physics_frame
		if car.launch_fx:
			shake = maxf(shake, absf(car.launch_fx.cam_shake))
			tilt = maxf(tilt, absf(car.launch_fx.cam_tilt))
	_ok(car.launch_fx and shake > 0.03 and shake <= 0.041, "...the camera shakes 4 cm (%.3f m; racing's tops out at 0.005)" % shake)
	_ok(rad_to_deg(tilt) > 1.0 and rad_to_deg(tilt) <= 2.01, "...and tilts left and right up to 2 degrees (%.2f)" % rad_to_deg(tilt))
	var b0 := car.boost
	for i in 600:
		if mgr.running:
			break
		await physics_frame
	await _frames(2)
	var kind := ""
	for l in mgr.launches:
		if l[0] == car:
			kind = str(l[1])
	_ok(kind == "charged" and car.speed > car.max_speed * 0.3, "held to FIGHT: a charged launch, a small burst (%s, %.1f m/s)" % [kind, car.speed])
	_ok(absf(car.boost - b0) < 0.5, "...no boost from it (%.0f -> %.0f)" % [b0, car.boost])
	Input.action_release(ip)
	# The camera.
	_ok(is_equal_approx(float(mgr.camera.get("distance")), BattleManager.CAM_DISTANCE), "the camera sits %.2f m back (was 7, then 5.95)" % float(mgr.camera.get("distance")))
	# The HUD.
	var hud := mgr.hud
	_ok(hud._health_g != null and hud._turbo_g != null and hud._special_g != null and hud._target_g != null, "health, boost, special and target use the racing gauge")
	hud.set_left(8)
	await _frames(2)
	_ok(hud._left_box.get_child_count() == 2, "\"8 OPPONENTS LEFT\": the racing digit + the words (%d parts)" % hud._left_box.get_child_count())
	hud.set_left_text("12 CARS LEFT")
	await _frames(2)
	_ok(hud._left_box.get_child_count() == 2 and hud._left_box.get_child(0).get_child_count() == 2, "\"12 CARS LEFT\": two digits + the words")
	_ok(_no_overlap(hud), "the HUD's pieces don't cover each other")
	# Tricks: up in the air (a big hop), Y.
	car.bot = true
	for c in mgr.cars:
		if c != car:
			c.process_mode = Node.PROCESS_MODE_DISABLED
	await _frames(10)
	rig.special = 0.0
	var m0 := int(rig.ammo["missile"])
	var h0 := int(rig.ammo["homing"])
	car._set_boost(20.0)
	car.velocity = Vector3.ZERO
	car.bot_input = {"jump": 1.0}
	for i in 20:
		await physics_frame
		if not car.is_on_floor():
			break
	car.bot_input = {}
	await _frames(2)
	car.velocity.y = 16.0
	car.bot_input = {"battle_special": 1.0, "stunt_lock": 1.0}
	await physics_frame
	car.bot_input = {}
	await physics_frame
	_ok(car.air_trick != "" and rig.special < 1.0, "Y in the air: a trick, not the special (%s)" % car.air_trick)
	for i in 120:
		await physics_frame
		if rig.tricks_done > 0:
			break
	await _frames(2)
	_ok(rig.tricks_done == 1, "the trick finishes (%d)" % rig.tricks_done)
	_ok(int(rig.ammo["missile"]) == m0 + 1 and int(rig.ammo["homing"]) == h0 + 1, "+1 missile, +1 homing rocket (%d, %d)" % [int(rig.ammo["missile"]) - m0, int(rig.ammo["homing"]) - h0])
	_ok(absf(car.boost - 32.5) < 1.0, "+12.5 boost (%.1f)" % car.boost)
	_ok(rig.special >= 10.0 and rig.special < 14.0, "+10 special (%.1f, with its slow refill)" % rig.special)
	for i in 180:
		await physics_frame
		if car.is_on_floor():
			break
	await _frames(10)
	# Y on the ground: the special as ever.
	rig.special = 100.0
	car.bot_input = {"battle_special": 1.0, "stunt_lock": 1.0}
	await physics_frame
	car.bot_input = {}
	await _frames(3)
	_ok(rig.special < 100.0 and car.air_trick == "", "Y on the ground: the special (%.0f left)" % rig.special)
	print("BATTLE TRICKS: %d failed" % fails)
	quit(1 if fails > 0 else 0)


## The HUD's main pieces (screen rectangles) don't cover each other.
func _no_overlap(hud: BattleHUD) -> bool:
	var pieces := {"target": hud._target_g, "health": hud._health_g, "boost": hud._turbo_g, "special": hud._special_g,
		"weapons": hud._weapon, "weapon icon": hud._weapon_icon, "radar": hud._radar, "left": hud._left_box, "hint": hud._hint, "face": hud.face}
	var rects := {}
	for k in pieces:
		var c := pieces[k] as Control
		if c and c.is_visible_in_tree():
			rects[k] = c.get_global_rect()
	var ok := true
	var keys := rects.keys()
	for i in keys.size():
		for j in range(i + 1, keys.size()):
			var a: Rect2 = rects[keys[i]]
			var b: Rect2 = rects[keys[j]]
			if a.intersects(b) and a.intersection(b).get_area() > 40.0:
				# (The hint is text centred in a wide box: only its words count.)
				if "hint" in [keys[i], keys[j]]:
					var other: Rect2 = b if keys[i] == "hint" else a
					var words := (hud._hint as Label).get_theme_font("font").get_string_size(hud._hint.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
					var hr: Rect2 = rects["hint"]
					var real := Rect2(hr.position.x + (hr.size.x - words) * 0.5, hr.position.y, words, hr.size.y)
					if not real.intersects(other):
						continue
				print("  overlap: %s %s and %s %s" % [keys[i], a, keys[j], b])
				ok = false
	return ok
