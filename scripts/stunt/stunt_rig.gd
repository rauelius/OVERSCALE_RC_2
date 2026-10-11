class_name StuntRig
extends Node
## Basher Park's tricks on top of the RACING car's own controls (Oct 8,
## Rauel: "bring in the racing controls and see if we can adjust them to
## work for the skate park"). The car drives exactly as it does in a race:
## RT gas, LT brake, A jump (and double jump), drift and boost, the stick
## turns and flips you in the air, rails catch you and you balance on them.
## This rig only watches what the car does and scores it, plus a few
## mode-only settings:
##   - faster air spins and flips (and spinning doesn't bend your path)
##   - no slam at all (the drift button in the air does nothing here)
##   - rails catch you from further away (more so holding Y)
##   - Y grabs the nearest rail, lip (a ramp's top edge) or edge (a
##     kicker's sides, a container's top edges) and grinds it, left or
##     right with the stick (else the way you're going); holding Y in the
##     air catches lips and edges too (rails catch you anyway)
##   - up a steep ramp and off the top: straight up (vert air) and back
##     down into it
##   - boost flies: the jet pushes along the car's nose (aim the tail at
##     the ground and it lifts you), the stick steers and pitches
##   - the camera stays upright while you flip (Settings: or flips with you)
##   - (Oct 9, from Rauel's Soc-Car controls) the second jump with the stick
##     pushed is a DODGE: a flip that way with a burst of speed; LB/RB in
##     the air roll the car; B boosts too
##   - jump at a wall (touching it, or just off it): WALL JUMP away from it
##   - landing sideways or backwards is fine: the car swings round
##   - (Oct 9, Rauel's physics notes) MANUAL: pull the stick back on the
##     ground and hold it: a wheelie that keeps the combo alive and keeps
##     your speed; balance it with the throttle (more gas lifts the nose,
##     less drops it); tip too far either way and you bail; let the stick
##     go to put the wheels down (banks the combo); jump out of it into the
##     next trick. Straight out of a landing it's a REVERT.
## Tricks: each full flip (front / back), each half turn of spin, BIG AIR,
## each rail (per second), each wall ride, each lip (per second), and a
## POWERSLIDE (a drift straight out of a landing keeps the combo going).
## Each new kind of trick raises the multiplier by 1; the combo banks when
## you're back on your wheels (and not drifting it on); a sloppy landing
## (a flip only half round), a bail off a rail, or a reset loses it.

signal trick_done(label: String, points: int)
signal combo_changed(base: int, mult: int, names: Array)
signal combo_banked(points: int, base: int, mult: int, names: Array)
signal combo_lost(reason: String)
signal signature_done(rail_id: String)
signal manual_changed(active: bool, balance: float)

const FLIP_POINTS := 200
const SPIN_POINTS := 100          # per half turn
const BIG_AIR_TIME := 1.4         # seconds in the air for BIG AIR
const RAIL_PAY := 50.0            # per second
const LIP_PAY := 50.0
const LIP_PAY_MAX := 5.0
const SLIDE_PAY := 30.0
const SLIDE_LINK := 0.6           # start drifting this soon after landing to keep the combo
const LOCK_REACH := 4.5
const JET := 1.08                 # boost thrust, x gravity, along the nose
const JET_GROUND := 0.7           # extra when the tail is near the ground
const BOOST_REFILL := 9.0         # meter a second back while not boosting

var car: RCCar
var enabled := true

var combo_base := 0.0
var combo_ids := {}
var combo_names: Array[String] = []
var best_combo := 0

