extends SceneTree
## (Nov 28, Rauel: "too easy to fall off the wooden bridges") Jeremy Swamp's
## three rope bridges have solid rails: a car driven across each one while
## steering hard into either side stays on the deck (never 3 m under it).
##   godot --headless --fixed-fps 60 --path . -s res://tools/tests/swamp_rails_test.gd
var main: Node
var car: RCCar
var trials := []
var ti := -1
var f := 0
var deck_y := 0.0
var min_y := 0.0
var bad := 0
var respawned := false
var max_off := 0.0
var line_a := Vector3.ZERO
var line_d := Vector3.ZERO
var half := 0.0

func _initialize() -> void:
	RaceSetup.mode = "time_trial"
	main = load("res://scenes/tracks/jeremy_swamp_road.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	car.respawned.connect(func(): respawned = true)
	for path in ["TimberBridge/FirstBridge", "SuspensionBridge/SpanA", "SuspensionBridge/SpanB"]:
		for side in ["steer_left", "steer_right"]:
			trials.append({"b": path, "side": side})

var warm := 0
func _start_when_ready() -> bool:
	# (The race's countdown holds the car: start once it's over.)
	warm += 1
	if warm == 330:
		_next()
	return warm >= 330

func _next() -> void:
	Input.action_release("steer_left")
	Input.action_release("steer_right")
	Input.action_release("accelerate")
	ti += 1
	if ti >= trials.size():
		print("SWAMP RAILS: %s (%d of %d fell off)" % ["PASS" if bad == 0 else "FAIL", bad, trials.size()])
		quit(1 if bad > 0 else 0)
		return
	var b: Node3D = main.get_node(trials[ti].b)
	var pts: PackedVector3Array = b.get("points")
	var a := pts[1]
	var c := pts[3]
	var fwd := (c - a)
	fwd.y = 0.0
	# Aimed 25 degrees toward the side it steers to.
	var turn := deg_to_rad(25.0) * (-1.0 if str(trials[ti].side) == "steer_right" else 1.0)
	var aim := fwd.normalized().rotated(Vector3.UP, turn)
	car.global_transform = Transform3D(Basis.looking_at(aim, Vector3.UP), a + Vector3.UP * 0.6)
	car.velocity = aim * 20.0
	line_a = a
	line_d = fwd.normalized()
	half = float(b.get("width")) * 0.5
	respawned = false
	max_off = 0.0
	car.speed = 20.0
	car.controls_enabled = true
	deck_y = a.y
	min_y = 999.0
	f = 0

func _physics_process(_d: float) -> bool:
	if not _start_when_ready() or ti >= trials.size():
		return false
	f += 1
	if f == 2:
		Input.action_press("accelerate")
		Input.action_press(str(trials[ti].side))
	if f > 10 and not respawned:
		min_y = minf(min_y, car.global_position.y)
		var r := car.global_position - line_a
		r.y = 0.0
		max_off = maxf(max_off, (r - line_d * r.dot(line_d)).length())
	if f == 150:
		var fell := min_y < deck_y - 3.0 or respawned or max_off > half + 1.5
		if fell: bad += 1
		print("%s %s %s  min y %.1f (deck %.1f) max off %.1f (half %.1f)%s" % ["BAD" if fell else "ok ", trials[ti].b, trials[ti].side, min_y, deck_y, max_off, half, " RESPAWNED" if respawned else ""])
		_next()
	return false
