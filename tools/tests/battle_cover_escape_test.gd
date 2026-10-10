extends SceneTree
## Reproduce the heavy bot trapped on rooftop cover during a long match.
var main: Node
var car: RCCar
var frame := 0
var escaped := false
var fell := false

func _initialize() -> void:
	BattleManager.autopilot = true
	Roster.selected = Roster.index_of("noah")
	main = load("res://scenes/battle/rooftop.tscn").instantiate()
	root.add_child(main)

func _physics_process(_delta: float) -> bool:
	frame += 1
	if frame == 30:
		var mgr := main.get_node("BattleManager")
		mgr.set_physics_process(false)
		car = main.get_node("Car1") as RCCar
		for c: RCCar in mgr.cars:
			c.controls_enabled = true
			(c.battle as BattleRig).invulnerable = false
			if c != car:
				c.process_mode = Node.PROCESS_MODE_DISABLED
		car.warp_to(Transform3D(Basis.IDENTITY, Vector3(-28, 5.05, -27)))
		car.controls_enabled = true
		(car.battle as BattleRig).health = 32
		var ai := car.get_node("BattleAI") as BattleAI
		ai._rng.seed = 1234
		ai._stuck_from = car.global_position
		(car.battle as BattleRig).fell_off.connect(func(): fell = true)
	if car != null:
		if car.global_position.distance_to(Vector3(-28, 5, -27)) > 8 and car.global_position.y < 3 and car.global_position.y > -1:
			escaped = true
	if frame == 750:
		var passed := escaped and not fell and not (car.battle as BattleRig).wrecked
		print(("PASS " if passed else "FAIL ") + "heavy battle bot leaves raised cover safely; final %s" % car.global_position.round())
		quit(0 if passed else 1)
	return false
