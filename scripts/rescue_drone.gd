extends Node3D
## The rescue drone (Oct 11, Rauel): a big black-and-white checkerboard
## quadcopter that fetches a car that's gone out of bounds. The car stops
## dead, the drone sweeps in from above and behind, lowers its claw, lifts
## the car, flies it back and sets it down, then flies off.
##
##   const RescueDrone := preload("res://scripts/rescue_drone.gd")
##   RescueDrone.rescue(car)          # racing: back to the car's respawn point
##   RescueDrone.rescue(car, {"fade": true, "to": xf})   # Basher Park
##
## Options: "fade" (the screen fades to black on the way and back in as the
## car is lowered: the camera is moved over while it's dark), "to" (where to
## put the car down, else its respawn point, read every frame so a race
## moving it is followed). The car is let go with car.respawn(), so all the
## usual respawn bookkeeping happens. While carried the car is held
## (RCCar.hold) and touches nothing (no items, checkpoints, other cars).
## A car that's already being rescued is left alone; any number of cars can
## be rescued at once. A race manager with before_rescue(car) is told first.

## Seconds: the car stopping; the drone arriving over it (from the start);
## the claw going down and latching; lifting; the flight (from FLY_MIN, at
## FLY_SPEED, up to FLY_MAX); lowering; flying off.
const STOP := 0.3
const ARRIVE := 0.75
const GRAB := 0.25
const LIFT := 0.35
const FLY_MIN := 0.6
const FLY_MAX := 1.5
const FLY_SPEED := 45.0
const FADE_FLY := 0.5
const LOWER := 0.45
const LEAVE := 1.4
## Metres: the claw's cable while carrying; how high the car is lifted; how
## far above its drop point the car is when the lowering starts.
const CABLE := 1.1
const LIFT_H := 2.5
const DROP_H := 2.0
const BELLY := 0.32

var car: RCCar
var fade := false
var _to: Variant = null          # Transform3D, or null: the car's respawn point
var _t := 0.0
var _phase := 0                  # 0 stop + arrive, 1 grab, 2 lift, 3 fly, 4 lower, 5 leave
var _pt := 0.0                   # time in this phase
var _stamp := 0
var _layer := 1
var _carrying := false           # (its collision layer is off meanwhile)
var _vel := Vector3.ZERO         # the car's, while it's stopping
var _from := Vector3.ZERO        # where the drone starts this phase
var _start := Vector3.ZERO       # where it came in from
var _fly_time := 1.0
var _top := 0.7                  # the car's roof above its origin
var _cable := 0.2
var _basis0 := Basis.IDENTITY    # the car's when it was picked up
var _leave_dir := Vector3.FORWARD
var _rotors: Array[Node3D] = []
var _leds: Array[MeshInstance3D] = []
var _cable_mesh: MeshInstance3D
var _claw: Node3D
var _prongs: Array[Node3D] = []
var _hum: AudioStreamPlayer3D
var _black: ColorRect

static var _mats := {}


## Send a drone for `car`. Returns the drone, or null when the car is
## already being rescued (or can't be).
static func rescue(c: RCCar, opts := {}) -> Node3D:
	if c == null or not c.is_inside_tree() or busy(c) or c.in_beam():
		return null
	# (Nov 17, Rauel) Fetched back after going out: 3 honeycombs lost.
	if c.has_method("lose_combs"):
		c.lose_combs(3, false)
	var d: Node3D = (load("res://scripts/rescue_drone.gd") as GDScript).new()
	d.name = "RescueDrone"
	d.set("car", c)
	d.set("fade", bool(opts.get("fade", false)))
	if opts.has("to"):
		d.set("_to", opts["to"])
	c.get_parent().add_child(d)
	return d


## True while a drone has (or is on its way to) this car.
static func busy(c: Node) -> bool:
	return c != null and c.has_meta("rescue_drone") and is_instance_valid(c.get_meta("rescue_drone"))


## The DropReset areas (water, a fountain, tar) under the level `root`.
static func drop_resets(level: Node) -> Array:
	return level.find_children("*", "DropReset", true, false)


## True when `p` is over (or in) one of `drops`: a car falling there is the
## DropReset's (its splash and reset), not the drone's.
static func over_drop(drops: Array, p: Vector3) -> bool:
	for d in drops:
		var a := d as Area3D
		if a == null or not is_instance_valid(a):
			continue
		var size: Vector3 = a.get("size")
		var l := a.global_transform.affine_inverse() * p
		if absf(l.x) < size.x * 0.5 and absf(l.z) < size.z * 0.5 and l.y > -size.y * 0.5:
			return true
	return false


