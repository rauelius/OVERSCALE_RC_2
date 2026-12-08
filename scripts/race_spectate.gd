class_name RaceSpectate
extends Node
## Online, over the line before the others (Oct 18, Rauel: "whoever
## finishes gets to view the other racers racing using the replay camera"):
## instead of sitting on your parked car, you watch the ones still racing
## through TV-style cameras, the replay's (Rauel's Cinematic Camera Kit,
## addons/cinematic_camera). The replay knows what comes next; this is live,
## so it keeps to the shots that work without knowing: the chase, low beside
## the car, leading it, a two-shot when someone's alongside, and a trackside
## camera set up down the road (where the route says the car is heading).
##
## It watches the other players first (that's who you're waiting for), then
## the AI racers. Left / right (steering, or the d-pad) changes racer; the
## right stick swings the chase camera round. When the racer you're
## watching finishes it stays on them a moment, then moves on; untouched, it
## also moves between racers now and then. RaceManager starts it a moment
## after you finish and stops it when the race is over (the results).

## Seconds on one racer before moving on (if you haven't picked one).
const STAY := 14.0
## After the watched racer finishes: seconds on them before moving on.
const AFTER_FINISH := 2.5
const ORDER := ["chase", "trackside", "chase", "low", "chase", "leading", "chase", "rival"]

var active := false
var watching: RCCar
var rm: Node                      ## the RaceManager (its `racers`, place_of())
## (Tests) each camera used: "kind:racer".
var shots_used: Array[String] = []
var _world: Node3D
var _prefix := ""
var _rig: CinematicRig
var _mark: Marker3D
var _old_cam: Camera3D
var _overlay: CanvasLayer
var _name: Label
var _info: Label
var _shot := ""
var _shot_t := 0.0
var _shot_len := 0.0
var _cycle := 0
var _side := 1.0
var _lost_t := 0.0
var _on_car_t := 0.0
var _picked := false
var _done_t := -1.0
var _orbit := 0.0
var _chase_base := Vector3.ZERO
var _last_p := Vector3.INF


