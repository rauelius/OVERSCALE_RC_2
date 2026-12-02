class_name RCRig
extends Node3D
## The RC basher look for the roster cars: a chassis, A-arms, coil-over
## shocks and big knobby wheels, built around one of Rauel's wheel-less
## shells (tools/cars/roster/build_roster.py --shells). The shell's GLB has
## four empty Hub_FL/FR/RL/RR nodes where the old wheels sat (their scale is
## the old wheel radius); everything here is placed from those.
##
## Looks only: the shell and chassis ride on springs (lean in turns, squat
## and dive, bounce on landings) and each wheel follows the ground under it,
## but the car's collision and handling don't change at all.
##
## Everything is in the model's own units (car length 1), so the same rig
## works in a race (car.gd scales the model) and in the menus.

## Tire size per car class, in car lengths: radius and width.
const CLASS_WHEELS := {
	"light": {"r": 0.104, "w": 0.084},
	"medium": {"r": 0.114, "w": 0.094},
	"heavy": {"r": 0.126, "w": 0.108},
	# (Oct 27, Rauel's classes for the new cars) In between, and past heavy.
	"medium_light": {"r": 0.109, "w": 0.089},
	"medium_heavy": {"r": 0.120, "w": 0.101},
	"heavy_plus": {"r": 0.136, "w": 0.118},
	"perfect": {"r": 0.114, "w": 0.094},
	# (Nov 10) A real, full-size car (Ernesto's Doctrine in the Finale): road
	# tires filling the arches, no lift, flush with the body.
	"real": {"r": 0.0, "w": 0.06},
}
## Which of the three Tripo wheel models each class uses.
const BASE_CLASS := {"light": "light", "medium": "medium", "heavy": "heavy", "medium_light": "medium",
	"medium_heavy": "medium", "heavy_plus": "heavy", "perfect": "medium", "real": "light"}
const DROOP := 0.32     # how far a wheel hangs in the air (tire radii)
const BUMP := 0.26      # how far a wheel can push up (tire radii)
const MAX_ROLL := deg_to_rad(6.5)
const MAX_PITCH := deg_to_rad(4.0)
## Extra ride height: the shell sits this far (car lengths) above the tire
## tops, so the arms and shocks show in the gap like on a real basher.
const RIDE_GAP := 0.035
## How far the wheels stand out past the body (tire widths).
const WHEEL_OUT := 0.32

var radius := 0.11       ## tire radius (car lengths), rear
var ground_y := 0.0      ## where the tires touch the ground, in model units
var _paint := Color(0.9, 0.3, 0.1)
var _sprung: Node3D
var _corners: Array[Dictionary] = []
var _pivot := Vector3.ZERO
# Spring states: roll, pitch, heave (value, speed).
var _roll := Vector2.ZERO
var _pitch := Vector2.ZERO
var _heave := Vector2.ZERO
var _acc := Vector3.ZERO
var _last_vel := Vector3.ZERO
var _has_last := false
var _mats := {}
## Loose doors that swing (Rauel, Oct 14: Snakes' rear doors): every pivot
## the model marks `free_swing` in its extras. Each is a hinged flap driven by
## the car's acceleration (speed up and they fly open, brake and they slam
## shut, turns swing them), bumps and a little air at speed, with a weak pull
## back to shut and bounces off its stops. Looks only.
## Per door: {node, axis (parent space), base (closed Basis), lever (door's
## middle, its own space), lo, hi (radians), a (angle), w (speed)}.
var _swings: Array = []
var _model_ap: AnimationPlayer
const SWING_GAIN := 0.9       ## how hard the car's acceleration throws the doors
const SWING_WIND := 0.012     ## air at speed pushes them open (x speed squared)
const SWING_RETURN := 1.4     ## the weak pull back to shut (Hz)
const SWING_DAMP := 0.18      ## (damping ratio)
const SWING_BOUNCE := 0.35    ## speed kept off a stop
## Loose cargo that slides about (Rauel, Oct 14: Wilson's steamer trunk in
## his pickup bed): every part the model gives `slide_x_min/max` and
## `slide_z_min/max` limits (car lengths, from its rest place) and
## `max_tilt_deg`. It slides when the car's acceleration beats its grip,
## thumps off the limits and rocks a little as it goes. Looks only.
## {node, base (Transform3D), lo, hi (Vector2 x/z limits), tilt (radians),
## p, v (Vector2 offset and speed), lean (Vector2)}.
var _cargo: Array = []
const SLIDE_GAIN := 0.55      ## how much of the car's acceleration reaches it
const SLIDE_GRIP := 2.2       ## acceleration it holds against (car lengths/s²)
const SLIDE_FRICTION := 1.6   ## slowing while it slides (car lengths/s²)
const SLIDE_BOUNCE := 0.3     ## speed kept off a limit

static var _mesh_cache := {}
## The Tripo wheels' width at radius 1 (tools/tripo/make_tripo.gd output).
const TRIPO_WHEEL_WIDTH := {"light": 0.89, "medium": 0.98, "heavy": 1.12}
static var _tripo_cache := {}

static func _tripo(model_name: String) -> PackedScene:
	if not _tripo_cache.has(model_name):
		var p := "res://assets/models/tripo/game/%s.scn" % model_name
		_tripo_cache[model_name] = load(p) if ResourceLoader.exists(p) else null
	return _tripo_cache[model_name]


## Builds the rig on a freshly loaded shell model. Returns null (and does
## nothing) for a model without Hub_ markers, like the four classic cars.
static func attach(model: Node3D, car_class: String, paint: Color) -> RCRig:
	var hubs := {}
	for k in ["FL", "FR", "RL", "RR"]:
		var h := model.find_child("Hub_" + k, true, false) as Node3D
		if h == null:
			return null
		hubs[k] = h
	var rig := RCRig.new()
	rig.name = "RCRig"
	rig._paint = paint
	model.add_child(rig)
	rig._build(model, hubs, car_class)
	return rig