var _air := false
var _air_t := 0.0
var _last_pitch := 0.0            # the car's flip angle, last tick in the air
var _flips_counted := 0
var _flip_slot := {}
var _flip_count := {}
var _yaw_acc := 0.0
var _yaw_halves := 0
var _spin_slot := -1
var _last_fwd := Vector3.ZERO
var _big_air := false
var _ground_t := 0.0
var _sliding := false
var _slide_slot := -1
var _slide_t := 0.0
var _grinding := false
var _rail_slot := -1
var _rail_t := 0.0
var _rail_start := 0.0
var _walling := false
var _lip: StuntRail = null
var _lip_d := 0.0
var _lip_t := 0.0
var _lip_xf := Transform3D.IDENTITY
var _blend := 1.0
var _blend_from := Transform3D.IDENTITY
var _lock_cool := 0.0
var _emit_t := 0.0
var _floor_n := Vector3.UP
var _floor_age := 9.0
var _vert := false
var _roll_acc := 0.0
var _vert_cool := 0.0
var _wall_n := Vector3.ZERO
var _wall_t := 9.0
var _wall_jumps := 0
var _jumps_after := -1
var _dodge_axis := Vector3.RIGHT
var _dodge_left := 0.0
var _manual := false
var _man_b := 0.0
var _man_v := 0.0
var _man_speed := 0.0
var _man_emit := 0.0
var _man_t := 0.0
var _landing_left := 0.0
var _landing_target := Basis.IDENTITY
const WALL_PUSH := 13.0
const DODGE_PUSH := 13.0
const DODGE_TIME := 0.55
const ROLL_SPEED := 5.5
const MANUAL_PAY := 40.0          # per second
const MANUAL_INSTAB := 1.0        # how fast a lean grows on its own (more the longer you hold it)
const MANUAL_WOBBLE := 0.8
const MANUAL_GAS := 2.4           # how much the throttle moves the balance
const MANUAL_HOLD := 0.35         # the throttle that holds it level


func _ready() -> void:
	car = get_parent() as RCCar
	car.stunt = self
	# Basher Park only: quicker spins and flips, spins don't steer you, no
	# slams, friendlier rails.
	car.air_steer_speed = 7.0
	car.air_turn_response = 12.0
	car.air_carve = 0.0
	car.air_pitch_speed = 8.6
	car.air_flip_guard = 1.0
	# (Oct 11, Rauel: jumps much too high, and "a tiny bit of weight":
	# jump x1.1, was x1.3; a little more gravity and mass.)
	car.jump_velocity *= 1.1
	car.gravity *= 1.1
	car.mass *= 1.15
	car.balance_instability = 2.0
	car.balance_control = 5.5
	car.balance_wobble = 1.0
	car.wall_slam = false
	car.grind_catch_width = 2.0
	car.grind_catch_height = 2.6
	car.action_alias = {"boost": "use_item"}
	car.respawning.connect(_on_respawning)
	car.bailed.connect(func(): _lose("BAIL"))
	car.hit_taken.connect(func(): _lose("SPUN OUT"))


func camera_steady() -> bool:
	# In the air (flipping, spinning, flying) the camera stays upright and
	# you watch the car flip, unless the player chose to flip with it.
	var st := get_node_or_null("/root/Settings")
	if st and str(st.get("basher_cam")) == "follow":
		return false
	return not car.is_on_floor() and not car.is_grinding


func in_combo() -> bool:
	return not combo_names.is_empty()


func on_rail() -> bool:
	return car.is_grinding


func on_lip() -> bool:
	return _lip != null


## The car asks each tick (the rig never takes the car over now: Y grinds
## the lip instead of holding it).
func take_over(delta: float) -> bool:
	_lock_cool = maxf(_lock_cool - delta, 0.0)
	if not enabled or car.is_grinding:
		return false
	if car._just_pressed("jump") and not car.is_on_floor():
		if _wall_t < 0.25 and _wall_jumps < 3:
			_wall_jump()
		elif car._jumps_left > 0 and _air_t > 0.1:
			var stick := Vector2(car._axis("steer_left", "steer_right"), car._strength("pitch_down") - car._strength("pitch_up"))
			if stick.length() > 0.5:
				_dodge(stick)
	return false


