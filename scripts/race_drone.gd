class_name RaceDrone
extends Node3D
## (Nov 17, Rauel) The race drone: the rescue drone's checkered quadcopter
## (half size) carrying a tablet. At the start it hovers in front of your car
## showing the countdown (it replaces the big numbers on screen; the
## announcer stays), flashes GO and flies away. It comes back after every
## lap with the laps you've done, flies along in front of you for a moment,
## then leaves.
##
##   var d := RaceDrone.start_countdown(car)   # then d.show_number(2) ... d.go()
##   RaceDrone.show_laps(car, 1, 3)
##
## Only its own player sees it: in split screen each player's drone is on
## its own render layer, and the other players' cameras leave it out.

const SCALE := 0.65
## Where it hovers, from the car: ahead, up (the tablet hangs below it).
const AHEAD_START := 3.6
const AHEAD_LAP := 9.0
const UP_LAP := 4.6
const UP := 2.9
const ARRIVE := 0.55
const LAP_HOLD := 2.2
const LEAVE := 1.6
const SCREEN := Color(0.06, 0.08, 0.16)
const GO_GREEN := Color(0.1, 0.75, 0.25)

var car: RCCar
var _mode := ""         # "count" or "lap"
var _phase := 0         # 0 arriving, 1 holding, 2 leaving
var _pt := 0.0
var _from := Vector3.ZERO
var _leave_vel := Vector3.ZERO
var _body: Node3D
var _screen_mat: StandardMaterial3D
var _big: Label3D
var _small: Label3D
var _flash := 0.0
## The shared countdown drone at the start line (seen by every player).
var _shared := false
var _line := Vector3.INF
var _line_fwd := Vector3.ZERO
const LINE_UP := 6.0


static func _layer_bit(c: RCCar) -> int:
	return 1 << (10 + clampi(int(c.player_index), 0, 7))


## The countdown drone: one for everyone (Rauel, Nov 18), hovering over the
## middle of the road above the start line, in front of the pack. `car` is
## the first player's (for facing), `line` the spot on the start line and
## `fwd` the race's direction there.
static func start_countdown(c: RCCar, line := Vector3.INF, fwd := Vector3.ZERO) -> RaceDrone:
	var d := RaceDrone.new()
	d.car = c
	d._mode = "count"
	d._shared = true
	if line != Vector3.INF:
		d._line = line
		d._line_fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.ZERO
	c.get_parent().add_child(d)
	d.show_number(3)
	return d


## After a lap: comes in with the lap you're starting (Rauel, Nov 18:
## "LAP 2/3", then "FINAL LAP" with 3/3), matching the HUD.
static func show_laps(c: RCCar, done: int, laps: int) -> RaceDrone:
	var d := _make(c, "lap")
	var now := done + 1
	d._small.text = "FINAL LAP!" if now == laps else "LAP"
	d._big.text = "%d/%d" % [now, laps]
	return d


static func _make(c: RCCar, mode: String) -> RaceDrone:
	var old: Variant = c.get_meta("race_drone") if c.has_meta("race_drone") else null
	if old and is_instance_valid(old):
		(old as Node).queue_free()   # (one drone per car at a time)
	var d := RaceDrone.new()
	d.car = c
	d._mode = mode
	c.get_parent().add_child(d)
	c.set_meta("race_drone", d)
	return d


func _ready() -> void:
	top_level = true
	_build()
	# Its own render layer; the other players' cameras skip it. (The shared
	# countdown drone is seen by everyone.)
	if not _shared:
		var bit := _layer_bit(car)
		for v in find_children("*", "VisualInstance3D", true, false):
			(v as VisualInstance3D).layers = bit
		for cam in get_tree().root.find_children("*", "Camera3D", true, false):
			var t: Variant = cam.get("target")
			if t is RCCar and t != car and (t as RCCar).is_in_group("human_cars"):
				(cam as Camera3D).cull_mask &= ~bit
	# In from above and ahead.
	var spot := _spot()
	_from = spot + Vector3.UP * 9.0 + _fwd() * 6.0
	global_position = _from
	_face(1.0)
	reset_physics_interpolation()


func _exit_tree() -> void:
	if car and is_instance_valid(car) and car.has_meta("race_drone") and car.get_meta("race_drone") == self:
		car.remove_meta("race_drone")


## The countdown's number on the tablet.
func show_number(n: int) -> void:
	_big.text = str(n)
	_small.text = "GET READY"
	_flash = 0.25


## GO: the tablet flashes green, then the drone flies away.
func go() -> void:
	_big.text = "GO!"
	_small.text = ""
	_flash = 0.0
	_screen_mat.albedo_color = GO_GREEN
	_screen_mat.emission = GO_GREEN
	# Straight up and away at once (a boosted start would catch it).
	_pt = 0.0
	_phase = 2
	_mode = "go"
	_leave_vel = Vector3.UP * 9.0 + _fwd() * 6.0