## The bounding box of everything visible under `root`, in root's frame.
static func bounds(root: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or not m.visible:
			continue
		var xf := Transform3D.IDENTITY
		var n: Node = m
		while n and n != root:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var b := xf * m.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


## Half the width of `root`'s visible meshes, counting only the vertices at
## or below `y_max` (model space). 0 if there are none. Built once per car.
static func band_half_width(root: Node3D, y_max: float, z_lo := -INF, z_hi := INF) -> float:
	var half := 0.0
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or not m.visible:
			continue
		var xf := Transform3D.IDENTITY
		var n: Node = m
		while n and n != root:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		# Skip meshes that sit wholly above the band.
		if (xf * m.mesh.get_aabb()).position.y > y_max:
			continue
		for s in m.mesh.get_surface_count():
			var verts := m.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array
			for v in verts:
				var p := xf * v
				if p.y <= y_max and p.z >= z_lo and p.z <= z_hi:
					half = maxf(half, absf(p.x))
	return half


func set_paint(c: Color) -> void:
	_paint = c
	if _mats.has("paint"):
		(_mats["paint"] as StandardMaterial3D).albedo_color = c


## The car calls this every physics tick. `car` is the CharacterBody3D.
func drive(car: CharacterBody3D, delta: float) -> void:
	if delta <= 0.0:
		return
	if new_motion:
		_drive_motion(car, delta)
		return
	var basis_inv := car.global_basis.inverse()
	var vel := basis_inv * car.velocity
	if _has_last:
		var a := (vel - _last_vel) / delta
		_acc = _acc.lerp(a.limit_length(120.0), 1.0 - exp(-delta / 0.07))
	_last_vel = vel
	_has_last = true
	var grounded := car.is_on_floor()
	# Lean away from the turn, squat when speeding up, dive when braking.
	var roll_t := clampf(_acc.x / 24.0, -1.0, 1.0) * MAX_ROLL if grounded else 0.0
	var pitch_t := clampf(-_acc.z / 45.0, -1.0, 1.0) * MAX_PITCH if grounded else 0.0
	_roll = _spring(_roll, roll_t, 2.1, 0.3, delta)
	_pitch = _spring(_pitch, pitch_t, 1.9, 0.33, delta)
	# A little chatter over rough ground (more on sand and planks).
	if grounded:
		var rough := 0.35 if str(car.get("surface")) in ["sand", "wood"] else 0.1
		var spd := clampf(vel.length() / 30.0, 0.0, 1.0)
		_heave.y += randf_range(-1.0, 1.0) * rough * spd * radius * 60.0 * delta
		_roll.y += randf_range(-1.0, 1.0) * rough * spd * 0.35 * 60.0 * delta * 0.1
	_heave = _spring(_heave, 0.0, 2.6, 0.28, delta)
	if not _swings.is_empty():
		_swing_doors(vel, delta)
	if not _cargo.is_empty():
		_slide_cargo(delta)
	_heave.x = clampf(_heave.x, -BUMP * radius, BUMP * radius)
	_roll.x = clampf(_roll.x, -MAX_ROLL * 1.3, MAX_ROLL * 1.3)
	_pitch.x = clampf(_pitch.x, -MAX_PITCH * 1.5, MAX_PITCH * 1.5)
	# Each wheel finds the ground under it (only near a camera: from far away
	# nobody can see the wheels move, and the rays add up with a full grid).
	var near := _near_camera(car.global_position)
	var space := car.get_world_3d().direct_space_state
	var ex: Array[RID] = [car.get_rid()]
	for c in _corners:
		var rest: Vector3 = c.rest
		var target := -DROOP * float(c.r)
		if not near:
			target = 0.0 if grounded else target
		elif grounded or car.get("on_magnetic") == true:
			var from := to_global(rest + Vector3(0, float(c.r) * 0.9, 0))
			var to := to_global(rest - Vector3(0, float(c.r) * (1.0 + DROOP), 0))
			var q := PhysicsRayQueryParameters3D.create(from, to, car.collision_mask, ex)
			var hit := space.intersect_ray(q)
			if hit:
				target = to_local(hit.position).y - (rest.y - float(c.r))
		target = clampf(target, -DROOP * float(c.r), BUMP * float(c.r))
		# Wheels snap up onto bumps fast and drop down a little slower.
		var rate := 30.0 if target > float(c.travel) else 9.0
		c.travel = lerpf(float(c.travel), target, 1.0 - exp(-rate * delta))
	_pose()


func _swing_doors(vel: Vector3, delta: float) -> void:
	# (A clip playing on the car, opening everything, wins.)
	if _model_ap and _model_ap.is_playing():
		return
	var inertial := -_acc + Vector3.UP * _heave.y * 40.0
	var wind := Vector3(0, 0, -vel.z) * absf(vel.z) * SWING_WIND   # (forward is -z: the air comes from the front)
	var k := TAU * SWING_RETURN
	for d in _swings:
		var node: Node3D = d.node
		if not is_instance_valid(node):
			continue
		var axis: Vector3 = d.axis
		var rot := Basis(axis, float(d.a)) * (d.base as Basis)
		var r: Vector3 = rot * (d.lever as Vector3)
		var push := (r.cross((inertial + wind) * SWING_GAIN)).dot(axis) / maxf(r.length_squared(), 0.0001)
		var acc := push - k * k * float(d.a) * 0.15 - 2.0 * SWING_DAMP * k * float(d.w)
		d.w = float(d.w) + acc * delta
		d.a = float(d.a) + float(d.w) * delta
		if float(d.a) < float(d.lo):
			d.a = d.lo
			d.w = -float(d.w) * SWING_BOUNCE
		elif float(d.a) > float(d.hi):
			d.a = d.hi
			d.w = -float(d.w) * SWING_BOUNCE
		node.basis = Basis(axis, float(d.a)) * (d.base as Basis)


func _slide_cargo(delta: float) -> void:
	if _model_ap and _model_ap.is_playing():
		return
	# The car's acceleration in car lengths (the model's units: the rig sits
	# in the model, which the car scales to its length).
	var k := maxf(absf((get_parent() as Node3D).scale.x), 0.001)
	var a3 := -_acc / k * SLIDE_GAIN
	var push := Vector2(a3.x, a3.z)
	for c in _cargo:
		var node: Node3D = c.node
		if not is_instance_valid(node):
			continue
		var v: Vector2 = c.v
		var p: Vector2 = c.p
		if v.length() < 0.02 and push.length() < SLIDE_GRIP:
			v = Vector2.ZERO          # holding
		else:
			var acc := push
			if v.length() > 0.0001:
				acc -= v.normalized() * SLIDE_FRICTION
			v += acc * delta
		p += v * delta
		var lo: Vector2 = c.lo
		var hi: Vector2 = c.hi
		if p.x < lo.x or p.x > hi.x:
			p.x = clampf(p.x, lo.x, hi.x)
			v.x = -v.x * SLIDE_BOUNCE
		if p.y < lo.y or p.y > hi.y:
			p.y = clampf(p.y, lo.y, hi.y)
			v.y = -v.y * SLIDE_BOUNCE
		# It rocks toward where it's being thrown, settling as it stops.
		var lean: Vector2 = c.lean
		var t: float = c.tilt
		var target := Vector2(clampf(push.x / 12.0, -1.0, 1.0), clampf(push.y / 12.0, -1.0, 1.0)) * t if v.length() > 0.0 else Vector2.ZERO
		lean = lean.lerp(target, 1.0 - exp(-10.0 * delta))
		c.p = p
		c.v = v
		c.lean = lean
		var base: Transform3D = c.base
		var rock := Basis(Vector3.FORWARD, lean.x) * Basis(Vector3.RIGHT, -lean.y)
		node.transform = Transform3D(rock * base.basis, base.origin + Vector3(p.x, 0.0, p.y))


## The cameras that matter (split screen registers one per player).
static var cameras: Array[Camera3D] = []


func _near_camera(p: Vector3) -> bool:
	var list := cameras.filter(func(c): return is_instance_valid(c) and c.is_inside_tree())
	if list.is_empty():
		var vc := get_viewport().get_camera_3d() if get_viewport() else null
		if vc:
			list = [vc]
	for c in list:
		if (c as Camera3D).global_position.distance_squared_to(p) < 55.0 * 55.0:
			return true
	return list.is_empty()


## A hit from below (a landing) or the side (a bump): kicks the springs.
func kick(heave_speed: float, roll_speed := 0.0) -> void:
	_heave.y += heave_speed * radius
	_roll.y += roll_speed


## (Nov 1, Wheel-Ball's tackles) Doors and hood flung open (open) or shut
## again (not open; `now`: at once), from the car's own clips (Door_L_Open,
## Door_R_Open, Hood_Open) played together. Cars without them (the six newer
## single-piece models) do nothing. Returns whether the car had any.
func open_parts(open: bool, now := false) -> bool:
	if _model_ap == null:
		return false
	if not _model_ap.has_animation("tackle/open"):
		var anim := Animation.new()
		for clip in ["Door_L_Open", "Door_R_Open", "Hood_Open"]:
			if not _model_ap.has_animation(clip):
				continue
			var a := _model_ap.get_animation(clip)
			for t in a.get_track_count():
				a.copy_track(t, anim)
			anim.length = maxf(anim.length, a.length)
		if anim.get_track_count() == 0:
			return false
		var lib := AnimationLibrary.new()
		lib.add_animation("open", anim)
		_model_ap.add_animation_library("tackle", lib)
	if open:
		_model_ap.speed_scale = 2.5   # (flung open)
		_model_ap.play("tackle/open")
	elif now:
		_model_ap.play("tackle/open")
		_model_ap.seek(0.0, true)
		_model_ap.stop()
	elif _model_ap.current_animation == "tackle/open" or _model_ap.assigned_animation == "tackle/open":
		_model_ap.speed_scale = 1.0
		_model_ap.play_backwards("tackle/open")
	return true


## Teleports (respawns) shouldn't read as a huge acceleration.
func reset_motion() -> void:
	_has_last = false
	_acc = Vector3.ZERO
	_roll = Vector2.ZERO
	_pitch = Vector2.ZERO
	_heave = Vector2.ZERO
	if new_motion:
		_was_grounded = true
		_fall = 0.0
		_has_yaw = false
		_yaw_rate = 0.0
		_bump_body = Vector3.ZERO
		rear_slip = 0.0
		_support = Vector3.ZERO
		for c in _corners:
			c.squash = 0.0
			c.shear = Vector2.ZERO
			c.bump = 0.0
			c.hit = false
	for d in _swings:
		d.a = 0.0
		d.w = 0.0
		if is_instance_valid(d.node):
			(d.node as Node3D).basis = d.base
	for c in _cargo:
		c.p = Vector2.ZERO
		c.v = Vector2.ZERO
		c.lean = Vector2.ZERO
		if is_instance_valid(c.node):
			(c.node as Node3D).transform = c.base


static func _spring(s: Vector2, target: float, hz: float, zeta: float, dt: float) -> Vector2:
	var w := TAU * hz
	var acc := w * w * (target - s.x) - 2.0 * zeta * w * s.y
	s.y += acc * dt
	s.x += s.y * dt
	return s


# ------------------------------------------------------------ Dec 2 motion
# (Rauel's "Vehicle physics, suspension dynamics & replay realism" document
# and his 40 answers, Dec 2.) Looks only, like everything in this rig. With
# CarMotion off (tuning.cfg) none of this runs: the Dec 1 motion above does.

## On for this car (CarMotion.enabled() when the car was built).
var new_motion := false
## Extra turn of the rear wheels (fraction of their rolling speed): wheelspin
## on hard speed-ups and in drifts. car.gd adds it.
var rear_slip := 0.0
var _prof: Dictionary = {}
var _hz := 4.0
var _zeta := 0.55
var _w := TAU * 4.0
var _travel := 0.02          # the body's up/down room (model units)
var _roll_max := 0.1
var _accel_pitch := 0.05
var _brake_pitch := 0.08
var _last_wvel := Vector3.ZERO
var _was_grounded := true
var _fall := 0.0
var _was_boost := false
var _was_mega := false
var _rail_d := 0.0
var _spin_yaw := 0.0
var _has_yaw := false
var _yaw_rate := 0.0
var _bump_body := Vector3.ZERO   # (heave, roll, pitch) from the wheels' bumps
var _sink := 0.0
var _support := Vector3.ZERO     # world up through the wheels' contacts (zero: not known)
var _flex := false               # tire squash and flex on this car
var _flex_near := false
var _tick := 0
var _settle_left := 0.0

## A big change of speed in one step that isn't a landing: a hit.
const HIT_A := 200.0
## Bigger than any real hit: a teleport (respawn, replay cut).
const TELEPORT_A := 4000.0


func _setup_motion(car_class: String) -> void:
	_prof = CarMotion.profile(car_class)
	_hz = float(_prof.hz)
	_zeta = float(_prof.zeta)
	_w = TAU * _hz
	_travel = float(_prof.travel) * 2.0 * radius
	_roll_max = deg_to_rad(float(_prof.roll))
	_accel_pitch = deg_to_rad(float(_prof.accel_pitch))
	_brake_pitch = deg_to_rad(float(_prof.brake_pitch))
	for c in _corners:
		c.hit = false
		c.hit_p = Vector3.ZERO
		c.surface = "asphalt"
		c.bump = 0.0
		c.sink = 0.0
		c.squash = 0.0
		c.shear = Vector2.ZERO
		c.camber = 0.0
		c.tires = []
	_clearances()
	_flex = CarMotion.tire_flex_allowed()
	if _flex:
		for c in _corners:
			for m in (c.wheel as Node3D).find_children("*", "MeshInstance3D", true, false):
				var mi := m as MeshInstance3D
				if mi.mesh == null or mi.mesh.get_surface_count() == 0:
					continue
				var src := mi.get_active_material(0)
				if src is BaseMaterial3D:
					mi.set_surface_override_material(0, _flex_material(src as BaseMaterial3D, mi.mesh.get_surface_count() == 1))
					(c.tires as Array).append(mi)


## The wheel's own material as a tire_flex shader (same textures, same look),
## made once per material and shared.
static var _flex_cache := {}
static func _flex_material(src: BaseMaterial3D, with_rim: bool) -> ShaderMaterial:
	var key := str(src.get_instance_id()) + ("r" if with_rim else "")
	if _flex_cache.has(key):
		return _flex_cache[key]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/tire_flex.gdshader")
	m.set_shader_parameter("albedo", src.albedo_color)
	if src.albedo_texture:
		m.set_shader_parameter("texture_albedo", src.albedo_texture)
	var nrm := src.normal_enabled and src.normal_texture != null
	m.set_shader_parameter("use_normal", nrm)
	if nrm:
		m.set_shader_parameter("texture_normal", src.normal_texture)
		m.set_shader_parameter("normal_scale", src.normal_scale)
	m.set_shader_parameter("roughness", src.roughness)
	if src.roughness_texture:
		m.set_shader_parameter("texture_roughness", src.roughness_texture)
	m.set_shader_parameter("roughness_channel", _channel(src.roughness_texture_channel) if src.roughness_texture else Vector4(1, 0, 0, 0))
	m.set_shader_parameter("metallic", src.metallic)
	if src.metallic_texture:
		m.set_shader_parameter("texture_metallic", src.metallic_texture)
	m.set_shader_parameter("metallic_channel", _channel(src.metallic_texture_channel) if src.metallic_texture else Vector4(1, 0, 0, 0))
	m.set_shader_parameter("specular", src.metallic_specular)
	# (The Tripo wheels are one mesh, rim and tire: the rim stays solid. The
	# built wheel's tire surface is all rubber.)
	m.set_shader_parameter("rim_frac", 0.62 if with_rim else 0.45)
	_flex_cache[key] = m
	return m


static func _channel(ch: int) -> Vector4:
	match ch:
		BaseMaterial3D.TEXTURE_CHANNEL_RED:
			return Vector4(1, 0, 0, 0)
		BaseMaterial3D.TEXTURE_CHANNEL_GREEN:
			return Vector4(0, 1, 0, 0)
		BaseMaterial3D.TEXTURE_CHANNEL_BLUE:
			return Vector4(0, 0, 1, 0)
		BaseMaterial3D.TEXTURE_CHANNEL_ALPHA:
			return Vector4(0, 0, 0, 1)
	return Vector4(0.333, 0.333, 0.333, 0)


## (Q38: the shell never touches a tire) How far each tire's top can rise
## toward the shell above it: the lowest shell point over the top of the
## tire (the middle ZONE of its length, its full width), at rest. Most shells
## already sit close round the front and back of their arches, as they always
## have; it's the space over the tire that the body drops into. Measured
## once per model (tools/cars/make_tire_clearance.gd keeps a table of them,
## so phones don't measure while loading a race).
static var _clear_cache := {}
const ZONE := 0.4
func _clearances() -> void:
	var key := str(get_parent().scene_file_path) + "|" + str(snappedf(radius, 0.0001))
	var have: Array = _clear_cache.get(key, CarClearance.TABLE.get(key, []))
	if have.size() == _corners.size() and not key.begins_with("|"):
		for i in _corners.size():
			_corners[i].clear = float(have[i])
		return
	var out: Array = []
	for c in _corners:
		out.append(INF)
	for m in _sprung.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or not mi.visible or mi.name == "Chassis":
			continue
		var xf := Transform3D.IDENTITY
		var n: Node = mi
		while n and n != self:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var box := xf * mi.mesh.get_aabb()
		for s in mi.mesh.get_surface_count():
			var verts := mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array
			for i in _corners.size():
				var c: Dictionary = _corners[i]
				var rest: Vector3 = c.rest
				var r: float = c.r
				var half_w := absf((c.hub_off as Vector3).x) / 0.45 * 0.5 + 0.002
				if box.position.x > rest.x + half_w or box.end.x < rest.x - half_w or box.position.z > rest.z + r or box.end.z < rest.z - r or box.end.y < rest.y:
					continue
				for v in verts:
					var p := xf * v
					var dz := p.z - rest.z
					if absf(p.x - rest.x) > half_w or absf(dz) >= r * ZONE or p.y < rest.y:
						continue
					var top := rest.y + sqrt(r * r - dz * dz)
					var gap := p.y - top
					if gap >= -0.002:
						out[i] = minf(float(out[i]), maxf(gap, 0.0))
	for i in _corners.size():
		_corners[i].clear = out[i]
	if not key.begins_with("|"):
		_clear_cache[key] = out


func _grounded(car: Node) -> bool:
	# (Replays: the car's physics is off, so is_on_floor() is stale; the
	# replay says whether the car was in the air.)
	var la = car.get("look_air")
	if la != null and int(la) >= 0:
		return int(la) == 0
	return (car as CharacterBody3D).is_on_floor() or car.get("is_grinding") == true


func _drive_motion(car: CharacterBody3D, delta: float) -> void:
	_tick += 1
	var frame := global_basis.orthonormalized()
	var inv := frame.inverse()
	var wv := car.velocity
	var vel := inv * wv          # (the model's frame: drift swing and spin-outs included)
	var grounded := _grounded(car)
	var near := _near_camera(car.global_position)
	# --- the wheels: each finds the ground under it, and its own bumps.
	var space := car.get_world_3d().direct_space_state
	var ex: Array[RID] = [car.get_rid()]
	var speed := Vector2(vel.x, vel.z).length()
	var hits: Array[Vector3] = []
	var sink_sum := 0.0
	var b := [0.0, 0.0, 0.0, 0.0]
	var tick_hz := 1.0 / delta
	for i in _corners.size():
		var c: Dictionary = _corners[i]
		var rest: Vector3 = c.rest
		var r: float = c.r
		var target := -DROOP * r
		c.hit = false
		if not near:
			target = 0.0 if grounded else target
		else:
			# (In the air too, so the first wheel down meets the ground first.)
			var from := to_global(rest + Vector3(0, r * 0.9, 0))
			var to := to_global(rest - Vector3(0, r * (1.0 + DROOP), 0))
			var q := PhysicsRayQueryParameters3D.create(from, to, car.collision_mask, ex)
			var hit := space.intersect_ray(q)
			if hit:
				target = to_local(hit.position).y - (rest.y - r)
				c.hit = true
				c.hit_p = hit.position
				hits.append(hit.position)
				if (_tick + i) % 6 == 0 or str(c.surface) == "":
					c.surface = str(car.call("_surface_of", hit.collider)) if car.has_method("_surface_of") else "asphalt"
		var bump := 0.0
		if c.hit and grounded:
			var bp: Array = CarMotion.BUMPS.get(str(c.surface), [])
			if not bp.is_empty():
				# (Distance-based: slow = separate bumps, fast = a buzz; faded
				# where it would flicker faster than the ticks can show.)
				var f := speed / float(bp[1])
				var fade := clampf(1.5 - f / (0.4 * tick_hz), 0.3, 1.0)
				bump = float(bp[0]) * r * CarMotion.bump_noise(c.hit_p, float(bp[1])) * fade
			sink_sum += float(CarMotion.SINK.get(str(c.surface), 0.0)) * r
		c.bump = bump
		b[i] = bump
		target = clampf(target + bump, -DROOP * r, BUMP * r)
		var rate := 30.0 if target > float(c.travel) else 9.0
		c.travel = lerpf(float(c.travel), target, 1.0 - exp(-rate * delta))
		c.camber = float(c.sx) * clampf(float(c.travel) / r, -1.0, 1.0) * 0.06
	# The bumps reach the body softened (it's slower than the wheels).
	var track := absf((_corners[1].rest as Vector3).x - (_corners[0].rest as Vector3).x)
	var base := absf((_corners[2].rest as Vector3).z - (_corners[0].rest as Vector3).z)
	_bump_body = Vector3(
		(b[0] + b[1] + b[2] + b[3]) * 0.25 * 0.5,
		-atan2(((b[0] + b[2]) - (b[1] + b[3])) * 0.5, maxf(track, 0.01)) * 0.5,
		atan2(((b[0] + b[1]) - (b[2] + b[3])) * 0.5, maxf(base, 0.01)) * 0.5)
	var sink_t := sink_sum / 4.0 if grounded else 0.0
	_sink = lerpf(_sink, sink_t, 1.0 - exp(-3.0 * delta))
	# The ground's tilt through the wheels (car.gd's body tilt uses it).
	_support = Vector3.ZERO
	if grounded and hits.size() >= 3:
		var n := Vector3.ZERO
		if hits.size() == 4:
			n = (hits[1] - hits[2]).cross(hits[0] - hits[3])
		else:
			n = (hits[1] - hits[0]).cross(hits[2] - hits[0])
		if n.length() > 1e-6:
			n = n.normalized()
			if n.dot(frame.y) < 0.0:
				n = -n
			if n.dot(frame.y) > 0.5:
				_support = n
	# --- the car's real acceleration (world), in the model's frame.
	if _has_last:
		var raw := inv * ((wv - _last_wvel) / delta)
		if raw.length() > TELEPORT_A:
			reset_motion()
			_last_wvel = wv
			_has_last = true
			_pose()
			return
		var horiz := Vector2(raw.x, raw.z)
		if horiz.length() > HIT_A and grounded and _was_grounded:
			# (Q23) A hit: the body rolls / pitches away from the side hit.
			var s := clampf(horiz.length() * delta / 12.0, 0.2, 1.0)
			var nd := horiz.normalized()
			_roll.y += -nd.x * s * _roll_max * _w * 1.15
			_pitch.y += nd.y * s * maxf(_accel_pitch, _brake_pitch) * _w * 1.15
			_heave.y -= 0.3 * _travel * _w * s
		elif raw.length() < 150.0:
			_acc = _acc.lerp(raw.limit_length(120.0), 1.0 - exp(-delta / 0.07))
	_last_wvel = wv
	_has_last = true
	# --- spin-outs: how fast the model turns inside the car.
	var rel := (car.global_basis.orthonormalized().inverse() * frame).get_euler()
	if _has_yaw:
		var yr := wrapf(rel.y - _spin_yaw, -PI, PI) / delta
		_yaw_rate = lerpf(_yaw_rate, yr, 1.0 - exp(-delta / 0.05))
	_spin_yaw = rel.y
	_has_yaw = true
	# --- what the body wants.
	var along := -_acc.z      # (speeding up > 0)
	var roll_t := 0.0
	var pitch_t := 0.0
	var heave_t := 0.0
	if grounded:
		roll_t = clampf(_acc.x / 24.0, -1.0, 1.0) * _roll_max
		pitch_t = clampf(along / 45.0, 0.0, 1.0) * _accel_pitch + clampf(along / 45.0, -1.0, 0.0) * _brake_pitch
		# Crests unload the springs, dips load them (Q27).
		heave_t = -clampf(_acc.y / 40.0, -1.0, 1.0) * _travel * 0.7
		if car.get("is_grinding") == true:
			# (Q25) Settled a little on the rail, with a light chatter.
			_rail_d += absf(vel.z) * delta
			heave_t += -0.25 * _travel + sin(_rail_d * TAU / 0.35) * clampf(absf(vel.z) / 30.0, 0.0, 1.0) * 0.04 * radius
		heave_t += _bump_body.x
		roll_t += _bump_body.y
		pitch_t += _bump_body.z
	if absf(_yaw_rate) > 7.0:
		# (Q26) Spinning out: the body leans out, rocking back as it straightens.
		roll_t += -signf(_yaw_rate) * _roll_max * 0.8 * clampf((absf(_yaw_rate) - 7.0) / 5.0, 0.0, 1.0)
	# --- moments.
	var boost: bool = car.get("is_boosting") == true
	var mega: bool = car.get("is_mega") == true
	if boost and not _was_boost:
		_pitch.y += _accel_pitch * _w * 0.9
		_heave.y -= 0.25 * _travel * _w
	if mega and not _was_mega:
		_pitch.y += _accel_pitch * _w * 1.26
		_heave.y -= 0.35 * _travel * _w
	_was_boost = boost
	_was_mega = mega
	if not grounded:
		_fall = maxf(_fall, -vel.y)
	elif not _was_grounded:
		var j := clampf(_fall / 14.0, 0.0, 1.0)
		if j > 0.02:
			_land(j)
		_fall = 0.0
	_was_grounded = grounded
	# --- the springs (in small steps: stiff springs at a big step blow up).
	_roll = _spring_steps(_roll, roll_t, delta)
	_pitch = _spring_steps(_pitch, pitch_t, delta)
	_heave = _spring_steps(_heave, heave_t, delta)
	_heave.x = clampf(_heave.x, -_travel, _travel)
	_roll.x = clampf(_roll.x, -_roll_max * 1.3, _roll_max * 1.3)
	var pm := maxf(_accel_pitch, _brake_pitch)
	_pitch.x = clampf(_pitch.x, -pm * 1.5, pm * 1.5)
	if not _swings.is_empty():
		_swing_doors(vel, delta)
	if not _cargo.is_empty():
		_slide_cargo(delta)
	# --- wheelspin (Q31).
	var slip_t := clampf(along / 45.0, 0.0, 1.0) * 0.35 if grounded else 0.0
	if car.get("is_drifting") == true and grounded:
		slip_t += 0.25
	rear_slip = lerpf(rear_slip, slip_t, 1.0 - exp(-6.0 * delta))
	# --- the tires.
	if _flex:
		_flex_tires(frame, vel, grounded, near, delta)
	_pose()


func _spring_steps(s: Vector2, target: float, dt: float) -> Vector2:
	var n := maxi(1, ceili(_w * dt / 0.4))
	var h := dt / n
	for k in n:
		s = _spring(s, target, _hz, _zeta, h)
	return s


## (Q21) A landing, by how fast the car came down: the corners that met the
## ground first (most compressed) take it first, so a nose-first landing
## pitches and a one-sided one rolls; then it rebounds and settles.
func _land(j: float) -> void:
	_heave.y -= _travel * _w * 2.0 * j
	var f := (float(_corners[0].travel) + float(_corners[1].travel)) * 0.5
	var rr := (float(_corners[2].travel) + float(_corners[3].travel)) * 0.5
	var l := (float(_corners[0].travel) + float(_corners[2].travel)) * 0.5
	var rt := (float(_corners[1].travel) + float(_corners[3].travel)) * 0.5
	var dF := clampf((f - rr) / maxf(radius, 0.001) * 2.0, -1.0, 1.0)
	var dL := clampf((l - rt) / maxf(radius, 0.001) * 2.0, -1.0, 1.0)
	_pitch.y -= dF * maxf(_accel_pitch, _brake_pitch) * _w * j
	_roll.y += dL * _roll_max * _w * j


## (Q6, Q29) Rubber squash under load, shear sideways and fore-aft.
func _flex_tires(frame: Basis, vel: Vector3, grounded: bool, near: bool, delta: float) -> void:
	if not near:
		if _flex_near:
			_flex_near = false
			for c in _corners:
				c.squash = 0.0
				c.shear = Vector2.ZERO
				for mi in c.tires:
					(mi as MeshInstance3D).set_instance_shader_parameter("flex_down", Vector4(0, -1, 0, 0))
					(mi as MeshInstance3D).set_instance_shader_parameter("flex_shear", Vector4.ZERO)
		return
	_flex_near = true
	var t := 1.0 - exp(-20.0 * delta)
	var sq_max := float(_prof.squash)
	var fl_max := float(_prof.flex)
	var along := -_acc.z
	var pm := maxf(_accel_pitch, _brake_pitch)
	for c in _corners:
		var front := str(c.key).begins_with("F")
		var load := 1.0 - _heave.x / maxf(_travel, 1e-4) * 0.8
		load += -float(c.sx) * _roll.x / maxf(_roll_max, 1e-4) * 0.8
		load += (-1.0 if front else 1.0) * _pitch.x / maxf(pm, 1e-4) * 0.8
		load += maxf(float(c.travel), 0.0) / maxf(BUMP * float(c.r), 1e-4) * 0.6
		var on: bool = bool(c.hit) and grounded
		var sq_t := sq_max * clampf(load - 1.0, 0.0, 1.0) if on else 0.0
		var sh_t := Vector2(clampf(-vel.x / 10.0 + _acc.x / 40.0, -1.0, 1.0) * fl_max,
			clampf(along / 45.0, -1.0, 1.0) * fl_max * 0.4) if on else Vector2.ZERO
		c.squash = lerpf(float(c.squash), sq_t, t)
		c.shear = (c.shear as Vector2).lerp(sh_t, t)
		var sh: Vector2 = c.shear
		# (Only when it shows: a resting tire isn't sent every tick.)
		var key := Vector3(float(c.squash), sh.x, sh.y)
		var was: Vector3 = c.get("sent", Vector3(-1, 0, 0))
		if key.distance_squared_to(was) < 1e-8 and key.length_squared() < 1e-8:
			continue
		c.sent = key
		var down := -frame.y
		var rw := (c.wheel as Node3D).global_basis.y.length()
		var shear_w := frame * Vector3(sh.x, 0.0, sh.y) * rw
		for mi in c.tires:
			(mi as MeshInstance3D).set_instance_shader_parameter("flex_down", Vector4(down.x, down.y, down.z, float(c.squash)))
			(mi as MeshInstance3D).set_instance_shader_parameter("flex_shear", Vector4(shear_w.x, shear_w.y, shear_w.z, 0.0))


## World up through the wheels' contacts, or zero when not known (in the
## air, far from every camera, fewer than three wheels down).
func support_normal() -> Vector3:
	return _support if new_motion else Vector3.ZERO


## The camber of a wheel (radians, about the car's length), by its name.
func camber(wheel_name: String) -> float:
	if not new_motion:
		return 0.0
	var k := wheel_name.trim_prefix("Wheel_")
	for c in _corners:
		if str(c.key) == k:
			return float(c.camber)
	return 0.0


## (Q35) Garage and car select: a small drop-and-settle when the car appears.
func settle_once() -> void:
	if not new_motion:
		return
	_heave = Vector2(_travel * 0.8, 0.0)
	_settle_left = 1.6
	set_process(true)


func _ready() -> void:
	set_process(_settle_left > 0.0)


func _process(delta: float) -> void:
	if _settle_left <= 0.0:
		set_process(false)
		return
	_settle_left -= delta
	_heave = _spring_steps(_heave, 0.0, delta)
	if _settle_left <= 0.0:
		_heave = Vector2.ZERO
	_pose()


# ------------------------------------------------------------ building

func _build(model: Node3D, hubs: Dictionary, car_class: String) -> void:
	var tune: Dictionary = CLASS_WHEELS.get(car_class, CLASS_WHEELS["medium"])
	# The shell: it rides on the springs.
	_sprung = Node3D.new()
	_sprung.name = "Sprung"
	add_child(_sprung)
	var shell_box := bounds(model)
	# How far the wheels stand out is measured from the body at wheel height
	# (up to the arch tops), so mirrors and roof parts that stick out wider
	# don't push the wheels out past the flares (Oct 14).
	var arch_top := -INF
	for k in hubs:
		var hub := hubs[k] as Node3D
		arch_top = maxf(arch_top, hub.position.y + hub.scale.x)
	var low_half_w := band_half_width(model, arch_top)
	# (Oct 29) Rauel's Tripo cars (tools/cars/tripo_car.py) can be much
	# wider at one end (Blood Hornet's rear wings): their Body asks for each
	# axle's track to be measured around that axle only.
	var axle_half_w := {}
	var body_node := model.get_node_or_null("Body")
	if body_node and body_node.has_meta("extras"):
		var ex = body_node.get_meta("extras")
		if ex is Dictionary and bool(ex.get("per_axle_track", false)):
			for end in ["F", "R"]:
				var hl := hubs[end + "L"] as Node3D
				var r_h := hl.scale.x
				axle_half_w[end] = band_half_width(model, arch_top, hl.position.z - r_h * 1.2, hl.position.z + r_h * 1.2)
	# Rauel's painted shells have one "Body" mesh; the driver cars (Oct 13,
	# assets/models/vehicles/) are built of many parts and have their own
	# closed underbody, so their RC chassis plate is hidden (looks only: the
	# car's collision never came from it).
	# (Nov 3, Rauel: "an ugly base on the cars, very noticeable when the car
	# is tall") Rauel's Tripo cars (Oct 29, tools/cars/tripo_car.py) are one
	# "Body" mesh too, but closed underneath like the driver cars: their Body
	# says so with "paint_bake" in its extras, and the plate stays hidden.
	var body_ex = body_node.get_meta("extras", {}) if body_node else {}
	var show_chassis := body_node != null and not (body_ex is Dictionary and (body_ex as Dictionary).has("paint_bake"))
	for child in model.get_children():
		# The shell's meshes, and (driver cars, Oct 13) the pivots that hold
		# its doors, hood, trunk, mirrors and other parts, so they lean and
		# bounce with the body. Not the Hub markers, and not this rig.
		if child == self or child is AnimationPlayer:
			continue
		if child is MeshInstance3D or (child is Node3D and not str(child.name).begins_with("Hub_")):
			child.owner = null
			child.reparent(_sprung, false)
	# Loose doors (`free_swing` in the model's extras).
	for child in _sprung.get_children():
		if not (child is Node3D) or not child.has_meta("extras"):
			continue
		var ex = child.get_meta("extras")
		if not (ex is Dictionary) or not bool(ex.get("free_swing", false)):
			continue
		var ax: Array = ex.get("hinge_axis", [0, 1, 0])
		var door := child as Node3D
		var box := bounds(door)
		_swings.append({"node": door, "axis": Vector3(ax[0], ax[1], ax[2]).normalized(), "base": door.basis,
			"lever": box.get_center(), "lo": deg_to_rad(float(ex.get("swing_min_deg", 0.0))),
			"hi": deg_to_rad(float(ex.get("swing_max_deg", ex.get("open_angle_deg", 90.0)))), "a": 0.0, "w": 0.0})
	# Loose cargo (`slide_x_min` ... in the model's extras).
	for child in _sprung.get_children():
		if not (child is Node3D) or not child.has_meta("extras"):
			continue
		var ex = child.get_meta("extras")
		if not (ex is Dictionary) or not ex.has("slide_x_min"):
			continue
		_cargo.append({"node": child, "base": (child as Node3D).transform,
			"lo": Vector2(float(ex.slide_x_min), float(ex.get("slide_z_min", 0.0))),
			"hi": Vector2(float(ex.get("slide_x_max", 0.0)), float(ex.get("slide_z_max", 0.0))),
			"tilt": deg_to_rad(float(ex.get("max_tilt_deg", 4.0))), "p": Vector2.ZERO, "v": Vector2.ZERO, "lean": Vector2.ZERO})
	# The car's own clips (Door_L_Open...) name those parts from the model;
	# they now live on the sprung node.
	for ap in model.get_children():
		if ap is AnimationPlayer:
			(ap as AnimationPlayer).root_node = (ap as AnimationPlayer).get_path_to(_sprung)
			_model_ap = ap
	if shell_box.size == Vector3.ZERO:
		shell_box = AABB(Vector3(-0.2, 0, -0.5), Vector3(0.4, 0.3, 1))
	var half_w := maxf(absf(shell_box.position.x), absf(shell_box.end.x))
	if low_half_w > 0.0:
		half_w = minf(half_w, low_half_w)
	var shell_bottom := shell_box.position.y

	# Axles: old wheel centre and radius from the Hub markers.
	var old := {}
	var r_max := 0.0
	for k in hubs:
		var h := hubs[k] as Node3D
		old[k] = [h.position, h.scale.x]
		r_max = maxf(r_max, h.scale.x)
	var real := car_class == "real"
	var r_class: float = r_max * 0.92 if real else maxf(float(tune.r), r_max * 1.25)
	var gap := -0.004 if real else RIDE_GAP
	var tw: float = float(tune.w)
	var axle := {}
	var ground := INF
	for end in ["F", "R"]:
		var pl: Vector3 = old[end + "L"][0]
		var pr: Vector3 = old[end + "R"][0]
		var r_old := (float(old[end + "L"][1]) + float(old[end + "R"][1])) * 0.5
		var r := r_class * clampf(sqrt(r_old / maxf(r_max, 0.001)), 0.75, 1.0)
		var top := (pl.y + pr.y) * 0.5 + r_old     # the old tire's top: the arch
		axle[end] = {"z": (pl.z + pr.z) * 0.5, "r": r}
		ground = minf(ground, top - gap - 2.0 * r)
	ground_y = ground
	radius = float(axle["R"].r)
	var wheel_x := half_w + tw * (-0.45 if real else WHEEL_OUT)
	var mid_y := ground + radius
	_pivot = Vector3(0, mid_y, ((axle["F"].z as float) + (axle["R"].z as float)) * 0.5)

	var plastic := _mat("plastic", Color(0.055, 0.055, 0.06), 0.0, 0.72)
	var arm_mat := _mat("arm", Color(0.16, 0.16, 0.17), 0.0, 0.6)
	var alu := _mat("alu", Color(0.22, 0.23, 0.25), 0.75, 0.38)
	var chrome := _mat("chrome", Color(0.8, 0.81, 0.84), 0.95, 0.18)
	var shock_mat := _mat("shock", Color(0.78, 0.18, 0.12), 0.8, 0.3)
	var paint := _mat("paint", _paint, 0.45, 0.35)
	var tire := _mat("tire", Color(0.045, 0.045, 0.05), 0.0, 0.93)
	var rim := _mat("rim", Color(0.32, 0.33, 0.35), 0.7, 0.35)

	# Chassis (one mesh): plate, spine, gearboxes, shock towers, bumpers, posts.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_alu := SurfaceTool.new()
	st_alu.begin(Mesh.PRIMITIVE_TRIANGLES)
	var zf: float = axle["F"].z
	var zr: float = axle["R"].z
	var plate_y := ground + radius * 0.5
	var plate_w := minf(wheel_x * 0.62, half_w * 0.78) * 2.0
	var z0 := maxf(zf - radius * 1.05, -0.47)
	var z1 := minf(zr + radius * 1.05, 0.47)
	_box_into(st_alu, Vector3(0, plate_y + 0.009, (z0 + z1) * 0.5), Vector3(plate_w, 0.018, z1 - z0))
	_box_into(st, Vector3(0, plate_y + 0.04, (zf + zr) * 0.5), Vector3(0.11, 0.045, absf(zr - zf) - radius * 1.1))
	for end in ["F", "R"]:
		var z: float = axle[end].z
		var r: float = axle[end].r
		var inward := 1.0 if end == "F" else -1.0
		var cy := ground + r
		_box_into(st, Vector3(0, cy, z), Vector3(0.17, 0.08, 0.1))                  # gearbox
		var tower_top := minf(cy + r * 0.85, maxf(shell_bottom + 0.05, cy + r * 0.45))
		var tower_w := (wheel_x - tw * 0.5) * 1.35
		_box_into(st, Vector3(0, (cy + tower_top) * 0.5 + 0.01, z + inward * 0.045), Vector3(tower_w, tower_top - cy + 0.02, 0.018))
		var bz := clampf(z - inward * r * 1.0, -0.485, 0.485)                        # bumper
		_box_into(st, Vector3(0, ground + r * 0.5, bz), Vector3(0.2, 0.035, 0.04))
		var post_top := shell_bottom + 0.035
		if post_top > cy + 0.04:
			for sx in [-1.0, 1.0]:
				_box_into(st_alu, Vector3(sx * 0.045, (cy + post_top) * 0.5, z + inward * 0.07), Vector3(0.012, post_top - cy, 0.012))
		var wx := wheel_x
		if axle_half_w.has(end) and float(axle_half_w[end]) > 0.0:
			wx = minf(half_w, float(axle_half_w[end])) + tw * WHEEL_OUT
		_corner_data(end, z, r, cy, tower_top, wx, tw, inward)
	var chassis := ArrayMesh.new()
	st.generate_normals()
	st.commit(chassis)
	chassis.surface_set_material(0, plastic)
	st_alu.generate_normals()
	st_alu.commit(chassis)
	chassis.surface_set_material(1, alu)
	var cmi := MeshInstance3D.new()
	cmi.name = "Chassis"
	cmi.mesh = chassis
	cmi.visible = show_chassis
	_sprung.add_child(cmi)

	# The corners: wheel, arms, driveshaft, shock.
	var wheel_mesh := _wheel_mesh(tw / radius, tire, rim, paint)
	# (Oct 24) Rauel's Tripo wheels, one per class, and the Tripo shock
	# (tools/tripo/make_tripo.gd: wheels radius 1, axle along X, rim side
	# +X; the shock 1 long along Y). Without them, the built ones.
	var base_class: String = BASE_CLASS.get(car_class, "medium")
	var tripo_wheel := _tripo("wheel_" + base_class)
	var tripo_shock := _tripo("shock")
	for c in _corners:
		var w := Node3D.new()
		w.name = "Wheel_" + str(c.key)
		w.position = c.rest
		w.scale = Vector3.ONE * float(c.r)
		if str(c.key).ends_with("L"):
			w.basis = Basis(Vector3.UP, PI).scaled(Vector3.ONE * float(c.r))
		add_child(w)
		if tripo_wheel:
			var tw3 := tripo_wheel.instantiate() as Node3D
			tw3.name = "Tire"
			tw3.scale = Vector3((tw / radius) / float(TRIPO_WHEEL_WIDTH.get(base_class, 0.98)), 1.0, 1.0)
			w.add_child(tw3)
		else:
			var wm := MeshInstance3D.new()
			wm.name = "Tire"
			wm.mesh = wheel_mesh
			wm.set_surface_override_material(0, tire)
			wm.set_surface_override_material(1, rim)
			wm.set_surface_override_material(2, paint)
			w.add_child(wm)
		c.wheel = w
		c.arm = _part("Arm", _arm_mesh(), arm_mat, true)
		c.link = _part("Link", _rod_mesh(), arm_mat, false)
		c.shaft = _part("Dogbone", _rod_mesh(), chrome, false)
		c.body = _part("Shock", _rod_mesh(), shock_mat, false)
		c.rod = _part("ShockRod", _rod_mesh(), chrome, false)
		c.spring = _part("Spring", _spring_mesh(), paint, false)
		if tripo_shock:
			var sh := tripo_shock.instantiate() as Node3D
			sh.name = "TripoShock"
			add_child(sh)
			for m in sh.find_children("*", "MeshInstance3D", true, false):
				(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				(m as MeshInstance3D).visibility_range_end = 55.0
			c["shock"] = sh
			for k in ["body", "rod", "spring"]:
				(c[k] as Node3D).visible = false
		var hub := hubs[c.key] as Node3D
		hub.visible = false
	# (Dec 2) The new looks-only motion, unless tuning.cfg turns it off.
	new_motion = CarMotion.enabled()
	if new_motion:
		_setup_motion(car_class)
	_pose()


func _corner_data(end: String, z: float, r: float, cy: float, tower_top: float, wheel_x: float, tw: float, inward: float) -> void:
	for side in ["L", "R"]:
		var sx := -1.0 if side == "L" else 1.0
		var hub_x := wheel_x - tw * 0.45          # inner face of the wheel: the hub carrier
		_corners.append({
			"key": end + side, "r": r, "travel": 0.0, "sx": sx,
			"rest": Vector3(sx * wheel_x, cy, z),
			"hub_off": Vector3(-sx * tw * 0.45, 0, 0),
			"arm_in": Vector3(sx * 0.075, cy - r * 0.36, z),
			"link_in": Vector3(sx * 0.07, cy + r * 0.34, z),
			"diff": Vector3(sx * 0.085, cy, z),
			"tower": Vector3(sx * maxf(wheel_x * 0.42, 0.06), tower_top, z + inward * 0.045),
			"arm_drop": r * 0.36, "link_rise": r * 0.34,
			"shock_len": 0.0,
		})
		var c: Dictionary = _corners.back()
		var arm_out: Vector3 = (c.rest as Vector3) + (c.hub_off as Vector3) - Vector3(0, r * 0.36, 0)
		c.shock_len = ((c.tower as Vector3) - (c.arm_in as Vector3).lerp(arm_out, 0.72)).length()


func _part(nm: String, mesh: Mesh, mat: Material, shadow: bool) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = nm
	m.mesh = mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 55.0     # metres: small bits vanish far away
	add_child(m)
	return m


func _mat(key: String, c: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats[key] = m
	return m


# ------------------------------------------------------------ posing

func _pose() -> void:
	var rot := Basis(Vector3.RIGHT, _pitch.x) * Basis(Vector3.BACK, _roll.x)
	var s := Transform3D(Basis.IDENTITY, Vector3(0, _heave.x, 0)) \
		* Transform3D(Basis.IDENTITY, _pivot) * Transform3D(rot, Vector3.ZERO) * Transform3D(Basis.IDENTITY, -_pivot)
	if new_motion:
		s = _pose_motion(s)
	_sprung.transform = s
	for c in _corners:
		var center: Vector3 = (c.rest as Vector3) + Vector3(0, float(c.travel), 0)
		if new_motion:
			# (Soft ground: everything a touch lower. A squashed tire: the
			# hub that much nearer the ground.)
			center.y -= _sink + float(c.squash) * float(c.r)
		(c.wheel as Node3D).position = center
		var hub: Vector3 = center + (c.hub_off as Vector3)
		var arm_in: Vector3 = s * (c.arm_in as Vector3)
		var arm_out := hub - Vector3(0, float(c.arm_drop), 0)
		var r: float = c.r
		_span(c.arm, arm_in, arm_out, r * 0.11, r * 0.75)
		_span(c.link, s * (c.link_in as Vector3), hub + Vector3(0, float(c.link_rise), 0), r * 0.07, r * 0.07)
		_span(c.shaft, s * (c.diff as Vector3), hub, r * 0.1, r * 0.1)
		# Shock: body hangs from the tower, the rod comes up from the arm,
		# and the spring sits between the top cap and the lower perch.
		var top: Vector3 = s * (c.tower as Vector3)
		var low := arm_in.lerp(arm_out, 0.72) + Vector3(0, r * 0.06, 0)
		var axis := low - top
		var body_len := float(c.shock_len) * 0.56
		var dir := axis.normalized()
		_span(c.body, top, top + dir * body_len, r * 0.24, r * 0.24)
		_span(c.rod, top + dir * body_len * 0.8, low, r * 0.09, r * 0.09)
		_span(c.spring, top + dir * r * 0.06, low - dir * r * 0.1, r * 0.36, r * 0.36)
		if c.has("shock"):
			# The Tripo shock between the tower and the arm (its eyes at the
			# ends), squashed along its length as the wheel moves.
			var ln := axis.length()
			var y := -dir * ln
			var xx := y.cross(Vector3.BACK if absf(dir.z) < 0.9 else Vector3.RIGHT).normalized() * r * 1.5
			var zz := xx.cross(y).normalized() * r * 1.5
			(c.shock as Node3D).transform = Transform3D(Basis(xx, y, zz), (top + low) * 0.5)


## (Dec 2) The body's pose, held back where it would reach a tire (Q38),
## and lowered into soft ground.
func _pose_motion(s: Transform3D) -> Transform3D:
	var f := 1.0
	for c in _corners:
		var top: Vector3 = (c.rest as Vector3) + Vector3(0, float(c.r), 0)
		var drop := top.y - (s * top).y
		if drop <= 0.0:
			continue
		var room := float(c.get("clear", INF)) - maxf(float(c.travel), 0.0)
		if drop > room:
			f = minf(f, maxf(room, 0.0) / drop)
	if f < 1.0:
		# (Rauel, Dec 2: never touching beyond what the car already did
		# before: the cap never goes below the Dec 1 motion's own limits.)
		var p := _at_least(_pitch.x * f, _pitch.x, MAX_PITCH * 1.5)
		var ro := _at_least(_roll.x * f, _roll.x, MAX_ROLL * 1.3)
		var hv := _at_least(_heave.x * f, _heave.x, BUMP * radius)
		var rot := Basis(Vector3.RIGHT, p) * Basis(Vector3.BACK, ro)
		s = Transform3D(Basis.IDENTITY, Vector3(0, hv, 0)) \
			* Transform3D(Basis.IDENTITY, _pivot) * Transform3D(rot, Vector3.ZERO) * Transform3D(Basis.IDENTITY, -_pivot)
	if _sink != 0.0:
		s.origin.y -= _sink
	return s


static func _at_least(capped: float, full: float, old_limit: float) -> float:
	var floor_v := clampf(full, -old_limit, old_limit)
	return capped if absf(capped) >= absf(floor_v) else floor_v


## Stretches a part made along +X from 0 to 1 between two points.
func _span(node: MeshInstance3D, a: Vector3, b: Vector3, thick: float, wide: float) -> void:
	var x := b - a
	if x.length() < 1e-5:
		x = Vector3(1e-5, 0, 0)
	var up := Vector3.UP if absf(x.normalized().y) < 0.95 else Vector3.BACK
	var z := x.cross(up).normalized()
	var y := z.cross(x).normalized()
	node.transform = Transform3D(Basis(x, y * thick, z * wide), a)


# ------------------------------------------------------------ meshes
# All made once and shared by every car.

static func _box_into(st: SurfaceTool, c: Vector3, size: Vector3) -> void:
	var h := size * 0.5
	var p := [Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, h.y, -h.z), Vector3(-h.x, h.y, -h.z),
		Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z)]
	for f in [[0, 3, 2, 1], [4, 5, 6, 7], [0, 4, 7, 3], [1, 2, 6, 5], [3, 7, 6, 2], [0, 1, 5, 4]]:
		_quad(st, c + p[f[0]], c + p[f[1]], c + p[f[2]], c + p[f[3]])


## Adds a quad wound so its front face is (b - a) x (c - a) reversed (Godot's
## clockwise front faces), split into two triangles.
static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for v in [a, b, c, a, c, d]:
		st.add_vertex(v)


static func _rod_mesh() -> Mesh:
	if _mesh_cache.has("rod"):
		return _mesh_cache["rod"]
	# A round rod along +X from 0 to 1, radius 0.5.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 8
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var p0 := Vector3(0, cos(a0), sin(a0)) * 0.5
		var p1 := Vector3(0, cos(a1), sin(a1)) * 0.5
		st.set_normal(p0.normalized())
		st.add_vertex(p0)
		st.set_normal(p1.normalized())
		st.add_vertex(p1 + Vector3(1, 0, 0))
		st.set_normal(p1.normalized())
		st.add_vertex(p1)
		st.set_normal(p0.normalized())
		st.add_vertex(p0)
		st.set_normal(p0.normalized())
		st.add_vertex(p0 + Vector3(1, 0, 0))
		st.set_normal(p1.normalized())
		st.add_vertex(p1 + Vector3(1, 0, 0))
		# end caps
		st.set_normal(Vector3.LEFT)
		st.add_vertex(Vector3.ZERO)
		st.add_vertex(p1)
		st.add_vertex(p0)
		st.set_normal(Vector3.RIGHT)
		st.add_vertex(Vector3(1, 0, 0))
		st.add_vertex(p0 + Vector3(1, 0, 0))
		st.add_vertex(p1 + Vector3(1, 0, 0))
	var m := st.commit()
	_mesh_cache["rod"] = m
	return m


static func _arm_mesh() -> Mesh:
	if _mesh_cache.has("arm"):
		return _mesh_cache["arm"]
	# An A-arm: wide at the chassis (z -0.5..0.5), narrow at the hub, along +X.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outline := [Vector2(0, -0.5), Vector2(0.12, -0.5), Vector2(1.0, -0.09), Vector2(1.0, 0.09), Vector2(0.12, 0.5), Vector2(0, 0.5)]
	var hole := [Vector2(0.16, -0.3), Vector2(0.7, -0.07), Vector2(0.7, 0.07), Vector2(0.16, 0.3)]
	for y in [0.5, -0.5]:
		# top/bottom faces as a ring between the outline and the hole (both 6/4 pts)
		var ring_o := [outline[1], outline[2], outline[3], outline[4]]
		for i in 4:
			var j := (i + 1) % 4
			var a: Vector2 = ring_o[i]
			var b: Vector2 = ring_o[j]
			var c: Vector2 = hole[j]
			var d: Vector2 = hole[i]
			var q := [Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), Vector3(c.x, y, c.y), Vector3(d.x, y, d.y)]
			if y > 0:
				_quad(st, q[0], q[3], q[2], q[1])
			else:
				_quad(st, q[0], q[1], q[2], q[3])
		var e := [Vector3(0, y, -0.5), Vector3(0.12, y, -0.5), Vector3(0.12, y, 0.5), Vector3(0, y, 0.5)]
		if y > 0:
			_quad(st, e[0], e[3], e[2], e[1])
		else:
			_quad(st, e[0], e[1], e[2], e[3])
	for loop: Array in [outline, hole]:
		var cnt := loop.size()
		for i in cnt:
			var a: Vector2 = loop[i]
			var b: Vector2 = loop[(i + 1) % cnt]
			var q := [Vector3(a.x, -0.5, a.y), Vector3(b.x, -0.5, b.y), Vector3(b.x, 0.5, b.y), Vector3(a.x, 0.5, a.y)]
			if loop == outline:
				_quad(st, q[0], q[3], q[2], q[1])
			else:
				_quad(st, q[0], q[1], q[2], q[3])
	st.generate_normals()
	var m := st.commit()
	_mesh_cache["arm"] = m
	return m


