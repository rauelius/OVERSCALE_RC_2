extends SceneTree
## Track-Sus check: three bots on the road ahead of you; run into them and
## each should spin and add 2 s (6.67 s to start with since Oct 11; no pull).
var main: Node
var car: RCCar
var f := 0
var hits := 0
var scored := 0
var start_left := 0.0

func _initialize() -> void:
	RaceSetup.mode = "race"
	main = load("res://scenes/tracks/berlin_turnpike.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")

func _physics_process(_d: float) -> bool:
	f += 1
	var rm := main.get_node_or_null("RaceManager")
	if f == 4:
		rm.call("_go")
	if f == 30:
		car.boost = 100.0
		car.scored_hit.connect(func(): scored += 1)
		var k := 0
		for r in rm.racers:
			if r.player:
				continue
			var b := r.car as RCCar
			b.hit_taken.connect(func(): hits += 1)
			if k < 3:
				b.warp_to(Transform3D(car.global_basis, car.global_position + car.global_basis.x * (k - 1) * 1.2 - car.global_basis.z * (25.0 + k * 20.0)))
				b.freeze()
			k += 1
		car.start_track_sus()
		start_left = car.sus_left
	if f > 30 and f % 30 == 0:
		print("t=%.1f sus_left=%.2f speed=%.1f hits=%d scored=%d" % [(f - 30) / 60.0, car.sus_left, car.speed, hits, scored])
	if f > 30:
		Input.action_press("accelerate")
	if f == 30 + 60 * 24:
		print("SUS RESULT: hits %d, scored %d, started %.1f s, immune check: take_hit -> %s" % [hits, scored, start_left, "n/a"])
		quit()
	return false
