class_name RaceIntro
extends Node
## The race intro (Rauel's idea, Oct 7):
##
##   1. A drone flies along a stretch of the track while the track's logo
##      fades in, full screen.
##   2. Under a quick dip to black the camera cuts to the logo's sign, a prop
##      hanging over the start line, framed so it sits exactly where the
##      on-screen logo was; the flat logo fades away and the real one is
##      there.
##   3. The camera pulls back from the sign, up over the grid of racers,
##      and (alone) down into the chase camera behind you. Split screen
##      fades to black and comes back as the players' views instead.
##
## A, Start, Enter or Space skips it. RaceManager waits for `finished`
## before the countdown. place_logo() puts the sign up (it stays all race).

signal finished
## The players' own views are about to show (split screen: start drawing them).
signal reveal

## Seconds for each part.
const FLY_TIME := 5.2
const LOGO_IN_AT := 0.9
const LOGO_IN := 1.0
const DIP := 0.3
const HOLD := 0.55
const PULL_TIME := 3.6
const SETTLE := 0.9
## How much of the screen's width the logo takes.
const LOGO_FRAC := 0.62

var _cam: Camera3D
var _overlay: CanvasLayer
var _logo: TextureRect
var _sub: Label
var _black: ColorRect
var _skip_hint: Label
var _t := 0.0
var _phase := ""
var _done := false
var _fly: Array = []            # [Vector3 position, Vector3 look-at] samples
var _sign: Node3D
var _sign_center := Vector3.ZERO
var _sign_width := 12.0
var _fwd := Vector3.FORWARD
var _grid_center := Vector3.ZERO
var _grid_back := Vector3.ZERO
var _chase: Camera3D
var _multi := false
var _hidden: Array[CanvasItem] = []
var _hidden_layers: Array[CanvasLayer] = []
var _from := Transform3D()      # pull-back: where it starts
## "aerial" or "low" (indoors), for the tests.
var flight_kind := ""


