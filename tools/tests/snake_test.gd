extends SceneTree
## Snakes in Backyard Canyon:
##  - snake holes are placed in the low wash; drive a parked car over one and
##    count strikes / hits over 20 s
##  - the giant snake rises and leaps without errors (forced), and cleans up
var main: Node
var car: RCCar
var rm: Node
var f := 0
var hits := 0
var holes: Array = []
func _initialize() -> void:
	RaceSetup.mode = "time_trial"
	main = load("res://scenes/tracks/backyard_canyon.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	rm = main.get_node("RaceManager")
	car.hit_taken.connect(func(): hits += 1)
func _physics_process(_d: float) -> bool:
	f += 1
	if f == 5:
		holes = main.find_children("*", "", true, false).filter(func(n): return n is SnakeHole)
		print("snake holes: %d" % holes.size())
		for h in holes.slice(0, 3):
			print("  at %s" % (h as Node3D).global_position.round())
	if f == 230:
		# park right on top of the middle hole
		var h: Node3D = holes[4]
		car.warp_to(Transform3D(h.global_basis, h.global_position + Vector3.UP * 0.6))
		car.freeze()
	if f == 230 + 20 * 60:
		print("parked on a hole for 20 s: %d hits (expect a few: one per strike while the spin-out has worn off)" % hits)
		rm.call("_giant_snake_rise")
	if f == 230 + 20 * 60 + 120:
		var s := main.find_children("*", "", true, false).filter(func(n): return n is GiantSnake)
		print("giant snake rising: %d, head at %s" % [s.size(), (s[0].get("_head") as Node3D).global_position.round() if s.size() > 0 else "-"])
	if f == 230 + 20 * 60 + 700:
		rm.call("_giant_snake_leap")
	if f == 230 + 20 * 60 + 830:
		var s := main.find_children("*", "", true, false).filter(func(n): return n is GiantSnake)
		print("giant snake leaping: %d, head at %s" % [s.size(), (s[0].get("_head") as Node3D).global_position.round() if s.size() > 0 else "-"])
	if f == 230 + 20 * 60 + 1300:
		var s := main.find_children("*", "", true, false).filter(func(n): return n is GiantSnake)
		print("after: %d giant snakes left (should be 0)" % s.size())
		return true
	return false
