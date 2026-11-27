extends SceneTree
## (Nov 27, Rauel: the Spotlight Shy shrink stuck on his car: it drove at
## full size but looked tiny.) A car is shrunk (5 s): small and slow, then
## full size again with its full collision. Then the stuck case is forced
## (the body left small after the shrink ended): it's full size again on the
## next frame. A squash's flat look isn't touched.
##   godot --headless --fixed-fps 60 --path . -s res://tools/tests/spotlight_test.gd -- --no-dev
var main: Node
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
	main = load("res://scenes/tracks/hubbard_park.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")


func _body() -> Node3D:
	return car.get("_body") as Node3D


func _physics_process(_d: float) -> bool:
	f += 1
	match step:
		0:
			if f == 30:
				check(car.shrink_down(5.0), "Spotlight Shy shrinks the car")
				step = 1
				f = 0
		1:
			if f == 60:
				check(_body().scale.x < 0.5, "1 s in: small (%.2f)" % _body().scale.x)
			if f == 60 * 6:
				check(car.shrink_left <= 0.0 and absf(_body().scale.x - 1.0) < 0.01, "6 s in: full size again (%.2f)" % _body().scale.x)
				# The stuck case: something left it small after the shrink.
				_body().scale = Vector3.ONE * (1.0 / 3.0)
				step = 2
				f = 0
		2:
			if f == 2:
				check(absf(_body().scale.x - 1.0) < 0.01, "left small after the shrink: full size again next frame")
				car.squish(0.6)
				step = 3
				f = 0
		3:
			if f == 10:
				check(_body().scale.y < 0.5, "a squash's flat look is left alone")
				car.squish(0.0)
				print("SPOTLIGHT TEST: %s" % ("PASS" if fails == 0 else "FAIL"))
				quit(fails)
				return true
	return false
