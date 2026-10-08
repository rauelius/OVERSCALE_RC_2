class_name StuntRig
extends Node
## Basher Park's car controls (Rauel's design doc, Oct 8). A child of the
## RCCar; the car calls it through `car.stunt` (see car.gd). The racing car
## underneath is unchanged: same driving, grip, surfaces and jump physics.
## What the stunt mode adds or changes lives here and only applies in this
## mode:
##   - always rolling forward (the brake still slows you)
##   - Down then A: preload the suspension, a bigger jump
##   - X in the air: one flip (stick up = frontflip, else backflip)
##   - B in the air: one barrel roll (stick left / right; right by default)
##   - LB / RB in the air: spin left / right (100 a half turn)
##   - Y near a rail: lock on and ride it; near a lip: hold the edge
##   - A on a rail or lip: jump off
##   - every axis turns at 360 a second; land within 45 degrees of the
##     ground (and on a whole half turn of spin) or you crash
## Combos: tricks add base points; each new kind of trick raises the
## multiplier by 1. A clean landing banks base x multiplier; a crash loses it.

signal trick_done(label: String, points: int)
signal combo_changed(base: int, mult: int, names: Array)
signal combo_banked(points: int, base: int, mult: int, names: Array)
signal combo_lost(reason: String)
signal signature_done(rail_id: String)

const TURN_RATE := TAU            # 360 degrees a second, every axis
const LAND_TOLERANCE := 45.0      # degrees off the ground's up
const SPIN_TOLERANCE := 40.0      # degrees off a whole half turn
const LOCK_REACH := 3.2
const LIP_PAY_MAX := 5.0          # seconds of lip-hold payout
const RAIL_PAY := 50.0            # points a second, rails and lips

@export var cruise_speed := 26.0
@export var preload_time := 0.6
@export var preload_bonus := 0.6
var car: RCCar
var enabled := true

# The combo in progress.
var combo_base := 0.0
var combo_ids := {}
var combo_names: Array[String] = []
var best_combo := 0

# This airborne segment.
var _air := false
var _air_t := 0.0
var _flip_left := 0.0
var _flip_used := false
var _flip_name := ""
var _roll_left := 0.0
var _roll_used := false
var _roll_name := ""
var _yaw_total := 0.0
var _pitch := 0.0                # how far round the flip is (signed)
var _roll := 0.0                 # how far round the roll is
var _b0 := Basis.IDENTITY        # the car's turn at takeoff: tricks are measured from it
var _yaw_halves := 0
var _spin_slot := -1             # index of the spin's name in combo_names
var _preload := 0.0

# Locked on a rail / holding a lip.
var _rail: StuntRail = null
var _rail_d := 0.0
var _rail_dir := 1.0
var _rail_v := 0.0
var _rail_from := -1.0           # where this lock began (signature check)
var _lip: StuntRail = null
var _lip_d := 0.0
var _lip_t := 0.0
var _lock_cooldown := 0.0

# Crashed: tumbling, then put back at a recovery pad.
var _crash_t := 0.0
var _stall_t := 0.0
var _recovering := false


func _ready() -> void:
	car = get_parent() as RCCar
	car.stunt = self
	# Stunt-mode tuning (this mode only).
	car.max_speed = cruise_speed
	car.acceleration = 24.0
	car.max_jumps = 1
	car.wall_slam = false
	car.respawn_speed = 12.0
	car.boost = 0.0
	car.wall_hit.connect(_on_wall_hit)
	car.respawning.connect(_on_respawning)


func throttle(raw: float) -> float:
	if not enabled:
		return raw
	var brake := car._strength("brake")
	return 1.0 - brake * 1.8


## True while the camera should hold steady (tumbling through the air).
func camera_steady() -> bool:
	return _air or _crash_t > 0.0


func in_combo() -> bool:
	return not combo_names.is_empty()


# ------------------------------------------------------------ every tick
## Called by the car before its own physics. True = the car does nothing
## else this tick (locked, holding, crashed).
func take_over(delta: float) -> bool:
	_lock_cooldown = maxf(_lock_cooldown - delta, 0.0)
	if _crash_t > 0.0:
		_crash_t -= delta
		car.velocity = car.velocity.lerp(Vector3.ZERO, 1.0 - exp(-3.0 * delta)) + Vector3.DOWN * 12.0 * delta
		car.rotate(car.global_basis.x.normalized(), 6.0 * delta)
		car.move_and_slide()
		if _crash_t <= 0.0:
			_recover()
		return true
	if not enabled:
		return false
	if _rail:
		_update_rail(delta)
		return true
	if _lip:
		_update_lip(delta)
		return true
	if car._just_pressed("stunt_lock") and _lock_cooldown <= 0.0 and _try_lock():
		return true
	if not car.is_on_floor():
		_air_tricks(delta)
	return false


