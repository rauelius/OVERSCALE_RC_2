extends SceneTree
## (ba probe) Floors meeting flush? Env SCENE, LINES "x0,z0>x1,z1;..." (world).
## 1. Static: rays straight down every 5 cm along each line; the biggest step
##    in the floor's height between neighbours (and what's either side).
## 2. Driving: for each line (draw it across a boundary, the boundary at its
##    middle) the car starts at its start aimed at its end at 24 m/s,
##    drifting (drift + a little steer held); over 2.5 s: the biggest upward
##    speed and frames off the floor in the 0.5 s round the crossing, and the
##    speed 0.3 s before and after it.
var main: Node
var car: RCCar
var f := 0
var lines: Array = []
var li := -1
var t := 0
var max_vy := 0.0
var air := 0
var crossed_f := -1
var spd_before := 0.0
var spd_after := 0.0
var side0 := 0.0
var mid := Vector3.ZERO
var dir := Vector3.ZERO
var started := false
var hist: Array = []


func _initialize() -> void:
	main = load(OS.get_environment("SCENE")).instantiate()
	root.add_child(main)
	for s in OS.get_environment("LINES").split(";", false):
		var ab := s.split(">")
		var a := ab[0].split(",")
		var b := ab[1].split(",")
		lines.append([Vector3(float(a[0]), 0, float(a[1])), Vector3(float(b[0]), 0, float(b[1]))])


func _hit(p: Vector3) -> Dictionary:
	var space := (main as Node3D).get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 3.0, p - Vector3.UP * 3.0)
	if car:
		q.exclude = [car.get_rid()]
	return space.intersect_ray(q)


func _physics_process(_d: float) -> bool:
	f += 1
	if car == null:
		car = main.get_node_or_null("Car1") as RCCar
		return false
	var mgr := main.get_node_or_null("StuntManager")
	if f < 90 or (mgr != null and not bool(mgr.get("running"))):
		return false
	if not started:
		started = true
		for L: Array in lines:
			var a: Vector3 = L[0]
			var b: Vector3 = L[1]
			var n := int(a.distance_to(b) / 0.05)
			var worst := 0.0
			var where := Vector3.ZERO
			var names := ""
			var prev: Dictionary = {}
			for i in n + 1:
				var p := a.lerp(b, float(i) / n)
				var h := _hit(p)
				if h.is_empty():
					continue
				if not prev.is_empty():
					var dy := absf(float(h.position.y) - float(prev.position.y))
					if dy > worst:
						worst = dy
						where = p
						names = "%s | %s" % [(prev.collider as Node).name, (h.collider as Node).name]
				prev = h
			print("STEP %s -> %s: biggest step %.3f m at %s (%s)" % [a, b, worst, where.snapped(Vector3.ONE * 0.1), names])
		car.bot = true
		_next()
		return false
	t += 1
	if t <= 3:
		car.velocity = dir * 24.0
		car.speed = 24.0
	var v := car.velocity
	var flat := Vector2(v.x, v.z).length()
	hist.append([v.y, car.is_on_floor(), flat])
	if crossed_f < 0 and signf((car.global_position - mid).dot(dir)) > 0.0:
		crossed_f = t
	if crossed_f > 0 and t == crossed_f + 18:
		spd_after = flat
		spd_before = float(hist[maxi(crossed_f - 19, 0)][2])
		for k in range(maxi(crossed_f - 15, 0), mini(crossed_f + 15, hist.size())):
			max_vy = maxf(max_vy, float(hist[k][0]))
			if not bool(hist[k][1]):
				air += 1
	if t >= 150:
		print("DRIVE line %d: crossed at frame %d, round the crossing: max up-speed %.2f m/s, frames off the floor %d / 30, speed %.1f -> %.1f (now on %s)" % [li, crossed_f, max_vy, air, spd_before, spd_after, car.surface])
		_next()
	return false


func _normal() -> Vector3:
	var L: Array = lines[li]
	var d: Vector3 = (L[1] as Vector3) - (L[0] as Vector3)
	return Vector3(-d.z, 0, d.x).normalized()


func _next() -> void:
	li += 1
	if li >= lines.size():
		print("SEAM TEST done")
		quit()
		return
	var L: Array = lines[li]
	mid = ((L[0] as Vector3) + (L[1] as Vector3)) * 0.5
	dir = ((L[1] as Vector3) - (L[0] as Vector3)).normalized()
	var start: Vector3 = L[0]
	var h := _hit(start)
	var y := float(h.position.y) if not h.is_empty() else 0.0
	car.warp_to(Transform3D(Basis.looking_at(dir, Vector3.UP), Vector3(start.x, y + 0.6, start.z)))
	car.velocity = dir * 24.0
	car.speed = 24.0
	car.bot_input = {"accelerate": 1.0, "steer_left": 0.3, "drift": 1.0}
	hist.clear()
	t = 0
	max_vy = 0.0
	air = 0
	crossed_f = -1
	spd_before = 0.0
	spd_after = 0.0
