class_name RopeBridge
extends Node3D
## An old wooden rope bridge across a gully, carrying the road between two
## points. Planks are separate pieces so they can shake, break and fall.
##   mode "shake"    - safe; bounces and sways while cars are on it
##   mode "break"    - some weak planks drop out after cars pass over them
##                     (they grow back a little later)
##   mode "collapse" - from lap 2 the middle falls away: the last planks
##                     before the hole tilt up into a kicker, so carry speed
##                     and jump it
## Built by the track generator with setup(points, width).

@export var mode := "shake"
@export var width := 9.0
@export var plank_length := 1.25
## collapse: which part falls (fractions along the bridge).
@export var hole_from := 0.46
@export var hole_to := 0.6
## collapse: the ramp before the hole (fraction of the bridge, degrees).
@export var kicker_len := 0.12
@export var kicker_angle := 12.0
@export var collapse_lap := 2
## (Nov 28, Rauel: Jeremy Swamp "too easy to fall off the wooden bridges")
## The rails are solid: a wall along each rope, up to its height, that cars
## slide along. Off elsewhere (Cheshire's and Falcon Field's stay open).
@export var solid_rails := false
## Respawn anything that falls into the gully below.
@export var gully_catch := true

## The road centre line across (world positions; set by setup()).
@export var points := PackedVector3Array()
var _planks: Array[Dictionary] = []   # {body, mesh, rest: Transform3D, k: 0..1, weak, gone_left}
var _ropes: Array[MeshInstance3D] = []
var _t := 0.0
var _collapsed := false
var _shake := 0.0


func setup(pts: PackedVector3Array, w: float) -> void:
	points = pts
	width = w


func _ready() -> void:
	if points.size() < 2:
		return
	var total := 0.0
	for i in points.size() - 1:
		total += points[i].distance_to(points[i + 1])
	if gully_catch:
		_add_gully_catch(total)
	var n := int(total / plank_length)
	var wood := [Weapons.lit(Color(0.45, 0.31, 0.18)), Weapons.lit(Color(0.38, 0.26, 0.15)), Weapons.lit(Color(0.5, 0.36, 0.22))]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name)
	for k in n:
		var a := float(k) / n
		var b := float(k + 1) / n
		var p0 := _at(a * total)
		var p1 := _at(b * total)
		var mid := (p0 + p1) * 0.5
		var fwd := (p1 - p0).normalized()
		var right := fwd.cross(Vector3.UP).normalized()
		var up := right.cross(fwd).normalized()
		var xf := Transform3D(Basis(right, up, -fwd), mid)
		xf = xf.rotated_local(Vector3.UP, rng.randf_range(-0.04, 0.04))   # a little warped
		var body := StaticBody3D.new()
		body.set_meta("surface", "wood")
		body.transform = xf
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		var len := p0.distance_to(p1) * 0.92
		box.size = Vector3(width, 0.25, len)
		cs.shape = box
		cs.position.y = -0.12
		body.add_child(cs)
		var mesh := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(width * rng.randf_range(0.92, 1.0), 0.22, len)
		mesh.mesh = bm
		mesh.position.y = -0.11
		mesh.material_override = wood[rng.randi() % wood.size()]
		body.add_child(mesh)
		add_child(body)
		var weak := mode == "break" and rng.randf() < 0.28 and k > 3 and k < n - 4
		var center := (a + b) * 0.5
		_planks.append({"body": body, "mesh": mesh, "shape": cs, "rest": xf, "k": center, "weak": weak, "fall": -1.0, "regrow": -1.0, "crack": -1.0})
	# Rails: posts at both ends and every few metres, rope along the top.
	var post_mat := Weapons.lit(Color(0.32, 0.22, 0.12))
	var rope_mat := Weapons.lit(Color(0.75, 0.66, 0.45))
	for side: float in [-1.0, 1.0]:
		var prev := Vector3.ZERO
		var steps := maxi(int(total / 4.0), 2)
		for s in steps + 1:
			var d := total * float(s) / steps
			var p := _at(d)
			var f := (_at(minf(d + 0.5, total)) - _at(maxf(d - 0.5, 0.0))).normalized()
			var right := f.cross(Vector3.UP).normalized()
			var base := p + right * side * (width * 0.5 + 0.2)
			if s == 0 or s == steps or s % 2 == 0:
				var post := MeshInstance3D.new()
				var c := CylinderMesh.new()
				c.top_radius = 0.16
				c.bottom_radius = 0.2
				c.height = 2.6 if (s == 0 or s == steps) else 1.5
				post.mesh = c
				post.material_override = post_mat
				post.position = base + Vector3(0, c.height * 0.5 - 0.3, 0)
				post.rotation.z = randf_range(-0.12, 0.12)   # leaning posts
				add_child(post)
			var top := base + Vector3(0, 1.1, 0)
			if s > 0:
				var rope := MeshInstance3D.new()
				var rc := CylinderMesh.new()
				rc.top_radius = 0.05
				rc.bottom_radius = 0.05
				rc.height = prev.distance_to(top)
				rope.mesh = rc
				rope.material_override = rope_mat
				rope.position = (prev + top) * 0.5
				var dir := (top - prev).normalized()
				var axis := Vector3.UP.cross(dir)
				if axis.length() > 0.001:
					rope.basis = Basis(axis.normalized(), Vector3.UP.angle_to(dir))
				add_child(rope)
				_ropes.append(rope)
				if solid_rails:
					_rail_wall(prev, top)
			prev = top


