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
##   - Y by a lip (a ramp's top edge): hold it; A drops back in
##   - landing sideways or backwards is fine: the car swings round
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

const FLIP_POINTS := 200
const SPIN_POINTS := 100          # per half turn
const BIG_AIR_TIME := 1.4         # seconds in the air for BIG AIR
const RAIL_PAY := 50.0            # per second
const LIP_PAY := 50.0
const LIP_PAY_MAX := 5.0
const SLIDE_PAY := 30.0
const SLIDE_LINK := 0.6           # start drifting this soon after landing to keep the combo
const LOCK_REACH := 4.5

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
	car.jump_velocity *= 1.3
	car.balance_instability = 2.0
	car.balance_control = 5.5
	car.balance_wobble = 1.0
	car.wall_slam = false
	car.grind_catch_width = 2.0
	car.grind_catch_height = 2.6
	car.respawning.connect(_on_respawning)
	car.bailed.connect(func(): _lose("BAIL"))
	car.hit_taken.connect(func(): _lose("SPUN OUT"))


func camera_steady() -> bool:
	return false   # (the racing camera, as in a race)


func in_combo() -> bool:
	return not combo_names.is_empty()


func on_rail() -> bool:
	return car.is_grinding


func on_lip() -> bool:
	return _lip != null


## The car asks each tick; true only while holding a lip (the rig holds it).
func take_over(delta: float) -> bool:
	_lock_cool = maxf(_lock_cool - delta, 0.0)
	if not enabled:
		return false
	if _lip:
		_update_lip(delta)
		return true
	if car._just_pressed("stunt_lock") and _lock_cool <= 0.0 and not car.is_grinding:
		_try_lip()
		if _lip:
			return true
	return false


func _physics_process(delta: float) -> void:
	if car == null or not enabled or _lip:
		return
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
	if not on:
		_ground_t = 0.0
		if not _air:
			_air_t += delta
			if _air_t > 0.12:
				_start_air()
		if _air:
			_air_t += delta
			_track_air()
		return
	# --- on the ground ---
	if _air:
		_land()
	_ground_t += delta
	_air_t = 0.0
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
	# Facing sideways or backwards? Swing round to where you're going.
	var v := Vector3(car.velocity.x, 0, car.velocity.z)
	var fwd := _flat(-car.global_basis.z)
	if v.length() > 4.0 and fwd != Vector3.ZERO and rad_to_deg(fwd.angle_to(v.normalized())) > 25.0:
		var up := car.global_basis.y
		var target := v.normalized()
		target = (target - up * target.dot(up)).normalized()
		if target.length() > 0.5:
			car.global_basis = Basis.looking_at(target, up).orthonormalized()
			car.speed = v.length()
	_ground_t = 0.0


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
	_lip = null
	_air = false
	_grinding = false
	_lose("RESET")


# ------------------------------------------------------------ lips (Y)
func _try_lip() -> void:
	var p := car.global_position
	var best: StuntRail = null
	var bd := LOCK_REACH
	var off := 0.0
	for n in get_tree().get_nodes_in_group("stunt_rails"):
		var r := n as StuntRail
		if r.kind != "lip":
			continue
		var o := r.closest_offset(p)
		var d := r.point_at(o).distance_to(p)
		if d < bd:
			bd = d
			best = r
			off = o
	if best == null:
		return
	_lip = best
	_lip_d = off
	_lip_t = 0.0
	_air = false
	var id := "lip:" + best.rail_id
	_add_trick(id, best.display, 0)
	var out := best.outward.normalized() if best.outward != Vector3.ZERO else -car.global_basis.z
	var fwd := (Vector3.UP * 0.85 + out * 0.5).normalized()
	var side := fwd.cross(out).normalized()
	var up := side.cross(fwd).normalized()
	_lip_xf = Transform3D(Basis(side, up, -fwd).orthonormalized(), best.point_at(off) + Vector3.UP * 0.3)
	_blend = 0.0
	_blend_from = car.global_transform
	car.velocity = Vector3.ZERO
	car.speed = 0.0
	Weapons.play_at(car.get_parent(), car.global_position, "magnet_lock", -8.0)


func _update_lip(delta: float) -> void:
	_lip_t += delta
	_blend = minf(_blend + delta / 0.15, 1.0)
	var e := 1.0 - pow(1.0 - _blend, 3.0)
	car.global_transform = _blend_from.interpolate_with(_lip_xf, e) if _blend < 1.0 else _lip_xf
	car.velocity = Vector3.ZERO
	car.speed = 0.0
	if _lip_t <= LIP_PAY_MAX:
		combo_base += LIP_PAY * delta
		_emit_throttled()
	if car._just_pressed("jump") or car._just_pressed("stunt_lock"):
		var r := _lip
		var out := r.outward.normalized() if r.outward != Vector3.ZERO else Vector3.FORWARD
		var p := r.point_at(_lip_d)
		_lip = null
		_lock_cool = 0.4
		# Drop back in: nose down the transition, rolling.
		var b := Basis.looking_at(-out, Vector3.UP)
		b = Basis(b.x, deg_to_rad(-50.0)) * b
		car.global_transform = Transform3D(b, p - out * 0.8 + Vector3.UP * 0.4)
		car.velocity = -out * 8.0 + Vector3.DOWN * 3.0
		car.speed = 10.0
		_start_air()
