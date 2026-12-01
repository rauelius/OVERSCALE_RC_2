extends Camera3D
## Chase camera that follows the car from behind.
##
## It trails behind smoothly instead of being glued to the car, which makes
## turns and drifts feel much better. It also slowly rolls to match the
## car's "up", so when you drive up a wall or around a loop the world turns
## and your controls still feel normal. The field of view widens as you go
## faster, which sells the sense of speed.
##
## The right stick swings the camera round the car (it springs back when you
## let go); clicking the right stick (or holding C) looks back at the front
## of your car. Anything that comes between the camera and the car fades out
## so you never lose sight of it, and road or ground in the way pulls the
## camera in instead.

## The car to follow. Set this in the Inspector.
@export var target: RCCar
var _gum_extra := 0.0
## How far behind the car the camera sits.
@export var distance := 7.0
## How high above the car (along the car's up) the camera sits.
@export var height := 2.6
## How quickly the camera catches up. Higher = tighter.
@export var follow_speed := 7.0
## How quickly the camera rolls to match the car on walls and loops.
@export var roll_speed := 6.0
## Field of view when standing still.
@export var base_fov := 70.0
## Field of view at full boost speed.
@export var fast_fov := 88.0
## How far the right stick swings the camera (radians, full tilt).
@export var orbit_yaw := 2.4
@export var orbit_pitch := 0.55
## How see-through things in the way become (0 = solid, 1 = gone).
@export var fade_amount := 0.78

var _cam_up := Vector3.UP
var _back := Vector3.BACK
var _pos := Vector3.ZERO       # the smoothed "behind the car" spot, before orbit
var _yaw := 0.0
var _pitch := 0.0
var _looking_back := false
var _shake := 0.0              # set by shake(); decays
var _shake_t := 0.0
var _shake_fade := 1.5         # metres a second it dies down
var _was_mega := false
var _was_turbo := false

# See-through: every mesh that could get in the way, bucketed by area.
const CELL := 24.0
var _grid := {}                # Vector2i -> Array[GeometryInstance3D]
var _movers: Array = []        # meshes on moving things (checked every time)
var _grid_ready := false
var _tri := {}                 # Mesh RID -> TriangleMesh
var _faded := {}               # GeometryInstance3D -> current fade
var _wanted := {}
var _tick := 0
var _prof := OS.has_environment("CAM_PROF")
var _prof_us := 0
var _prof_n := 0
var _grid_count := 0

## Scripts that move their meshes about; their meshes are always tested
## (the grid only knows where things were at the start).
const MOVING_SCRIPTS := ["airliner", "mover", "hammer", "spinner", "flipper", "press",
	"drawbridge", "falling_beam", "falling_chip", "whale_breach", "giant_snake",
	"boulder_run", "traffic", "swimmers", "pontoon", "rope_bridge", "leaf_spring",
	"tide", "fire_arm", "snake_critter", "bumper", "roulette", "football_toss",
	"animatronic", "cannon_shot", "breakable_prop", "volcano", "pinball_run", "fire_jet"]


func _ready() -> void:
	# Ignore the parent's movement; we position ourselves every frame.
	top_level = true
	add_to_group("chase_camera")
	# Races sit closer behind the car for more sense of speed (Oct 11,
	# Rauel); Basher Park and Battlesville keep the wider view.
	_race = get_parent() != null and get_parent().has_node("RaceManager") and is_equal_approx(distance, 7.0)
	_race_view()
	if target:
		target.respawned.connect(snap_to_target)
		snap_to_target()
	_build_grid.call_deferred()


