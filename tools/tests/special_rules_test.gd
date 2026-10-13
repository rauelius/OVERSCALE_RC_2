extends SceneTree
## Specials v2, Job 1: checks the shared rules and the six new specials
## with numbers. Four cars parked side by side on the rooftop (bots off),
## then each special fired by one car at the others:
##   meter rate, EMP crawl + no shooting, stun immunity, freeze, spikes,
##   invincibility (no damage, no stun), instant wreck through it,
##   Aim-Bot homing + damage, Noah's giant (size, collision, jump, back).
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
	ra.special = 0.0
	await _wait(5.0)
	_ok(absf(ra.special - 15.0) < 1.5, "fills about 3 a second (5 s -> %.1f; full in %.0f s)" % [ra.special, 100.0 / BattleRig.SPECIAL_RATE])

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
	BattleSpecials.fire(ra)
	await _wait(2.6)
	_ok(rb.stun_kind == "pin", "the car next to him pinned")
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
	_ok(rb.health == 100.0, "full health")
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
	_ok(ra.health == 100.0 and absf(a.jump_velocity - 7.5 * 1.6) < 0.01, "full health, jump x1.6 (%.1f)" % a.jump_velocity)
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

	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
