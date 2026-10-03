extends SceneTree
## Drives into a station and reports any upward hops (dy > 0.03) while on the ground.
var car: RCCar
var main: Node
var f := 0
var station := 0
var prev_y := 0.0
var hops := 0
func _initialize() -> void:
	station = int(OS.get_cmdline_user_args()[0])
	main = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")
func _physics_process(_d: float) -> bool:
	f += 1
	if f == 3: main.call("_warp", station)
	if f == 5: Input.action_press("accelerate")
	var p := car.global_position
	var up_y := car.global_basis.y.y
	if f > 20 and up_y > 0.99 and p.y - prev_y > 0.03 and p.y < 0.6:
		hops += 1
		print("  hop f=%d pos=%s dy=%.3f" % [f, p, p.y - prev_y])
	prev_y = p.y
	if f == 230:
		print("station %d: ground hops = %d" % [station, hops])
		return true
	return false
