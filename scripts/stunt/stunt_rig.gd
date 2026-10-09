class_name StuntRig
extends Node
## Basher Park's car controls (Rauel's design doc, Oct 8, reworked Oct 8
## from his playtest: "Tony Hawk Pro Skater controls, directly adapted to
## an RC car"). A child of the RCCar; the car hands it every physics tick
## (car.stunt.take_over), so NOTHING from the racing car's driving runs in
## this mode: no drift boost, no boost, no slam, no wall rides, no racing
## air flips. Only the body, wheels, sounds and camera are shared.
##
##   Left stick up / RT       gas (no auto-forward)
##   Left stick down / LT     brake, then reverse
##   Left stick left / right  steer; in the air: spin (THPS style)
##   Left stick up / down     in the air: tip the nose to line up landings
##   A (hold, release)        crouch to charge, jump on release (an ollie)
##   X in the air             flip (stick up: frontflip, else backflip);
##                            press again for another
##   B in the air             barrel roll (stick left / right)
##   LB / RB in the air       spin left / right (full speed)
##   Y                        lock onto a rail (it eases you on), or hold a
##                            lip; pressed a moment early still counts
##   A on a rail / lip        jump off (Y on a rail lets go)
##
## Landing is forgiving: land on your wheels within 70 degrees of the
## ground and any flip or roll within 80 degrees of done counts; which way
## you face doesn't matter (the car swings round to where you're going).
## Combos: tricks add base points; each new kind of trick raises the
## multiplier by 1; a clean landing banks base x multiplier; a crash loses
## it. A crash is a short tumble, then you're back on your wheels where you
## stopped.

signal trick_done(label: String, points: int)
signal combo_changed(base: int, mult: int, names: Array)
signal combo_banked(points: int, base: int, mult: int, names: Array)
signal combo_lost(reason: String)
signal signature_done(rail_id: String)

const FLIP_RATE := deg_to_rad(420.0)
const ROLL_RATE := deg_to_rad(420.0)
const SPIN_RATE := deg_to_rad(400.0)
const NUDGE_RATE := 1.6           # tipping the nose in the air (radians a second)
const NUDGE_MAX := deg_to_rad(40.0)
const LAND_UP := 70.0             # degrees off the ground's up and still on your wheels
const LAND_TRICK := 80.0          # a flip / roll this close to done counts
const LOCK_REACH := 4.5
const LOCK_BUFFER := 0.35         # Y pressed this long before reaching a rail
const LIP_PAY_MAX := 5.0
const RAIL_PAY := 50.0

@export var top_speed := 34.0
@export var accel := 20.0
@export var brake_decel := 34.0
@export var coast := 1.4          # rolling resistance: you roll a long way
@export var reverse_max := 9.0
@export var turn_slow := 2.8      # radians a second, slow / at top speed
@export var turn_fast := 1.7
@export var jump_min := 9.5
@export var jump_max := 16.0
@export var charge_time := 0.7

var car: RCCar
var enabled := true
var state := "ground"             # ground / air / rail / lip / crash
var speed := 0.0                  # on the ground: along the nose (- = reversing)

# The combo in progress.
var combo_base := 0.0
var combo_ids := {}
var combo_names: Array[String] = []
var best_combo := 0

# Jumping.
var _charge := 0.0
var _charging := false
var _lost_t := 0.0                # off the ground this long (a small bump isn't air)

# This airborne segment.
var _air := false                 # (kept for tests and the camera)
var _b0 := Basis.IDENTITY         # the car's turn at takeoff: tricks are measured from it
var _yaw := 0.0
var _pitch := 0.0                 # flips (signed)
var _nudge := 0.0                 # the stick's nose tip
var _roll := 0.0
var _flip_left := 0.0
var _flip_name := ""
var _roll_left := 0.0
var _roll_name := ""
var _flips := {}                  # name -> how many this air
var _flip_slot := {}              # name -> its line in combo_names
var _yaw_halves := 0
var _spin_slot := -1
var _air_t := 0.0
var _lock_buf := 0.0

