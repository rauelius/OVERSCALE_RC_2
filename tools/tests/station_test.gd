extends SceneTree
## Headless station tests. Usage: godot --headless --path . --fixed-fps 60 --script res://tools/station_test.gd -- <name>

var car: RCCar
var main: Node
var f := 0
var scenario := ""
var stats := {}
var shots: Array = []
var shot_dir := ""

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	scenario = args[0] if args.size() > 0 else "loop"
	if args.size() > 1:
		shot_dir = args[1]
	main = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	stats = {"min_up_y": 1.0, "max_y": -99.0, "grind_frames": 0, "magnet_frames": 0, "max_boost": 0.0, "kills": 0}

func station(i: int) -> void:
	main.call("_warp", i)

func press(a: String) -> void: Input.action_press(a)
func release(a: String) -> void: Input.action_release(a)
func tap(a: String) -> void:
	Input.action_press(a)
	await process_frame
	await physics_frame
	Input.action_release(a)

func log_state(tag: String) -> void:
	var p := car.global_position
	var u := car.global_basis.y
	print("%-14s f=%4d pos=(%6.1f,%6.1f,%6.1f) up=(%5.2f,%5.2f,%5.2f) spd=%5.1f vel=%5.1f floor=%-5s mag=%-5s grind=%-5s boost=%3.0f" % [
		tag, f, p.x, p.y, p.z, u.x, u.y, u.z, car.speed, car.velocity.length(), car.is_on_floor(), car.on_magnetic, car.is_grinding, car.boost])

func snap(name: String) -> void:
	if shot_dir == "":
		return
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(shot_dir + "/" + name + ".png")

func _physics_process(_d: float) -> bool:
	f += 1
	stats.min_up_y = minf(stats.min_up_y, car.global_basis.y.y)
	stats.max_y = maxf(stats.max_y, car.global_position.y)
	if car.is_grinding: stats.grind_frames += 1
	if car.on_magnetic: stats.magnet_frames += 1
	stats.max_boost = maxf(stats.max_boost, car.boost)
	return call("run_" + scenario)

func done() -> bool:
	print("STATS ", scenario, ": ", stats)
	return true

# ---------------------------------------------------------------- scenarios
func run_loop() -> bool:
	if f == 3: station(1)
	if f == 5: press("accelerate")
	if f % 15 == 0 and f > 120 and f < 330: log_state("loop")
	if f == 250: snap("loop_top")
	if f == 330: log_state("end"); return done()
	return false

func run_wall() -> bool:
	if f == 3: station(3)
	if f == 5: press("accelerate")
	if f % 15 == 0 and f > 60: log_state("wall")
	if f == 185: snap("wall_ride")
	if f == 150: press("steer_left")
	if f == 170: release("steer_left")
	if f == 400: log_state("end"); return done()
	return false

func run_tunnel() -> bool:
	if f == 3: station(2)
	if f == 5: press("accelerate")
	# Steer right into the wall, then hold a gentle line to go over the ceiling.
	if f == 100: press("steer_right")
	if f == 112: release("steer_right")
	if f % 10 == 0 and f > 90: log_state("tunnel")
	if f == 190: snap("tunnel_ceiling")
	if f == 260: log_state("end"); return done()
	return false

func run_rail_a() -> bool:
	if f == 3: station(4)
	if f == 5: press("accelerate")
	if f % 15 == 0 and f > 60: log_state("railA")
	if f == 190: snap("grind")
	if f == 300: log_state("end"); return done()
	return false

func run_rail_bench() -> bool:
	if f == 3: station(5)
	if f == 5: press("accelerate")
	if f % 15 == 0 and f > 100: log_state("bench")
	if f == 320: log_state("end"); return done()
	return false

func run_rail_s() -> bool:
	if f == 3: station(6)
	if f == 5: press("accelerate")
	if f % 15 == 0 and f > 50: log_state("railS")
	if f == 300: log_state("end"); return done()
	return false

func run_rail_jump() -> bool:
	# Grind, then jump off mid-rail.
	if f == 3: station(4)
	if f == 5: press("accelerate")
	if f == 200: log_state("pre-jump")
	if f == 201: press("jump")
	if f == 203: release("jump")
	if f == 210: log_state("post-jump")
	if f == 230: log_state("air")
	if f == 280: log_state("land"); return done()
	return false

func run_wall_jump() -> bool:
	# Climb the wall, then jump off it.
	if f == 3: station(3)
	if f == 5: press("accelerate")
	if f == 183: log_state("on wall")
	if f == 185: press("jump")
	if f == 187: release("jump")
	if f % 10 == 0 and f > 185: log_state("after")
	if f == 300: return done()
	return false

func run_regress() -> bool:
	if f == 5: press("accelerate")
	if f == 190: log_state("after ramp"); press("steer_left")
	if f == 200: press("drift")
	if f == 320: log_state("drift 2s"); release("drift"); release("steer_left"); press("boost")
	if f == 390: log_state("boost")
	if f == 420: release("boost"); release("accelerate")
	if f == 500: press("jump")
	if f == 502: release("jump")
	if f == 520: press("jump")
	if f == 522: release("jump")
	if f == 620: log_state("end"); return done()
	return false