var _race := false
var _race_cam := ""
## (Nov 17, Rauel) In a race, a sustained boost lets the car pull away from
## the camera a little (metres); it eases back in after.
const BOOST_PULL := 1.4
var _boost_pull := 0.0
## (Nov 29, Rauel) Mega-boost pulls the car 2x as far; back in about 1 s.
const MEGA_SHAKE := 0.3
const MEGA_PULL := BOOST_PULL * 3.0   # (Dec 1, Rauel Q7: 3x; was 2x)
## (Nov 21) Basher Park: the boost pull-back on the ground (not a race).
var ground_boost_pull := false
## (Nov 17) How much of the fisheye the HUD keeps on all the time (the close
## race camera: a little; otherwise none). Hyper boost adds the rest.
var fisheye_base := 0.0

## (Nov 17, Rauel) Races: "close" (default) sits nearer the car and the HUD
## bends the view a touch; "classic" is the Oct 11 race view. Followed if
## the setting changes mid-race (the pause menu's Settings).
func _race_view() -> void:
	if not _race:
		return
	var S := get_node_or_null("/root/Settings")
	var mode := str(S.get("race_cam")) if S else "close"
	# (Phone-Class skips the bend: it costs a full-screen pass.)
	fisheye_base = 0.16 if mode != "classic" and not (S and S.phoneish()) else 0.0
	if mode == _race_cam:
		return
	_race_cam = mode
	if mode == "classic":
		distance = 5.6
		height = 2.2
	else:
		distance = 4.5
		height = 1.85


## Jump straight to the resting position behind the car (used after resets).
func snap_to_target() -> void:
	_cam_up = target.global_basis.y
	_back = target.global_basis.z
	_pos = _desired_position()
	global_position = _pos
	_look(global_position)
	reset_physics_interpolation()


## A little screen shake (boosts, big hits). Strength in metres.
func shake(strength: float, seconds := 0.0) -> void:
	if not _shake_on():
		return
	_shake = maxf(_shake, strength)
	_shake_fade = strength / seconds if seconds > 0.0 else 1.5


## (Dec 1, Rauel Q15) Settings > Controls > Screen shake (on to start).
func _shake_on() -> bool:
	var S := get_node_or_null("/root/Settings")
	return S == null or S.get("screen_shake") == null or bool(S.get("screen_shake"))