## Puts the track's logo up over the start line, facing the grid: a sign on
## a light truss gantry, sized to the road and kept under any ceiling.
## Hides the old "POCKET RACING · <track>" banner it replaces. Returns the
## sign (a Sprite3D, its centre at its position) or null without a logo.
static func place_logo(track_root: Node3D, track_id: String, start: Transform3D, road_width: float, route: Path3D = null) -> Sprite3D:
	var path := "res://assets/ui/logos/%s.png" % track_id
	if not ResourceLoader.exists(path):
		return null
	var tex: Texture2D = load(path)
	var fwd := -start.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	var right := fwd.cross(Vector3.UP).normalized()
	var space := track_root.get_world_3d().direct_space_state
	var base := start.origin + fwd * 7.0
	# Centred on the road where the gantry stands, square to it (on a bend,
	# straight ahead of the car put a post out on the road: Dudleytown).
	if route and route.curve and route.curve.point_count > 1:
		var off := route.curve.get_closest_offset(route.to_local(base))
		var blen := route.curve.get_baked_length()
		var c := route.to_global(route.curve.sample_baked(off, true))
		var tan := route.to_global(route.curve.sample_baked(minf(off + 1.0, blen), true)) - route.to_global(route.curve.sample_baked(maxf(off - 1.0, 0.0), true))
		tan.y = 0.0
		if tan.length() > 0.01 and Vector2(c.x - base.x, c.z - base.z).length() < 12.0:
			tan = tan.normalized()
			fwd = tan if tan.dot(fwd) > 0.0 else -tan
			right = fwd.cross(Vector3.UP).normalized()
			base = Vector3(c.x, base.y, c.z)
			if route.has_method("width_at"):
				road_width = maxf(road_width, float(route.call("width_at", off)))
	var ground := base.y
	var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(base + Vector3.UP * 3.0, base + Vector3.DOWN * 8.0, 1))
	if not down.is_empty():
		ground = (down.position as Vector3).y
	var width := clampf(road_width * 0.95, 9.0, 20.0)
	var aspect := float(tex.get_height()) / float(tex.get_width())
	var height := width * aspect
	var bottom := 4.6
	# Indoors (or under a bridge): stay under the ceiling.
	var up := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(base.x, ground + 1.5, base.z), Vector3(base.x, ground + bottom + height + 3.0, base.z), 1))
	if not up.is_empty():
		var ceiling := (up.position as Vector3).y - ground - 0.6
		bottom = clampf(ceiling * 0.42, 2.6, bottom)
		if bottom + height > ceiling:
			height = maxf(ceiling - bottom, 2.0)
			width = height / aspect
	var holder := Node3D.new()
	holder.name = "StartLogo"
	track_root.add_child(holder)
	holder.global_transform = Transform3D(Basis(right, Vector3.UP, -fwd), Vector3(base.x, ground, base.z))
	var sign := Sprite3D.new()
	sign.name = "Logo"
	sign.texture = tex
	sign.pixel_size = width / float(tex.get_width())
	sign.double_sided = true
	sign.shaded = false
	sign.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	sign.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sign.position = Vector3(0, bottom + height * 0.5, 0)
	# (Facing back down the grid: the holder's +Z is toward the cars.)
	holder.add_child(sign)
	# The gantry: two posts at the road's edges and a bar under the sign.
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.16, 0.16, 0.18)
	metal.metallic = 0.7
	metal.roughness = 0.45
	var span := maxf(road_width * 0.5 + 0.7, width * 0.5)
	for side in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.35, bottom + height * 0.6, 0.35)
		post.mesh = pm
		post.material_override = metal
		post.position = Vector3(side * span, pm.size.y * 0.5, -0.25)
		holder.add_child(post)
	var bar := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(span * 2.0 + 0.35, 0.3, 0.3)
	bar.mesh = bm
	bar.material_override = metal
	bar.position = Vector3(0, bottom - 0.1, -0.25)
	holder.add_child(bar)
	var top := bar.duplicate() as MeshInstance3D
	top.position.y = bottom + height * 0.6
	holder.add_child(top)
	# The old start/finish gantries, arches and banner posts by the line go
	# too (they stood in front of the sign).
	for n in track_root.find_children("*", "Node3D", true, false):
		var nm := String(n.name)
		if not (nm.begins_with("Gantry") or nm.begins_with("ArchLeg") or nm == "ArchTop" or nm.begins_with("StartBanner") \
				or nm.begins_with("BannerPole") or nm.begins_with("BannerPost") or nm.begins_with("StartGantry") or nm == "Arch"):
			continue
		if n == holder or holder.is_ancestor_of(n):
			continue
		var np := (n as Node3D).global_position
		if Vector2(np.x - start.origin.x, np.z - start.origin.z).length() > 30.0 or absf(np.y - ground) > 25.0:
			continue
		(n as Node3D).visible = false
		if n is CollisionObject3D:
			(n as CollisionObject3D).collision_layer = 0
			(n as CollisionObject3D).collision_mask = 0
		# Its twin (the other post: same shape, a name Godot made unique).
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			for sib in n.get_parent().get_children():
				var m := sib as MeshInstance3D
				if m and m != n and String(m.name).begins_with("@") and m.mesh and m.mesh.get_aabb().size.is_equal_approx((n as MeshInstance3D).mesh.get_aabb().size) \
						and m.global_position.distance_to(np) < 40.0:
					m.visible = false
	# The old text banner near the start goes: the logo is the banner now.
	for n in track_root.find_children("*", "Label3D", true, false):
		var l := n as Label3D
		var lp := l.global_position
		var flat := Vector2(lp.x - start.origin.x, lp.z - start.origin.z).length()
		var over_line := flat < 14.0 and lp.y - ground > 3.5 and lp.y - ground < 14.0
		var start_word := l.text.contains("START") and l.text.contains("FINISH") and flat < 30.0
		if over_line or start_word or (l.text.begins_with("POCKET RACING ·") and lp.distance_to(base) < 80.0):
			l.visible = false   # (a start-line banner: the logo has that job now)
	return sign


