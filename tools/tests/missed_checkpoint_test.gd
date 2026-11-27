extends SceneTree
## (Nov 27, Rauel: "I missed a checkpoint but wasn't told") On Flurry Ridge,
## the player's car is put on the main road 120 m past checkpoint 2 without
## taking it: "MISSED A CHECKPOINT" shows; put back before it, it goes away.
##   godot --headless --fixed-fps 60 --path . -s res://tools/tests/missed_checkpoint_test.gd -- --no-dev
var main: Node
var rm: Node
var car: RCCar
var f := 0
var step := 0
var fails := 0


func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	RaceSetup.mode = "time_trial"
	OS.set_environment("INTRO", "0")
	main = load("res://scenes/tracks/powder_ridge.tscn").instantiate()
	root.add_child(main)
	rm = main.get_node("RaceManager")
	car = main.get_node("Car")


func _put(rel: float) -> void:
	var road: Path3D = rm.get("main_route")
	var L := road.curve.get_baked_length()
	var d := fposmod(rel + float(rm.get("_start_offset")), L)
	var p := road.to_global(road.curve.sample_baked(d))
	var q := road.to_global(road.curve.sample_baked(fposmod(d + 2.0, L)))
	car.global_transform = Transform3D(Basis.looking_at((q - p).normalized(), Vector3.UP), p + Vector3.UP * 0.6)
	car.velocity = Vector3.ZERO
	car.speed = 0.0


func _physics_process(_d: float) -> bool:
	f += 1
	if f > 60 * 60:
		check(false, "timed out at step %d" % step)
		quit(1)
		return true
	var hud: Node = rm.get("hud")
	match step:
		0:
			if int(rm.get("state")) == 1:   # (RACING)
				var r: Dictionary = rm.call("_racer_of", car)
				r.crossed = true
				r.next = 2
				_put(float(rm.get("_cp_rel")[2]) + 120.0)
				step = 1
				f = 0
		1:
			if f == 60:
				check(hud.get("_missed").visible, "120 m past checkpoint 2 without it: MISSED A CHECKPOINT shows")
				# (Nov 27) Select: straight back to the missed checkpoint.
				car.respawn()
				var cp: Node3D = rm.get("_checkpoints")[2]
				check(car.global_position.distance_to(cp.global_position) < 3.0, "Select puts the car back at checkpoint 2 (%.1f m away)" % car.global_position.distance_to(cp.global_position))
				step = 3
				f = 0
		3:
			if f == 30:
				var r: Dictionary = rm.call("_racer_of", car)
				check(int(r.next) != 2, "and it counts once it's there (next checkpoint now %d)" % int(r.next))
				_put(float(rm.get("_cp_rel")[2]) - 40.0)
				step = 2
				f = 0
		2:
			if f == 60:
				check(not hud.get("_missed").visible, "back before it: the warning goes away")
				print("MISSED CHECKPOINT TEST: %s" % ("PASS" if fails == 0 else "FAIL"))
				quit(fails)
				return true
	return false
