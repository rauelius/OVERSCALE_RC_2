extends SceneTree
## Headless smoke test: drives the car with fake input and prints what happens.

var car: CharacterBody3D
var frame := 0
var max_y := 0.0
var min_y_at_ramp := 999.0

func _initialize() -> void:
	var main: Node = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")

func _press(a: String) -> void: Input.action_press(a)
func _release(a: String) -> void: Input.action_release(a)

func _log(tag: String) -> void:
	var h := Vector3(car.velocity.x, 0, car.velocity.z).length()
	print("%-22s f=%4d pos=(%.1f, %.2f, %.1f) speed=%.1f hspeed=%.1f boost=%.0f drift=%s boosting=%s floor=%s" % [
		tag, frame, car.global_position.x, car.global_position.y, car.global_position.z,
		car.speed, h, car.boost, car.is_drifting, car.is_boosting, car.is_on_floor()])

func _physics_process(_delta: float) -> bool:
	frame += 1
	max_y = maxf(max_y, car.global_position.y)
	match frame:
		5: _log("start")
		10: _press("accelerate")
		70: _log("accel 1s")
		190:
			_log("accel 3s (over ramp)")
			print("   max height so far: %.2f" % max_y)
			_press("steer_left")
		200: _press("drift")
		260: _log("drifting 1s")
		320:
			_log("drifting 2s")
			_release("drift"); _release("steer_left")
		330: _press("boost")
		390: _log("boosting 1s")
		420:
			_log("boost end")
			_release("boost"); _release("accelerate")
		480: _log("coasting")
		500: max_y = car.global_position.y; _press("jump")
		501: _release("jump")
		520: _press("jump")
		521: _release("jump")
		540: _press("jump")  # third jump should do nothing
		541: _release("jump")
		600:
			_log("after jumps")
			print("   jump peak above takeoff: %.2f" % (max_y - 0.5))
		700:
			_log("landed")
			_press("reset")
		702:
			_release("reset")
			_log("after reset")
			return true
	return false