func _ready() -> void:
	top_level = true
	if car == null:
		return   # (an icon renderer or a test building the model)
	car.set_meta("rescue_drone", self)
	var rm := get_tree().get_first_node_in_group("race_manager")
	if rm and rm.has_method("before_rescue"):
		rm.call("before_rescue", car)
	car.hold(30.0)   # (respawn() lets go)
	_stamp = car._last_respawn_ms
	_vel = car.velocity if car.velocity.length() > 0.5 else -car.global_basis.z * car.speed
	_top = clampf(float(car.get("_model_top")), 0.4, 1.4)
	_build()
	# In from behind the car and above it.
	var back := Vector3(_vel.x, 0.0, _vel.z)
	if back.length() < 2.0:
		back = -car.global_basis.z
		back.y = 0.0
	back = -back.normalized() if back.length() > 0.01 else Vector3.BACK
	_start = car.global_position + back * 24.0 + Vector3.UP * 15.0
	global_position = _start
	look_at(car.global_position + Vector3.UP * 3.0, Vector3.UP)
	reset_physics_interpolation()


func _exit_tree() -> void:
	if car and is_instance_valid(car) and car.has_meta("rescue_drone") and car.get_meta("rescue_drone") == self:
		car.remove_meta("rescue_drone")
		if _carrying:
			car.collision_layer = _layer


func _physics_process(delta: float) -> void:
	if car == null:
		return
	_t += delta
	_pt += delta
	_spin(delta)
	if _phase < 5:
		if not is_instance_valid(car) or not car.is_inside_tree():
			queue_free()
			return
		if car._last_respawn_ms != _stamp:
			# Something else put the car back meanwhile (a restart, a hazard).
			_let_go(false)
			return
	match _phase:
		0: _stop_and_arrive(delta)
		1: _grab()
		2: _lift()
		3: _fly()
		4: _lower()
		5: _leave(delta)


## The car stops dead (a quick skid to a halt, or hanging where it was in
## the air); the drone swoops down onto a spot over its roof.
func _stop_and_arrive(delta: float) -> void:
	if _pt < STOP + 0.2:
		_vel = _vel.lerp(Vector3.ZERO, 1.0 - exp(-14.0 * delta))
		if _vel.length_squared() > 0.01:
			var hit := car.move_and_collide(_vel * delta)
			if hit:
				_vel = _vel.slide(hit.get_normal()) * 0.5
	var over := _hook_spot()
	var u := clampf(_pt / ARRIVE, 0.0, 1.0)
	var e := 1.0 - (1.0 - u) * (1.0 - u)
	# A curved swoop: down the back of a bezier that ends level over the car.
	var ctrl := over + (_start - over) * Vector3(0.45, 0.0, 0.45) + Vector3.UP * 3.0
	var a := _start.lerp(ctrl, e)
	var b := ctrl.lerp(over, e)
	_move_to(a.lerp(b, e), delta)
	_cable = 0.2
	_place_cable()
	if u >= 1.0:
		_next(1)


func _grab() -> void:
	var u := clampf(_pt / GRAB, 0.0, 1.0)
	global_position = _hook_spot()
	_level(1.0 - exp(-10.0 * get_physics_process_delta_time()))
	_cable = lerpf(0.2, CABLE, u)
	_place_cable()
	_close_claw(u)
	if u >= 1.0:
		_layer = car.collision_layer
		car.collision_layer = 0   # (carried: it touches nothing)
		_carrying = true
		_basis0 = car.global_basis.orthonormalized()
		Weapons.play_at(get_parent(), car.global_position, "car_bump", -6.0)
		_next(2)


func _lift() -> void:
	var u := clampf(_pt / LIFT, 0.0, 1.0)
	global_position = _from + Vector3.UP * LIFT_H * smoothstep(0.0, 1.0, u)
	_carry(_basis0.slerp(_level_basis(_basis0), smoothstep(0.0, 1.0, u)), u)
	if u >= 1.0:
		var dist := global_position.distance_to(_drop_spot())
		_fly_time = FADE_FLY if fade else clampf(dist / FLY_SPEED, FLY_MIN, FLY_MAX)
		_basis0 = car.global_basis.orthonormalized()
		_next(3)