func _physics_process(delta: float) -> void:
	if car == null or not enabled or _crash_t > 0.0 or _rail or _lip:
		return
	var on := car.is_on_floor()
	if not on and _air:
		# Upside down or on its side the car doesn't count the ground as a
		# floor (its "up" is the wrong way): any hit on something ground-like
		# is the landing.
		for i in car.get_slide_collision_count():
			var n := car.get_slide_collision(i).get_normal()
			if n.y > 0.6:
				_judge_landing(n)
				return
	if not on:
		_air_t += delta
		if _air_t > 0.08 and not _air:
			_start_air()
		if car.global_position.y < car.kill_height + 5.0:
			_crash("FELL")
		return
	if _air:
		_judge_landing(car.get_floor_normal())
	_air_t = 0.0
	# A climb that runs out of speed on a steep face: you tip back. Crash.
	if car.global_basis.y.dot(Vector3.UP) < 0.55 and absf(car.speed) < 4.0:
		_stall_t += delta
		if _stall_t > 0.6:
			_crash("STALLED")
	else:
		_stall_t = 0.0
	# Back on the ground with a combo running (off a rail onto the floor):
	# that banks it.
	if not _air and in_combo():
		_bank()


func _start_air() -> void:
	_air = true
	_flip_used = false
	_roll_used = false
	_flip_left = 0.0
	_roll_left = 0.0
	_yaw_total = 0.0
	_pitch = 0.0
	_roll = 0.0
	_b0 = car.global_basis.orthonormalized()
	_yaw_halves = 0
	_spin_slot = -1
	_preload = 0.0
	car.squish(0.0)


# ------------------------------------------------------------ jumping
## Called by the car in place of its own jump. Down then A: preload.
func jump_step(on_floor: bool) -> void:
	if not enabled:
		return
	var down := car._strength("pitch_up") > 0.5
	if on_floor and down:
		_preload = move_toward(_preload, 1.0, get_physics_process_delta_time() / preload_time)
		car.squish(_preload * 0.22)
	elif on_floor and _preload > 0.0 and not car._pressed("jump"):
		_preload = move_toward(_preload, 0.0, get_physics_process_delta_time() * 2.0)
		car.squish(_preload * 0.22)
	if on_floor and car._just_pressed("jump"):
		var up := car.global_basis.y
		var away := car.velocity.dot(up)
		var v := car.jump_velocity * (1.0 + preload_bonus * _preload)
		car.velocity += up * (v - away)
		car.jumped.emit()
		_preload = 0.0
		car.squish(0.0)