## A thin wall under one stretch of rope, from below the deck to the rope.
func _rail_wall(a: Vector3, b: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "RailWall"
	body.set_meta("surface", "wood")
	var mid := (a + b) * 0.5
	var f := b - a
	f.y = 0.0
	if f.length() < 0.05:
		return
	body.transform = Transform3D(Basis.looking_at(f.normalized(), Vector3.UP), mid + Vector3(0, -0.7, 0))
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.3, 2.2, a.distance_to(b) + 0.3)
	cs.shape = box
	body.add_child(cs)
	add_child(body)


## Anything that falls off the bridge into the gully goes back to its last
## checkpoint (otherwise a car could sit stuck down there).
func _add_gully_catch(total: float) -> void:
	var a := points[0]
	var b := points[points.size() - 1]
	var mid := (a + b) * 0.5
	var fwd := Vector3(b.x - a.x, 0.0, b.z - a.z).normalized()
	var area := Area3D.new()
	area.name = "GullyCatch"
	area.collision_layer = 0
	area.collision_mask = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width + 30.0, 18.0, total + 4.0)
	cs.shape = box
	area.add_child(cs)
	add_child(area)
	area.global_transform = Transform3D(Basis.looking_at(fwd, Vector3.UP), mid + Vector3.DOWN * 13.5)
	area.body_entered.connect(func(body):
		if body is RCCar:
			(body as RCCar).respawn())


func _at(d: float) -> Vector3:
	var acc := 0.0
	for i in points.size() - 1:
		var seg := points[i].distance_to(points[i + 1])
		if acc + seg >= d:
			return points[i].lerp(points[i + 1], (d - acc) / maxf(seg, 0.0001))
		acc += seg
	return points[points.size() - 1]


func _physics_process(delta: float) -> void:
	_t += delta
	# Who's on the bridge?
	var on := 0
	var cars := Weapons.cars(get_tree())
	for c in cars:
		var car := c as RCCar
		if _near_line(car.global_position) < width * 0.6:
			on += 1
			if mode == "break":
				_crack_under(car.global_position)
	_shake = move_toward(_shake, clampf(on * 0.6, 0.0, 1.0), delta * 3.0)
	if mode == "collapse" and not _collapsed and Weapons.race_lap(get_tree()) >= collapse_lap:
		_collapse()
	for pl in _planks:
		var body: StaticBody3D = pl.body
		if pl.crack >= 0.0:
			pl.crack -= delta
			(pl.mesh as Node3D).rotation.x = sin(_t * 50.0) * 0.05   # creaking
			if pl.crack < 0.0:
				_drop(pl, 10.0)
		if pl.fall >= 0.0:
			# Falling (or fallen): tumble down into the gully, then vanish.
			pl.fall += delta
			if pl.fall < 2.5:
				var dropped: Transform3D = pl.rest
				dropped.origin += Vector3.DOWN * (0.5 * 30.0 * pl.fall * pl.fall)
				body.transform = dropped.rotated_local(Vector3.RIGHT, pl.fall * 3.0)
			else:
				(pl.mesh as Node3D).visible = false
			if pl.regrow >= 0.0:
				pl.regrow -= delta
				if pl.regrow <= 0.0:
					_restore(pl)
			continue
		# Shake: planks bob and roll a little (looks only; the road stays put).
		var wob := sin(_t * 17.0 + pl.k * 40.0) * 0.06 * _shake + sin(_t * 3.0) * 0.03 * _shake
		(pl.mesh as Node3D).position.y = -0.11 + wob
		(pl.mesh as Node3D).rotation.z = sin(_t * 9.0 + pl.k * 20.0) * 0.03 * _shake
	for i in _ropes.size():
		_ropes[i].position.y += sin(_t * 6.0 + i) * 0.004 * _shake


func _near_line(p: Vector3) -> float:
	var best := 999.0
	for i in points.size() - 1:
		var q := Geometry3D.get_closest_point_to_segment(p, points[i], points[i + 1])
		best = minf(best, q.distance_to(p))
	return best


func _crack_under(p: Vector3) -> void:
	for pl in _planks:
		if pl.weak and pl.fall < 0.0 and pl.crack < 0.0 and (pl.body as Node3D).global_position.distance_to(p) < plank_length * 1.5:
			# It holds for this car... and drops out a moment later.
			pl.crack = 0.45
			Weapons.play_at(self, p, "land", -12.0)


func _in_hole(k: float) -> bool:
	return k >= hole_from and k <= hole_to


func _collapse() -> void:
	_collapsed = true
	Weapons.play_at(self, _at(0.0), "rumble", 2.0)
	var total := _length()
	var kick := hole_from - kicker_len
	var angle := deg_to_rad(kicker_angle)
	for pl in _planks:
		if _in_hole(pl.k):
			_drop(pl, -1.0)
		elif pl.k > kick and pl.k < hole_from:
			# The last planks before the hole bend up into one smooth ramp,
			# hinged where the kicker starts (all on one plane: no steps).
			var b: StaticBody3D = pl.body
			var xf: Transform3D = pl.rest
			var along := (float(pl.k) - kick) * total
			xf = xf.rotated_local(Vector3.RIGHT, angle)
			xf.origin += Vector3.UP * along * tan(angle)
			b.transform = xf


func _length() -> float:
	var total := 0.0
	for i in points.size() - 1:
		total += points[i].distance_to(points[i + 1])
	return total


## Make a plank fall; it grows back after `regrow` seconds (-1 = never).
func _drop(pl: Dictionary, regrow: float) -> void:
	pl.fall = 0.0
	pl.regrow = regrow
	(pl.shape as CollisionShape3D).set_deferred("disabled", true)


func _restore(pl: Dictionary) -> void:
	var body: StaticBody3D = pl.body
	body.transform = pl.rest
	(pl.mesh as Node3D).visible = true
	(pl.shape as CollisionShape3D).set_deferred("disabled", false)
	pl.fall = -1.0
	pl.regrow = -1.0