func _fly() -> void:
	var u := clampf(_pt / _fly_time, 0.0, 1.0)
	var to := _drop_spot()
	if fade:
		# Fade to black on the way; once it's dark, the drone (and the car,
		# and the camera) are over the drop point.
		_set_black(u)
		var s := smoothstep(0.0, 1.0, u) * 0.35
		global_position = _from.lerp(to, s) + Vector3.UP * sin(PI * s) * 2.0
		_carry(_basis0, 0.0)
		if u >= 1.0:
			global_position = to
			_carry(_target().basis.orthonormalized(), 1.0)
			reset_physics_interpolation()
			car.reset_physics_interpolation()
			for cam in get_tree().get_nodes_in_group("chase_camera"):
				if cam.get("target") == car and cam.has_method("snap_to_target"):
					cam.call("snap_to_target")
			_next(4)
		return
	var s := smoothstep(0.0, 1.0, u)
	var dist := _from.distance_to(to)
	var arc := clampf(dist * 0.15, 2.0, 16.0)
	var was := global_position
	global_position = _from.lerp(to, s) + Vector3.UP * arc * sin(PI * s)
	var step := global_position - was
	_face(step, get_physics_process_delta_time())
	_carry(_basis0.slerp(_target().basis.orthonormalized(), smoothstep(0.2, 0.9, u)), 1.0)
	if u >= 1.0:
		_next(4)


func _lower() -> void:
	var u := clampf(_pt / LOWER, 0.0, 1.0)
	var xf := _target()
	global_position = xf.origin + Vector3.UP * (_hang() + DROP_H * (1.0 - smoothstep(0.0, 1.0, u)))
	_carry(xf.basis.orthonormalized(), 1.0)
	if fade:
		_set_black(1.0 - u)
	if u >= 1.0:
		_release()


## Put the car down: respawn() at the drop point does the rest.
func _release() -> void:
	car.collision_layer = _layer
	_carrying = false
	if _to is Transform3D:
		var keep := car.respawn_point()
		car.set_respawn_point(_to)
		car.respawn()
		car.set_respawn_point(keep)
	else:
		car.respawn()
	Weapons.play_at(get_parent(), car.global_position, "land", -8.0)
	_let_go(true)


func _let_go(released: bool) -> void:
	if _carrying:
		car.collision_layer = _layer
		_carrying = false
	if not released and car._last_respawn_ms == _stamp:
		car.held_left = 0.0
	if car.has_meta("rescue_drone") and car.get_meta("rescue_drone") == self:
		car.remove_meta("rescue_drone")
	_set_black(0.0)
	_leave_dir = -car.global_basis.z if released else -global_basis.z
	_leave_dir.y = 0.0
	_leave_dir = _leave_dir.normalized() if _leave_dir.length() > 0.1 else Vector3.FORWARD
	_next(5)


func _leave(delta: float) -> void:
	var u := clampf(_pt / LEAVE, 0.0, 1.0)
	_cable = lerpf(_cable, 0.15, 1.0 - exp(-8.0 * delta))
	_place_cable()
	_close_claw(1.0 - u * 3.0)
	_vel = _vel.lerp(Vector3.UP * 12.0 + _leave_dir * 22.0, 1.0 - exp(-3.0 * delta))
	var was := global_position
	global_position += _vel * delta
	_face(global_position - was, delta)
	if _hum:
		_hum.volume_db = lerpf(-3.0, -30.0, u)
	if u >= 1.0:
		queue_free()


# ------------------------------------------------------------ helpers
func _next(phase: int) -> void:
	_phase = phase
	_pt = 0.0
	_from = global_position
	if phase == 5:
		_vel = Vector3.ZERO


## Where the car goes: `to`, or its respawn point (as it is right now).
func _target() -> Transform3D:
	return _to if _to is Transform3D else car.respawn_point()


func _hang() -> float:
	return BELLY + _cable + _top


## The drone over the car with the claw just above the roof.
func _hook_spot() -> Vector3:
	return car.global_position + Vector3.UP * (BELLY + CABLE + _top)


## The drone over the drop point, at the start of the lowering.
func _drop_spot() -> Vector3:
	return _target().origin + Vector3.UP * (BELLY + CABLE + _top + DROP_H)


## The car hanging under the claw (it swings a little as it goes).
func _carry(b: Basis, swing: float) -> void:
	var sway := Basis(Vector3.RIGHT, sin(_t * 5.0) * 0.05 * swing) * Basis(Vector3.FORWARD, sin(_t * 3.7) * 0.04 * swing)
	car.global_transform = Transform3D(sway * b, global_position - Vector3.UP * _hang())
	_place_cable()


## The car's heading, made level.
func _level_basis(b: Basis) -> Basis:
	var f := -b.z
	f.y = 0.0
	if f.length() < 0.1:
		f = Vector3.FORWARD
	return Basis.looking_at(f.normalized(), Vector3.UP)


func _level(k: float) -> void:
	var b := global_basis.orthonormalized()
	global_basis = b.slerp(_level_basis(b), k)