## Off a wall: away from it and up, turned to face out.
func _wall_jump() -> void:
	var n := Vector3(_wall_n.x, 0, _wall_n.z).normalized()
	if n.length() < 0.5:
		return
	var v := car.velocity
	var along := v - n * v.dot(n)
	along.y = 0.0
	car.velocity = n * WALL_PUSH + along * 0.7 + Vector3.UP * car.jump_velocity * 1.1
	var face := (n * WALL_PUSH + along * 0.7).normalized()
	car.global_basis = Basis.looking_at(face, Vector3.UP).orthonormalized()
	car.speed = car.velocity.length()
	car._jumps_left = 0       # (this press is the wall jump, not a double jump)
	_jumps_after = 1          # ...but one jump or dodge is left after it
	_wall_t = 9.0
	_wall_jumps += 1
	if not _air:
		_start_air()
	_add_trick("wall_jump", "WALL JUMP", 150)
	car.jumped.emit()


## The Soc-Car dodge: the second jump with the stick pushed. A flip that way
## (forward / back / sideways) and a burst of speed along it.
func _dodge(stick: Vector2) -> void:
	var fwd := Vector3(-car.global_basis.z.x, 0, -car.global_basis.z.z).normalized()
	var right := fwd.cross(Vector3.UP)
	var dir := (fwd * stick.y + right * stick.x).normalized()
	car.velocity = Vector3(car.velocity.x, maxf(car.velocity.y, 0.0) + 2.5, car.velocity.z) + dir * DODGE_PUSH
	car.speed = Vector2(car.velocity.x, car.velocity.z).length()
	car._jumps_left = 0
	# The flip itself: a full turn about the axis across the push.
	_dodge_axis = dir.cross(Vector3.UP).normalized() * -1.0
	_dodge_left = DODGE_TIME
	var label := "FRONT DODGE" if stick.y > 0.5 and absf(stick.x) < 0.5 else ("BACK DODGE" if stick.y < -0.5 and absf(stick.x) < 0.5 else "SIDE DODGE")
	_add_trick("dodge_" + label, label, 120)
	car.jumped.emit()


