extends SceneTree
## Basher Park: landing on a front corner (Oct 24, Rauel: "sometimes when it
## lands on a front corner, the car slides really quickly uncontrollably").
## On the airport's open apron the car is dropped from LIFT m moving ahead at
## SPEED m/s, nose down PITCH degrees and rolled ROLL degrees, no input
## after; then its flat speed and sideways slip are logged for 1.5 s. Runs a
## flat drop first for comparison. Prints CORNER lines.
var main: Node
var mgr: Node
var car: RCCar
var f := 0
var phase := 0
var t0 := 0
var cases := [[0.0, 0.0], [-25.0, 20.0], [-35.0, -30.0], [-45.0, 35.0], [-20.0, 45.0]]
var peak := 0.0
var slip_peak := 0.0
var v0 := 0.0
var landed := -1

func _initialize() -> void:
	main = load("res://scenes/basher/airport.tscn").instantiate()
	root.add_child(main)

func _physics_process(_d: float) -> bool:
	f += 1
	if car == null:
		mgr = main.get_node_or_null("StuntManager")
		car = main.get_node_or_null("Car1") as RCCar
		if car:
			car.bot = true
			car.bot_input = {}
		return false
	if not bool(mgr.get("running")):
		return false
	var speed := float(OS.get_environment("SPEED")) if OS.get_environment("SPEED") != "" else 12.0
	var lift := float(OS.get_environment("LIFT")) if OS.get_environment("LIFT") != "" else 2.5
	if t0 == 0 or f - t0 > 150:
		if t0 != 0:
			print("CORNER pitch %+.0f roll %+.0f: speed before %.1f, peak flat speed after landing %.1f, peak sideways slip %.1f m/s, yaw rate %.2f" % [cases[phase][0], cases[phase][1], v0, peak, slip_peak, car._yaw_rate])
			phase += 1
			if phase >= cases.size():
				return true
		t0 = f
		peak = 0.0
		slip_peak = 0.0
		landed = -1
		var c: Array = cases[phase]
		var b := Basis(Vector3.UP, -PI * 0.5) * Basis(Vector3.RIGHT, deg_to_rad(float(c[0]))) * Basis(Vector3.FORWARD, deg_to_rad(float(c[1])))
		car.warp_to(Transform3D(b, Vector3(-18.0, lift, 10.8)))
		var fwd := Basis(Vector3.UP, -PI * 0.5) * Vector3.FORWARD
		car.velocity = fwd * speed
		car.speed = speed
		v0 = speed
		car.bot_input = {}
		return false
	var flat := Vector3(car.velocity.x, 0, car.velocity.z)
	if car.is_on_floor() and landed < 0:
		landed = f
	if landed >= 0:
		peak = maxf(peak, flat.length())
		var side := car.global_basis.x
		side.y = 0
		if side.length() > 0.1:
			slip_peak = maxf(slip_peak, absf(flat.dot(side.normalized())))
			if OS.has_environment("TRACE") and (f - landed) % 10 == 0 and f - landed <= 90:
				print("   +%.2fs flat %.1f slip %.1f heading-vs-motion %.0f deg floor %s up.y %.2f drift %s" % [(f - landed) / 60.0, flat.length(), flat.dot(side.normalized()), rad_to_deg((-car.global_basis.z * Vector3(1, 0, 1)).normalized().angle_to(flat.normalized())) if flat.length() > 0.5 else 0.0, car.is_on_floor(), car.global_basis.y.y, car.is_drifting])
	return false