func _move_to(p: Vector3, delta: float) -> void:
	var step := p - global_position
	global_position = p
	_face(step, delta)


## Nose toward where it's going, tipped forward with speed, like a real one.
func _face(step: Vector3, delta: float) -> void:
	var flat := Vector3(step.x, 0.0, step.z)
	var b := global_basis.orthonormalized()
	if flat.length() > 0.002:
		var spd := flat.length() / maxf(delta, 0.001)
		var want := Basis.looking_at(flat.normalized(), Vector3.UP) * Basis(Vector3.RIGHT, -clampf(spd * 0.006, 0.0, 0.35))
		global_basis = b.slerp(want.orthonormalized(), 1.0 - exp(-6.0 * delta))
	else:
		_level(1.0 - exp(-6.0 * delta))


func _spin(delta: float) -> void:
	for i in _rotors.size():
		_rotors[i].rotate_y((70.0 if i % 2 == 0 else -70.0) * delta)
	var blink := fmod(_t, 0.5) < 0.25
	for i in _leds.size():
		_leds[i].visible = blink == (i % 2 == 0) or i >= 4


func _place_cable() -> void:
	if _cable_mesh == null:
		return
	# (The drone tips as it flies; the cable and claw hang straight down.)
	_cable_mesh.global_basis = Basis.IDENTITY.scaled(Vector3(1, maxf(_cable, 0.05), 1))
	_cable_mesh.global_position = global_position + Vector3.DOWN * (BELLY + _cable * 0.5)
	_claw.global_basis = car.global_basis.orthonormalized() if _phase >= 2 and _phase <= 4 else _level_basis(global_basis.orthonormalized())
	_claw.global_position = global_position + Vector3.DOWN * (BELLY + _cable)


## 0 = prongs open, 1 = shut round the roof.
func _close_claw(k: float) -> void:
	var a := lerpf(0.55, 0.05, clampf(k, 0.0, 1.0))
	# (Prongs on the -Z, -X, +Z, +X sides; tips swing outward to open.)
	if _prongs.size() == 4:
		_prongs[0].rotation = Vector3(a, 0, 0)
		_prongs[1].rotation = Vector3(0, 0, -a)
		_prongs[2].rotation = Vector3(-a, 0, 0)
		_prongs[3].rotation = Vector3(0, 0, a)


func _set_black(a: float) -> void:
	if not fade:
		return
	if _black == null:
		if a <= 0.0:
			return
		var layer := CanvasLayer.new()
		layer.layer = 50
		add_child(layer)
		_black = ColorRect.new()
		_black.color = Color(0, 0, 0, 0)
		_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_black.set_anchors_preset(Control.PRESET_FULL_RECT)
		layer.add_child(_black)
	_black.color.a = clampf(a, 0.0, 1.0)


# ------------------------------------------------------------ the model
static func _mat(key: String) -> Material:
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	match key:
		"checker":
			var img := Image.create(2, 2, false, Image.FORMAT_RGB8)
			img.set_pixel(0, 0, Color(0.06, 0.06, 0.07))
			img.set_pixel(1, 1, Color(0.06, 0.06, 0.07))
			img.set_pixel(1, 0, Color(0.95, 0.95, 0.95))
			img.set_pixel(0, 1, Color(0.95, 0.95, 0.95))
			m.albedo_texture = ImageTexture.create_from_image(img)
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			m.uv1_triplanar = true
			m.uv1_scale = Vector3.ONE * 1.25   # (checks about 0.4 m)
			m.roughness = 0.4
		"dark":
			m.albedo_color = Color(0.08, 0.08, 0.09)
			m.roughness = 0.35
			m.metallic = 0.3
		"white":
			m.albedo_color = Color(0.93, 0.93, 0.93)
			m.roughness = 0.5
		"disc":
			m.albedo_color = Color(0.85, 0.88, 0.92, 0.28)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		"cable":
			m.albedo_color = Color(0.15, 0.15, 0.16)
			m.roughness = 0.6
		"claw":
			m.albedo_color = Color(1.0, 0.78, 0.1)
			m.roughness = 0.4
			m.metallic = 0.4
		"led_w":
			m = Weapons.lit(Color(0.85, 0.95, 1.0), 0.0, 5.0)
		"led_r":
			m = Weapons.lit(Color(1.0, 0.15, 0.1), 0.0, 5.0)
		"led_a":
			m = Weapons.lit(Color(1.0, 0.65, 0.1), 0.0, 4.0)
	_mats[key] = m
	return m