# Rails and lips.
var _rail: StuntRail = null
var _rail_d := 0.0
var _rail_dir := 1.0
var _rail_v := 0.0
var _rail_from := -1.0
var _blend := 1.0
var _blend_from := Transform3D.IDENTITY
var _lip: StuntRail = null
var _lip_d := 0.0
var _lip_t := 0.0
var _lip_xf := Transform3D.IDENTITY
var _lock_cool := 0.0

# Crashed.
var _crash_t := 0.0
var _fell := false
var _recovering := false


func _ready() -> void:
	car = get_parent() as RCCar
	car.stunt = self
	car.boost = 0.0
	car.max_jumps = 1
	car.wall_slam = false
	car.respawn_speed = 0.0
	car.floor_max_angle = deg_to_rad(60.0)
	car.respawning.connect(_on_respawning)


## (Racing hooks the car still calls on its way past; unused here.)
func throttle(raw: float) -> float:
	return raw


func jump_step(_on_floor: bool) -> void:
	pass


func camera_steady() -> bool:
	return state == "air" or state == "crash"


func in_combo() -> bool:
	return not combo_names.is_empty()


func crashed() -> bool:
	return state == "crash"


func on_rail() -> bool:
	return _rail != null


func on_lip() -> bool:
	return _lip != null


func _s(action: String) -> float:
	return car._strength(action)


# ------------------------------------------------------------ every tick
## The car's whole physics tick in this mode. Always true: the racing car
## does nothing else.
func take_over(delta: float) -> bool:
	_lock_cool = maxf(_lock_cool - delta, 0.0)
	_lock_buf = maxf(_lock_buf - delta, 0.0)
	if car._just_pressed("stunt_lock"):
		_lock_buf = LOCK_BUFFER
	if not enabled:
		# (The run's over: roll to a stop.)
		speed = move_toward(speed, 0.0, 30.0 * delta)
		car.velocity = -car.global_basis.z * speed + Vector3.DOWN * 4.0
		car.move_and_slide()
		car.speed = speed
		return true
	match state:
		"crash":
			_update_crash(delta)
		"rail":
			_update_rail(delta)
		"lip":
			_update_lip(delta)
		"air":
			_update_air(delta)
		_:
			_update_ground(delta)
	if car.global_position.y < car.kill_height + 5.0 and state != "crash":
		_crash("FELL", true)
	car.speed = speed
	return true


