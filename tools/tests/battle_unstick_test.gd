extends SceneTree
## (Nov 27, Rauel: Wilson stuck inside a background car; "if an enemy is at a
## static location for more than 7 seconds it has to be respawned.") On the
## Rooftop, an enemy car is held in one spot (its own physics off): after 7 s
## it's put back in somewhere else, with the same health and lives. A car
## that keeps moving is never touched.
##   godot --headless --fixed-fps 60 --path . -s res://tools/tests/battle_unstick_test.gd -- --no-dev
var main: Node
var mgr: Node
var f := 0
var go := -1
var held: RCCar
var at := Vector3.ZERO
var hp := 0.0
var lives := 0
var fails := 0


func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	BattleManager.autopilot = true
	main = load("res://scenes/battle/rooftop.tscn").instantiate()
	root.add_child(main)


func _physics_process(_d: float) -> bool:
	f += 1
	if mgr == null:
		mgr = main.get_node_or_null("BattleManager")
		return false
	var cars: Array = mgr.get("cars")
	if cars.is_empty():
		return false
	if go < 0:
		if (cars[0] as RCCar).controls_enabled:
			go = f
		return false
	var k := f - go
	if k == 60:
		held = cars[1] as RCCar
		held.set_physics_process(false)   # (stuck: it can't move)
		at = held.global_position
		hp = (held.battle as BattleRig).health
		lives = (held.battle as BattleRig).lives
	if k == 60 + 60 * 6:
		check(held.global_position.distance_to(at) < 0.5, "6 s held in one spot: still there")
	if k == 60 + 60 * 8:
		check(held.global_position.distance_to(at) > 5.0, "8 s: put back in elsewhere (%s -> %s)" % [at.round(), held.global_position.round()])
		var r := held.battle as BattleRig
		check(r.lives == lives and not r.wrecked, "no life lost (%d lives)" % r.lives)
		print("BATTLE UNSTICK TEST: %s" % ("PASS" if fails == 0 else "FAIL"))
		quit(fails)
		return true
	return false
