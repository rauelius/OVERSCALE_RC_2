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
## (Nov 18, Rauel) The tablet is 1.5x bigger and hangs lower, so the drone
## flies higher: the screen's middle sits about 1 m above where it was.
const UP_LAP := 6.0     # (was 4.6)
const UP := 4.3         # (was 2.9)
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
const LINE_UP := 7.4   # (was 6.0; Nov 18: bigger tablet, ~1 m higher)
const LINE_BACK := 5.0
## (Nov 18, Rauel) Grey on the tablet: counting down on his fingers, then
## holding up the lap sign. res://assets/ui/race_drone/grey_<name>.png.
const ART := "res://assets/ui/race_drone/grey_%s.png"
## (Nov 20) Extra height: Basher Park flies Grey higher so his tablet sits
## above the park's big messages (they share the top middle of the screen).
var lift := 0.0
## (Nov 22, Rauel: design/nov22-grey-drone-basher.md) Basher Park flies Grey
## much farther out in front of the view, so the whole drone and tablet are
## on screen with the close Basher camera (he was cut off at the top). Set
## right after the drone is made: `d.basher = true`.
var basher := false:
	set(v):
		basher = v
		if v and is_inside_tree():
			_far = FAR_AHEAD
			_far_t = FAR_AHEAD
			_from = _spot() + Vector3.UP * 9.0 + _fwd() * 6.0
			global_position = _from
			reset_physics_interpolation()
## In front of the camera's view (Q1/Q4/Q8): 14 m ahead of the car, 8.5 m
## up. Closer (never under 9 m, Q24) when a wall is in the way (Q10), and
## lower with it so he keeps the same spot on screen (Q25); lower still
## under a ceiling (Q9). Glides between spots (Q23).
const FAR_AHEAD := 14.0
const FAR_MIN := 9.0
const FAR_UP := 8.5
const FAR_SIDE := 4.0     # the big-combo watch, off to the right (Q5)
const FAR_CAM_D := 4.6    # Basher's chase camera (StuntManager.CAM_DISTANCE)
const FAR_CAM_H := 1.9    # (StuntManager.CAM_HEIGHT)
const FAR_TABLET := 2.7   # the tablet's bottom, below the drone
const FAR_ROTORS := 0.6
var _far := FAR_AHEAD     # glides toward _far_t
var _far_t := FAR_AHEAD
var _drop := 0.0          # under a ceiling: how much lower (glides too)
var _drop_t := 0.0
var _far_check := 0.0
var _far_first := true
var _cam: Camera3D = null
var _frame_mat: StandardMaterial3D
var _screen_w := 4.5
var _screen_h := 3.0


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
	d._flash = 0.25
	if now == laps and d._show_art("final_lap"):
		return d
	if now == 2 and laps == 3 and d._show_art("lap_2of3"):
		return d
	if d._show_art("lap_blank"):   # (any other lap count: the game writes it)
		d._sign.text = "FINAL LAP!" if now == laps else "LAP %d/%d" % [now, laps]
		return d
	d._small.text = "FINAL LAP!" if now == laps else "LAP"
	d._big.text = "%d/%d" % [now, laps]
	return d


## (Nov 20, Rauel: design/basher-effects-launch-nov20.md) Basher Park's
## last 10 s: Grey with his blank sign, counting 10 down to 1, following the
## player's car until the time's up (then leave()).
static func show_final(c: RCCar, n: int) -> RaceDrone:
	var d := _make(c, "final")
	d.set_final(n)
	return d


func set_final(n: int) -> void:
	_flash = 0.25
	if _show_art("lap_blank"):
		_sign.text = str(n)
		return
	_small.text = "TIME"
	_big.text = str(n)


## (Nov 20, Rauel: design/basher-big-combo-nov20.md, Q6/Q20) A Basher
## combo past 25,000: Grey flies in high, ahead and off to the side, his
## sign showing the combo; on a clean landing he cheers (cheer()).
static func show_watch(c: RCCar, text: String) -> RaceDrone:
	var d := _make(c, "watch")
	d.set_sign(text)
	return d


func set_sign(text: String) -> void:
	if _show_art("lap_blank"):
		_sign.text = text
		return
	_small.text = ""
	_big.text = text


## (Q8) Grey celebrating (a stand-in until his own picture arrives); he
## hovers down in front of the car (Rauel: "grey should hover down").
## A final-10 drone stays a final-10 drone (back to counting after).
func cheer() -> void:
	_flash = 0.4
	if _mode == "watch":
		_mode = "cheer"
	if ResourceLoader.exists(ART % "celebrate"):
		_show_art("celebrate")
	elif not _show_art("count_go"):
		_small.text = ""
		_big.text = "YEAH!"