## Starts the intro. `sign` from place_logo (may be null), `cars` the
## racers (for the grid shot), `chase` the player's chase camera (alone).
func play(track_root: Node3D, main_route: Path3D, start: Transform3D, sign: Sprite3D, cars: Array, chase: Camera3D, multi: bool, subtitle: String) -> void:
	_multi = multi
	_chase = chase
	_sign = sign
	_fwd = -start.basis.z
	_fwd.y = 0.0
	_fwd = _fwd.normalized() if _fwd.length() > 0.01 else Vector3.FORWARD
	if sign:
		_sign_center = sign.global_position
		_sign_width = sign.pixel_size * float(sign.texture.get_width())
	else:
		_sign_center = start.origin + _fwd * 7.0 + Vector3.UP * 7.0
	# The grid: where the cars are, and its back row.
	var sum := Vector3.ZERO
	var back := -INF
	for c in cars:
		var p := (c as Node3D).global_position
		sum += p
		var behind := (p - start.origin).dot(-_fwd)
		if behind > back:
			back = behind
	_grid_center = sum / maxf(cars.size(), 1)
	_grid_back = start.origin - _fwd * maxf(back, 6.0)

	_cam = Camera3D.new()
	_cam.name = "IntroCamera"
	_cam.fov = 66.0
	_cam.far = 3000.0
	track_root.add_child(_cam)
	_cam.make_current()
	_build_overlay(track_root, subtitle)
	_build_flight(track_root, main_route, start)
	_phase = "fly" if not _fly.is_empty() else "logo"
	_t = 0.0
	if _phase == "logo":
		_cut_to_logo()
	# Nothing else on screen for now: the HUDs wait.
	for n in track_root.get_children():
		if n is CanvasLayer and n != _overlay and (n as CanvasLayer).visible:
			_hidden_layers.append(n)
			(n as CanvasLayer).visible = false
	_apply_fly(0.0)


