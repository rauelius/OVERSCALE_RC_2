class_name HammerWave
extends Node3D
## (Nov 18, Rauel's Phase 5 batch 3; the rolling road reworked the same day)
## HAMMER OF TYRONE: Tyrone's hammer (only the model, a bit smaller than in
## Battlesville) appears over your car and slams the road just in front. The
## road itself then lifts into one big hump, about 3 m high and 12 m long,
## edge to edge, that rolls on along the track (and its bends, bridges and
## ramps) from ~20 m ahead for 17% of a lap at ~80 m/s, forward only: it
## rises fast and sinks away at the end. It
## looks like the track's own road (its surface, lines and all). A deep
## rumble travels with it, and the cameras it passes shake.
## It's solid for everyone: racers it rolls into on the road ride up it, are
## thrown and spin out (3 honeycombs; once each; a shield stops it, popped).
## A car that catches it from behind (yours too) bumps over it with a little
## air. Cars in the air are left alone. Where there's no road (a gap) it
## skips that bit. On a track whose route isn't a built road it's a plain
## road-coloured hump over the ground.

## (Rauel, Nov 18 evening) It starts about 20 m ahead of you and only ever
## rolls forward (the race's direction), at about 80 m/s, for 17% of a lap.
const START := 20.0
const LAP_SHARE := 0.17
const SPEED := 80.0
var _reach := 80.0
var _time := 1.0
const SWING := 0.35          # the hammer coming down
const HEIGHT := 3.0
const LENGTH := 12.0
const ROWS := 18             # along the hump
const COLS := 12             # across the road
const FALLBACK_WIDTH := 16.0
const RISE := 0.15           # seconds to full height
const SINK := 0.35           # seconds to sink away at the end

var owner_car: RCCar
var _t := 0.0
var _hammer: Node3D
var _slammed := false
var _dir := Vector3.FORWARD
var _route: Path3D           # the built road (RoadPath) or the plain route
var _road: RoadPath          # set when the route is a built road
var _len := 0.0
var _o0 := 0.0
var _sign := 1.0
var _hump: MeshInstance3D
var _mat: Material
var _rumble: AudioStreamPlayer3D
var _hit := {}               # cars thrown (once each)
var _bumped := {}            # cars that hopped over it from behind (once each)
var _last := {}              # car -> where it was along the wave last frame
var _front := 0.0


func launch(car: RCCar) -> void:
	owner_car = car
	add_to_group("hammer_waves")
	_build()
	_follow()
	Weapons.play_at(car.get_parent(), car.global_position, "hammer_wind", -2.0)


func _build() -> void:
	_hammer = Node3D.new()
	add_child(_hammer)
	var toy := SpecialModels.make("hammer", 7.0)
	if toy:
		_hammer.add_child(toy)
	else:
		var head := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(2.0, 2.0, 3.6)
		head.mesh = b
		head.material_override = Weapons.lit(Color(0.55, 0.35, 0.2))
		_hammer.add_child(head)


## Before the slam the hammer rides over the car.
func _follow() -> void:
	var b := owner_car.global_basis
	global_position = owner_car.global_position
	global_basis = Basis(b.x, Vector3.UP, b.x.cross(Vector3.UP)).orthonormalized()


func _physics_process(delta: float) -> void:
	_t += delta
	if not _slammed:
		if not is_instance_valid(owner_car):
			queue_free()
			return
		_follow()
		# Raised high behind, then swung down onto the road ahead.
		var k := clampf(_t / SWING, 0.0, 1.0)
		_hammer.position = Vector3(0, 4.5, -3.0)
		_hammer.rotation = Vector3(lerpf(-1.9, 0.0, k * k), PI * 0.5, 0)
		if k >= 1.0:
			_slam()
		return
	var run := _t - SWING
	# The hammer lifts away and shrinks out of the way.
	_hammer.scale = Vector3.ONE * maxf(1.0 - run * 2.5, 0.01)
	_front = START + minf(run / _time, 1.0) * _reach
	var amp := HEIGHT * clampf(run / RISE, 0.0, 1.0) * clampf((_time - run) / SINK, 0.0, 1.0)
	_shape(amp)
	if _rumble:
		_rumble.global_position = _point(_front - LENGTH * 0.5)
	_hit_cars(amp)
	_shake_cameras(amp)
	if run >= _time:
		queue_free()