func start(manager: Node, world: Node3D, prefix := "") -> void:
	if active:
		return
	rm = manager
	_world = world
	_prefix = prefix
	var first := _candidates()
	if first.is_empty():
		return
	active = true
	_old_cam = world.get_viewport().get_camera_3d()
	_mark = Marker3D.new()
	_mark.name = "SpectateCameraMark"
	world.add_child(_mark)
	_rig = CinematicRig.new()
	_rig.name = "SpectateCamera"
	_rig.process_priority = 10
	_rig.follow_response = 7.0
	_rig.collision_enabled = true
	_rig.collision_mask = 1
	_rig.collision_radius = 0.35
	world.add_child(_rig)
	UltraLook.lend(get_tree(), _rig.camera)   # (Ultra: the same far blur as the race)
	_rig.camera.far = 3000.0
	_rig.camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for r in rm.racers:
		if is_instance_valid(r.car):
			_rig.collision_exclusions.append((r.car as RCCar).get_rid())
	_overlay = CanvasLayer.new()
	_overlay.layer = 20
	add_child(_overlay)
	var box := PRUI.panel(_overlay, Rect2(0, 0, 560, 96), PRUI.PANEL, PRUI.LINE, PRUI.SKEW)
	box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	box.offset_left = -280
	box.offset_right = 280
	box.offset_top = -190
	box.offset_bottom = -94
	box.modulate.a = 0.92
	PRUI.tab(box, "WATCHING", Vector2(-6, -16), 20)
	_name = PRUI.label(box, "", 34, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_name.position = Vector2(0, 14)
	_name.size.x = 560
	_info = PRUI.label(box, "", 19, "heavy", Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_CENTER)
	_info.position = Vector2(0, 58)
	_info.size.x = 560
	_watch(first[0])


func stop() -> void:
	if not active:
		return
	active = false
	if is_instance_valid(_rig):
		_rig.stop(false)
		_rig.queue_free()
	if is_instance_valid(_mark):
		_mark.queue_free()
	if is_instance_valid(_overlay):
		_overlay.queue_free()
	if is_instance_valid(_old_cam):
		_old_cam.make_current()
	watching = null


## Who can be watched: still racing, other players first, then by place.
func _candidates() -> Array[RCCar]:
	var people: Array = []
	var bots: Array = []
	for r in rm.racers:
		var c = r.car
		if not is_instance_valid(c) or float(r.finish_time) >= 0.0 or bool(r.get("left", false)):
			continue
		if int(r.get("human", -1)) >= 0:
			continue   # (you: you've finished)
		(people if bool(r.get("net_human", false)) else bots).append(c)
	var by_place := func(a, b): return int(rm.place_of(a)) < int(rm.place_of(b))
	people.sort_custom(by_place)
	bots.sort_custom(by_place)
	var out: Array[RCCar] = []
	for c in people + bots:
		out.append(c as RCCar)
	return out


func _racer_of(c: RCCar) -> Dictionary:
	for r in rm.racers:
		if r.car == c:
			return r
	return {}


func _watch(c: RCCar) -> void:
	watching = c
	_on_car_t = 0.0
	_done_t = -1.0
	_orbit = 0.0
	_shot = ""
	_cycle = 0
	_last_p = Vector3.INF
	_next_shot()


## Next / previous racer still out there (dir 1 / -1).
func _step(dir: int) -> void:
	var list := _candidates()
	if list.is_empty():
		return
	var i := list.find(watching)
	_watch(list[posmod(i + dir, list.size())] if i >= 0 else list[0])


func _process(delta: float) -> void:
	if not active:
		return
	if not is_instance_valid(watching):
		var list := _candidates()
		if list.is_empty():
			return
		_watch(list[0])
	if Input.is_action_just_pressed(_prefix + "steer_right") or Input.is_action_just_pressed("ui_right"):
		_picked = true
		_step(1)
	elif Input.is_action_just_pressed(_prefix + "steer_left") or Input.is_action_just_pressed("ui_left"):
		_picked = true
		_step(-1)
	_on_car_t += delta
	var r := _racer_of(watching)
	var finished := r.is_empty() or float(r.finish_time) >= 0.0 or bool(r.get("left", false))
	if finished:
		if _done_t < 0.0:
			_done_t = 0.0
		_done_t += delta
		if _done_t > AFTER_FINISH and not _candidates().is_empty():
			_picked = false
			_step(1)
			return
	elif not _picked and _on_car_t > STAY and _candidates().size() > 1:
		_step(1)
		return
	_direct(delta)
	_update_label(r)


func _update_label(r: Dictionary) -> void:
	_name.text = str(r.get("name", "")).to_upper()
	var bits: Array[String] = []
	if float(r.get("finish_time", -1.0)) >= 0.0:
		bits.append("FINISHED  " + Records.format_time(float(r.finish_time)))
	elif not r.is_empty():
		bits.append(RaceHUD.ordinal(int(rm.place_of(watching))).to_upper())
		if int(rm.laps) > 0:
			bits.append("LAP %d/%d" % [mini(int(r.laps_done) + 1, int(rm.laps)), int(rm.laps)])
	if _candidates().size() > 1:
		bits.append("◀ ▶  CHANGE RACER")
	_info.text = "   ·   ".join(bits)


# ------------------------------------------------------------ the cameras

func _shot_base(label: String, seconds: float) -> CinematicShot:
	var s := CinematicShot.new()
	s.label = label
	s.duration = seconds
	s.easing = CinematicShot.Easing.SINE
	s.aim_offset = Vector3(0, 0.6, 0)
	s.far_clip = 3000.0
	s.near_clip = 0.05
	return s


func _clear(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	q.exclude = _rig.collision_exclusions
	return _rig.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## The car's flat forward (its motion, or its nose when slow).
func _fwd() -> Vector3:
	var v := watching.velocity
	v.y = 0.0
	if v.length() < 2.0:
		v = -watching.global_basis.z
		v.y = 0.0
	return v.normalized() if v.length() > 0.01 else Vector3.FORWARD


## Where the car will be in about `ahead_s` seconds: along the track's
## route if there is one (so corners are followed), else straight on.
func _ahead(ahead_s: float) -> Vector3:
	var p := watching.global_position
	var dist := maxf(watching.velocity.length(), 8.0) * ahead_s
	var route := rm.get("main_route") as Path3D
	if route and route.curve and route.curve.get_baked_length() > 1.0:
		var cv := route.curve
		var off := cv.get_closest_offset(route.to_local(p))
		var probe := route.to_global(cv.sample_baked(fposmod(off + 2.0, cv.get_baked_length())))
		var sgn := 1.0 if (probe - route.to_global(cv.sample_baked(off))).dot(_fwd()) >= 0.0 else -1.0
		var o := off + dist * sgn
		o = fposmod(o, cv.get_baked_length()) if int(rm.laps) > 0 else clampf(o, 0.0, cv.get_baked_length())
		return route.to_global(cv.sample_baked(o))
	return p + _fwd() * dist


## A spot beside the road ahead with a clear view (null if none).
func _trackside_spot(side_m: float, up_m: float) -> Variant:
	var p := _ahead(2.4)
	var fwd := _fwd()
	var right := fwd.cross(Vector3.UP).normalized()
	for sgn in [_side, -_side]:
		var spot: Vector3 = p + right * side_m * sgn + Vector3.UP * up_m + fwd * 2.0
		var now := watching.global_position + Vector3.UP * 0.8
		if _clear(spot, p + Vector3.UP * 0.8) and _clear(spot, now):
			_side = -sgn
			return spot
	return null


## Which side has room for the low shot now (1 / -1, 0 none).
func _low_side() -> float:
	var p := watching.global_position + Vector3.UP * 0.45
	var right := watching.global_basis.x
	right.y = 0.0
	right = right.normalized() if right.length() > 0.1 else Vector3.RIGHT
	for sgn in [-_side, _side]:
		if _clear(p + right * 3.0 * sgn, p):
			return sgn
	return 0.0


## Another car within 8 m (or null).
func _rival() -> RCCar:
	var best: RCCar = null
	var best_d := 8.0
	for r in rm.racers:
		var c = r.car
		if c == watching or not is_instance_valid(c):
			continue
		var d := (c as RCCar).global_position.distance_to(watching.global_position)
		if d < best_d:
			best_d = d
			best = c
	return best


func _next_shot() -> void:
	_rig.aim_target = null
	_rig.framing_targets.clear()
	_rig.target = watching
	var kind: String = ORDER[_cycle % ORDER.size()] if _shot != "" else "chase"
	_cycle += 1
	var rival := _rival()
	if kind == "rival" and rival == null:
		kind = "low"
	if watching.is_grinding and kind != "chase":
		kind = "low"
	var spot = null
	if kind == "trackside":
		spot = _trackside_spot(9.0, 2.4)
		if spot == null:
			kind = "low"   # (no clear spot down the road: something else than another chase)
	if kind == "low":
		var side := _low_side()
		if side == 0.0:
			kind = "leading"
		else:
			_side = side
	var s: CinematicShot
	var blend := 0.0
	match kind:
		"low":
			s = _shot_base("Low beside", 3.5)
			s.follow_target = true
			s.motion = CinematicShot.Motion.TRANSLATE
			s.start_offset = Vector3(3.0 * _side, 0.35, 2.0)
			s.end_offset = Vector3(2.4 * _side, 0.45, -1.0)
			s.aim_offset = Vector3(0, 0.45, -1.0)
			s.start_fov = 60.0
		"leading":
			s = _shot_base("Leading", 3.5)
			s.follow_target = true
			s.start_offset = Vector3(0.8, 1.2, -7.5)
			s.start_fov = 50.0
		"rival":
			s = _shot_base("Two shot", 4.0)
			s.follow_target = true
			s.frame_group = true
			s.group_subject_radius = 1.6
			s.frame_fill = 0.75
			s.start_offset = Vector3(2.5 * _side, 3.0, 8.0)
			_rig.framing_targets = [rival]
			s.start_fov = 55.0
		"trackside":
			_mark.global_position = spot
			_rig.target = _mark
			_rig.aim_target = watching
			s = _shot_base("Trackside", 4.5)
			s.relative_to_target = false
			s.start_offset = Vector3.ZERO
			s.aim_offset = Vector3.ZERO
			s.start_fov = 50.0
			s.end_fov = 38.0
			s.easing = CinematicShot.Easing.LINEAR
	if s == null:
		kind = "chase"
		s = _shot_base("Chase", 6.0)
		s.follow_target = true
		_chase_base = Vector3(0, 2.4, 6.5)
		s.start_offset = _chase_base
		s.aim_offset = Vector3(0, 0.7, -3.0)
		s.start_fov = 62.0
		blend = 0.0 if _shot == "" else 0.35
	_shot = kind
	_shot_t = 0.0
	_lost_t = 0.0
	_shot_len = s.duration
	shots_used.append("%s:%s" % [kind, str(_racer_of(watching).get("name", "?"))])
	_rig.play(s, blend)


func _direct(delta: float) -> void:
	_shot_t += delta
	if _shot == "chase":
		var sx := Input.get_action_strength(_prefix + "cam_right") - Input.get_action_strength(_prefix + "cam_left")
		if absf(sx) > 0.1:
			_orbit = clampf(_orbit + sx * 2.2 * delta, -PI, PI)
			_shot_t = minf(_shot_t, 1.0)
		else:
			_orbit = move_toward(_orbit, 0.0, 1.5 * delta)
		if _rig._shot:
			_rig._shot.start_offset = _chase_base.rotated(Vector3.UP, _orbit)
	# Lost sight of the car (a wall, a hill, the underside of a bridge it
	# drove up onto: Oct 18, the chase was left under a raised road), or
	# the car jumped (a rescue): straight to a fresh chase behind it.
	var p := watching.global_position + Vector3.UP * 0.8
	var cam := _rig.camera.global_position
	var lost := not _clear(cam, p) or cam.distance_to(p) > 70.0
	_lost_t = _lost_t + delta if lost else 0.0
	var jumped := _last_p != Vector3.INF and _last_p.distance_to(watching.global_position) > 12.0
	_last_p = watching.global_position
	if jumped or (_shot_t > 0.5 and _lost_t > 0.4):
		_shot = ""   # (the next is a chase, cut not blended)
		_next_shot()
		return
	if _shot_t >= _shot_len:
		_next_shot()