func _box(size: Vector3, mat: String, pos: Vector3, parent: Node3D = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(mat)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _ball(r: float, mat: String, pos: Vector3, parent: Node3D = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 12
	sm.rings = 6
	mi.mesh = sm
	mi.material_override = _mat(mat)
	mi.position = pos
	parent.add_child(mi)
	return mi


## About 3.4 m across the rotor guards (a car is about 2.2 m long).
func _build() -> void:
	# Body: a checkered box with a dark nose pod and a rounded lid.
	_box(Vector3(1.5, 0.5, 2.0), "checker", Vector3.ZERO)
	var lid := _ball(0.75, "checker", Vector3(0, 0.22, 0.05))
	lid.scale = Vector3(1.0, 0.35, 1.25)
	_box(Vector3(0.9, 0.3, 0.3), "dark", Vector3(0, -0.06, -1.1))
	_ball(0.12, "dark", Vector3(0, -0.12, -1.22))   # camera
	# Arms, motors, rotor guards, rotors.
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var arm := _box(Vector3(0.16, 0.12, 1.3), "dark", Vector3(sx * 0.62, 0.05, sz * 0.62))
			arm.rotation.y = sx * sz * deg_to_rad(45.0)
			var hub_at := Vector3(sx * 1.08, 0.12, sz * 1.08)
			var motor := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.15
			cm.bottom_radius = 0.17
			cm.height = 0.24
			cm.radial_segments = 12
			motor.mesh = cm
			motor.material_override = _mat("white")
			motor.position = hub_at
			add_child(motor)
			var guard := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.66
			tm.outer_radius = 0.74
			tm.rings = 24
			tm.ring_segments = 6
			guard.mesh = tm
			guard.material_override = _mat("checker")
			guard.position = hub_at + Vector3.UP * 0.1
			add_child(guard)
			var hub := Node3D.new()
			hub.position = hub_at + Vector3.UP * 0.15
			add_child(hub)
			var disc := MeshInstance3D.new()
			var dm := CylinderMesh.new()
			dm.top_radius = 0.64
			dm.bottom_radius = 0.64
			dm.height = 0.01
			dm.radial_segments = 20
			disc.mesh = dm
			disc.material_override = _mat("disc")
			disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			hub.add_child(disc)
			_box(Vector3(1.2, 0.02, 0.1), "dark", Vector3.ZERO, hub)
			_rotors.append(hub)
	# Lights: white at the front, red at the back (blinking), amber beacons.
	for sx in [-1.0, 1.0]:
		_leds.append(_ball(0.07, "led_w", Vector3(sx * 0.55, -0.1, -1.02)))
		_leds.append(_ball(0.07, "led_r", Vector3(sx * 0.55, -0.1, 1.02)))
	_leds.append(_ball(0.08, "led_a", Vector3(0, 0.42, 0.05)))
	# Legs (skids) either side, clear of the claw.
	for sx in [-1.0, 1.0]:
		_box(Vector3(0.08, 0.08, 1.5), "dark", Vector3(sx * 0.7, -0.55, 0))
		_box(Vector3(0.06, 0.3, 0.06), "dark", Vector3(sx * 0.7, -0.38, -0.5))
		_box(Vector3(0.06, 0.3, 0.06), "dark", Vector3(sx * 0.7, -0.38, 0.5))
	# The winch cable and the claw (hang straight down, see _place_cable).
	_cable_mesh = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.035
	cyl.bottom_radius = 0.035
	cyl.height = 1.0
	cyl.radial_segments = 6
	_cable_mesh.mesh = cyl
	_cable_mesh.material_override = _mat("cable")
	add_child(_cable_mesh)
	_claw = Node3D.new()
	add_child(_claw)
	_box(Vector3(0.5, 0.14, 0.5), "claw", Vector3(0, 0.05, 0), _claw)
	for i in 4:
		var pivot := Node3D.new()
		var side := Vector3(0, 0, -0.24) if i == 0 else Vector3(-0.24, 0, 0) if i == 1 else Vector3(0, 0, 0.24) if i == 2 else Vector3(0.24, 0, 0)
		pivot.position = side
		_claw.add_child(pivot)
		_box(Vector3(0.08, 0.36, 0.08), "claw", Vector3(0, -0.16, 0), pivot)
		_prongs.append(pivot)
	_close_claw(0.0)
	_place_cable()
	_hum = AudioStreamPlayer3D.new()
	_hum.stream = load("res://assets/sfx/drone_loop.wav")
	_hum.bus = "SFX"
	_hum.volume_db = -3.0
	_hum.pitch_scale = 0.75   # (a bigger drone than the item's)
	_hum.unit_size = 24.0
	_hum.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP
	add_child(_hum)
	_hum.play()
