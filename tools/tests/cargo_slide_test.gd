extends SceneTree
## Wilson's sliding steamer trunk (RCRig loose cargo, Oct 14), headless in
## the test arena: still at rest, thrown back by a hard start, flung to the
## side in a turn, forward under braking, never past its limits. Prints how
## far it moved (car lengths) in each phase.
## Run: godot --headless --path . --fixed-fps 60 -s res://tools/tests/cargo_slide_test.gd
var main: Node
var car: RCCar
var rig: RCRig
var f := 0
var fails := 0
var log_a: Array = []      # [phase, min x, max x, min z, max z, end speed]
var cur_phase := ""
var cur: Array = []
var outside := false
const PHASES := [["rest", 60, {}], ["launch", 120, {"accelerate": 1.0, "boost": 1.0}], ["turn", 150, {"accelerate": 1.0, "steer_left": 1.0}],
	["brake", 90, {"brake": 1.0}], ["stopped", 180, {}]]


func _initialize() -> void:
	main = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(main)


func _ok(c: bool, what: String) -> void:
	print(("PASS  " if c else "FAIL  ") + what)
	if not c:
		fails += 1


func _physics_process(_d: float) -> bool:
	f += 1
	if car == null:
		if f < 5:
			return false
		var old := main.get_node_or_null("Car") as RCCar
		if old:
			old.visible = false
			old.process_mode = Node.PROCESS_MODE_DISABLED
		car = (load("res://scenes/car.tscn") as PackedScene).instantiate() as RCCar
		car.use_garage = false
		for i in Garage.CARS.size():
			if str(Garage.CARS[i].id) == "wilson_car":
				Garage.apply(car, i)
		main.add_child(car)
		car.global_position = Vector3(0, 0.6, 60)
		car.bot = true
		return false
	if rig == null:
		rig = car.rc_rig
		if rig == null:
			return false
		_ok(rig._cargo.size() == 1, "the Olfuddud has %d loose cargo" % rig._cargo.size())
		if rig._cargo.is_empty():
			quit(1)
			return false
		f = 0
	var c: Dictionary = rig._cargo[0]
	var p: Vector2 = c.p
	var lo: Vector2 = c.lo
	var hi: Vector2 = c.hi
	if p.x < lo.x - 0.0001 or p.x > hi.x + 0.0001 or p.y < lo.y - 0.0001 or p.y > hi.y + 0.0001:
		outside = true
	var t := f
	var total := 0
	for ph in PHASES:
		if t < total + int(ph[1]):
			if cur_phase != ph[0]:
				if cur_phase != "":
					_close()
				cur_phase = ph[0]
				cur = []
			car.bot_input = ph[2]
			cur.append([p, (c.v as Vector2).length()])
			return false
		total += int(ph[1])
	_close()
	var by := {}
	for e in log_a:
		by[e[0]] = e
		print("  %-8s x %6.3f..%6.3f  z %6.3f..%6.3f  end speed %.3f" % e)
	print("  limits x %.3f..%.3f  z %.3f..%.3f (car lengths)" % [lo.x, hi.x, lo.y, hi.y])
	_ok(absf(by.rest[1]) < 0.001 and absf(by.rest[2]) < 0.001 and absf(by.rest[3]) < 0.001 and absf(by.rest[4]) < 0.001, "still at rest")
	_ok(by.launch[4] > hi.y * 0.5, "a hard start throws it back (z %.3f)" % by.launch[4])
	_ok(by.turn[2] - by.turn[1] > 0.01, "a turn slides it sideways (x %.3f..%.3f)" % [by.turn[1], by.turn[2]])
	_ok(by.brake[3] < by.launch[4] - 0.01, "braking slides it forward (z down to %.3f)" % by.brake[3])
	_ok(by.stopped[5] < 0.001, "it settles once the car stops")
	_ok(not outside, "it never goes past its limits")
	print("CARGO SLIDE: %d failed" % fails)
	quit(1 if fails else 0)
	return false


func _close() -> void:
	var mnx := INF
	var mxx := -INF
	var mnz := INF
	var mxz := -INF
	for e in cur:
		var q: Vector2 = e[0]
		mnx = minf(mnx, q.x)
		mxx = maxf(mxx, q.x)
		mnz = minf(mnz, q.y)
		mxz = maxf(mxz, q.y)
	log_a.append([cur_phase, mnx, mxx, mnz, mxz, cur[-1][1] if not cur.is_empty() else 0.0])