# ------------------------------------------------------------ ground
func _update_ground(delta: float) -> void:
	var up := car.global_basis.y
	car.up_direction = up
	var gas := maxf(_s("accelerate"), _s("pitch_down"))     # (stick up = pitch_down)
	var brk := maxf(_s("brake"), _s("pitch_up"))            # (stick down)
	var steer := car._axis("steer_right", "steer_left")     # + = left
	if gas > 0.05 and speed < top_speed:
		speed = minf(speed + accel * gas * delta, top_speed)
	if brk > 0.05:
		if speed > 0.5:
			speed = maxf(speed - brake_decel * brk * delta, 0.0)
		else:
			speed = maxf(speed - accel * 0.6 * brk * delta, -reverse_max)
	if gas <= 0.05 and brk <= 0.05:
		speed = move_toward(speed, 0.0, coast * delta)
	# Slopes: downhill speeds you up, uphill (a quarter pipe) slows you.
	var fwd := -car.global_basis.z
	speed -= car.gravity * fwd.y * delta
	speed = clampf(speed, -reverse_max - 8.0, top_speed * 1.4)
	# Steering: sharp when slow, wider when fast; backwards when reversing.
	var k := clampf(absf(speed) / top_speed, 0.0, 1.0)
	var rate := lerpf(turn_slow, turn_fast, k) * clampf(absf(speed) / 3.0, 0.35, 1.0)
	car.rotate(up.normalized(), steer * rate * delta * (1.0 if speed >= -0.5 else -1.0))
	fwd = -car.global_basis.z
	# Charge a jump while A is held; jump on release.
	if car._pressed("jump"):
		_charging = true
		_charge = minf(_charge + delta / charge_time, 1.0)
		car.squish(_charge * 0.25)
	elif _charging:
		_charging = false
		_jump(lerpf(jump_min, jump_max, _charge))
		_charge = 0.0
		car.squish(0.0)
		return
	var before := fwd * speed
	car.velocity = before - up * 3.0
	car.floor_snap_length = 1.2
	car.move_and_slide()
	# Walls: glance off, or a wipeout if you drive straight into one fast.
	for i in car.get_slide_collision_count():
		var n := car.get_slide_collision(i).get_normal()
		if absf(n.dot(up)) > 0.5:
			continue
		var into := -before.dot(n)
		if into > 24.0 and absf(fwd.dot(n)) > 0.75:
			_crash("WIPEOUT")
			return
		if into > 1.0:
			var along := fwd - n * fwd.dot(n)
			if along.length() > 0.2 and absf(fwd.dot(n)) < 0.9:
				car.global_basis = Basis.looking_at(along.normalized(), up).orthonormalized()
			speed *= 0.55 if absf(fwd.dot(n)) > 0.7 else 0.9
	if car.is_on_floor() and car.get_floor_normal().y > 0.1:
		_lost_t = 0.0
		var n := car.get_floor_normal()
		_align_to(n, 1.0 - exp(-14.0 * delta))
	elif car.global_basis.y.y < 0.1:
		# (On a sheer wall: you can't drive up walls in this mode. Off you come.)
		car.velocity = before
		_start_air()
		return
	else:
		_lost_t += delta
		if _lost_t > 0.07:
			# Off the edge of something (a ramp, a lip): that's air. Out of a
			# steep quarter pipe going up, straight up (vert): you come back
			# down into the pipe, not over the top into whatever's behind it.
			var v := before
			var cup := car.global_basis.y
			if cup.y < 0.55 and v.y > 3.0:
				var out := Vector3(cup.x, 0, cup.z).normalized()   # (from the wall into the room)
				var h := Vector3(v.x, 0, v.z)
				var toward_wall := minf(h.dot(out), 0.0)
				v -= out * toward_wall
				v += out * 1.2
			car.velocity = v
			_start_air()
			return
	# Lock on from the ground too (a rail you drive up to, a lip at the top).
	if _lock_buf > 0.0 and _lock_cool <= 0.0 and _try_lock():
		return
	# Back on the ground with a combo running (off a rail): bank it.
	if in_combo():
		_bank()
	car._update_visuals(steer, delta)


func _jump(v: float) -> void:
	var up := car.global_basis.y
	car.velocity = -car.global_basis.z * speed + up * v
	car.jumped.emit()
	Weapons.play_at(car.get_parent(), car.global_position, "jump", -6.0)
	_start_air()


## Turn the car so its up is `n`, keeping its heading as close as it can.
func _align_to(n: Vector3, t: float) -> void:
	var up := car.global_basis.y
	if up.angle_to(n) < 0.001:
		return
	var q := Quaternion(up, n)
	var target := (Basis(q) * car.global_basis).orthonormalized()
	car.global_basis = car.global_basis.orthonormalized().slerp(target, clampf(t, 0.0, 1.0))


# ------------------------------------------------------------ air
func _start_air() -> void:
	state = "air"
	_air = true
	_air_t = 0.0
	_b0 = car.global_basis.orthonormalized()
	_yaw = 0.0
	_pitch = 0.0
	_nudge = 0.0
	_roll = 0.0
	_flip_left = 0.0
	_roll_left = 0.0
	_flips.clear()
	_flip_slot.clear()
	_yaw_halves = 0
	_spin_slot = -1
	_charging = false
	_charge = 0.0
	car.squish(0.0)
	car.floor_snap_length = 0.0