func _slam() -> void:
	_slammed = true
	var b := owner_car.global_basis
	_dir = Vector3(-b.z.x, 0.0, -b.z.z).normalized()
	var origin := owner_car.global_position
	# Hammer stays where it hit.
	var hammer_at := _hammer.global_transform
	top_level = true
	_hammer.global_transform = hammer_at
	var rm := get_tree().get_first_node_in_group("race_manager")
	var route: Path3D = rm.get("main_route") if rm else null
	if route == null or route.curve == null or route.curve.point_count < 2:
		queue_free()
		return
	_route = route
	_road = route as RoadPath
	_len = _route.curve.get_baked_length()
	_o0 = _route.curve.get_closest_offset(_route.to_local(origin))
	# Always the race's way round (the route runs that way), never back
	# toward you.
	_sign = 1.0
	_reach = maxf(_len * LAP_SHARE, 60.0)
	_time = _reach / SPEED
	# The hump: the road's own surface material, or a plain road colour.
	_hump = MeshInstance3D.new()
	_hump.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_mat = _road_material()
	_route.add_child(_hump)
	_hump.transform = Transform3D.IDENTITY
	tree_exiting.connect(func():
		if is_instance_valid(_hump):
			_hump.queue_free())
	# The rumble travels with it.
	_rumble = AudioStreamPlayer3D.new()
	_rumble.stream = load("res://assets/sfx/rumble.wav")
	_rumble.bus = &"SFX"
	_rumble.volume_db = 6.0
	_rumble.unit_size = 30.0
	get_parent().add_child(_rumble)
	_rumble.global_position = origin
	_rumble.play()
	tree_exiting.connect(func():
		if is_instance_valid(_rumble):
			var r := _rumble
			if r.is_inside_tree():
				r.get_tree().create_timer(1.0).timeout.connect(r.queue_free)
			else:
				r.queue_free())
	for cam in get_tree().get_nodes_in_group("chase_camera"):
		if (cam as Node3D).global_position.distance_to(origin) < 30.0 and cam.has_method("shake"):
			cam.call("shake", 0.35)


func _road_material() -> Material:
	if _road:
		for c in _road.get_children():
			if c is MeshInstance3D and str(c.name).begins_with("RoadSurface"):
				var m := (c as MeshInstance3D).get_active_material(0)
				if m:
					return m
	var plain := StandardMaterial3D.new()
	plain.albedo_color = Color(0.2, 0.2, 0.22)
	plain.roughness = 0.9
	return plain


## A distance along the route, wrapped onto it (loops go round).
func _wrap(d: float) -> float:
	return fposmod(d, _len)


## Where the wave is, `s` metres on from where it started (world).
func _point(s: float) -> Vector3:
	return _route.to_global(_route.curve.sample_baked(_wrap(_o0 + s * _sign), true))


## Road frame at `s`: [centre, right, up] in the route's own space, and the
## width there.
func _frame(s: float) -> Array:
	var d := _wrap(_o0 + s * _sign)
	var p := _route.curve.sample_baked(d, true)
	var a := _route.curve.sample_baked(_wrap(d - 0.5), true)
	var b := _route.curve.sample_baked(_wrap(d + 0.5), true)
	var fwd := (b - a).normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	var up := right.cross(fwd).normalized()
	var w := _road.width_at(d) if _road else FALLBACK_WIDTH
	return [p, right, up, w, d]