func _physics_process(delta: float) -> void:
	if car == null or not enabled:
		return
	_settle_landing(delta)
	if car._just_pressed("stunt_lock") and _lock_cool <= 0.0 and not car.is_grinding:
		_grab_nearest()
	# Walls touched lately (for wall jumps); the jump left after one.
	_wall_t += delta
	if car.is_on_wall() and not car.is_grinding:
		_wall_n = car.get_wall_normal()
		_wall_t = 0.0
	if car.is_on_floor():
		_wall_jumps = 0
	if _jumps_after >= 0:
		car._jumps_left = _jumps_after
		_jumps_after = -1
	# The dodge's flip, and air roll on LB/RB.
	if _dodge_left > 0.0 and not car.is_on_floor():
		var step := TAU * minf(delta, _dodge_left) / DODGE_TIME
		car.global_basis = (Basis(_dodge_axis, step) * car.global_basis).orthonormalized()
		_dodge_left -= delta
	elif car.is_on_floor():
		_dodge_left = 0.0
	if not car.is_on_floor() and not car.is_grinding and _dodge_left <= 0.0:
		var roll := car._strength("stunt_spin_right") - car._strength("stunt_spin_left")
		if absf(roll) > 0.2:
			var axis := -car.global_basis.z
			car.global_basis = (Basis(axis, -roll * ROLL_SPEED * delta) * car.global_basis).orthonormalized()
			_roll_acc += roll * ROLL_SPEED * delta
			while absf(_roll_acc) >= TAU:
				_roll_acc -= signf(_roll_acc) * TAU
				_add_trick("roll", "BARREL ROLL", 150)
	_jet(delta)
	_limit_ceiling_motion(delta)
	_vert_cool = maxf(_vert_cool - delta, 0.0)
	if not car.is_grinding:
		_check_lip_launch()
	if car.is_on_floor():
		_floor_n = car.get_floor_normal()
		_floor_age = 0.0
	else:
		_floor_age += delta
	# Holding Y: rails grab you from even further.
	var magnet := car._pressed("stunt_lock")
	car.grind_catch_width = 3.4 if magnet else 2.0
	car.grind_catch_height = 3.8 if magnet else 2.6
	var on := car.is_on_floor()
	# --- rails (the racing car's own grinding) ---
	if car.is_grinding:
		if not _grinding:
			_start_rail()
		_rail_t += delta
		_last_rail = car._grind_rail as StuntRail
		_last_rail_off = car._grind_offset
		combo_base += RAIL_PAY * delta
		_emit_throttled()
		_air = false
		return
	elif _grinding:
		_end_rail()
		# Off the rail: back into the air (or straight onto the ground).
		_start_air()
		return
	# --- wall rides ---
	if car.wall_ride_left > 0.0 and not _walling:
		_walling = true
		_add_trick("wall_ride", "WALL RIDE", 150)
	elif car.wall_ride_left <= 0.0:
		_walling = false
	# --- air ---
	if not on and _manual:
		_end_manual(true, false)   # (jumped out of it: the combo carries on)
	if not on:
		_ground_t = 0.0
		if not _air:
			_air_t += delta
			if _air_t > 0.12:
				_start_air()
				_try_vert()
		if _air:
			_air_t += delta
			_track_air()
		return
	# --- on the ground ---
	if _air:
		_land()
	_ground_t += delta
	_air_t = 0.0
	# --- manuals ---
	if not _manual and car._strength("pitch_up") > 0.6 and absf(car.speed) > 5.0 and not car.is_drifting:
		_start_manual()
	if _manual:
		if car._strength("pitch_up") < 0.3:
			_end_manual(true)
		else:
			_tick_manual(delta)
			return
	# A drift straight out of a landing keeps the combo going (and pays).
	if in_combo():
		if car.is_drifting and (_sliding or _ground_t < SLIDE_LINK):
			if not _sliding:
				_sliding = true
				_slide_t = 0.0
				_add_trick("powerslide", "POWERSLIDE", 0)
				_slide_slot = combo_names.size() - 1
			_slide_t += delta
			combo_base += SLIDE_PAY * delta
			_emit_throttled()
		elif _sliding or _ground_t >= SLIDE_LINK:
			_sliding = false
			_bank()


func _start_manual() -> void:
	_manual = true
	_man_b = randf_range(-0.12, 0.12)
	_man_v = 0.0
	_man_speed = absf(car.speed)
	_man_t = 0.0
	if in_combo() and _ground_t < SLIDE_LINK:
		_add_trick("revert", "REVERT", 100)
	_add_trick("manual", "MANUAL", 0)
	manual_changed.emit(true, _man_b)


func _tick_manual(delta: float) -> void:
	var gas := car._strength("accelerate") - car._strength("brake")
	_man_t += delta
	var harder := 1.0 + _man_t * 0.12
	var push := _man_b * MANUAL_INSTAB * harder + randf_range(-1.0, 1.0) * MANUAL_WOBBLE * harder + (gas - MANUAL_HOLD) * MANUAL_GAS
	_man_v = lerpf(_man_v, push, 1.0 - exp(-4.0 * delta))
	_man_b += _man_v * delta
	if absf(_man_b) >= 1.0:
		_end_manual(false)
		return
	combo_base += MANUAL_PAY * delta
	_emit_throttled()
	# Manuals keep your speed (and don't add to it).
	_man_speed *= 1.0 - 0.03 * delta
	car.speed = signf(car.speed) * minf(absf(car.speed), _man_speed)
	car.body_pitch_extra = 0.32 + _man_b * 0.22
	_man_emit += delta
	if _man_emit > 0.05:
		_man_emit = 0.0
		manual_changed.emit(true, _man_b)