func _update_air(delta: float) -> void:
	_air_t += delta
	var stick_lr := car._axis("steer_right", "steer_left")   # + = left
	var stick_ud := _s("pitch_down") - _s("pitch_up")       # + = stick up
	# X: a flip; B: a roll (each again once it's round).
	if car._just_pressed("stunt_flip") and _flip_left == 0.0:
		var front := stick_ud > 0.4
		_flip_left = -TAU if front else TAU     # (- = nose down: a frontflip)
		_flip_name = "frontflip" if front else "backflip"
	if car._just_pressed("stunt_roll") and _roll_left == 0.0:
		var left := stick_lr > 0.3
		_roll_left = TAU if left else -TAU
		_roll_name = "roll_left" if left else "roll_right"
	if _flip_left != 0.0:
		var s := minf(FLIP_RATE * delta, absf(_flip_left)) * signf(_flip_left)
		_pitch += s
		_flip_left -= s
		if absf(_flip_left) < 0.0001:
			_flip_left = 0.0
			_count_flip(_flip_name)
	elif absf(stick_ud) > 0.2:
		# No flip going: the stick tips the nose a little to line up a landing.
		_nudge = clampf(_nudge - stick_ud * NUDGE_RATE * delta, -NUDGE_MAX, NUDGE_MAX)
	if _roll_left != 0.0:
		var s := minf(ROLL_RATE * delta, absf(_roll_left)) * signf(_roll_left)
		_roll += s
		_roll_left -= s
		if absf(_roll_left) < 0.0001:
			_roll_left = 0.0
			_count_flip(_roll_name)
	# Spins: the stick (THPS style) or LB / RB at full speed.
	var spin := 0.0
	if _roll_left == 0.0:
		spin = stick_lr
	spin += (1.0 if car._pressed("stunt_spin_left") else 0.0) - (1.0 if car._pressed("stunt_spin_right") else 0.0)
	spin = clampf(spin, -1.0, 1.0)
	if absf(spin) > 0.15:
		_yaw += spin * SPIN_RATE * delta
		var halves := int(floor(absf(_yaw) / PI + 0.0001))
		while halves > _yaw_halves:
			_yaw_halves += 1
			_count_spin()
	var p := car.global_position
	var b := Basis(_b0.y.normalized(), _yaw) * _b0 * Basis(Vector3.RIGHT, _pitch + _nudge) * Basis(Vector3.BACK, _roll)
	car.global_transform = Transform3D(b.orthonormalized(), p)
	# Flight.
	var v_before := car.velocity + Vector3.DOWN * car.gravity * delta
	car.velocity = v_before
	car.up_direction = Vector3.UP
	car.move_and_slide()
	for i in car.get_slide_collision_count():
		var n := car.get_slide_collision(i).get_normal()
		var up := car.global_basis.y
		if n.y < -0.5:
			# A ceiling: bounce down.
			car.velocity = v_before - n * minf(v_before.dot(n), 0.0) * 1.3
			continue
		if n.y > 0.15 and (rad_to_deg(up.angle_to(n)) <= LAND_UP + 25.0 or n.y > 0.55):
			_judge_landing(n, v_before)
			return
		# A wall you hit side-on or nose-first in the air.
		var into := -v_before.dot(n)
		if into > 20.0:
			_crash("WIPEOUT")
			return
		car.velocity = v_before - n * v_before.dot(n) * 1.4
	if _lock_buf > 0.0 and _lock_cool <= 0.0 and _try_lock():
		return
	car._update_visuals(0.0, delta)


func _count_flip(name: String) -> void:
	var n := int(_flips.get(name, 0)) + 1
	_flips[name] = n
	var base: String = {"frontflip": "FRONTFLIP", "backflip": "BACKFLIP", "roll_left": "LEFT ROLL", "roll_right": "RIGHT ROLL"}[name]
	var label: String = base if n == 1 else ({2: "DOUBLE ", 3: "TRIPLE "}.get(n, "%dx " % n) as String) + base
	if n == 1:
		_add_trick(name, label, 200)
		_flip_slot[name] = combo_names.size() - 1
	else:
		# The same trick again in one jump: points, and its name grows; the
		# multiplier only counts different tricks.
		combo_base += 200
		var i: int = _flip_slot.get(name, -1)
		if i >= 0 and i < combo_names.size():
			combo_names[i] = label
		trick_done.emit(label, 200)
		_emit_combo()


func _count_spin() -> void:
	var dir := "spin_left" if _yaw > 0.0 else "spin_right"
	var label := "%s %d" % ["LEFT" if _yaw > 0.0 else "RIGHT", _yaw_halves * 180]
	if _spin_slot < 0:
		_add_trick(dir, label, 100)
		_spin_slot = combo_names.size() - 1
	else:
		combo_base += 100
		combo_names[_spin_slot] = label
		trick_done.emit(label, 100)
		_emit_combo()