func _build_overlay(track_root: Node, subtitle: String) -> void:
	_overlay = CanvasLayer.new()
	_overlay.name = "IntroOverlay"
	_overlay.layer = 60
	track_root.add_child(_overlay)
	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.modulate.a = 0.0
	_overlay.add_child(_black)
	_logo = TextureRect.new()
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo.modulate.a = 0.0
	if _sign:
		_logo.texture = _sign.texture
	_overlay.add_child(_logo)
	_sub = PRUI.label(_overlay, subtitle, 30, "display", PRUI.AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	_sub.modulate.a = 0.0
	_skip_hint = PRUI.label(_overlay, "A  SKIP", 18, "heavy", Color(1, 1, 1, 0.55), HORIZONTAL_ALIGNMENT_RIGHT)
	_layout_overlay()


func _layout_overlay() -> void:
	var screen := _overlay.get_viewport().get_visible_rect().size
	if _logo.texture:
		var w := screen.x * LOGO_FRAC
		var h := w * float(_logo.texture.get_height()) / float(_logo.texture.get_width())
		_logo.position = (screen - Vector2(w, h)) * 0.5
		_logo.size = Vector2(w, h)
		_sub.position = Vector2(0, _logo.position.y + h + 6.0)
	else:
		_sub.position = Vector2(0, screen.y * 0.45)
	_sub.size = Vector2(screen.x, 44)
	_skip_hint.position = Vector2(screen.x - 260, screen.y - 46)
	_skip_hint.size = Vector2(230, 30)


## The drone's line. Outdoors: high and off to one side of the most open
## stretch of the main road (most sky above it), looking down the road
## across the scenery. Indoors (a roof over everything): along the road
## under the ceiling. Either way it stays clear of walls and bridges.
func _build_flight(track_root: Node3D, route: Path3D, start: Transform3D) -> void:
	_fly.clear()
	if route == null or route.curve == null or route.curve.point_count < 2:
		return
	var c := route.curve
	var length := c.get_baked_length()
	var closed := c.get_point_position(0).distance_to(c.get_point_position(c.point_count - 1)) < 5.0
	var d0 := c.get_closest_offset(route.to_local(start.origin))
	var span := clampf(length * 0.16, 110.0, 240.0)
	var space := track_root.get_world_3d().direct_space_state
	var at := func(d: float) -> float:
		return fposmod(d, length) if closed else clampf(d, 0.0, length)
	# Which stretch: the most open one (ties: nearest the middle of the lap).
	var best_from := 0.0
	var best_score := -1.0
	for k in 8:
		var from := d0 + length * (0.12 + 0.1 * k) if closed else length * (0.1 + 0.1 * k)
		if not closed and from + span > length:
			continue
		var open := 0
		for i in 10:
			var p := route.to_global(c.sample_baked(at.call(from + span * i / 9.0)))
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.5, p + Vector3.UP * 32.0, 1)).is_empty():
				open += 1
		var score := float(open) - absf(0.45 - (0.12 + 0.1 * k)) * 0.5
		if score > best_score:
			best_score = score
			best_from = from
	# A track can choose its own stretch (meta "intro_from": a distance
	# along the main road) and height ("intro_height"), e.g. City Hall's
	# trees and cemetery instead of its open roof.
	if track_root.has_meta("intro_from"):
		best_from = float(track_root.get_meta("intro_from"))
		best_score = 7.0
	var aerial := best_score >= 7.0
	flight_kind = "aerial" if aerial else "low"
	var height := 24.0 if aerial else 12.0
	if track_root.has_meta("intro_height"):
		height = float(track_root.get_meta("intro_height"))
	var side_off := 16.0 if aerial else 0.0
	var n := 48
	var raw: Array = []      # [road point, wanted camera point, look point]
	var side := 1.0
	if aerial:
		# The side with more room.
		var votes := 0
		for i in 6:
			var d: float = at.call(best_from + span * i / 5.0)
			var p := route.to_global(c.sample_baked(d))
			var tg := (route.to_global(c.sample_baked(at.call(d + 2.0))) - p).normalized()
			var r := tg.cross(Vector3.UP).normalized()
			var up := p + Vector3.UP * 1.5
			var hr := space.intersect_ray(PhysicsRayQueryParameters3D.create(up, up + r * side_off + Vector3.UP * height, 1))
			var hl := space.intersect_ray(PhysicsRayQueryParameters3D.create(up, up - r * side_off + Vector3.UP * height, 1))
			votes += int(hr.is_empty()) - int(hl.is_empty())
		side = 1.0 if votes >= 0 else -1.0
	for i in n + 1:
		var d: float = at.call(best_from + span * float(i) / n)
		var p := route.to_global(c.sample_baked(d))
		var tg := (route.to_global(c.sample_baked(at.call(d + 2.0))) - p)
		tg = tg.normalized() if tg.length() > 0.01 else _fwd
		var r := tg.cross(Vector3.UP).normalized()
		var base := p + Vector3.UP * 1.5
		var want := p + Vector3.UP * height + r * side * side_off
		var f := 1.0
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(base, want + (want - base).normalized() * 2.5, 1))
		if not hit.is_empty():
			f = clampf((base.distance_to(hit.position) - 2.5) / maxf(base.distance_to(want), 0.1), 0.15, 1.0)
		var look := route.to_global(c.sample_baked(at.call(d + (55.0 if aerial else 30.0))))
		raw.append([base, want, look, f])
	# Pull in early for anything in the way, then smooth.
	var fs: Array[float] = []
	for i in raw.size():
		var m: float = raw[i][3]
		for j in range(maxi(i - 5, 0), mini(i + 6, raw.size())):
			m = minf(m, float(raw[j][3]))
		fs.append(m)
	for _pass in 4:
		var sm: Array[float] = []
		for i in fs.size():
			var a := fs[maxi(i - 1, 0)]
			var b := fs[mini(i + 1, fs.size() - 1)]
			sm.append(minf(fs[i], (a + fs[i] * 2.0 + b) * 0.25))
		fs = sm
	for i in raw.size():
		var base: Vector3 = raw[i][0]
		var want: Vector3 = raw[i][1]
		_fly.append([base + (want - base) * fs[i], (raw[i][2] as Vector3) + Vector3.UP * (0.0 if aerial else 1.0)])
	# The look-at points jump a little on bends: smooth them too.
	for _pass in 3:
		var sm: Array = []
		for i in _fly.size():
			var a: Vector3 = _fly[maxi(i - 2, 0)][1]
			var b: Vector3 = _fly[mini(i + 2, _fly.size() - 1)][1]
			sm.append((a + (_fly[i][1] as Vector3) * 2.0 + b) * 0.25)
		for i in _fly.size():
			_fly[i][1] = sm[i]