func _end_manual(clean: bool, bank := true) -> void:
	_manual = false
	car.body_pitch_extra = 0.0
	manual_changed.emit(false, 0.0)
	if not clean:
		car.speed *= 0.35
		_lose("BAILED THE MANUAL")
	elif bank:
		_ground_t = SLIDE_LINK   # (wheels down: it banks now)


func _start_air() -> void:
	_air = true
	_air_t = 0.0
	_last_pitch = 0.0
	_flips_counted = 0
	_flip_count.clear()
	_flip_slot.clear()
	_yaw_acc = 0.0
	_yaw_halves = 0
	_spin_slot = -1
	_big_air = false
	_sliding = false
	_last_fwd = _flat(-car.global_basis.z)
	_roll_acc = 0.0


func _flat(v: Vector3) -> Vector3:
	var f := Vector3(v.x, 0, v.z)
	return f.normalized() if f.length() > 0.05 else Vector3.ZERO


func _track_air() -> void:
	# Flips: the racing car's own flip angle (stick up / down).
	var p := car._trick_pitch
	if p != 0.0:
		_last_pitch = p
	var full := int(floor(absf(p) / TAU + 0.0001))
	while full > _flips_counted:
		_flips_counted += 1
		_count_flip("frontflip" if p < 0.0 else "backflip")
	# Spins: how far the nose has turned round (flattened), in half turns.
	var f := _flat(-car.global_basis.z)
	if f != Vector3.ZERO and _last_fwd != Vector3.ZERO and car.global_basis.y.y > 0.3:
		_yaw_acc += _last_fwd.signed_angle_to(f, Vector3.UP)
	if f != Vector3.ZERO:
		_last_fwd = f
	var halves := int(floor((absf(_yaw_acc) + deg_to_rad(20.0)) / PI))
	while halves > _yaw_halves:
		_yaw_halves += 1
		_count_spin()
	if not _big_air and _air_t > BIG_AIR_TIME:
		_big_air = true
		_add_trick("big_air", "BIG AIR", 250)


func _land() -> void:
	_air = false
	# A flip that's only half round when you hit the ground: sloppy.
	var rem := rad_to_deg(fposmod(absf(_last_pitch), TAU))
	if rem > 110.0 and rem < 250.0:
		_lose("SLOPPY LANDING")
		return
	# Nearly round counts.
	if rem >= 250.0:
		_count_flip("frontflip" if _last_pitch < 0.0 else "backflip")
	# Back down from vert air onto a steep ramp: nose down it, rolling.
	if _vert:
		_vert = false
		var n := car.get_floor_normal() if car.is_on_floor() else Vector3.UP
		var v3 := car.velocity
		var along := v3 - n * v3.dot(n)
		if along.length() > 2.0:
			# A vert landing must immediately point back down the pipe;
			# easing this turn keeps the engine pushing up and relaunches it.
			_landing_left = 0.0
			car.global_basis = Basis.looking_at(along.normalized(), n).orthonormalized()
			car.speed = maxf(v3.length() * 0.9, 8.0)
		_ground_t = 0.0
		return
	# Facing sideways or backwards? Swing round to where you're going.
	var v := Vector3(car.velocity.x, 0, car.velocity.z)
	var fwd := _flat(-car.global_basis.z)
	if v.length() > 4.0 and fwd != Vector3.ZERO and rad_to_deg(fwd.angle_to(v.normalized())) > 25.0:
		var up := car.global_basis.y
		var target := v.normalized()
		target = (target - up * target.dot(up)).normalized()
		if target.length() > 0.5:
			_queue_landing(target, up)
			car.speed = v.length()
	_ground_t = 0.0


func _queue_landing(forward: Vector3, up: Vector3) -> void:
	_landing_target = Basis.looking_at(forward, up).orthonormalized()
	_landing_left = 0.18


