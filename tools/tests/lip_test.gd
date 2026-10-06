extends SceneTree
## Drive the player car from a spot on the ground toward a point (e.g. back
## onto a road over its edge) and print where it gets to and what it hits.
## -- <track> x,y,z tx,tz [secs]
var main: Node
var car: RCCar
var f := 0
var target: Vector3
var secs := 3.0
var f0 := -1
func _initialize() -> void:
	RaceSetup.mode = "time_trial"
	var a := OS.get_cmdline_user_args()
	main = load("res://scenes/tracks/%s.tscn" % a[0]).instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	var p := a[1].split(",")
	var t := a[2].split(",")
	target = Vector3(float(t[0]), 0, float(t[1]))
	secs = float(a[3]) if a.size() > 3 else 3.0
	var start := Vector3(float(p[0]), float(p[1]), float(p[2]))
	var look := Vector3(target.x, start.y, target.z)
	car.warp_to(Transform3D(Basis.looking_at(look - start, Vector3.UP), start + Vector3.UP * 0.3))
func _physics_process(_d: float) -> bool:
	f += 1
	var rm := main.get_node_or_null("RaceManager")
	if rm and rm.get("state") != 2 and f < 400:   # wait out the countdown
		car.warp_to(car.respawn_point()) if f % 30 == 0 else null
		return false
	if f0 < 0:
		f0 = f
		car.warp_to(car.respawn_point())
	Input.action_press("accelerate")
	if f % 10 == 0:
		var hits := []
		for i in car.get_slide_collision_count():
			var k := car.get_slide_collision(i)
			hits.append("%s n=%s" % [(k.get_collider() as Node).name, k.get_normal().snapped(Vector3.ONE * 0.01)])
		print("f=%d pos=%s spd=%.1f floor=%s wall=%s %s" % [f, car.global_position.snapped(Vector3.ONE * 0.01), car.speed, car.is_on_floor(), car.is_on_wall(), hits])
	return f0 >= 0 and f - f0 > secs * 60