func _physics_process(delta: float) -> void:
	if _race:
		_race_view()
		if target:
			var on := target.is_turbo()
			var want := MEGA_PULL if target.is_mega else (BOOST_PULL if on else 0.0)
			var rate := MEGA_PULL / 0.6 if target.is_mega else (MEGA_PULL if _boost_pull > BOOST_PULL + 0.01 else (1.6 if on else 1.1))
			_boost_pull = move_toward(_boost_pull, want, delta * rate)
			# (Dec 1, Rauel Q1/Q2/Q14) Reaching mega-boost shakes this view
			# like a jet passing: strong, fading out over about 1 s.
			if target.is_mega and not _was_mega:
				shake(MEGA_SHAKE, 1.0)
			_was_mega = target.is_mega
	elif ground_boost_pull and target:
		# (Nov 21, Rauel) Basher Park: the same pull-back, boosting on the
		# ground only (the jet in the air eases it back in).
		var on := target.is_turbo() and target.is_on_floor()
		_boost_pull = move_toward(_boost_pull, BOOST_PULL if on else 0.0, delta * (1.6 if on else 1.1))
	if not target:
		return
	if (target.held_left > 0.0 and target.bee == null) or target.in_beam():
		# Something has the car (a hand, a hook, a tractor beam): stay put and
		# watch, rather than following it down into the mud or up into a UFO.
		_look(target.global_position + _cam_up * 0.8)
		_step_fades(delta)
		return
	# Stunt mode in the air: the car flips, rolls and spins, the camera
	# doesn't. It stays upright and follows the flight path.
	var tumbling: bool = target.stunt != null and bool(target.stunt.call("camera_steady"))
	# (Blended and renormalised rather than slerped: a slerp between ups a
	# quarter turn apart - riding a wall in Basher Park - tripped Godot's
	# "axis must be normalized" check every frame.)
	var want_up := Vector3.UP if tumbling else target.global_basis.y.normalized()
	var blend := _cam_up.lerp(want_up, 1.0 - exp(-roll_speed * delta))
	_cam_up = blend.normalized() if blend.length() > 0.01 else want_up

	# "Behind the car", flattened so it's perpendicular to our up.
	var back := target.global_basis.z
	if tumbling:
		var flight := Vector3(target.velocity.x, 0.0, target.velocity.z)
		back = -flight if flight.length() > 2.0 else _back
	back -= _cam_up * back.dot(_cam_up)
	if back.length() > 0.1:
		_back = back.normalized()

	# Aim slightly ahead of where the car will be, so smoothing doesn't make
	# the camera fall further and further behind at high speed.
	var vel := target.velocity
	var lead := (vel - _cam_up * vel.dot(_cam_up)) / follow_speed
	_pos = _pos.lerp(_desired_position() + lead, 1.0 - exp(-follow_speed * delta))

	# Right stick: swing round the car; let go and it springs back.
	# Look back (right stick click): snap round to face the car's front.
	var ip := target.input_prefix
	var sx := Input.get_action_strength(ip + "cam_right") - Input.get_action_strength(ip + "cam_left")
	var sy := Input.get_action_strength(ip + "cam_down") - Input.get_action_strength(ip + "cam_up")
	var was_back := _looking_back
	_looking_back = Input.is_action_pressed(ip + "look_back") and target.controls_enabled
	var want_yaw := PI if _looking_back else -sx * orbit_yaw
	var want_pitch := 0.0 if _looking_back else sy * orbit_pitch
	if _looking_back != was_back:
		_yaw = want_yaw   # a snap, not a swing
		_pitch = want_pitch
	else:
		var k := 1.0 - exp(-(10.0 if absf(sx) + absf(sy) > 0.05 else 5.0) * delta)
		_yaw = lerpf(_yaw, want_yaw, k)
		_pitch = lerpf(_pitch, want_pitch, k)

	var focus := target.global_position + _cam_up * 0.8
	var off := _pos - focus
	if absf(_yaw) > 0.001:
		off = off.rotated(_cam_up, _yaw)
	if absf(_pitch) > 0.001:
		var side := off.cross(_cam_up)
		if side.length() > 0.01:
			off = off.rotated(side.normalized(), -_pitch)
	var cam := focus + off

	# A kick when a boost starts, then a faint rumble while it lasts.
	var turbo := target.is_turbo()
	var lfx: LaunchFx = target.launch_fx if target.launch_fx and is_instance_valid(target.launch_fx) else null
	if turbo and not _was_turbo and not (lfx and lfx._go_t < 0.3):
		shake(0.16)   # (Nov 19: not at a launch, which has its own kick)
	elif turbo:
		shake(0.045)
	_was_turbo = turbo

	# Road or ground in the way: come in closer. Anything else: see through it.
	cam = _pull_in(focus, cam)
	if _shake > 0.001:
		_shake_t += delta * 37.0
		cam += (global_basis.x * sin(_shake_t * 1.3) + global_basis.y * sin(_shake_t * 1.7 + 1.0)) * _shake
		_shake = move_toward(_shake, 0.0, delta * _shake_fade)
	# (Nov 19, Rauel) The race start: a faint vertical shake near full charge,
	# and a short kick backward at GO (LaunchFx; no roll).
	if lfx:
		cam += global_basis.y * lfx.cam_shake + global_basis.z * lfx.cam_kick
	global_position = cam
	_look(focus)
	if lfx and lfx.cam_tilt != 0.0:
		rotate_object_local(Vector3.FORWARD, lfx.cam_tilt)   # (Nov 21: BattlesVille's rev-up)

	_tick += 1
	if _grid_ready:
		var t0 := Time.get_ticks_usec()
		_update_fade(focus, cam)
		if _prof:
			_prof_us += Time.get_ticks_usec() - t0
			_prof_n += 1
			if _prof_n % 600 == 0:
				print("camera see-through: %.0f us/frame (%d meshes in grid, %d moving)" % [float(_prof_us) / _prof_n, _grid_count, _movers.size()])
	_step_fades(delta)

	var speed_fraction := clampf(vel.length() / target.boost_speed, 0.0, 1.0)
	# (Nov 29) Mega-boost widens it more (+20); the stronger of the two wins.
	var want_fov := lerpf(base_fov, fast_fov, speed_fraction) + (14.0 if target.is_hyper else 0.0)
	if target.is_mega:
		want_fov = maxf(want_fov, _mega_fov())
	fov = lerpf(fov, want_fov, 1.0 - exp(-4.0 * delta))