static func _spring_mesh() -> Mesh:
	if _mesh_cache.has("spring"):
		return _mesh_cache["spring"]
	# A coil along +X from 0 to 1, coil radius 0.5, wire radius 0.07.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var coils := 7.0
	var steps := 7 * 18
	var sides := 6
	var wire := 0.075
	var rings := []
	for i in steps + 1:
		var t := float(i) / steps
		var a := TAU * coils * t
		var c := Vector3(t, cos(a) * 0.45, sin(a) * 0.45)
		var radial := Vector3(0, cos(a), sin(a))
		var tangent := Vector3(1.0 / (TAU * coils * 0.45), -sin(a), cos(a)).normalized()
		var bi := tangent.cross(radial).normalized()
		var ring := []
		for k in sides:
			var b := TAU * k / sides
			var n := radial * cos(b) + bi * sin(b)
			ring.append([c + n * wire, n])
		rings.append(ring)
	for i in steps:
		for k in sides:
			var k2 := (k + 1) % sides
			var quad := [rings[i][k], rings[i + 1][k], rings[i + 1][k2], rings[i][k2]]
			for idx in [0, 2, 1, 0, 3, 2]:
				st.set_normal(quad[idx][1])
				st.add_vertex(quad[idx][0])
	var m := st.commit()
	_mesh_cache["spring"] = m
	return m


