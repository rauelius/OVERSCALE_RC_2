extends SceneTree
## Snakes' loose rear doors (RCRig free_swing, Oct 14), headless in the test
## arena: shut at rest, thrown open by a hard start, flapping at speed, slammed
## shut by braking, and back to shut once stopped. Prints the angles.
## Run: godot --headless --path . --fixed-fps 60 -s res://tools/tests/swing_doors_test.gd
var main: Node
var car: RCCar
var rig: RCRig
var f := 0
var fails := 0
var log_a: Array = []      # [phase, max angle (deg), mean angle (deg)]
var cur_phase := ""
var cur: Array = []
const PHASES := [["rest", 60, {}], ["launch", 150, {"accelerate": 1.0, "boost": 1.0}], ["cruise", 180, {"accelerate": 1.0}],
	["brake", 90, {"brake": 1.0}], ["stopped", 240, {}], ["turns", 240, {"accelerate": 1.0, "steer_left": 1.0}]]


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
			if str(Garage.CARS[i].id) == "snakes_car":
				Garage.apply(car, i)
		main.add_child(car)
		car.global_position = Vector3(0, 0.6, 60)
		car.bot = true
		return false
	if rig == null:
		rig = car.rc_rig
		if rig == null:
			return false
		_ok(rig._swings.size() == 2, "the Sneak Trick has %d loose doors" % rig._swings.size())
		f = 0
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
			var m := 0.0
			for d in rig._swings:
				m = maxf(m, rad_to_deg(float(d.a)))
			cur.append(m)
			return false
		total += int(ph[1])
	_close()
	var by := {}
	for e in log_a:
		by[e[0]] = e
		print("  %-8s max %5.1f°  mean %5.1f°  end %5.1f°" % e)
	_ok(by.rest[1] < 2.0, "shut at rest")
	_ok(by.launch[1] > 45.0, "a hard start throws them open")
	_ok(by.brake[3] < by.cruise[3] or by.brake[3] < 20.0, "braking swings them shut")
	_ok(by.stopped[3] < 10.0, "shut again once stopped (%.1f°)" % by.stopped[3])
	print("SWING DOORS: %d failed" % fails)
	quit(1 if fails else 0)
	return false


func _close() -> void:
	var mx := 0.0
	var sum := 0.0
	for v in cur:
		mx = maxf(mx, v)
		sum += v
	log_a.append([cur_phase, mx, sum / maxf(cur.size(), 1), cur[-1] if not cur.is_empty() else 0.0])