## (Dec 1, Rauel: "the car PULLS AWAY from the player's view, NOT closer";
## "75% further") A true fisheye: the HUD's bend enlarges the middle of the
## screen (about 1/(1-k)), which cancelled the pull-back and made the car
## look ~60% BIGGER than in normal boost. During mega the camera renders a
## wider view to make up for that bend, so the car looks 75% further away
## than in normal boost (about 57% of its size), and the edges bend hard.
const MEGA_FURTHER := 1.75
## Measured (tools/tests/mega_size_probe.gd): the car sits below the middle,
## where the bend enlarges less than at the centre, so the plain formula
## overshot (2.1x further). This brings it to the 1.75x asked for.
const MEGA_CALIBRATE := 0.73
const FISH_STRENGTH := 0.42   # (shaders/fisheye.gdshader's strength)
const MEGA_FISH := 1.3        # (the HUD's mega fisheye amount: hud.gd reads it here)

func _mega_fov() -> float:
	var S := get_node_or_null("/root/Settings")
	var phone := S != null and bool(S.call("phoneish"))
	# The middle's enlargement, now and in normal boost (the race camera's
	# steady slight bend), from the fisheye's amount.
	var z_mega := 1.0 if phone else 1.0 / (1.0 - FISH_STRENGTH * MEGA_FISH)
	var z_norm := 1.0 / (1.0 - FISH_STRENGTH * fisheye_base)
	var norm_dist := distance + BOOST_PULL
	var now_dist := distance + _boost_pull
	var t := tan(deg_to_rad(fast_fov) * 0.5) * (z_mega / z_norm) * (norm_dist / now_dist) * MEGA_FURTHER * MEGA_CALIBRATE
	return minf(rad_to_deg(2.0 * atan(t)), 150.0)


func _desired_position() -> Vector3:
	# Gum drops trailing: pull back (and up) enough to see all three.
	var want := 2.2 if not target.gum_drops.is_empty() else 0.0
	_gum_extra = move_toward(_gum_extra, want, get_physics_process_delta_time() * 3.0)
	return target.global_position + _back * (distance + _gum_extra + _boost_pull) + _cam_up * (height + _gum_extra * 0.45)


func _look(focus: Vector3) -> void:
	var dir := focus - global_position
	if dir.length() > 0.01 and dir.normalized().cross(_cam_up).length() > 0.01:
		look_at(focus, _cam_up)


# ---- Road / ground in the way: pull in