func _fwd() -> Vector3:
	if _shared and _line_fwd != Vector3.ZERO:
		var lf := _line_fwd
		lf.y = 0.0
		return lf.normalized()
	var f := -car.global_basis.z
	f.y = 0.0
	return f.normalized() if f.length() > 0.01 else Vector3.FORWARD


func _spot() -> Vector3:
	if _shared and _line != Vector3.INF:
		return _line + Vector3.UP * LINE_UP
	if _mode == "lap":
		return car.global_position + _fwd() * AHEAD_LAP + Vector3.UP * UP_LAP
	return car.global_position + _fwd() * AHEAD_START + Vector3.UP * UP


func _process(delta: float) -> void:
	if car == null or not is_instance_valid(car):
		queue_free()
		return
	_pt += delta
	_body.set("_t", float(_body.get("_t")) + delta)
	_body.call("_spin", delta)
	if _flash > 0.0:
		_flash -= delta
	var glow := 1.0 + 2.5 * maxf(_flash, 0.0) * 4.0
	_screen_mat.emission_energy_multiplier = glow
	var spot := _spot()
	match _phase:
		0:   # arriving
			var k := clampf(_pt / ARRIVE, 0.0, 1.0)
			k = 1.0 - pow(1.0 - k, 3.0)
			global_position = _from.lerp(spot, k)
			if _pt >= ARRIVE:
				_phase = 1
				_pt = 0.0
		1:   # holding in front of the car (a lap drone keeps pace with it)
			global_position = spot + Vector3.UP * sin(_pt * 4.0) * 0.08
			var hold := LAP_HOLD if _mode == "lap" else INF
			if _pt >= hold:
				_phase = 2
				_pt = 0.0
				_leave_vel = car.velocity + Vector3.UP * 7.0 + _fwd() * 4.0
		2:   # flying off, up and ahead
			_leave_vel += (Vector3.UP * 18.0 + _fwd() * 10.0) * delta
			global_position += _leave_vel * delta
			if _pt >= LEAVE:
				queue_free()
				return
	_face(delta)


## Faces back toward the car (and its camera), leaning a little. The shared
## countdown drone faces back down the grid.
func _face(delta: float) -> void:
	var to := car.global_position + Vector3.UP * 0.8 - global_position
	if _shared and _line_fwd != Vector3.ZERO:
		to = -_line_fwd
	to.y = 0.0
	if to.length() < 0.1:
		return
	var want := Basis.looking_at(to.normalized(), Vector3.UP)
	basis = basis.orthonormalized().slerp(want, clampf(delta * 10.0, 0.0, 1.0)).scaled(Vector3.ONE * SCALE)


func _build() -> void:
	_body = (load("res://scripts/rescue_drone.gd") as GDScript).new()
	add_child(_body)
	_body.top_level = false   # (the rescue drone pins itself to the world)
	_body.call("_build")
	for n in ["_cable_mesh", "_claw"]:
		var part: Variant = _body.get(n)
		if part is Node3D:
			(part as Node3D).visible = false
	# The tablet hangs under the drone on two short straps, screen to the car.
	var tablet := Node3D.new()
	tablet.position = Vector3(0, -2.0, -0.4)
	add_child(tablet)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.12, 0.12, 0.14)
	dark.roughness = 0.5
	for sx in [-0.7, 0.7]:
		var strap := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.06, 1.1, 0.06)
		strap.mesh = sm
		strap.material_override = dark
		strap.position = Vector3(sx, 1.4, 0)
		tablet.add_child(strap)
	var frame := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(3.3, 2.2, 0.14)
	frame.mesh = fm
	frame.material_override = dark
	tablet.add_child(frame)
	var screen := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(3.0, 1.95)
	screen.mesh = qm
	_screen_mat = StandardMaterial3D.new()
	_screen_mat.albedo_color = SCREEN
	_screen_mat.emission_enabled = true
	_screen_mat.emission = SCREEN
	_screen_mat.roughness = 0.2
	screen.material_override = _screen_mat
	# The drone faces the car with its -Z, so the screen looks along -Z too.
	screen.position = Vector3(0, 0, -0.075)
	screen.rotation.y = PI
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tablet.add_child(screen)
	_big = _label(0.03, Color.WHITE, Vector3(0, -0.18, -0.09))
	_small = _label(0.01, Color(1.0, 0.82, 0.25), Vector3(0, 0.68, -0.09))
	tablet.add_child(_big)
	tablet.add_child(_small)


func _label(px: float, col: Color, at: Vector3) -> Label3D:
	var l := Label3D.new()
	l.pixel_size = px
	l.font_size = 48
	l.outline_size = 10
	l.modulate = col
	l.outline_modulate = Color(0, 0, 0, 0.9)
	l.position = at
	l.rotation.y = PI
	l.shaded = false
	l.double_sided = false
	l.no_depth_test = false
	l.font = PRUI.font("display")
	return l