# ------------------------------------------------------------ air tricks
func _air_tricks(delta: float) -> void:
	if not _air:
		return
	var step := TURN_RATE * delta
	if car._just_pressed("stunt_flip") and not _flip_used:
		_flip_used = true
		var front := car._strength("pitch_down") > 0.4
		_flip_left = -TAU if front else TAU     # (- = nose down: a frontflip)
		_flip_name = "frontflip" if front else "backflip"
	if car._just_pressed("stunt_roll") and not _roll_used:
		_roll_used = true
		var lr := car._axis("steer_right", "steer_left")   # + = left
		var left := lr > 0.3
		_roll_left = TAU if left else -TAU
		_roll_name = "roll_left" if left else "roll_right"
	# (The car's turn is rebuilt from takeoff each tick: spin, then flip,
	# then roll. Turning a little round each moving axis instead doesn't
	# come back upright when a flip and a roll are done together.)
	if _flip_left != 0.0:
		var s := minf(step, absf(_flip_left)) * signf(_flip_left)
		_pitch += s
		_flip_left -= s
		if absf(_flip_left) < 0.0001:
			_flip_left = 0.0
			_add_trick(_flip_name, "FRONTFLIP" if _flip_name == "frontflip" else "BACKFLIP", 200)
	if _roll_left != 0.0:
		var s := minf(step, absf(_roll_left)) * signf(_roll_left)
		_roll += s
		_roll_left -= s
		if absf(_roll_left) < 0.0001:
			_roll_left = 0.0
			_add_trick(_roll_name, "LEFT ROLL" if _roll_name == "roll_left" else "RIGHT ROLL", 200)
	var spin := (1.0 if car._pressed("stunt_spin_left") else 0.0) - (1.0 if car._pressed("stunt_spin_right") else 0.0)
	if spin != 0.0:
		_yaw_total += spin * step
		var halves := int(floor(absf(_yaw_total) / PI + 0.0001))
		while halves > _yaw_halves:
			_yaw_halves += 1
			var dir := "spin_left" if _yaw_total > 0.0 else "spin_right"
			var label := "%s %d" % ["LEFT" if _yaw_total > 0.0 else "RIGHT", _yaw_halves * 180]
			if _spin_slot < 0:
				_add_trick(dir, label, 100)
				_spin_slot = combo_names.size() - 1
			else:
				combo_base += 100
				combo_names[_spin_slot] = label
				trick_done.emit(label, 100)
				_emit_combo()
	var p := car.global_position
	car.global_transform = Transform3D((_b0 * Basis(Vector3.UP, _yaw_total) * Basis(Vector3.RIGHT, _pitch) * Basis(Vector3.BACK, _roll)).orthonormalized(), p)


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
func _judge_landing(n: Vector3) -> void:
	_air = false
	var up := car.global_basis.y
	var off := rad_to_deg(up.angle_to(n))
	var unfinished := absf(_flip_left) > deg_to_rad(LAND_TOLERANCE) or absf(_roll_left) > deg_to_rad(LAND_TOLERANCE)
	var r := fposmod(absf(_yaw_total), PI)
	var spin_off := rad_to_deg(minf(r, PI - r))
	if unfinished or off > LAND_TOLERANCE or spin_off > SPIN_TOLERANCE:
		_crash("BAD LANDING")
		return
	# Clean. A flip, roll or spin that was nearly round counts as done.
	if _flip_left != 0.0:
		_flip_left = 0.0
		_add_trick(_flip_name, "FRONTFLIP" if _flip_name == "frontflip" else "BACKFLIP", 200)
	if _roll_left != 0.0:
		_roll_left = 0.0
		_add_trick(_roll_name, "LEFT ROLL" if _roll_name == "roll_left" else "RIGHT ROLL", 200)
	var halves := int(round(absf(_yaw_total) / PI))
	if halves > _yaw_halves:
		var dir := "spin_left" if _yaw_total > 0.0 else "spin_right"
		var label := "%s %d" % ["LEFT" if _yaw_total > 0.0 else "RIGHT", halves * 180]
		combo_base += 100 * (halves - _yaw_halves)
		if _spin_slot < 0:
			combo_ids[dir] = true
			combo_names.append(label)
		else:
			combo_names[_spin_slot] = label
		_yaw_halves = halves
	# Square up on the ground, carry the speed on in the way we face.
	car._align_up(n, 1.0)
	var fwd := -car.global_basis.z
	var flat := (car.velocity - n * car.velocity.dot(n))
	var sp := maxf(flat.length(), absf(car.speed))
	if in_combo():
		sp = minf(sp + 3.0, cruise_speed * 1.25)   # a clean landing: a little push
	car.speed = sp
	car.velocity = fwd * sp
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
func _crash(reason: String) -> void:
	if _crash_t > 0.0:
		return
	_end_lock(false)
	_air = false
	_air_t = 0.0
	_flip_left = 0.0
	_roll_left = 0.0
	_preload = 0.0
	car.squish(0.0)
	combo_lost.emit(reason)
	_clear_combo()
	_crash_t = 1.0
	Weapons.play_at(car.get_parent(), car.global_position, "bail", 0.0)


func crashed() -> bool:
	return _crash_t > 0.0


func _on_wall_hit(impact: float) -> void:
	if not enabled or _crash_t > 0.0:
		return
	# (In the air the landing is judged on its own; this is for driving
	# into things.)
	if impact > (32.0 if _air else 22.0):
		_crash("WIPEOUT")


## Back at the nearest recovery pad, facing a way you can drive.
func _recover() -> void:
	var best: Node3D = null
	var bd := INF
	for m in get_tree().get_nodes_in_group("stunt_recovery"):
		var d := (m as Node3D).global_position.distance_to(car.global_position)
		if d < bd:
			bd = d
			best = m
	if best:
		car.set_respawn_point(best.global_transform)
	_recovering = true
	car.respawn()
	_recovering = false
	car.speed = car.respawn_speed


func _on_respawning() -> void:
	# Put back by something else (water, a catch zone, the reset button):
	# that's a crash for the combo too.
	if _recovering:
		return
	_end_lock(false)
	_air = false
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
	for n in get_tree().get_nodes_in_group("stunt_rails"):
		var r := n as StuntRail
		var off := r.closest_offset(p)
		var q := r.point_at(off)
		var d := q.distance_to(p)
		if d >= bd:
			continue
		if r.kind == "rail":
			# Moving, and roughly along it (either way).
			var t := r.tangent_at(off)
			var flat := Vector3(vel.x, 0, vel.z)
			if vel.length() < 5.0 or flat.length() < 2.0:
				continue
			if absf(flat.normalized().dot(Vector3(t.x, 0, t.z).normalized())) < 0.5:
				continue
		bd = d
		best = r
		best_off = off
	if best == null:
		return false
	if best.kind == "rail":
		_start_rail(best, best_off)
	else:
		_start_lip(best, best_off)
	return true