func _process(delta: float) -> void:
	if _done or _cam == null:
		return
	_t += delta
	_layout_overlay()
	match _phase:
		"fly":
			_apply_fly(_t / FLY_TIME)
			_logo.modulate.a = clampf((_t - LOGO_IN_AT) / LOGO_IN, 0.0, 1.0) if _logo.texture else 0.0
			_sub.modulate.a = _logo.modulate.a
			if _t >= FLY_TIME - DIP:
				_black.modulate.a = clampf((_t - (FLY_TIME - DIP)) / DIP, 0.0, 1.0)
			if _t >= FLY_TIME:
				_cut_to_logo()
		"logo":
			# Back from black on the real sign; the flat logo melts into it.
			_black.modulate.a = clampf(1.0 - _t / DIP, 0.0, 1.0)
			_logo.modulate.a = clampf(1.0 - (_t - DIP * 0.6) / 0.45, 0.0, 1.0) if _logo.texture else 0.0
			_sub.modulate.a = clampf(1.0 - (_t - DIP) / 0.4, 0.0, 1.0)
			if _t >= DIP + HOLD:
				_phase = "pull"
				_t = 0.0
				_from = _cam.global_transform
		"pull":
			_apply_pull(_t / PULL_TIME)
			if _t >= PULL_TIME:
				_t = 0.0
				_phase = "settle" if not _multi else "fade_out"
				_from = _cam.global_transform
		"settle":
			# Into the chase camera behind you.
			var k := _ease(clampf(_t / SETTLE, 0.0, 1.0))
			if is_instance_valid(_chase):
				var to := _chase.global_transform
				_cam.global_transform = Transform3D(_from.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), k), _from.origin.lerp(to.origin, k))
				_cam.fov = lerpf(66.0, _chase.fov, k)
			if _t >= SETTLE:
				_end()
		"fade_out":
			_black.modulate.a = clampf(_t / 0.45, 0.0, 1.0)
			if _t >= 0.55:
				_phase = "fade_in"
				_t = 0.0
				reveal.emit()
				_restore_layers()
				_cam.current = false
		"fade_in":
			_black.modulate.a = clampf(1.0 - _t / 0.45, 0.0, 1.0)
			if _t >= 0.45:
				_end()


func _apply_fly(k: float) -> void:
	if _fly.is_empty():
		return
	var f := clampf(k, 0.0, 1.0) * (_fly.size() - 1)
	var i := mini(int(f), _fly.size() - 2)
	var u := f - i
	var p: Vector3 = (_fly[i][0] as Vector3).lerp(_fly[i + 1][0], u)
	var look: Vector3 = (_fly[i][1] as Vector3).lerp(_fly[i + 1][1], u)
	_cam.global_position = p
	if p.distance_to(look) > 0.1:
		_cam.look_at(look, Vector3.UP)


## Square on to the sign, at the distance where it fills LOGO_FRAC of the
## screen's width (where the flat logo was).
func _cut_to_logo() -> void:
	_phase = "logo"
	_t = 0.0
	_black.modulate.a = 1.0
	var screen := _cam.get_viewport().get_visible_rect().size
	var aspect := screen.x / maxf(screen.y, 1.0)
	var half_h := tan(deg_to_rad(_cam.fov) * 0.5)
	var dist := _sign_width / (2.0 * LOGO_FRAC * half_h * aspect)
	_cam.global_position = _sign_center - _fwd * dist
	_cam.look_at(_sign_center, Vector3.UP)


## Back from the sign, up over the grid, looking down the line of cars.
func _apply_pull(k: float) -> void:
	var e := _ease(clampf(k, 0.0, 1.0))
	var p0 := _from.origin
	var p3 := _grid_back - _fwd * 9.0 + Vector3.UP * 7.5
	var p1 := p0 - _fwd * 6.0 + Vector3.UP * 3.0
	var p2 := p3 + _fwd * 6.0 + Vector3.UP * 4.0
	var u := 1.0 - e
	var pos := p0 * u * u * u + p1 * 3.0 * u * u * e + p2 * 3.0 * u * e * e + p3 * e * e * e
	var focus := _sign_center.lerp(_grid_center + Vector3.UP * 0.5, clampf(e * 1.4, 0.0, 1.0))
	_cam.global_position = pos
	if pos.distance_to(focus) > 0.1:
		_cam.look_at(focus, Vector3.UP)


static func _ease(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)


func skip() -> void:
	if _done:
		return
	if _multi:
		if _phase != "fade_out" and _phase != "fade_in":
			_phase = "fade_out"
			_t = 0.25
	else:
		_end()


func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	var pressed := false
	if event is InputEventJoypadButton and event.pressed:
		pressed = event.button_index in [JOY_BUTTON_A, JOY_BUTTON_START]
	elif event is InputEventKey and event.pressed and not event.echo:
		pressed = event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE]
	if pressed:
		get_viewport().set_input_as_handled()
		skip()


func _restore_layers() -> void:
	for l in _hidden_layers:
		if is_instance_valid(l):
			l.visible = true
	_hidden_layers.clear()


func _end() -> void:
	_done = true
	_restore_layers()
	if is_instance_valid(_chase) and not _multi:
		_chase.make_current()
	if is_instance_valid(_cam):
		_cam.queue_free()
	if is_instance_valid(_overlay):
		_overlay.queue_free()
	finished.emit()
	queue_free()