func _settle_landing(delta: float) -> void:
	if _landing_left <= 0.0:
		return
	if not car.is_on_floor() or car.is_grinding or absf(car._axis("steer_left", "steer_right")) > 0.2:
		_landing_left = 0.0
		return
	var weight := clampf(delta / _landing_left, 0.0, 1.0)
	car.global_basis = car.global_basis.orthonormalized().slerp(_landing_target, weight).orthonormalized()
	_landing_left = maxf(_landing_left - delta, 0.0)


## A scripted dodge or jet flight already owns pitch. Applying the shared
## stick flip simultaneously doubled rotation and distorted the trick.
func air_pitch_step(delta: float) -> bool:
	if _dodge_left > 0.0 or _flying:
		return true
	var pitch := car._strength("pitch_up") - car._strength("pitch_down")
	if absf(pitch) < 0.15:
		return false
	var origin := car.global_position + Vector3.UP * 0.5
	var q := PhysicsRayQueryParameters3D.create(origin, origin + Vector3.DOWN * car.air_flip_guard)
	q.exclude = [car.get_rid()]
	if not car.get_world_3d().direct_space_state.intersect_ray(q).is_empty() and car.global_basis.y.y < 0.6:
		car._align_up(Vector3.UP, 1.0 - exp(-10.0 * delta))
		return true
	var step := pitch * car.air_pitch_speed * delta
	car.rotate(car.global_basis.x, step)
	car._trick_pitch += step
	if absf(car._trick_pitch) < car.air_glide_range:
		var turned := car.velocity.rotated(car.global_basis.x, step * car.air_glide_follow)
		if step < 0.0 or turned.y <= maxf(car.velocity.y, 0.0):
			car.velocity = turned
	return true


func _count_flip(name: String) -> void:
	var n := int(_flip_count.get(name, 0)) + 1
	_flip_count[name] = n
	var base := "FRONTFLIP" if name == "frontflip" else "BACKFLIP"
	var label: String = base if n == 1 else ({2: "DOUBLE ", 3: "TRIPLE "}.get(n, "%dx " % n) as String) + base
	if n == 1:
		_add_trick(name, label, FLIP_POINTS)
		_flip_slot[name] = combo_names.size() - 1
	else:
		combo_base += FLIP_POINTS
		var i: int = _flip_slot.get(name, -1)
		if i >= 0 and i < combo_names.size():
			combo_names[i] = label
		trick_done.emit(label, FLIP_POINTS)
		_emit_combo()


func _count_spin() -> void:
	var left := _yaw_acc > 0.0
	var label := "%s %d" % ["LEFT" if left else "RIGHT", _yaw_halves * 180]
	if _spin_slot < 0:
		_add_trick("spin_left" if left else "spin_right", label, SPIN_POINTS)
		_spin_slot = combo_names.size() - 1
	else:
		combo_base += SPIN_POINTS
		combo_names[_spin_slot] = label
		trick_done.emit(label, SPIN_POINTS)
		_emit_combo()


func _start_rail() -> void:
	_grinding = true
	_rail_t = 0.0
	_rail_start = car._grind_offset
	var r := car._grind_rail as StuntRail
	var id := "rail:" + (r.rail_id if r else "rail")
	_add_trick(id, r.display if r else "RAIL", 0)
	_rail_slot = combo_names.size() - 1


func _end_rail() -> void:
	_grinding = false
	# The signature rail: ridden end to end in one go.
	var r := _last_rail
	if r and r.signature:
		var ln := r.curve.get_baked_length()
		if (_rail_start < 1.5 and _last_rail_off > ln - 1.5) or (_rail_start > ln - 1.5 and _last_rail_off < 1.5):
			signature_done.emit(r.rail_id)
	_last_rail = null


var _last_rail: StuntRail = null
var _last_rail_off := 0.0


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


func _emit_throttled() -> void:
	_emit_t += get_physics_process_delta_time()
	if _emit_t > 0.1:
		_emit_t = 0.0
		_emit_combo()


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
	_slide_slot = -1
	_rail_slot = -1
	_flip_slot.clear()
	_emit_combo()


