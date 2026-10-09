extends SceneTree
## A checkpoint check on a grind rail: once racing, warp the player just
## above a rail (RAIL=<node name>), heading along it, and log grinding,
## next checkpoint, progress and place. TRACK=<id>.
var main: Node
var car: RCCar
var rm: Node
var rail: Path3D
var f := 0
var t0 := -1

func _initialize() -> void:
	RaceSetup.mode = "race"
	main = load("res://scenes/tracks/%s.tscn" % OS.get_environment("TRACK")).instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	rm = main.get_node("RaceManager")
	rail = main.find_child(OS.get_environment("RAIL"), true, false) as Path3D

func _physics_process(_d: float) -> bool:
	f += 1
	if t0 < 0 and int(rm.get("state")) == 1:
		t0 = f
	if t0 < 0:
		return false
	var r: Dictionary = rm.racers[0]
	if f == t0 + 5:
		var c := rail.curve
		var p := rail.to_global(c.sample_baked(1.5))
		var q := rail.to_global(c.sample_baked(4.0))
		var dir := (q - p).normalized()
		car.warp_to(Transform3D(Basis.looking_at(dir, Vector3.UP), p + Vector3.UP * 0.9))
		car.velocity = dir * 28.0
		car.speed = 28.0
		r.crossed = true
		r.next = int(OS.get_environment("NEXT"))
		Input.action_press("accelerate")
	if f > t0 + 5 and (f - t0) % 10 == 0:
		var cp := main.find_child("Checkpoint%d" % maxi(r.next - 1, 0), true, false) as Node3D
		print("cpdist=%.1f " % Vector2(cp.global_position.x - car.global_position.x, cp.global_position.z - car.global_position.z).length())
		print("f=%d grind=%s pos=%s next=%d rel=%.0f progress=%.0f place=%d floor=%s" % [f - t0, car.is_grinding, car.global_position.round(), r.next, r.rel, r.progress, rm.place_of(car), car.is_on_floor()])
	return f > t0 + 220
