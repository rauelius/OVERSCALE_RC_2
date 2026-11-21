extends SceneTree
## godot --headless --path . --fixed-fps 60 -s res://tools/tests/traffic_ghost_test.gd
## (Nov 21, Rauel) I-84 and Berlin Turnpike: the traffic is a ghost from the
## countdown until 10 s after GO (no bumps, no collision), then solid; a
## racer inside a traffic car then stays a ghost to it until clear.
## Env TRACK (default i84_waterbury). Prints TRAFFIC GHOST: <n> failed.

var main: Node
var rm: Node
var f := 0
var fails := 0
var bumps_early := 0
var checked_late := false
var traffic: Array = []


func _initialize() -> void:
	RaceSetup.mode = "race"
	var t := OS.get_environment("TRACK") if OS.has_environment("TRACK") else "i84_waterbury"
	main = load("res://scenes/tracks/%s.tscn" % t).instantiate()
	root.add_child(main)


func _ok(c: bool, what: String) -> void:
	print(("PASS  " if c else "FAIL  ") + what)
	if not c:
		fails += 1


func _physics_process(_d: float) -> bool:
	f += 1
	if rm == null:
		rm = main.get_node_or_null("RaceManager")
		for n in main.find_children("*", "AnimatableBody3D", true, false):
			if n is TrafficCar:
				traffic.append(n)
		if rm:
			_ok(not traffic.is_empty(), "the track has traffic (%d)" % traffic.size())
			var all_ghost := true
			for t in traffic:
				all_ghost = all_ghost and t.ghost and t.collision_layer == 0
			_ok(all_ghost, "at the countdown every traffic car is a ghost")
		return false
	var rt := float(rm.get("race_time"))
	var racing := int(rm.get("state")) == RaceManager.State.RACING
	# Hand every racer to the AI (the player too).
	var car := main.get_node_or_null("Car") as RCCar
	if car and not car.bot:
		car.bot = true
	if car and racing and car.bot_input.is_empty():
		car.bot_input = {"accelerate": 1.0}
	if racing and rt < TrafficCar.GHOST_TIME - 0.1:
		for t in traffic:
			if not t.ghost:
				_ok(false, "a traffic car turned solid early (%.1f s)" % rt)
				return _done()
			bumps_early += (t._hit as Dictionary).size()
	if racing and rt > TrafficCar.GHOST_TIME + 1.0 and not checked_late:
		checked_late = true
		_ok(bumps_early == 0, "no bumps in the first %d s (%d)" % [int(TrafficCar.GHOST_TIME), bumps_early])
		var solid := 0
		for t in traffic:
			if not t.ghost and t.collision_layer == 1:
				solid += 1
		_ok(solid == traffic.size(), "after %d s it's solid again (%d of %d)" % [int(TrafficCar.GHOST_TIME), solid, traffic.size()])
		# A racer inside one when it turns solid: still passing through.
		var t0: TrafficCar = traffic[0]
		t0._set_ghost(true)
		var ghost_car: RCCar = null
		for c in Weapons.cars(self):
			ghost_car = c
			break
		ghost_car.global_position = t0.global_position + Vector3.UP * 0.5
		t0._ghost_check()
		_ok(t0._ghost_for.has(ghost_car) and ghost_car.get_collision_exceptions().has(t0), "a racer inside it at that moment stays a ghost to it until clear")
		return _done()
	if f > 60 * 60:
		_ok(false, "timed out")
		return _done()
	return false


func _done() -> bool:
	print("TRAFFIC GHOST: %d failed" % fails)
	quit(1 if fails > 0 else 0)
	return true
