class_name RaceOverview
extends Node3D
## After the race (Rauel, Oct 16): the cars are gone and slow cameras show
## the empty track behind the results (and again after the replay), with
## the Cinematic Camera Kit (addons/cinematic_camera):
##   "map"    - a slow circle high over the whole track (outdoor tracks);
##   "finish" - a slow sweep across the start/finish line and the track's
##              sign over it, side to side (always the sign's front).
## They take turns. Indoor tracks (a roof over the middle) only get "finish".

## Tracks whose map circle doesn't work (checked on all 25, Oct 16): walls
## or a glass roof all round, or fog so thick the road doesn't show.
const FINISH_ONLY := ["dirt_stadium", "meriden_square", "dudleytown", "jeremy_swamp_road", "hammonasset_beach"]

## Seconds per shot.
const MAP_TIME := 26.0
const FINISH_TIME := 18.0

var _rig: CinematicRig
var _center: Marker3D
var _line: Marker3D
var _map_height := 0.0
var _map_radius := 0.0
var _has_map := true
var _turn := 0
var _sweep := 1.0


## Sets up over `route` (the main road); `finish` is the start/finish line,
## facing the way the cars drive.
func start(route: Path3D, finish: Transform3D, track_id := "") -> void:
	UltraLook.set_view(get_tree(), "overview")   # (Ultra: a stronger far blur on its own tracks)
	var pts := PackedVector3Array()
	if route and route.curve and route.curve.get_baked_length() > 0.0:
		var c := route.curve
		for i in 64:
			pts.append(route.to_global(c.sample_baked(c.get_baked_length() * i / 64.0)))
	if pts.is_empty():
		pts.append(finish.origin)
	var box := AABB(pts[0], Vector3.ZERO)
	for p in pts:
		box = box.expand(p)
	var center := box.get_center()
	var size := maxf(box.size.x, box.size.z)
	var space := get_world_3d().direct_space_state
	# Indoors (something overhead in the middle): no map circle.
	var roof := space.intersect_ray(PhysicsRayQueryParameters3D.create(center + Vector3.UP * 3.0, center + Vector3.UP * 120.0, 0xFFFFFFFF))
	_has_map = roof.is_empty() and not track_id in FINISH_ONLY
	# (Aim at the ground in the middle, not into a hill under it.)
	var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(center + Vector3.UP * 800.0, center + Vector3.DOWN * 200.0, 1))
	if not down.is_empty() and (down.position as Vector3).y > center.y:
		center.y = (down.position as Vector3).y
	center.y += 2.0
	_center = Marker3D.new()
	_center.name = "OverviewCenter"
	add_child(_center)
	_center.global_position = center
	_map_radius = clampf(size * 0.55, 50.0, 260.0)
	_map_height = _clear_height(center, _map_radius, clampf(size * 0.33, 35.0, 160.0) + (box.end.y - center.y))
	if _map_height < 0.0:
		_has_map = false   # (walls all round: an arena)
	_line = Marker3D.new()
	_line.name = "OverviewFinish"
	add_child(_line)
	var fwd := -finish.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	_line.global_transform = Transform3D(Basis.looking_at(fwd, Vector3.UP), finish.origin + Vector3.UP * 3.0)
	_rig = CinematicRig.new()
	_rig.name = "OverviewCamera"
	add_child(_rig)
	UltraLook.lend(get_tree(), _rig.camera)   # (Ultra: the overview shows the track's far blur)
	_rig.camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # (it moves every frame)
	_rig.shot_finished.connect(func(_s): _next())
	_next()


func _next() -> void:
	_turn += 1
	var s := CinematicShot.new()
	s.motion = CinematicShot.Motion.ORBIT
	s.easing = CinematicShot.Easing.SINE
	s.far_clip = 5000.0
	s.aim_offset = Vector3.ZERO
	if _has_map and _turn % 2 == 1:
		s.label = "Map"
		_rig.target = _center
		s.relative_to_target = false
		s.start_offset = Vector3(0, _map_height, _map_radius).rotated(Vector3.UP, _turn * 1.9)
		s.arc_degrees = 110.0
		s.duration = MAP_TIME
		s.easing = CinematicShot.Easing.LINEAR
		s.start_fov = 50.0
	else:
		# Before the line (where the grid was), looking at the sign's
		# front, sweeping from one side to the other; back the next time.
		s.label = "Finish line"
		_rig.target = _line
		s.relative_to_target = true
		# (Narrow, over the road: trees beside it mustn't fill the frame.)
		s.start_offset = Vector3(0, 7.0, 21.0).rotated(Vector3.UP, deg_to_rad(-25.0) * _sweep)
		s.arc_degrees = 50.0 * _sweep
		_sweep = -_sweep
		s.duration = FINISH_TIME
		s.start_fov = 52.0
	s.end_fov = s.start_fov
	_rig.play(s, 0.0)


## Raises the circle (a little) when a hill or a tower stands between the
## camera and the middle of the track; -1 if it's still blocked (walls).
func _clear_height(center: Vector3, radius: float, height: float) -> float:
	var space := get_world_3d().direct_space_state
	for _try in 3:
		var blocked := 0
		for k in 16:
			var a := TAU * k / 16.0
			var cam := center + Vector3(sin(a) * radius, height, cos(a) * radius)
			if not space.intersect_ray(PhysicsRayQueryParameters3D.create(cam, center, 0xFFFFFFFF)).is_empty():
				blocked += 1
		if blocked <= 1:
			return height
		height *= 1.3
	return -1.0


## Held still while the replay plays (Oct 23, Rauel: "the cars vanished
## after a wide shot": its next shot took the camera off the replay).
func hold(on: bool) -> void:
	if _rig:
		_rig.pause(on)


## Back on the overview (after the replay).
func resume() -> void:
	if _rig and _rig.camera:
		_rig.camera.make_current()


func camera() -> Camera3D:
	return _rig.camera if _rig else null