## Up and away now.
func leave() -> void:
	if _phase == 2:
		return
	_phase = 2
	_pt = 0.0
	_leave_vel = (car.velocity if car and is_instance_valid(car) else Vector3.ZERO) + Vector3.UP * 7.0 + _fwd() * 4.0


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
	_flash = 0.25
	if _show_art("count_%d" % n):
		return
	_big.text = str(n)
	_small.text = "GET READY"


## GO: the tablet flashes green, then the drone flies away.
func go() -> void:
	_flash = 0.0
	if _show_art("count_go"):
		# Grey stays clean; the tablet's frame glows green instead.
		_frame_mat.albedo_color = GO_GREEN
		_frame_mat.emission_enabled = true
		_frame_mat.emission = GO_GREEN
		_frame_mat.emission_energy_multiplier = 3.0
	else:
		_big.text = "GO!"
		_small.text = ""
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
	if basher:   # (Nov 22, Q8) the camera's view: steady while the car spins
		var cam := _view_cam()
		if cam:
			var cf := -cam.global_basis.z
			cf.y = 0.0
			if cf.length() > 0.01:
				return cf.normalized()
	var f := -car.global_basis.z
	f.y = 0.0
	return f.normalized() if f.length() > 0.01 else Vector3.FORWARD


## (Nov 22) This player's chase camera (the one following our car).
func _shared_line() -> bool:
	return _shared and _line != Vector3.INF


func _view_cam() -> Camera3D:
	if _cam and is_instance_valid(_cam):
		return _cam
	_cam = null
	for c in get_tree().root.find_children("*", "Camera3D", true, false):
		if c.get("target") == car:
			_cam = c as Camera3D
			break
	return _cam


## (Nov 22) Basher: the height that keeps Grey at the same spot on screen
## at `ahead` metres out (the line from the camera through the 14 m spot).
static func _far_height(ahead: float) -> float:
	return FAR_CAM_H + (ahead + FAR_CAM_D) * (FAR_UP - FAR_CAM_H) / (FAR_AHEAD + FAR_CAM_D)


func _far_spot(ahead: float, drop: float) -> Vector3:
	var f := _fwd()
	var p := car.global_position + f * ahead + Vector3.UP * (_far_height(ahead) - drop)
	if _mode == "watch":
		# (Same height as the others: +1 m, as in races, put his rotors off
		# the top of the screen.)
		p += f.cross(Vector3.UP).normalized() * FAR_SIDE
	elif _mode == "cheer":   # (Q6: drops a little to cheer)
		p += Vector3.DOWN * 0.5
	return p


## (Nov 22, Q9/Q10/Q24/Q26) Finds where Grey can be seen: the farthest
## distance from 14 m down to 9 m where nothing stands between the camera
## and him, after first dropping him under any ceiling there. Ten times a
## second; the spot glides to the answer.
func _far_find() -> void:
	var cam := _view_cam()
	var space := get_world_3d().direct_space_state
	var ex: Array[RID] = []
	for c in get_tree().get_nodes_in_group("cars"):
		if c is CollisionObject3D:
			ex.append((c as CollisionObject3D).get_rid())
	var best_a := FAR_MIN
	var best_d := 0.0
	var found := false
	for k in 5:
		var a := lerpf(FAR_AHEAD, FAR_MIN, float(k) / 4.0)
		var p := _far_spot(a, 0.0)
		# A ceiling over the spot: drop under it (rotors clear by a little).
		var drop := 0.0
		var low := car.global_position + _fwd() * a + Vector3.UP * 0.6
		var q := PhysicsRayQueryParameters3D.create(low, p + Vector3.UP * FAR_ROTORS)
		q.exclude = ex
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			drop = maxf(0.0, p.y + FAR_ROTORS + 0.3 - float((hit.position as Vector3).y))
		if k == 0 or not found:
			best_a = a
			best_d = drop
		if cam == null:
			found = true
			break
		# Clear from the camera to the drone and to the tablet's bottom?
		var top := p + Vector3.DOWN * drop
		var clear := true
		for t in [top, top + Vector3.DOWN * FAR_TABLET]:
			var r := PhysicsRayQueryParameters3D.create(cam.global_position, t)
			r.exclude = ex
			if not space.intersect_ray(r).is_empty():
				clear = false
				break
		if clear:
			best_a = a
			best_d = drop
			found = true
			break
	if not found:   # (Q26) blocked even at 9 m: stay there, hidden a moment
		best_a = FAR_MIN
	_far_t = best_a
	_drop_t = best_d


