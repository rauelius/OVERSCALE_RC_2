extends SceneTree
## The Finale (Nov 10), raced for real: Chase (driven by the AI, on the main
## road only) against Ernesto in Doctrine, point to point to the finish.
## Checks Ernesto is there, Doctrine-sized and item-free, and that both get
## to the finish. Prints the times and where Ernesto was along the way.
## Run: godot --headless --path . --fixed-fps 60 -s res://tools/tests/finale_race_test.gd -- --no-dev
var f := 0
var rm: Node
var ernesto: RCCar
var failed := 0
var log_next := 10.0


func _ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c:
		failed += 1


func _initialize() -> void:
	var P := root.get_node_or_null("Players")
	if P:
		P.call("_ready")
	OS.set_environment("NO_REPLAY", "1")
	Roster.choose(Roster.index_of("chase"))
	Garage.choose(Garage.index_of("chase_car"))
	Finale.start(self)


func _process(_d: float) -> bool:
	f += 1
	if rm == null:
		rm = get_first_node_in_group("race_manager")
		if rm:
			var ai := AIDriver.new()
			ai.name = "AIDriver"
			ai.car = rm.car
			ai.skill = 1.0
			ai.main_route = rm.main_route
			rm.car.bot = true
			rm.car.add_child(ai)
			if OS.has_environment("FAST_PLAYER"):
				# (a stand-in for a good player: boosts and short cuts)
				rm.car.max_speed *= 1.35
				rm.car.boost_speed *= 1.35
		return false
	if ernesto == null:
		for c in get_nodes_in_group("cars"):
			if c != rm.car and c.has_meta("finale_boss"):
				ernesto = c
		if ernesto and ernesto.is_inside_tree():
			var cap := (ernesto.get_node("Collision") as CollisionShape3D).shape as CapsuleShape3D
			_ok(rm.racers.size() == 2, "one on one: %d racers" % rm.racers.size())
			_ok(cap.radius > 1.5, "Doctrine is big: capsule radius %.2f" % cap.radius)
			_ok(ernesto.engine_voice == "dodge", "Doctrine sounds like Rauel's Dodge")
		return false
	var t: float = rm.race_time
	if t > log_next:
		log_next += 15.0
		print("  player pos %s v %.1f floor %s" % [rm.car.global_position.round(), rm.car.velocity.length(), rm.car.is_on_floor()])
		print("t=%3.0f  player d=%6.0f  ernesto d=%6.0f  ernesto speed %.1f  item '%s'" % [t, rm.main_route.curve.get_closest_offset(rm.main_route.to_local(rm.car.global_position)), rm.main_route.curve.get_closest_offset(rm.main_route.to_local(ernesto.global_position)), ernesto.velocity.length(), ernesto.item])
	var done := 0
	for r in rm.racers:
		if float(r.finish_time) >= 0.0:
			done += 1
	if done == 2 or t > float(OS.get_environment("FINALE_T") if OS.has_environment("FINALE_T") else "320"):
		for r in rm.racers:
			print("RACER %s finish %.1f" % [r.name, float(r.finish_time)])
		_ok(done == 2, "both finished")
		_ok(ernesto.item == "", "Ernesto never holds an item")
		print("FINALE_RACE_RESULT failed=%d" % failed)
		quit(failed)
	return false