func _pull_in(focus: Vector3, cam: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	var ex: Array[RID] = []
	for c in get_tree().get_nodes_in_group("cars"):
		if c is CollisionObject3D:
			ex.append((c as CollisionObject3D).get_rid())
	ex.append(target.get_rid())
	var dir := (cam - focus).normalized()
	var from := focus
	for _i in 8:
		var q := PhysicsRayQueryParameters3D.create(from, cam)
		q.exclude = ex
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return cam
		var col := hit.collider as Node
		var p: Vector3 = hit.position
		if _is_ground(col):
			# A road's low barrier (a wall face, near the car's height) isn't
			# worth jumping in for: look past it. (Oct 31, Rauel: a building's
			# wall is, or the camera ends up inside it: only when there's
			# nothing a little higher up at the same spot.)
			var n: Vector3 = hit.normal
			if absf(n.dot(_cam_up)) < 0.5 and (p - target.global_position).dot(_cam_up) < 2.0 and _low_barrier(p, n, ex):
				from = p + dir * 0.05
				continue
			return focus + dir * maxf(1.2, focus.distance_to(p) - 0.4)
		ex.append(hit.rid)
	return cam


## A wall hit at `p` (facing `n`) is low if, 1.6 m higher, there's nothing
## there: a kerb or a road's barrier, not a building.
func _low_barrier(p: Vector3, n: Vector3, ex: Array[RID]) -> bool:
	var up := p + _cam_up * 1.6
	var q := PhysicsRayQueryParameters3D.create(up + n * 0.4, up - n * 0.4)
	q.exclude = ex
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _is_ground(n: Node) -> bool:
	while n and n != owner and n.get_parent():
		var nm := String(n.name)
		if nm == "Roads" or nm == "Terrain":
			return true
		n = n.get_parent()
	return false


# ---- See-through

func _build_grid() -> void:
	var root := owner if owner else get_parent()
	if not root:
		return
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not _candidate(g, root):
			continue
		var mover := _moving_root(g, root)
		if mover:
			_movers.append(g)
			_add_to_mover_group(mover, g)
			continue
		_grid_count += 1
		var bb := g.global_transform * g.get_aabb()
		if bb.size.x > 400.0 or bb.size.z > 400.0 or bb.size.y > 400.0:
			continue
		var a := Vector2i(floori(bb.position.x / CELL), floori(bb.position.z / CELL))
		var b := Vector2i(floori(bb.end.x / CELL), floori(bb.end.z / CELL))
		for x in range(a.x, b.x + 1):
			for z in range(a.y, b.y + 1):
				var key := Vector2i(x, z)
				if not _grid.has(key):
					_grid[key] = []
				_grid[key].append(g)
	_grid_ready = true


func _candidate(g: GeometryInstance3D, root: Node) -> bool:
	if g is MultiMeshInstance3D or g is GPUParticles3D or g is CPUParticles3D \
			or g is Label3D or g is SpriteBase3D or g is GPUParticles3D:
		return false
	if g.transparency > 0.0 or g.get_aabb().size.length() < 1.5:
		return false
	var n: Node = g
	while n and n != root:
		if n is RCCar:
			return false
		var nm := String(n.name)
		if n.get_parent() == root and (nm == "Roads" or nm == "Terrain" or nm == "Race" or nm == "Sky"):
			return false
		n = n.get_parent()
	return true


## The outermost moving thing a mesh rides on (null if it stays put).
func _moving_root(g: Node, root: Node) -> Node3D:
	var found: Node3D = null
	var n := g
	while n and n != root:
		var s := n.get_script() as Script
		if s and n is Node3D:
			var f := s.resource_path.get_file().get_basename()
			if f in MOVING_SCRIPTS:
				found = n as Node3D
		n = n.get_parent()
	return found


# Moving meshes are grouped by what moves them; each group keeps a box (in
# the mover's own space) round all its meshes, so a whole airliner is
# skipped with one test when the camera isn't near it.
var _mover_groups := {}        # Node3D -> [AABB local, Array meshes]


func _add_to_mover_group(mover: Node3D, g: GeometryInstance3D) -> void:
	var local := mover.global_transform.affine_inverse() * g.global_transform * g.get_aabb()
	if not _mover_groups.has(mover):
		_mover_groups[mover] = [local, [g]]
	else:
		_mover_groups[mover][0] = (_mover_groups[mover][0] as AABB).merge(local)
		_mover_groups[mover][1].append(g)


func _update_fade(focus: Vector3, cam: Vector3) -> void:
	_wanted.clear()
	var dir := cam - focus
	var ln := dir.length()
	if ln < 0.5:
		return
	# Start just off the car and run a touch past the lens. (Oct 31, Rauel's
	# Clemens house: 0.9 m off the car left a wall the car was right up
	# against solid between it and the camera. Only what's crossed between
	# the two fades, so a wall beside the car still stays.)
	var a := focus + dir / ln * 0.25
	var b := cam + dir / ln * 0.6
	var seg := AABB(a, Vector3.ZERO).expand(b).grow(0.3)
	var seen := {}
	var c0 := Vector2i(floori(seg.position.x / CELL), floori(seg.position.z / CELL))
	var c1 := Vector2i(floori(seg.end.x / CELL), floori(seg.end.z / CELL))
	for x in range(c0.x, c1.x + 1):
		for z in range(c0.y, c1.y + 1):
			for g in _grid.get(Vector2i(x, z), []):
				# (Something broken and freed since the grid was made: the
				# Connecticut Tour's props.)
				if not is_instance_valid(g) or seen.has(g):
					continue
				seen[g] = true
				_test(g, a, b, seg)
	for mover in _mover_groups:
		if not is_instance_valid(mover):
			continue
		var inv := (mover as Node3D).global_transform.affine_inverse()
		var box: AABB = (_mover_groups[mover][0] as AABB).grow(2.0)
		if not _seg_hits_box(inv * a, inv * b, box):
			continue
		for g in _mover_groups[mover][1]:
			if is_instance_valid(g):
				_test(g, a, b, seg)


func _test(g: GeometryInstance3D, a: Vector3, b: Vector3, seg: AABB) -> void:
	if not is_instance_valid(g) or not g.is_visible_in_tree():
		return
	var xf := g.global_transform
	if not (xf * g.get_aabb()).intersects(seg):
		return
	var inv := xf.affine_inverse()
	var la := inv * a
	var lb := inv * b
	var box := g.get_aabb().grow(0.15)
	if not _seg_hits_box(la, lb, box):
		return
	var mesh: Mesh = null
	if g is MeshInstance3D:
		mesh = (g as MeshInstance3D).mesh
	elif g is CSGShape3D:
		var m: Array = (g as CSGShape3D).get_meshes()
		if m.size() > 1:
			mesh = m[1]
	if mesh is BoxMesh or mesh is PlaneMesh or mesh is QuadMesh:
		_wanted[g] = true   # a box: its bounds are its shape
		return
	if mesh == null:
		return
	var tm: TriangleMesh = _tri.get(mesh.get_rid())
	if tm == null:
		tm = mesh.generate_triangle_mesh()
		if tm == null:
			return
		_tri[mesh.get_rid()] = tm
	if not tm.intersect_segment(la, lb).is_empty():
		_wanted[g] = true


static func _seg_hits_box(a: Vector3, b: Vector3, box: AABB) -> bool:
	# Slab test.
	var d := b - a
	var t0 := 0.0
	var t1 := 1.0
	for i in 3:
		var lo := box.position[i]
		var hi := box.end[i]
		if absf(d[i]) < 0.00001:
			if a[i] < lo or a[i] > hi:
				return false
		else:
			var ta := (lo - a[i]) / d[i]
			var tb := (hi - a[i]) / d[i]
			if ta > tb:
				var t := ta
				ta = tb
				tb = t
			t0 = maxf(t0, ta)
			t1 = minf(t1, tb)
			if t0 > t1:
				return false
	return true


func _step_fades(delta: float) -> void:
	for g in _wanted:
		if not _faded.has(g):
			_faded[g] = 0.0
	var gone: Array = []
	for g in _faded:
		if not is_instance_valid(g):
			gone.append(g)
			continue
		var want := fade_amount if _wanted.has(g) else 0.0
		# Quick to clear (the camera can swing into a wall in a frame or two),
		# gentle to come back.
		var v: float = move_toward(_faded[g], want, delta * (16.0 if want > _faded[g] else 4.0))
		_faded[g] = v
		_apply_fade(g as GeometryInstance3D, v)
		if v <= 0.0 and not _wanted.has(g):
			gone.append(g)
	for g in gone:
		_faded.erase(g)


## Fades one mesh. Standard materials take the instance's transparency;
## custom shaders don't, so those get a stand-in see-through material of
## about the same colour while they're faded.
func _apply_fade(g: GeometryInstance3D, v: float) -> void:
	if not is_instance_valid(g):
		return
	if not g.has_meta("_fade_custom"):
		# (null would delete the meta, so "no custom shader" is stored as false)
		var cc = _custom_color(g)
		g.set_meta("_fade_custom", cc if cc != null else false)
	var c = g.get_meta("_fade_custom")
	if not c is Color:
		if MAT_FADE and g is MeshInstance3D:
			_mat_fade(g as MeshInstance3D, v)
		else:
			g.transparency = v
		return
	if v <= 0.0:
		if g.has_meta("_fade_prev"):
			g.material_override = g.get_meta("_fade_prev")
			g.remove_meta("_fade_prev")
		return
	var m: StandardMaterial3D
	if not g.has_meta("_fade_prev"):
		g.set_meta("_fade_prev", g.material_override)
		m = StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.9
		g.material_override = m
	m = g.material_override as StandardMaterial3D
	if m:
		var col: Color = c
		col.a = 1.0 - v
		m.albedo_color = col


## (Nov 20, Rauel: on Android the wall behind the car at a BattlesVille
## start stayed solid; SUSPECTED the instance transparency not drawing on
## the phone's renderer.) On phones a mesh fades through see-through copies
## of its own materials instead (same textures), put back when it's clear.
## FADE_BY_MATERIAL=1 does it on a computer too (the tests).
static var MAT_FADE := OS.has_feature("mobile") or OS.has_environment("FADE_BY_MATERIAL")

func _mat_fade(mi: MeshInstance3D, v: float) -> void:
	if mi.mesh == null:
		return
	var n := mi.mesh.get_surface_count()
	if v <= 0.0:
		if mi.has_meta("_fade_mats"):
			var prev: Array = mi.get_meta("_fade_mats")
			for i in mini(n, prev.size()):
				mi.set_surface_override_material(i, prev[i])
			mi.remove_meta("_fade_mats")
		return
	if not mi.has_meta("_fade_mats"):
		var prev: Array = []
		for i in n:
			prev.append(mi.get_surface_override_material(i))
			var src := mi.get_active_material(i)
			var m: BaseMaterial3D = (src as BaseMaterial3D).duplicate() if src is BaseMaterial3D else StandardMaterial3D.new()
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.set_meta("_a", m.albedo_color.a)
			mi.set_surface_override_material(i, m)
		mi.set_meta("_fade_mats", prev)
	for i in n:
		var m := mi.get_surface_override_material(i) as BaseMaterial3D
		if m and m.has_meta("_a"):
			m.albedo_color.a = float(m.get_meta("_a")) * (1.0 - v)


## null for ordinary materials; for a custom shader, a colour to stand in.
func _custom_color(g: GeometryInstance3D) -> Variant:
	var mat: Material = g.material_override
	if mat == null and g is MeshInstance3D:
		var mi := g as MeshInstance3D
		if mi.mesh and mi.mesh.get_surface_count() > 0:
			mat = mi.get_active_material(0)
	elif mat == null and g is CSGShape3D:
		mat = g.get("material")
	if not (mat is ShaderMaterial):
		return null
	var sm := mat as ShaderMaterial
	for key in ["bright", "albedo", "color", "base_color", "base", "tint", "top", "burnt"]:
		var val = sm.get_shader_parameter(key)
		if val is Color:
			return val
		if val is Vector3:
			return Color(val.x, val.y, val.z)
	return Color(0.6, 0.6, 0.62)
