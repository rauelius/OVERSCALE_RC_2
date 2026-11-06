extends SceneTree
## Specials v2: checks the shared rules and all twelve specials with
## numbers. Four cars parked side by side on the rooftop (bots off), then
## each special fired by one car at the others:
##   meter rate, EMP crawl + no shooting, stun immunity, freeze, spikes
##   (a moving car too), invincibility (no damage, no stun), instant wreck
##   through it, Aim-Bot homing + damage, Noah's giant (size, collision,
##   jump, landing wave, back), the bee's lasers, the gold turret, the
##   green tornado, the heart (follow, warn, instant wreck), Wilson's pull,
##   the ghost zone (half health once, a life on 1), and a bot running
##   clear of the heart's warning.
## Run: godot --headless --path . -s tools/tests/special_rules_test.gd
## Prints PASS/FAIL per check and a total; exits 1 on any failure.

var main: Node
var mgr: Node
var fails := 0
var checks := 0


func _initialize() -> void:
	BattleManager.autopilot = true
	main = load("res://scenes/battle/rooftop.tscn").instantiate()
	root.add_child(main)
	_run()


func _ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
	print("  %s  %s" % ["PASS" if cond else "FAIL", what])


func _wait(s: float) -> void:
	await create_timer(s, true, true).timeout


## The status looks (sparks, ice, spikes, glow, ring) still on a car.
func _fx_count(car: Node) -> int:
	var n := 0
	for ch in car.get_children():
		if str(ch.name).begins_with("StatusFX") and not ch.is_queued_for_deletion():
			n += 1
	return n


## Put `who` `dist` m to the side of `of` (the row's side), stopped.
func _put(who: RCCar, of: RCCar, dist: float) -> void:
	var fwd := -of.global_basis.z
	fwd.y = 0.0
	var side := fwd.normalized().cross(Vector3.UP)
	who.warp_to(Transform3D(who.global_basis, of.global_position + side * dist + Vector3.UP * 0.3))
	who.velocity = Vector3.ZERO
	who.speed = 0.0


func _find(n: Node, cls: String) -> Node:
	for ch in n.find_children("*", "", true, false):
		if _cls(ch) == cls and not ch.is_queued_for_deletion():
			return ch
	return null


func _cls(n: Node) -> String:
	if n is BattleSpecials.HoneyBee: return "HoneyBee"
	if n is BattleSpecials.BlackHeart: return "BlackHeart"
	if n is BattleSpecials.GhostHopper: return "GhostHopper"
	if n is BattleSpecials.OldManSpeech: return "OldManSpeech"
	if n is BattleSpecials.Turret: return "Turret"
	if n is BattleSpecials.Tornado: return "Tornado"
	if n is BattleShot: return "BattleShot"
	if n is BattleSpecials.PuppetStrings: return "PuppetStrings"
	if n is BattleSpecials.CrespoOrbs: return "CrespoOrbs"
	return ""


func _count(n: Node, cls: String) -> int:
	var k := 0
	for ch in n.find_children("*", "", true, false):
		if _cls(ch) == cls and not ch.is_queued_for_deletion():
			k += 1
	return k


func _cars() -> Array:
	return mgr.get("cars")


## Park everyone in a row 6 m apart, facing the same way, bots off, fresh.
func _park(cars: Array) -> void:
	var c0 := cars[0] as RCCar
	var base: Transform3D = c0.respawn_point()
	var fwd := -base.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var side := fwd.cross(Vector3.UP)
	for i in cars.size():
		var c := cars[i] as RCCar
		var ai := c.get_node_or_null("BattleAI")
		if ai:
			ai.set_physics_process(false)
		c.bot_input = {}
		var r: BattleRig = c.battle
		r.revive(Transform3D(Basis.looking_at(fwd, Vector3.UP), base.origin + side * (i * 6.0) + Vector3.UP * 0.3))
		r.guard_t = 0.0
		r.lives = 9
		r.stun_immune_left = 0.0
	await _wait(0.6)