## Rebuild the hump's mesh for this frame (`amp` = its height now).
func _shape(amp: float) -> void:
	if _hump == null:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var verts := []
	var any := false
	for i in ROWS + 1:
		var fi := float(i) / ROWS
		var s := _front - LENGTH + LENGTH * fi
		var fr := _frame(s)
		var gap := s < 0.0 or (_road and _road.is_gap_at(float(fr[4])))
		var row := []
		var bump := sin(PI * fi)
		bump *= bump
		for j in COLS + 1:
			var u := float(j) / COLS
			var across := (u - 0.5) * float(fr[3])
			var base: Vector3 = fr[0] + (fr[1] as Vector3) * across
			if _road == null:
				base = _ground_local(base)
			var edge := 1.0 - pow(absf(u * 2.0 - 1.0), 8.0)
			var h := 0.0 if gap else amp * bump * edge
			if h > 0.01:
				any = true
			row.append([base + (fr[2] as Vector3) * (h + 0.04), Vector2(u, float(fr[4])), float(fr[3])])
		verts.append(row)
	if not any:
		_hump.visible = false
		return
	_hump.visible = true
	for i in ROWS:
		for j in COLS:
			var q := [verts[i][j], verts[i][j + 1], verts[i + 1][j + 1], verts[i + 1][j]]
			# (Walking the route backward mirrors the grid: flip the winding.)
			for tri in ([[0, 2, 1], [0, 3, 2]] if _sign > 0.0 else [[0, 1, 2], [0, 2, 3]]):
				for k in tri:
					var v: Array = q[k]
					st.set_uv(v[1])
					st.set_uv2(Vector2(v[2], 0.0))
					st.add_vertex(v[0])
	st.generate_normals()
	st.set_material(_mat)
	_hump.mesh = st.commit()


## Ground under a point in the route's space (plain routes over terrain).
func _ground_local(p: Vector3) -> Vector3:
	var g := _route.to_global(p)
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(g + Vector3.UP * 6.0, g + Vector3.DOWN * 12.0)
	var ex: Array[RID] = []
	for c in Weapons.cars(get_tree()):
		ex.append((c as CollisionObject3D).get_rid())
	q.exclude = ex
	var hit := space.intersect_ray(q)
	return _route.to_local(hit.position) if not hit.is_empty() else p


## How far on from the start a car at `p` is (negative: behind), and how far
## it is from the road's middle.
func _along(p: Vector3) -> float:
	var o := _route.curve.get_closest_offset(_route.to_local(p))
	var d := (o - _o0) * _sign
	return fposmod(d + _len * 0.5, _len) - _len * 0.5


func _hit_cars(amp: float) -> void:
	if amp < 0.5:
		return
	for c in Weapons.cars(get_tree()):
		var o := c as RCCar
		var s := _along(o.global_position)
		var was: float = _last.get(o, s)
		_last[o] = s
		if not o.is_on_floor():
			continue   # (in the air: left alone)
		var fr := _frame(s)
		var mid := _route.to_global(fr[0])
		var off := o.global_position - mid
		if Vector2(off.x, off.z).length() > float(fr[3]) * 0.5 + 1.0 or absf(off.y) > 6.0:
			continue
		if s > _front - LENGTH and s <= _front:
			if was > _front - 1.5 and o != owner_car and not _hit.has(o) and not _bumped.has(o):
				# The front rolled into it: up the hump, thrown, spun.
				_hit[o] = true
				if o.take_hit(-1.0, true, false, owner_car if is_instance_valid(owner_car) else null):
					o.toss_up(10.0)
					if is_instance_valid(owner_car):
						owner_car.scored_hit.emit()
			elif not _hit.has(o) and not _bumped.has(o) and s < _front - LENGTH * 0.5:
				# Caught it from behind: bump over it, a little air.
				_bumped[o] = true
				o.toss_up(4.5)


## The road roll's front is within `reach` m behind `car` on the route,
## coming for it (the AI's cue for a Springy jump).
func front_near(car: RCCar, reach: float) -> bool:
	if not _slammed or _route == null:
		return false
	var s := _along(car.global_position)
	return s > _front and s - _front < reach


func _shake_cameras(amp: float) -> void:
	if amp < 0.5:
		return
	var at := _point(_front - LENGTH * 0.5)
	for cam in get_tree().get_nodes_in_group("chase_camera"):
		var d := (cam as Node3D).global_position.distance_to(at)
		if d < 22.0 and cam.has_method("shake"):
			cam.call("shake", lerpf(0.3, 0.05, d / 22.0))