func _lose(reason: String) -> void:
	if not in_combo():
		return
	combo_lost.emit(reason)
	_clear_combo()
	_sliding = false


func crashed() -> bool:
	return false


func _on_respawning() -> void:
	_landing_left = 0.0
	_dodge_left = 0.0
	_flying = false
	if _manual:
		_manual = false
		car.body_pitch_extra = 0.0
		manual_changed.emit(false, 0.0)
	_lip = null
	_air = false
	_grinding = false
	_lose("RESET")


# ------------------------------------------------------------ Y: grab and grind
## The nearest rail, lip or edge within reach: grind it, along the stick's
## left/right if it's pushed, else the way the car is going.
func _grab_nearest() -> void:
	var p := car.global_position
	var best: Path3D = null
	var bd := LOCK_REACH
	var off := 0.0
	for n in get_tree().get_nodes_in_group("grind_rails"):
		var r := n as Path3D
		if r == null or r.curve == null or r.curve.point_count < 2:
			continue
		var o := r.curve.get_closest_offset(r.to_local(p))
		var ln := r.curve.get_baked_length()
		o = clampf(o, 0.3, ln - 0.3)
		var q := r.to_global(r.curve.sample_baked(o, true))
		var d := q.distance_to(p)
		if d < bd:
			bd = d
			best = r
			off = o
	if best == null:
		return
	var ln2 := best.curve.get_baked_length()
	var a := best.to_global(best.curve.sample_baked(clampf(off - 0.3, 0.0, ln2), true))
	var b := best.to_global(best.curve.sample_baked(clampf(off + 0.3, 0.0, ln2), true))
	var t := (b - a).normalized()
	var stick := car._axis("steer_right", "steer_left")
	var dir := 1.0
	if absf(stick) > 0.3:
		# Stick right = grind toward the car's right.
		dir = signf(t.dot(car.global_basis.x) * -stick) if absf(t.dot(car.global_basis.x)) > 0.1 else signf(t.dot(-car.global_basis.z))
	else:
		var v := car.velocity
		dir = signf(v.dot(t)) if absf(v.dot(t)) > 1.0 else signf(t.dot(-car.global_basis.z) + 0.001)
	var spd := maxf(Vector3(car.velocity.x, 0, car.velocity.z).length(), 12.0)
	_lock_cool = 0.3
	_air = false
	car.start_grind_on(best, off, dir, spd)
	Weapons.play_at(car.get_parent(), car.global_position, "magnet_lock", -8.0)


## Up a quarter pipe (anything with a lip) and over its top edge: straight
## up into the sky (vert air) to trick, and back down into the pipe,
## instead of rolling out onto the deck. (Y at the top grinds the lip.)
func _check_lip_launch() -> void:
	if _vert_cool > 0.0 or car.velocity.y < 2.0 or car._pressed("stunt_lock"):
		return
	var p := car.global_position
	for n in get_tree().get_nodes_in_group("stunt_rails"):
		var r := n as StuntRail
		if r.kind != "lip" or r.outward == Vector3.ZERO:
			continue
		var o := r.outward.normalized()
		var q := r.point_at(r.closest_offset(p))
		var rel := p - q
		var out := Vector3(rel.x, 0, rel.z).dot(o)
		if out < -2.5 or out > 1.0 or rel.y < -3.0 or rel.y > 3.0:
			continue
		var v := car.velocity
		if v.dot(o) <= 0.0:
			continue
		# (Oct 11: was 1.25x your speed, at least 18 m/s straight up - at full
		# speed ~27 m of air, through the airport hangar's roof.)
		var spd := maxf(v.length() * 0.95, 12.0)
		# Nose straight up, wheels to the wall, a little off it: the car's
		# own driving then carries it up and off (and the air keeps it).
		car.global_basis = Basis.looking_at(Vector3.UP, -o).orthonormalized()
		var shift := -o * (maxf(out + 0.6, 0.0) + 0.3)
		var obstruction := KinematicCollision3D.new()
		if car.test_move(car.global_transform, shift, obstruction):
			shift = obstruction.get_travel()
		car.global_position = p + shift
		car.speed = spd
		car.velocity = Vector3.UP * spd
		_vert = true
		_vert_cool = 1.2
		if not _air:
			_start_air()
		return


