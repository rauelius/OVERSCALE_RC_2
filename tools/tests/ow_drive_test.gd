extends SceneTree
## Timed drives on the open-world test map (branch open-world, job 1): for
## each pair of towns, the shortest highway route (OWRoutes), its length and
## the flat-out time at the car's top speed (32 units/s, no boost), and then
## the car driving it for real on autopilot (pure pursuit, easing off for
## bends), timed. Prints a table for Rauel. Pairs from the open-world brief.
## Run: OW_SCALE=full godot --headless --path . --fixed-fps 60 -s res://tools/tests/ow_drive_test.gd
## Env PAIRS="Meriden>Hartford;..." to choose; DRIVE=0 for lengths only.
const PAIRS := "Meriden>Hartford;Meriden>Mystic;Greenwich>Thompson"
const TOP := 32.0

var world: Node
var routes: OWRoutes
var pairs: Array = []
var cur := -1
var pts := PackedVector3Array()
var idx := 0
var t := 0.0
var started := false
var off_t := 0.0
var respawns := 0
var results: Array = []
var drive := true
var f := 0
var est := 0.0
var length := 0.0


func _initialize() -> void:
	for p in (OS.get_environment("PAIRS") if OS.has_environment("PAIRS") else PAIRS).split(";", false):
		pairs.append(p.split(">"))
	drive = OS.get_environment("DRIVE") != "0"
	world = load("res://scenes/openworld/ct_world.tscn").instantiate()
	root.add_child(world)


func _physics_process(delta: float) -> bool:
	f += 1
	if routes == null:
		if not world.get("ready_to_drive"):
			return false
		routes = OWRoutes.new()
		routes.setup(world.get("roads"))
		print("OW ROUTES: %d junctions on the highway network" % routes.node_count())
		_next()
		return false
	if cur >= pairs.size():
		return false
	var car: RCCar = world.get("car")
	if not started:
		if world.get("ready_to_drive"):
			started = true
			t = 0.0
			car.bot = true
		return false
	t += delta
	var p: Vector3 = world.call("car_map_position")
	# Follow the route: nearest point a little ahead, aim further on.
	var bd := INF
	var bi := idx
	for k in range(idx, mini(idx + 60, pts.size())):
		var d := Vector2(pts[k].x - p.x, pts[k].z - p.z).length()
		if d < bd:
			bd = d
			bi = k
	idx = bi
	var speed := car.velocity.length()
	var look := idx
	var acc := 0.0
	while look < pts.size() - 1 and acc < 6.0 + speed * 0.45:
		acc += pts[look].distance_to(pts[look + 1])
		look += 1
	var tgt := pts[look]
	var fwd := -car.global_basis.z
	fwd.y = 0
	fwd = fwd.normalized()
	var to := Vector3(tgt.x - p.x, 0, tgt.z - p.z).normalized()
	var ang := fwd.signed_angle_to(to, Vector3.UP)
	var steer := clampf(-ang * 2.5, -1.0, 1.0)
	# Ease off where the route bends hard in the next stretch.
	var bend := 0.0
	var k2 := idx
	var acc2 := 0.0
	while k2 < pts.size() - 2 and acc2 < 50.0:
		var a := Vector2(pts[k2 + 1].x - pts[k2].x, pts[k2 + 1].z - pts[k2].z)
		var b := Vector2(pts[k2 + 2].x - pts[k2 + 1].x, pts[k2 + 2].z - pts[k2 + 1].z)
		if a.length() > 0.01 and b.length() > 0.01:
			bend += absf(a.angle_to(b))
		acc2 += a.length()
		k2 += 1
	var thr := 1.0 if bend < 0.5 else (0.6 if bend < 1.0 else 0.35)
	car.bot_input = {"accelerate": thr, "steer_left": maxf(-steer, 0.0), "steer_right": maxf(steer, 0.0)}
	# Lost the road: back onto it.
	off_t = off_t + delta if bd > 25.0 else 0.0
	if off_t > 3.0:
		respawns += 1
		off_t = 0.0
		var q := pts[mini(idx + 2, pts.size() - 1)]
		var dir := Vector3(q.x - pts[idx].x, 0, q.z - pts[idx].z).normalized()
		world.call("teleport", Transform3D(Basis.looking_at(dir, Vector3.UP), pts[idx] + Vector3.UP * 0.7))
		started = false
	if f % 1800 == 0:
		print("  %s>%s  %.0fs  %d/%d  speed %.1f  off %.1f" % [pairs[cur][0], pairs[cur][1], t, idx, pts.size(), speed, bd])
	if idx >= pts.size() - 3 or t > est * 2.5 + 120.0:
		var done := idx >= pts.size() - 3
		results.append([pairs[cur][0], pairs[cur][1], length, est, t if done else -1.0, respawns])
		_next()
	return false


func _next() -> void:
	cur += 1
	respawns = 0
	idx = 0
	while cur < pairs.size():
		var map: OWMap = world.get("map")
		var a := map.town_at(pairs[cur][0])
		var b := map.town_at(pairs[cur][1])
		var r := routes.route(a, b) if a != Vector2.INF and b != Vector2.INF else {}
		if r.is_empty():
			results.append([pairs[cur][0], pairs[cur][1], -1.0, -1.0, -1.0, 0])
			cur += 1
			continue
		pts = r.points
		var tunnel: Node = world.get("places").get_node_or_null("Tunnel")
		if tunnel:
			pts = tunnel.call("splice", pts)
		length = 0.0
		for i in pts.size() - 1:
			length += pts[i].distance_to(pts[i + 1])
		est = length / TOP
		if not drive:
			results.append([pairs[cur][0], pairs[cur][1], length, est, -1.0, 0])
			cur += 1
			continue
		var dir := Vector3(pts[1].x - pts[0].x, 0, pts[1].z - pts[0].z).normalized()
		world.call("teleport", Transform3D(Basis.looking_at(dir, Vector3.UP), pts[0] + Vector3.UP * 0.7))
		started = false
		return
	var map2: OWMap = world.get("map")
	print("OW DRIVES (%s scale%s):" % [map2.scale_name, ", SYNTHETIC data" if map2.synthetic else ""])
	print("  %-22s %10s %12s %12s %9s" % ["drive", "route", "flat out", "driven", "resets"])
	for res in results:
		print("  %-22s %10s %12s %12s %9s" % ["%s > %s" % [res[0], res[1]], ("%.0f u" % res[2]) if res[2] >= 0 else "no route", OWWorld.clock_text(res[3]) if res[3] >= 0 else "-", OWWorld.clock_text(res[4]) if res[4] >= 0 else "-", str(res[5])])
	quit()