func _spot() -> Vector3:
	if basher and not _shared_line():
		return _far_spot(_far, _drop)
	if _shared and _line != Vector3.INF:
		# (Nov 18) A little back toward the grid, in front of the start sign.
		return _line + Vector3.UP * LINE_UP - _fwd() * LINE_BACK
	if _mode == "watch":
		return car.global_position + _fwd() * AHEAD_LAP + car.global_basis.x * 4.0 + Vector3.UP * (UP_LAP + lift + 1.0)
	if _mode == "cheer":   # (down from watching, centred, clear of the big messages)
		return car.global_position + _fwd() * AHEAD_LAP + Vector3.UP * (UP_LAP + lift - 0.5)
	if _mode == "lap" or _mode == "final":
		return car.global_position + _fwd() * AHEAD_LAP + Vector3.UP * (UP_LAP + lift)
	return car.global_position + _fwd() * AHEAD_START + Vector3.UP * (UP + lift)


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
	if basher:
		_far_check -= delta
		if _far_check <= 0.0:
			_far_check = 0.1
			_far_find()
			if _far_first:   # (first look: start there, no glide)
				_far_first = false
				_far = _far_t
				_drop = _drop_t
		var g := 1.0 - exp(-4.0 * delta)
		_far = lerpf(_far, _far_t, g)
		_drop = lerpf(_drop, _drop_t, g)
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
			if _mode == "cheer":   # (Nov 20: hovers down to cheer, smoothly)
				global_position = global_position.lerp(spot, 1.0 - exp(-5.0 * delta))
			else:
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
	tablet.position = Vector3(0, -2.6, -0.4)   # (Nov 18: lower for the bigger tablet)
	add_child(tablet)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.12, 0.12, 0.14)
	dark.roughness = 0.5
	for sx in [-1.0, 1.0]:
		var strap := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.07, 1.1, 0.07)
		strap.mesh = sm
		strap.material_override = dark
		strap.position = Vector3(sx, 2.15, 0)
		tablet.add_child(strap)
	# (Nov 18, Rauel) 1.5x the old 3.3 x 2.2 tablet; the screen is 3:2 like
	# Grey's pictures.
	var frame := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(4.95, 3.3, 0.16)
	frame.mesh = fm
	_frame_mat = dark.duplicate()
	frame.material_override = _frame_mat
	tablet.add_child(frame)
	var screen := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(_screen_w, _screen_h)
	screen.mesh = qm
	_screen_mat = StandardMaterial3D.new()
	_screen_mat.albedo_color = SCREEN
	_screen_mat.emission_enabled = true
	_screen_mat.emission = SCREEN
	_screen_mat.roughness = 0.2
	screen.material_override = _screen_mat
	# The drone faces the car with its -Z, so the screen looks along -Z too.
	screen.position = Vector3(0, 0, -0.085)
	screen.rotation.y = PI
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tablet.add_child(screen)
	_big = _label(0.045, Color.WHITE, Vector3(0, -0.27, -0.1))
	_small = _label(0.015, Color(1.0, 0.82, 0.25), Vector3(0, 1.02, -0.1))
	tablet.add_child(_big)
	tablet.add_child(_small)
	# The lap written on Grey's blank sign (its cream card: x 0.246-0.751,
	# y 0.521-0.873 of the picture), dark letters, no outline.
	_sign = _label(0.0105, Color(0.1, 0.07, 0.05), Vector3(0, _screen_h * (0.5 - 0.697), -0.1))
	_sign.outline_size = 0
	tablet.add_child(_sign)


var _sign: Label3D
var _art := false


## Grey's picture on the screen (lit from inside so it reads on dark
## tracks). False if the picture is missing (the old text stays).
func _show_art(name: String) -> bool:
	var path := ART % name
	if not ResourceLoader.exists(path):
		return false
	var tex: Texture2D = load(path)
	# (Rauel, Nov 18) Grey's pictures show exactly as drawn: unshaded (lit
	# from inside, not washed out by the sun or the bloom), no glow, no flash.
	_screen_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_screen_mat.emission_enabled = false
	_screen_mat.albedo_color = Color.WHITE
	_screen_mat.albedo_texture = tex
	_art = true
	_big.text = ""
	_small.text = ""
	_sign.text = ""
	return true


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