func _start_rail(r: StuntRail, off: float) -> void:
	_rail = r
	_rail_d = off
	var t := r.tangent_at(off)
	_rail_dir = 1.0 if car.velocity.dot(t) >= 0.0 else -1.0
	_rail_v = clampf(absf(car.velocity.dot(t)), 10.0, 40.0)
	_rail_from = off
	_flip_left = 0.0
	_roll_left = 0.0
	_air = false
	_air_t = 0.0
	car.squish(0.0)
	var id := "rail:" + r.rail_id
	if not combo_ids.has(id):
		_add_trick(id, r.display, 0)
	Weapons.play_at(car.get_parent(), car.global_position, "magnet_lock", -6.0)
	car.grind_started.emit()


func _update_rail(delta: float) -> void:
	var r := _rail
	var t := r.tangent_at(_rail_d) * _rail_dir
	# Downhill speeds you up a little, uphill slows you; it never stalls.
	_rail_v = clampf(_rail_v - t.y * 18.0 * delta, 8.0, 44.0)
	_rail_d += _rail_dir * _rail_v * delta
	combo_base += RAIL_PAY * delta
	_emit_combo_throttled()
	var ln := r.length()
	if _rail_d <= 0.0 or _rail_d >= ln:
		# Off the end: a launch.
		var full: bool = r.signature and ((_rail_from <= 2.5 and _rail_d >= ln) or (_rail_from >= ln - 2.5 and _rail_d <= 0.0))
		if full:
			signature_done.emit(r.rail_id)
		_rail_d = clampf(_rail_d, 0.0, ln)
		_place_on_rail()
		var launch := t * _rail_v + Vector3.UP * 4.0
		_end_lock(true)
		car.velocity = launch
		car.speed = _rail_v
		_start_air()
		return
	_place_on_rail()
	if car._just_pressed("jump"):
		var launch := t * _rail_v + Vector3.UP * car.jump_velocity
		_end_lock(true)
		car.velocity = launch
		car.speed = _rail_v
		car.jumped.emit()
		_start_air()
		_lock_cooldown = 0.35
		return
	car._update_visuals(0.0, delta)


func _place_on_rail() -> void:
	var r := _rail
	var t := r.tangent_at(_rail_d) * _rail_dir
	var p := r.point_at(_rail_d) + Vector3.UP * r.ride_height
	var flat := Vector3(t.x, 0, t.z)
	if flat.length() < 0.1:
		flat = -car.global_basis.z
	var b := Basis.looking_at(t.normalized(), Vector3.UP)
	car.global_transform = Transform3D(b, p)
	car.velocity = t * _rail_v
	car.speed = _rail_v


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
	_air = false
	_air_t = 0.0
	_flip_left = 0.0
	_roll_left = 0.0
	var id := "lip:" + r.rail_id
	if not combo_ids.has(id):
		_add_trick(id, r.display, 0)
	var out := r.outward.normalized() if r.outward != Vector3.ZERO else -car.global_basis.z
	# Perched on the edge, nose up and out.
	var fwd := (Vector3.UP * 0.85 + out * 0.5).normalized()
	var side := fwd.cross(out).normalized()
	var up := side.cross(fwd).normalized()
	car.global_transform = Transform3D(Basis(side, up, -fwd).orthonormalized(), r.point_at(off) + Vector3.UP * 0.3)
	car.velocity = Vector3.ZERO
	car.speed = 0.0
	Weapons.play_at(car.get_parent(), car.global_position, "magnet_lock", -6.0)


func _update_lip(delta: float) -> void:
	_lip_t += delta
	if _lip_t <= LIP_PAY_MAX:
		combo_base += RAIL_PAY * delta
		_emit_combo_throttled()
	car.velocity = Vector3.ZERO
	if car._just_pressed("jump"):
		var r := _lip
		var out := r.outward.normalized() if r.outward != Vector3.ZERO else Vector3.FORWARD
		var p := r.point_at(_lip_d)
		_end_lock(true)
		if car._strength("pitch_down") > 0.4:
			# Stick up: jump out over the edge.
			car.global_transform = Transform3D(Basis.looking_at(out, Vector3.UP), p + Vector3.UP * 0.6)
			car.velocity = out * 8.0 + Vector3.UP * car.jump_velocity
			car.speed = 8.0
		else:
			# Drop back in: nose down the transition.
			var b := Basis.looking_at(-out, Vector3.UP)
			b = Basis(b.x, deg_to_rad(-50.0)) * b
			car.global_transform = Transform3D(b, p - out * 0.8 + Vector3.UP * 0.4)
			car.velocity = -out * 6.0 + Vector3.DOWN * 3.0
			car.speed = 10.0
		car.jumped.emit()
		_start_air()
		_lock_cooldown = 0.4


func _end_lock(_keep: bool) -> void:
	if _rail:
		car.grind_ended.emit()
	_rail = null
	_lip = null


func on_rail() -> bool:
	return _rail != null


func on_lip() -> bool:
	return _lip != null