func _add_trick(id: String, label: String, points: float) -> void:
	combo_base += points
	combo_ids[id] = true
	combo_names.append(label)
	trick_done.emit(label, int(points))
	_emit_combo()


func multiplier() -> int:
	return maxi(combo_ids.size(), 1)


func _emit_combo() -> void:
	combo_changed.emit(int(combo_base), multiplier(), combo_names)


# ------------------------------------------------------------ landing
func _judge_landing(n: Vector3, v: Vector3) -> void:
	_air = false
	var up := car.global_basis.y
	var off := rad_to_deg(up.angle_to(n))
	if off > LAND_UP or absf(_flip_left) > deg_to_rad(LAND_TRICK) or absf(_roll_left) > deg_to_rad(LAND_TRICK):
		_crash("BAD LANDING")
		return
	# Clean. Nearly-round flips and rolls count; any spin rounds to the
	# nearest half turn (and which way you face doesn't matter).
	if _flip_left != 0.0:
		_flip_left = 0.0
		_count_flip(_flip_name)
	if _roll_left != 0.0:
		_roll_left = 0.0
		_count_flip(_roll_name)
	var halves := int(round(absf(_yaw) / PI))
	while halves > _yaw_halves:
		_yaw_halves += 1
		_count_spin()
	# On your wheels, facing where you're going.
	var flat := v - n * v.dot(n)
	var fwd := flat.normalized() if flat.length() > 2.0 else (-car.global_basis.z - n * (-car.global_basis.z).dot(n)).normalized()
	if fwd.length() < 0.5:
		fwd = Vector3(n.z, 0, -n.x).normalized() if absf(n.y) < 0.9 else Vector3.FORWARD
	car.global_basis = Basis.looking_at(fwd, n).orthonormalized()
	speed = minf(flat.length() * 0.97 + (2.0 if in_combo() else 0.0), top_speed * 1.3)
	state = "ground"
	_lost_t = 0.0
	car.up_direction = n
	car.velocity = fwd * speed
	car.landed.emit(maxf(-v.dot(n), 0.0))
	if in_combo():
		_bank()


func _bank() -> void:
	var pts := int(round(combo_base)) * multiplier()
	if pts > 0:
		best_combo = maxi(best_combo, pts)
		combo_banked.emit(pts, int(round(combo_base)), multiplier(), combo_names.duplicate())
	_clear_combo()


func _clear_combo() -> void:
	combo_base = 0.0
	combo_ids.clear()
	combo_names.clear()
	_spin_slot = -1
	_emit_combo()


# ------------------------------------------------------------ crashing
func _crash(reason: String, fell := false) -> void:
	if state == "crash":
		return
	_end_lock()
	state = "crash"
	_air = false
	_fell = fell
	_crash_t = 1.1
	_flip_left = 0.0
	_roll_left = 0.0
	_charging = false
	_charge = 0.0
	car.squish(0.0)
	combo_lost.emit(reason)
	_clear_combo()
	Weapons.play_at(car.get_parent(), car.global_position, "bail", 0.0)


func _update_crash(delta: float) -> void:
	_crash_t -= delta
	car.velocity = car.velocity.lerp(Vector3.ZERO, 1.0 - exp(-2.5 * delta)) + Vector3.DOWN * car.gravity * delta
	car.up_direction = Vector3.UP
	car.rotate(car.global_basis.x.normalized(), 7.0 * delta)
	car.move_and_slide()
	if _crash_t <= 0.0:
		_recover()