## A knobby tire and its wheel, radius 1, axle along X, outer face toward +X.
## Surfaces: tire, rim, beadlock ring (car paint).
static func _wheel_mesh(width: float, tire: Material, rim: Material, paint: Material) -> ArrayMesh:
	var key := "wheel_%.3f" % width
	var mesh: ArrayMesh
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	if true:
		mesh = ArrayMesh.new()
		var hw := width * 0.5
		var n := 40
		# Tire carcass: a revolved profile (x, radius).
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var prof := [Vector2(-hw * 0.94, 0.6), Vector2(-hw, 0.66), Vector2(-hw, 0.8), Vector2(-hw * 0.86, 0.87),
			Vector2(hw * 0.86, 0.87), Vector2(hw, 0.8), Vector2(hw, 0.66), Vector2(hw * 0.94, 0.6)]
		_revolve(st, prof, n, true)
		_revolve(st, [Vector2(hw * 0.55, 0.0), Vector2(hw * 0.55, 0.6)], n, true)          # dark back of the dish
		# Knobs: two staggered rows of blocks, plus shoulder lugs.
		var rows := 20
		for row in 2:
			for i in rows:
				var a := TAU * (i + 0.5 * row) / rows
				var da := TAU / rows * 0.27
				var x0 := -hw * 0.95 if row == 0 else hw * 0.05
				var x1 := -hw * 0.05 if row == 0 else hw * 0.95
				if i % 2 == 1:      # alternate long and short blocks, like a real tread
					if row == 0:
						x0 = -hw * 0.75
					else:
						x1 = hw * 0.75
				_knob(st, x0, x1, a - da, a + da, 0.85, 1.0)
		st.generate_normals()
		st.commit(mesh)
		mesh.surface_set_material(0, tire)
		# Rim: barrel, a six-spoke face and a hub.
		var sr := SurfaceTool.new()
		sr.begin(Mesh.PRIMITIVE_TRIANGLES)
		_revolve(sr, [Vector2(hw * 0.9, 0.6), Vector2(-hw * 0.9, 0.6)], n, false)          # barrel (seen from inside)
		_revolve(sr, [Vector2(hw * 0.95, 0.06), Vector2(hw * 0.95, 0.2), Vector2(hw * 0.7, 0.24)], 12, true)   # hub cap
		for i in 6:
			var a := TAU * i / 6.0
			var d := Vector3(0, cos(a), sin(a))
			var side := Vector3(0, -sin(a), cos(a))
			var o := Vector3(hw * 0.8, 0, 0)
			var p := [o + d * 0.18 - side * 0.07, o + d * 0.18 + side * 0.07, o + d * 0.58 + side * 0.11, o + d * 0.58 - side * 0.11]
			var back := Vector3(-hw * 0.25, 0, 0)
			_quad(sr, p[0], p[3], p[2], p[1])
			_quad(sr, p[0] + back, p[1] + back, p[2] + back, p[3] + back)
			for e in 4:
				var a0: Vector3 = p[e]
				var a1: Vector3 = p[(e + 1) % 4]
				_quad(sr, a0, a1, a1 + back, a0 + back)
		sr.generate_normals()
		sr.commit(mesh)
		mesh.surface_set_material(1, rim)
		# Beadlock ring on the outer face.
		var sb := SurfaceTool.new()
		sb.begin(Mesh.PRIMITIVE_TRIANGLES)
		_revolve(sb, [Vector2(hw * 0.92, 0.55), Vector2(hw * 1.02, 0.57), Vector2(hw * 1.02, 0.66), Vector2(hw * 0.92, 0.68)], n, true)
		sb.generate_normals()
		sb.commit(mesh)
		mesh.surface_set_material(2, paint)
		_mesh_cache[key] = mesh
	return mesh