## Off the top of a steep ramp going up: straight up, so you come back down
## into it (vert air) instead of sailing onto the deck.
func _try_vert() -> void:
	if _floor_age > 0.25 or _floor_n.y > 0.55 or car.velocity.y < 3.0:
		return
	var inward := Vector3(_floor_n.x, 0, _floor_n.z).normalized()
	if inward.length() < 0.5:
		return
	car.velocity = Vector3.UP * car.velocity.y
	_vert = true


## Sweep the actual car shape before an upward step, including thin roofs.
func _limit_ceiling_motion(delta: float) -> void:
	if car.velocity.y <= 0.0 or car.is_grinding:
		return
	var hit := KinematicCollision3D.new()
	if car.test_move(car.global_transform, Vector3.UP * (car.velocity.y * delta + 0.08), hit):
		for i in hit.get_collision_count():
			if hit.get_normal(i).y < -0.4:
				car.velocity.y = minf(car.velocity.y, maxf(hit.get_travel().y - 0.08, 0.0) / delta)
				_vert = false
				return


## Boost flies (Basher Park): thrust along the nose, more when the tail is
## near the ground (the jet pushing off it). The meter comes back slowly.
func _jet(delta: float) -> void:
	# Vert air hangs a little at the top (more time for tricks).
	if _vert and not car.is_on_floor() and car.velocity.y > -4.0:
		car.velocity.y += car.gravity * 0.35 * delta
	var flying := car._pressed("boost") and car.boost > 0.0 and not car.is_on_floor() and not car.is_grinding
	if not flying:
		_flying = false
		if not car.is_boosting and car.boost < 100.0:
			car._set_boost(minf(car.boost + BOOST_REFILL * delta, 100.0))
		return
	car._set_boost(maxf(car.boost - car.boost_drain_rate * delta, 0.0))
	if not _flying:
		_flying = true
		_fly_basis = car.global_basis.orthonormalized()
		_fly_pitch_hold = car._trick_pitch
	# Flown like a plane: stick back/forward pitches the nose and it stays
	# there, left/right turns (banking); no flips counted while flying.
	var pitch := car._strength("pitch_up") - car._strength("pitch_down")
	var turn := car._axis("steer_right", "steer_left")
	var right := _fly_basis.x
	_fly_basis = Basis(right, pitch * FLY_PITCH * delta) * _fly_basis
	_fly_basis = Basis(Vector3.UP, turn * FLY_TURN * delta) * _fly_basis
	_fly_basis = _fly_basis.orthonormalized()
	car.global_basis = _fly_basis
	car._trick_pitch = _fly_pitch_hold
	var nose := -_fly_basis.z
	var push := car.gravity * JET
	# The jet pushing off the ground when the tail's near it.
	var tail := car.global_position + _fly_basis.z * 0.8
	var q := PhysicsRayQueryParameters3D.create(tail, tail + _fly_basis.z * 3.5)
	q.exclude = [car.get_rid()]
	if not car.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		push += car.gravity * JET_GROUND
	var v := car.velocity + nose * push * delta
	# Lift: the flight path swings round toward where the nose points.
	v = v.lerp(nose * v.length(), 1.0 - exp(-1.6 * delta))
	var cap := car.boost_speed * 1.15
	if v.length() > cap:
		v = v.normalized() * cap
	car.velocity = v
	car.speed = v.length()


var _flying := false
var _fly_basis := Basis.IDENTITY
var _fly_pitch_hold := 0.0
const FLY_PITCH := 1.7
const FLY_TURN := 1.5