## Back on your wheels where you stopped (or at the nearest pad if you fell
## out of the level), facing a way you can go.
func _recover() -> void:
	state = "ground"
	speed = 0.0
	_lost_t = 0.0
	if _fell:
		var best: Node3D = null
		var bd := INF
		for m in get_tree().get_nodes_in_group("stunt_recovery"):
			var d := (m as Node3D).global_position.distance_to(car.global_position)
			if d < bd:
				bd = d
				best = m
		if best:
			var xf := best.global_transform
			car.set_respawn_point(Transform3D(xf.basis.orthonormalized(), xf.origin))
		_recovering = true
		car.respawn()
		_recovering = false
		speed = 0.0
		car.velocity = Vector3.ZERO
		return
	var fwd := -car.global_basis.z
	fwd.y = 0.0
	if fwd.length() < 0.2:
		fwd = Vector3(car.velocity.x, 0, car.velocity.z)
	if fwd.length() < 0.2:
		fwd = Vector3.FORWARD
	var p := car.global_position
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.0, p + Vector3.DOWN * 6.0)
	q.exclude = [car.get_rid()]
	var hit := car.get_world_3d().direct_space_state.intersect_ray(q)
	var n := Vector3.UP
	if not hit.is_empty():
		p = (hit.position as Vector3) + Vector3.UP * 0.4
		n = hit.normal
	if n.y < 0.6:
		n = Vector3.UP
	car.global_transform = Transform3D(Basis.looking_at(fwd.normalized(), n).orthonormalized(), p)
	car.velocity = Vector3.ZERO
	car.up_direction = n


func _on_respawning() -> void:
	# Put back by something else (the reset button, water): the combo goes.
	if _recovering:
		return
	_end_lock()
	state = "ground"
	_air = false
	speed = 0.0
	if in_combo():
		combo_lost.emit("RESET")
	_clear_combo()


# ------------------------------------------------------------ rails and lips
func _try_lock() -> bool:
	var p := car.global_position
	var vel := car.velocity
	var best: StuntRail = null
	var bd := LOCK_REACH
	var best_off := 0.0
	for node in get_tree().get_nodes_in_group("stunt_rails"):
		var r := node as StuntRail
		var off := r.closest_offset(p)
		var q := r.point_at(off)
		var d := q.distance_to(p)
		if d >= bd:
			continue
		if r.kind == "rail":
			var t := r.tangent_at(off)
			var flat := Vector3(vel.x, 0, vel.z)
			if vel.length() < 4.0 or flat.length() < 2.0:
				continue
			if absf(flat.normalized().dot(Vector3(t.x, 0, t.z).normalized())) < 0.45:
				continue
		bd = d
		best = r
		best_off = off
	if best == null:
		return false
	_lock_buf = 0.0
	if best.kind == "rail":
		_start_rail(best, best_off)
	else:
		_start_lip(best, best_off)
	return true


func _start_rail(r: StuntRail, off: float) -> void:
	var t := r.tangent_at(off)
	_rail = r
	_rail_d = off
	_rail_dir = 1.0 if car.velocity.dot(t) >= 0.0 else -1.0
	_rail_v = clampf(absf(car.velocity.dot(t)), 10.0, 44.0)
	_rail_from = off
	# (Eased on over a moment, not snapped.)
	_blend = 0.0
	_blend_from = car.global_transform
	_finish_air_tricks()
	state = "rail"
	_air = false
	car.squish(0.0)
	var id := "rail:" + r.rail_id
	if not combo_ids.has(id):
		_add_trick(id, r.display, 0)
	Weapons.play_at(car.get_parent(), car.global_position, "magnet_lock", -8.0)
	car.grind_started.emit()


## A flip or roll still turning when you lock on: it counts if it's nearly
## round, and the car squares up to the rail either way.
func _finish_air_tricks() -> void:
	if _flip_left != 0.0 and absf(_flip_left) < deg_to_rad(LAND_TRICK):
		_count_flip(_flip_name)
	if _roll_left != 0.0 and absf(_roll_left) < deg_to_rad(LAND_TRICK):
		_count_flip(_roll_name)
	_flip_left = 0.0
	_roll_left = 0.0
	var halves := int(round(absf(_yaw) / PI))
	while halves > _yaw_halves:
		_yaw_halves += 1
		_count_spin()