## Revolves a profile of (x, radius) points around the X axis.
static func _revolve(st: SurfaceTool, prof: Array, n: int, outward: bool) -> void:
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		for j in prof.size() - 1:
			var p: Vector2 = prof[j]
			var q: Vector2 = prof[j + 1]
			var v00 := Vector3(p.x, cos(a0) * p.y, sin(a0) * p.y)
			var v01 := Vector3(p.x, cos(a1) * p.y, sin(a1) * p.y)
			var v10 := Vector3(q.x, cos(a0) * q.y, sin(a0) * q.y)
			var v11 := Vector3(q.x, cos(a1) * q.y, sin(a1) * q.y)
			if outward:
				_quad(st, v00, v10, v11, v01)
			else:
				_quad(st, v00, v01, v11, v10)


static func _knob(st: SurfaceTool, x0: float, x1: float, a0: float, a1: float, r0: float, r1: float) -> void:
	var pts := []
	for r in [r0, r1]:
		for a in [a0, a1]:
			for x in [x0, x1]:
				pts.append(Vector3(x, cos(a) * r, sin(a) * r))
	# index = r*4 + a*2 + x
	var faces := [[4, 5, 7, 6], [0, 2, 3, 1], [0, 1, 5, 4], [2, 6, 7, 3], [0, 4, 6, 2], [1, 3, 7, 5]]
	for f in faces:
		_quad(st, pts[f[0]], pts[f[1]], pts[f[2]], pts[f[3]])
