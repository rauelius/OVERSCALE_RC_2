extends SceneTree
## Pictures of the open-world test map (branch open-world, job 1):
##   1_road     the chase view on the highway at the start, the tunnel ahead
##   2_high     a high view along the highway
##   3_tunnel   the chase view down in the loading tunnel's spiral
##   4_meriden  Meriden (loaded through the tunnel) from above
##   5_street   down among Meriden's buildings
##   6_hills    from over Meriden toward the Hanging Hills (north-west), woods
## Each shot waits until the ground round it is built and a few frames have
## been drawn (software rendering is slow). Run (with a display):
##   OW_SCALE=full OUT=/tmp/ow/full xvfb-run -a godot --path . --resolution 1280x720 -s res://tools/tests/ow_shots.gd
var world: Node
var out := ""
var step := 0
var frames := 0
var ticks := 0
var cam2: Camera3D
var busy := false


func _initialize() -> void:
	out = OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	world = load("res://scenes/openworld/ct_world.tscn").instantiate()
	root.add_child(world)


func _settled() -> bool:
	return bool(world.get("ready_to_drive")) and (world.get("terrain") as OWTerrain).pending() == 0


func _shoot(name: String) -> void:
	busy = true
	for i in 3:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s_%s.png" % [out, name])
	print("saved ", name)
	busy = false
	step += 1
	frames = 0
	ticks = 0


func _steer_along(pts: PackedVector3Array, thr: float) -> void:
	var car: RCCar = world.get("car")
	var p: Vector3 = world.call("car_map_position")
	var bi := 0
	var bd := INF
	for k in pts.size():
		var d := Vector2(pts[k].x - p.x, pts[k].z - p.z).length()
		if d < bd:
			bd = d
			bi = k
	var tgt := pts[mini(bi + 5, pts.size() - 1)]
	var fwd := -car.global_basis.z
	fwd.y = 0
	var ang := fwd.normalized().signed_angle_to(Vector3(tgt.x - p.x, 0, tgt.z - p.z).normalized(), Vector3.UP)
	var s := clampf(ang * 2.5, -1.0, 1.0)
	car.bot_input = {"accelerate": thr, "steer_left": maxf(s, 0.0), "steer_right": maxf(-s, 0.0)}


func _physics_process(_d: float) -> bool:
	var car: RCCar = world.get("car")
	if car == null or not world.get("ready_to_drive"):
		return false
	car.bot = true
	ticks += 1
	var tunnel: Node = world.get("places").get_node_or_null("Tunnel")
	if step == 2:
		_steer_along(tunnel.get("path"), 0.6)
	else:
		car.bot_input = {}
	return false


func _process(_d: float) -> bool:
	if busy:
		return false
	frames += 1
	var car: RCCar = world.get("car")
	if car == null:
		return false
	var tunnel: Node = world.get("places").get_node_or_null("Tunnel")
	var map: OWMap = world.get("map")
	var o: Vector2 = world.get("origin")
	match step:
		0:
			if _settled() and frames > 20:
				_shoot("1_road")
		1:
			if cam2 == null:
				cam2 = Camera3D.new()
				cam2.far = 9000.0
				world.add_child(cam2)
				var fwd := -car.global_basis.z
				fwd.y = 0
				fwd = fwd.normalized()
				var hgt: float = {"full": 160.0, "story": 120.0}.get(map.scale_name, 70.0)
				cam2.look_at_from_position(car.global_position - fwd * hgt * 0.8 + Vector3.UP * hgt, car.global_position + fwd * hgt * 2.0, Vector3.UP)
				cam2.make_current()
				frames = 0
			elif frames > 12 and _settled():
				_shoot("2_high")
		2:
			if frames == 1:
				(world.get("camera") as Camera3D).make_current()
				var path: PackedVector3Array = tunnel.get("path")
				var i := 70
				var dir := (path[i + 1] - path[i]).normalized()
				world.call("teleport", Transform3D(Basis.looking_at(Vector3(dir.x, 0, dir.z).normalized(), Vector3.UP), path[i] + Vector3.UP * 0.6))
			elif _settled() and ticks > 120 and frames > 12:
				tunnel.call("_start_load")
				_shoot("3_tunnel")
		3:
			if tunnel.get("town") != null and frames > 5:
				var c := map.town_at("Meriden")
				if map.scale_name != "full":
					c = tunnel.get("town").get("pad")[0] as Vector2
				world.call("teleport", Transform3D(Basis.IDENTITY, Vector3(c.x, map.height_at(c.x, c.y) + 3.0, c.y)))
				step = 4
				frames = 0
		4:
			if _settled() and frames > 30:
				var c2 := map.town_at("Meriden")
				if map.scale_name != "full":
					c2 = tunnel.get("town").get("pad")[0] as Vector2
				var hgt: float = {"full": 330.0, "story": 220.0}.get(map.scale_name, 110.0)
				var at := Vector3(c2.x - o.x, map.height_at(c2.x, c2.y), c2.y - o.y)
				cam2.look_at_from_position(at + Vector3(0, hgt, hgt * 0.9), at, Vector3.UP)
				cam2.make_current()
				step = 5
				frames = 0
		5:
			if frames > 12:
				_shoot("4_meriden")
		6:
			var c3 := map.town_at("Meriden")
			if map.scale_name != "full":
				c3 = tunnel.get("town").get("pad")[0] as Vector2
			var at3 := Vector3(c3.x - o.x, map.height_at(c3.x, c3.y), c3.y - o.y)
			if frames == 1:
				cam2.look_at_from_position(at3 + Vector3(34, 7, 30), at3 + Vector3(0, 5, 0), Vector3.UP)
			elif frames > 12:
				_shoot("5_street")
		7:
			var c4 := map.town_at("Meriden")
			if map.scale_name != "full":
				c4 = tunnel.get("town").get("pad")[0] as Vector2
			var at4 := Vector3(c4.x - o.x, map.height_at(c4.x, c4.y), c4.y - o.y)
			if frames == 1:
				var nw := Vector3(-0.8, 0, -1).normalized()
				cam2.look_at_from_position(at4 + Vector3.UP * 45.0 - nw * 40.0, at4 + nw * 600.0 + Vector3.UP * 40.0, Vector3.UP)
			elif frames > 12 and _settled():
				_shoot("6_hills")
		8:
			quit()
	return false