func _update_rail(delta: float) -> void:
	var r := _rail
	var t := r.tangent_at(_rail_d) * _rail_dir
	_rail_v = clampf(_rail_v - t.y * 18.0 * delta, 8.0, 44.0)
	_rail_d += _rail_dir * _rail_v * delta
	combo_base += RAIL_PAY * delta
	_emit_combo_throttled()
	var ln := r.length()
	if _rail_d <= 0.0 or _rail_d >= ln:
		var full: bool = r.signature and ((_rail_from <= 2.5 and _rail_d >= ln) or (_rail_from >= ln - 2.5 and _rail_d <= 0.0))
		if full:
			signature_done.emit(r.rail_id)
		_rail_d = clampf(_rail_d, 0.0, ln)
		_place_on_rail(1.0)
		var v := _rail_v
		_end_lock()
		car.velocity = t * v + Vector3.UP * 4.0
		speed = v
		_start_air()
		return
	_blend = minf(_blend + delta / 0.18, 1.0)
	_place_on_rail(_blend)
	if car._just_pressed("jump") or car._just_pressed("stunt_lock"):
		var hop := car._just_pressed("jump")
		var v := _rail_v
		_end_lock()
		car.velocity = t * v + Vector3.UP * (jump_min if hop else 2.0)
		speed = v
		if hop:
			car.jumped.emit()
		_start_air()
		_lock_cool = 0.35
		return
	car._update_visuals(0.0, delta)


func _place_on_rail(blend: float) -> void:
	var r := _rail
	var t := r.tangent_at(_rail_d) * _rail_dir
	var p := r.point_at(_rail_d) + Vector3.UP * r.ride_height
	var target := Transform3D(Basis.looking_at(t.normalized(), Vector3.UP), p)
	var e := 1.0 - pow(1.0 - blend, 3.0)
	car.global_transform = _blend_from.interpolate_with(target, e) if blend < 1.0 else target
	car.velocity = t * _rail_v
	speed = _rail_v


var _emit_t := 0.0
func _emit_combo_throttled() -> void:
	_emit_t += get_physics_process_delta_time()
	if _emit_t > 0.1:
		_emit_t = 0.0
		_emit_combo()


func _start_lip(r: StuntRail, off: float) -> void:
	_lip = r
	_lip_d = off
	_lip_t = 0.0
	_finish_air_tricks()
	state = "lip"
	_air = false
	var id := "lip:" + r.rail_id
	if not combo_ids.has(id):
		_add_trick(id, r.display, 0)
	var out := r.outward.normalized() if r.outward != Vector3.ZERO else -car.global_basis.z
	# Perched on the edge, nose up and out.
	var fwd := (Vector3.UP * 0.85 + out * 0.5).normalized()
	var side := fwd.cross(out).normalized()
	var up := side.cross(fwd).normalized()
	_lip_xf = Transform3D(Basis(side, up, -fwd).orthonormalized(), r.point_at(off) + Vector3.UP * 0.3)
	_blend = 0.0
	_blend_from = car.global_transform
	car.velocity = Vector3.ZERO
	speed = 0.0
	Weapons.play_at(car.get_parent(), car.global_position, "magnet_lock", -8.0)


func _update_lip(delta: float) -> void:
	_lip_t += delta
	_blend = minf(_blend + delta / 0.15, 1.0)
	var e := 1.0 - pow(1.0 - _blend, 3.0)
	car.global_transform = _blend_from.interpolate_with(_lip_xf, e) if _blend < 1.0 else _lip_xf
	if _lip_t <= LIP_PAY_MAX:
		combo_base += RAIL_PAY * delta
		_emit_combo_throttled()
	car.velocity = Vector3.ZERO
	if car._just_pressed("jump") or car._just_pressed("stunt_lock"):
		var r := _lip
		var out := r.outward.normalized() if r.outward != Vector3.ZERO else Vector3.FORWARD
		var p := r.point_at(_lip_d)
		_end_lock()
		if _s("pitch_down") > 0.4:
			# Stick up: jump out over the edge.
			car.global_transform = Transform3D(Basis.looking_at(out, Vector3.UP), p + Vector3.UP * 0.6)
			car.velocity = out * 8.0 + Vector3.UP * jump_min
			speed = 8.0
		else:
			# Drop back in: nose down the transition.
			var b := Basis.looking_at(-out, Vector3.UP)
			b = Basis(b.x, deg_to_rad(-50.0)) * b
			car.global_transform = Transform3D(b, p - out * 0.8 + Vector3.UP * 0.4)
			car.velocity = -out * 6.0 + Vector3.DOWN * 3.0
			speed = 10.0
		car.jumped.emit()
		_start_air()
		_lock_cool = 0.4


func _end_lock() -> void:
	if _rail:
		car.grind_ended.emit()
	_rail = null
	_lip = null