func _run() -> void:
	while mgr == null or (mgr.get("cars") as Array).is_empty():
		await process_frame
		mgr = main.get_node_or_null("BattleManager")
	var cars := _cars()
	while (cars[0].battle as BattleRig).invulnerable:
		await _wait(0.2)
	await _park(cars)
	var a := cars[0] as RCCar
	var b := cars[1] as RCCar
	var c := cars[2] as RCCar
	var ra: BattleRig = a.battle
	var rb: BattleRig = b.battle
	var rc: BattleRig = c.battle

	print("meter")
	a.driver_id = "chase"
	ra.special = 0.0
	await _wait(5.0)
	_ok(absf(ra.special - 25.0) < 1.5, "Chase's fills in 20 s (5 s -> %.1f)" % ra.special)
	a.driver_id = "olivia"
	ra.special = 0.0
	await _wait(5.0)
	_ok(absf(ra.special - 500.0 / 42.0) < 1.5, "Olivia's in 42 s (5 s -> %.1f)" % ra.special)
	var times := {}
	for k in ["noah", "tyrone", "chase", "olivia", "casandra", "anthony", "amelia", "vincenzo", "snakes", "tabitha", "wilson", "samantha"]:
		times[BattleSpecials.CHARGE_TIME[k]] = true
	_ok(times.size() == 12, "the first twelve's charge times all different")
	_ok(BattleSpecials.special_id("mr_e") == "mr_e" and BattleSpecials.special_id("thenny") == "thenny" and BattleSpecials.special_id("nobody") == "noah", "the newer drivers fire their own special")

	print("Olivia SYSTEMS DOWN (EMP)")
	a.driver_id = "olivia"
	BattleSpecials.fire(ra)
	await _wait(0.1)
	_ok(rb.stun_kind == "emp" and rc.stun_kind == "emp", "enemies within 22 m EMP'd")
	_ok(ra.stun_kind == "", "Olivia herself isn't")
	b.bot_input = {"accelerate": 1.0, "boost": 1.0, "battle_gun": 1.0}
	b.boost = 100.0
	var ammo_before := 2
	rb.ammo["missile"] = ammo_before
	rb.special = 100.0
	await _wait(2.0)
	_ok(absf(b.speed) <= BattleRig.EMP_CRAWL + 0.5, "crawls (speed %.1f, crawl %.0f)" % [b.speed, BattleRig.EMP_CRAWL])
	_ok(not b.is_boosting and rb.heat == 0.0, "no boost, no gun")
	rb.fire_weapon()
	rb.use_special()
	_ok(int(rb.ammo["missile"]) == ammo_before and rb.special == 100.0, "no weapons, no special")
	b.bot_input = {}
	await _wait(7.2)
	_ok(rb.stun_kind == "", "over after 9 s")
	_ok(_fx_count(b) == 0, "and the EMP look's gone")
	_ok(not rb.stun("freeze", 5.0, a), "can't be stunned again straight away")
	await _wait(3.1)
	_ok(rb.stun("freeze", 0.2, a), "can be after 3 s")
	await _wait(0.4)

	await _park(cars)
	print("Casandra SLAP DOWN (freeze)")
	a.driver_id = "casandra"
	BattleSpecials.fire(ra)
	await _wait(1.2)
	_ok(rb.stun_kind == "freeze" and rc.stun_kind == "freeze", "enemies within 16 m frozen")
	b.bot_input = {"accelerate": 1.0, "battle_gun": 1.0}
	var p0 := b.global_position
	await _wait(1.5)
	_ok(b.global_position.distance_to(p0) < 0.6 and rb.heat == 0.0, "can't drive or shoot (moved %.2f m)" % b.global_position.distance_to(p0))
	b.bot_input = {}
	await _wait(6.6)   # (the hand lands about 1 s after she fires)
	_ok(rb.stun_kind == "", "over after 8 s")

	await _park(cars)
	print("Anthony DOWNTIME (spikes)")
	a.driver_id = "anthony"
	var hb := rb.health
	c.bot_input = {"accelerate": 1.0}
	BattleSpecials.fire(ra)
	await _wait(2.6)
	c.bot_input = {}
	_ok(rb.stun_kind == "pin", "the car next to him pinned")
	_ok(rc.stun_kind != "pin", "the one driving off gets away (the mark stops following before it lands)")
	_ok(absf((hb - rb.health) - 20.0 * rb.armor) < 0.5, "20 damage (x armor %.2f): took %.1f" % [rb.armor, hb - rb.health])
	b.bot_input = {"accelerate": 1.0, "battle_gun": 1.0}
	p0 = b.global_position
	await _wait(1.0)
	_ok(b.global_position.distance_to(p0) < 0.6, "can't drive (moved %.2f m)" % b.global_position.distance_to(p0))
	_ok(rb.heat > 0.0, "the gun still works while pinned")
	b.bot_input = {}

	await _park(cars)
	print("Tyrone HAMMER THYME (invincible)")
	b.driver_id = "tyrone"
	rb.health = 30.0
	BattleSpecials.fire(rb)
	await _wait(0.1)
	_ok(rb.health == 30.0, "no health from it (30 -> %.0f)" % rb.health)
	_ok(_fx_count(b) == 1, "one gold glow on him")
	_ok(not rb.take_damage(50.0, a, Vector3.UP * 20.0, "missile"), "no damage")
	_ok(not rb.stun("emp", 5.0, a), "no stun")
	await _wait(5.2)
	_ok(rb.take_damage(5.0, a, Vector3.ZERO, "gun"), "hurt again after 5 s")
	rb.make_invincible(5.0)
	var lives := rb.lives
	_ok(rb.instant_wreck(a, "heart") and rb.wrecked and rb.lives == lives - 1, "instant wreck goes through invincibility (a life gone)")

	await _park(cars)
	print("Chase AIM-BOT (homing)")
	a.driver_id = "chase"
	BattleSpecials.fire(ra)
	var s := BattleShot.fire(a, "missile", a.global_position + Vector3.UP, -a.global_basis.z.rotated(Vector3.UP, -0.6), 70.0)
	_ok(s.turn_rate > 0.0, "a straight missile homes (turn %.1f)" % s.turn_rate)
	_ok(absf(s.damage - 18.0 * 1.2) < 0.01, "+20%% damage (%.1f)" % s.damage)
	var g := BattleShot.fire(a, "gun", a.global_position + Vector3.UP, -a.global_basis.z, 140.0)
	_ok(g.turn_rate > 0.0, "so do gun rounds")
	await _wait(10.2)
	var s2 := BattleShot.fire(a, "missile", a.global_position + Vector3.UP, -a.global_basis.z, 70.0)
	_ok(s2.turn_rate == 0.0 and s2.damage == 18.0, "back to normal after 10 s")
	_ok(_fx_count(a) == 0, "and the red ring's gone")

	await _park(cars)
	print("Noah NOT TODAY (giant)")
	a.driver_id = "noah"
	ra.health = 40.0
	BattleSpecials.fire(ra)
	await _wait(1.0)
	var cap := (a.get_node("Collision") as CollisionShape3D).shape as CapsuleShape3D
	_ok(ra.size_scale == 2.0 and absf(cap.radius - 0.8) < 0.01, "double size (scale %.2f, capsule radius %.2f)" % [ra.size_scale, cap.radius])
	_ok(ra.health == 40.0 and absf(a.jump_velocity - 7.5 * 1.6) < 0.01, "no health from it (40 -> %.0f), jump x1.6 (%.1f)" % [ra.health, a.jump_velocity])
	_ok(a.is_on_floor(), "standing on the ground at double size")
	var other := (b.get_node("Collision") as CollisionShape3D).shape as CapsuleShape3D
	_ok(absf(other.radius - 0.4) < 0.01, "the other cars' capsules unchanged")
	hb = rb.health
	b.global_position = a.global_position + Vector3(4, 0, 0)
	a.bot_input = {"jump": 1.0}
	await _wait(0.15)
	a.bot_input = {}
	await _wait(1.6)
	_ok(rb.health < hb, "a landing shockwave hurts a car next to him (%.1f)" % (hb - rb.health))
	await _wait(5.5)
	_ok(ra.size_scale == 1.0 and absf(cap.radius - 0.4) < 0.01 and absf(a.jump_velocity - 7.5) < 0.01, "back to normal after 7 s")

	await _park(cars)
	print("Amelia HONEY BEE")
	a.driver_id = "amelia"
	_put(c, a, 30.0)
	var hc := rc.health
	hb = rb.health
	BattleSpecials.fire(ra)
	await _wait(2.1)
	var took := hb - rb.health
	_ok(took > 3.5 * 4.0 * rb.armor and took < 6.5 * 4.0 * rb.armor, "lasers the car 6 m away: %.1f in 2 s (4 x armor a shot, every 0.4 s)" % took)
	_ok(rc.health == hc, "not the one 30 m away")
	await _wait(6.4)
	_ok(_count(main, "HoneyBee") == 0, "gone after 8 s")

	await _park(cars)
	print("Vincenzo FUNDED CHAOS")
	a.driver_id = "vincenzo"
	BattleSpecials.fire(ra)
	await _wait(0.2)
	var tur := _find(main, "Turret")
	var gold := false
	if tur:
		for m in tur.find_children("*", "MeshInstance3D", true, false):
			gold = gold or (m as MeshInstance3D).material_overlay != null
	_ok(tur != null and gold, "the turret, with its gold look")

	print("Snakes FRIDGE IS OPEN")
	a.driver_id = "snakes"
	BattleSpecials.fire(ra)
	await _wait(0.1)
	var tor := _find(main, "Tornado")
	_ok(tor != null and (tor.get("color") as Color).g > 0.8 and str(tor.get("source")) == "fridge", "the tornado, green")

	await _park(cars)
	print("Tabitha BLACK HEART")
	a.driver_id = "tabitha"
	_put(c, a, 40.0)
	BattleSpecials.fire(ra)
	await _wait(0.2)
	var heart := _find(main, "BlackHeart")
	heart.set("target", b)
	await _wait(3.0)
	_ok(heart.global_position.distance_to(b.global_position + Vector3.UP * 2.5) < 3.0, "follows its target")
	_ok(float(heart.call("danger_radius")) == 0.0, "no danger zone while it follows")
	await _wait(2.0)
	_ok(float(heart.call("danger_radius")) == 12.0, "stops and warns at 5 s")
	rb.make_invincible(10.0)
	lives = rb.lives
	var clives := rc.lives
	await _wait(1.7)
	_ok(rb.wrecked and rb.lives == lives - 1, "goes off: the car under it is wrecked, invincible or not")
	_ok(not rc.wrecked and rc.lives == clives, "the one 40 m away isn't")
	_ok(not ra.wrecked, "nor Tabitha")

	await _park(cars)
	print("Wilson OLD MAN SPEECH")
	a.driver_id = "wilson"
	_put(b, a, 12.0)
	_put(c, a, 30.0)
	hb = rb.health
	hc = rc.health
	var d0 := b.global_position.distance_to(a.global_position)
	BattleSpecials.fire(ra)
	await _wait(2.0)
	var d1 := b.global_position.distance_to(a.global_position)
	_ok(d1 < d0 - 3.0, "pulls a car 12 m away in (%.1f -> %.1f m)" % [d0, d1])
	took = hb - rb.health
	_ok(took > 10.5 * rb.armor and took < 15.5 * rb.armor, "6 a second (x armor): %.1f in 2 s (1.5 every 0.25 s)" % took)
	_ok(rc.health == hc, "not the one 30 m away")
	await _wait(4.2)
	_ok(_count(main, "OldManSpeech") == 0, "over after 6 s")

	await _park(cars)
	print("Samantha HOPPER DRONE")
	a.driver_id = "samantha"
	rb.health = 80.0
	rc.health = 1.0
	_put(cars[3], a, 30.0)
	var rd: BattleRig = (cars[3] as RCCar).battle
	var hd := rd.health
	BattleSpecials.fire(ra)
	await _wait(1.0)
	_ok(absf(rb.health - 40.0) < 0.01, "a car in it loses exactly half (80 -> %.2f, armor %.2f)" % [rb.health, rb.armor])
	_ok(rc.wrecked, "a car on 1 health loses a life")
	_ok(rd.health == hd, "a car outside it is fine")
	await _wait(1.5)
	_ok(absf(rb.health - 40.0) < 0.01, "only once per use (%.2f)" % rb.health)

	await _park(cars)
	print("bots run from the heart's warning")
	a.driver_id = "tabitha"
	var ai := b.get_node_or_null("BattleAI")
	ai.set_physics_process(true)
	BattleSpecials.fire(ra)
	await _wait(0.1)
	heart = _find(main, "BlackHeart")
	heart.set("target", b)
	heart.global_position = b.global_position + Vector3.UP * 2.5
	heart.set("_age", 4.99)
	await _wait(1.35)
	var at: Vector3 = heart.call("danger_at")
	var flat := Vector2(b.global_position.x - at.x, b.global_position.z - at.z).length()
	_ok(flat > 12.0, "the bot runs clear of the warning (%.1f m from the middle at 1.35 s, reach 12)" % flat)
	await _wait(0.4)
	_ok(not rb.wrecked, "and isn't wrecked when it goes off")
	ai.set_physics_process(false)

	# (Nov 5) The newer drivers' own.
	await _park(cars)
	print("St. Germain RESONANCE")
	a.driver_id = "saint_germain"
	BattleSpecials.fire(ra)
	await _wait(0.2)
	var h0 := ra.health
	BattleFX.hurt(a, 15.0, b)
	_ok(ra.homing_left > 7.0 and ra.invincible_left > 7.0 and ra.health == h0, "8 s of homing shots and no damage (%.1f, %.1f)" % [ra.homing_left, ra.invincible_left])

	await _park(cars)
	print("Vice Dean JAM SESSION")
	a.driver_id = "vice_dean"
	var fw := -a.global_basis.z
	fw.y = 0.0
	b.warp_to(Transform3D(b.global_basis, a.global_position + fw.normalized() * 14.0 + Vector3.UP * 0.3))
	b.velocity = Vector3.ZERO
	await _wait(0.4)
	var hv := rb.health
	BattleSpecials.fire(ra)
	await _wait(1.3)
	_ok(rb.health < hv - 10.0 and is_equal_approx(rb.slow_by, 0.1) and rb.slow_left > 4.0, "the car ahead: hurt (%.1f -> %.1f) and 10%% slower for 6 s (%.2f)" % [hv, rb.health, rb.slow_left])
	_ok(rc.slow_left <= 0.0, "a car 12 m to the side: missed")

	await _park(cars)
	print("Winona DON'T BE LATTE")
	a.driver_id = "winona"
	_put(cars[3], a, 32.0)
	var rd2: BattleRig = (cars[3] as RCCar).battle
	BattleSpecials.fire(ra)
	await _wait(1.1)
	_ok(is_equal_approx(rb.slow_by, 0.7) and is_equal_approx(rc.slow_by, 0.7) and rb.slow_left > 3.0, "cars in 26 m: 70%% slower for 5 s (%.2f)" % rb.slow_left)
	_ok(rd2.slow_left <= 0.0, "a car 32 m off: fine")
	b.speed = 40.0
	await _wait(0.6)
	_ok(absf(b.speed) <= b.max_speed * 0.3 + 1.0, "a slowed car can't go over 30%% of its top speed (%.1f of %.1f)" % [absf(b.speed), b.max_speed])

	await _park(cars)
	print("Mr. E NEED NOT APPLY")
	a.driver_id = "mr_e"
	var shots0 := _count(main, "BattleShot")
	var he := ra.health
	BattleSpecials.fire(ra)
	var out := _count(main, "BattleShot") - shots0
	_ok(out == BattleSpecials.MR_E_MISSILES, "12 missiles out all round him (%d)" % out)
	await _wait(0.4)
	_ok(ra.health == he and rb.health < 100.0, "they hit the car beside him, not him (%.1f, %.1f)" % [ra.health, rb.health])

	await _park(cars)
	print("Grey GREY STILL PLAYS")
	a.driver_id = "grey"
	_put(cars[3], a, 36.0)
	var rd3: BattleRig = (cars[3] as RCCar).battle
	rb.give_ammo("missile", 3)
	rb.give_ammo("homing", 2)
	rb.give_ammo("mine", 1)
	b._set_boost(80.0)
	rd3.give_ammo("missile", 2)
	BattleSpecials.fire(ra)
	await _wait(1.2)
	_ok(int(rb.ammo.missile) == 0 and int(rb.ammo.homing) == 0 and int(rb.ammo.mine) == 1 and b.boost < 5.0 and rb.overheated, "a car in 30 m: no boost, missiles or rockets (mines kept), gun overheated")
	_ok(int(rd3.ammo.missile) == 2, "a car 36 m off keeps its missiles")

	await _park(cars)
	print("T-Henny RIZZ-QUIZ")
	a.driver_id = "thenny"
	_put(cars[3], a, 30.0)
	var rd4: BattleRig = (cars[3] as RCCar).battle
	BattleSpecials.fire(ra)
	await _wait(1.2)
	_ok(rb.confused_left > 4.0 and b.steer_reversed and rc.confused_left > 4.0, "cars in 24 m: steering reversed for 6 s (%.2f)" % rb.confused_left)
	_ok(rd4.confused_left <= 0.0 and not (cars[3] as RCCar).steer_reversed, "a car 30 m off: fine")
	b._bot_now = {"steer_left": 1.0}
	var flipped := b._axis("steer_right", "steer_left")
	b.steer_reversed = false
	var plain := b._axis("steer_right", "steer_left")
	b.steer_reversed = true
	_ok(flipped == -plain and plain != 0.0, "left steers right while it lasts (%.1f vs %.1f)" % [flipped, plain])
	await _wait(5.2)
	_ok(not b.steer_reversed, "and back to normal after 6 s")

	await _park(cars)
	print("Eliza COFFEE-TIME")
	a.driver_id = "eliza"
	_put(cars[3], a, 20.0)
	var rd5: BattleRig = (cars[3] as RCCar).battle
	var hd5 := rd5.health
	BattleSpecials.fire(ra)
	await _wait(1.0)
	_ok(rb.health <= 100.0 - 50.0 * 0.75 and rc.health < 100.0, "cars in 16 m: boiling coffee, big damage (%.1f, %.1f)" % [rb.health, rc.health])
	_ok(rd5.health == hd5, "a car 20 m off: dry")

	await _park(cars)
	print("Shen PUPPET MASTER")
	a.driver_id = "shen"
	BattleSpecials.fire(ra)
	await _wait(0.1)
	_ok(_count(main, "PuppetStrings") == 1, "the strings are out")
	await _wait(2.5)
	var fw2 := -a.global_basis.z
	fw2.y = 0.0
	var behind := (b.global_position - a.global_position).dot(fw2.normalized())
	_ok(behind < -2.0 and rb.health < 100.0, "a car on a string is dragged behind him (%.1f m) and hurt (%.1f)" % [behind, rb.health])
	await _wait(3.0)
	_ok(_count(main, "PuppetStrings") == 0, "over after 5 s")

	await _park(cars)
	print("Lucius & Jozi CRESPOVILLE BLESSING")
	a.driver_id = "lucius_jozi"
	BattleSpecials.fire(ra)
	await _wait(0.2)
	var orbs := _find(main, "CrespoOrbs")
	_ok(orbs != null and orbs.get("_orbs").size() == 3, "three Crespos circle the car")
	var hb6 := rb.health
	var orb0: Node3D = orbs.get("_orbs")[0]
	b.warp_to(Transform3D(b.global_basis, Vector3(orb0.global_position.x, a.global_position.y + 0.3, orb0.global_position.z)))
	await _wait(0.3)
	_ok((orbs.get("_stuck") as Dictionary).size() >= 1, "a car that touches one gets it stuck on")
	await _wait(1.6)
	_ok(rb.health < hb6 - 15.0, "and it blows up (%.1f -> %.1f)" % [hb6, rb.health])
	await _wait(8.5)
	_ok(_count(main, "CrespoOrbs") == 0, "the rest go after 10 s")

	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
