class_name MallShow
extends Node3D
## What's going on down in the mall (Connecticut Tour, Meriden Square; Rauel
## Oct 14: "when they crash down into the mall, the cars will see RC car
## racing happening in the mall on one side and Soc-Car on the other").
## Scenery only, seen through the glass from the mall's upper level:
##   "race"   a little oval track with RC cars lapping it, a start banner
##   "soccar" a Soc-Car pitch with cars knocking a ball about, goals
## Built when it's ready, at its own position: `size` is the floor it has
## (x by z, metres), the floor's top at y = 0.

@export_enum("race", "soccar") var kind := "race"
@export var size := Vector2(48, 58)

var _cars: Array[Node3D] = []
var _speeds: Array[float] = []
var _offs: Array[float] = []
var _curve: Curve3D
var _len := 1.0
var _ball: Node3D
var _ball_v := Vector3.ZERO
var _t := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 14
	_floor(Color(0.42, 0.4, 0.38) if kind == "race" else Color(0.18, 0.4, 0.16))
	if kind == "race":
		_race()
	else:
		_soccar()
	for k in 3:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.95, 0.85)
		l.light_energy = 2.2
		l.omni_range = size.y * 0.6
		l.position = Vector3(0, 9, (k - 1) * size.y * 0.32)
		add_child(l)


func _mat(c: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.75
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m


func _box(s: Vector3, c: Color, at: Vector3, glow := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = s
	mi.mesh = bm
	mi.material_override = _mat(c, glow)
	mi.position = at
	add_child(mi)
	return mi


func _floor(c: Color) -> void:
	_box(Vector3(size.x, 0.4, size.y), c, Vector3(0, -0.2, 0))


func _car(i: int) -> Node3D:
	var cars: Array = Garage.CARS
	var c: Dictionary = cars[i % cars.size()]
	var holder := Node3D.new()
	add_child(holder)
	var scene := load(str(c.model)) as PackedScene
	if scene == null:
		_box(Vector3(0.9, 0.5, 1.9), c.paint, Vector3(0, 0.3, 0)).reparent(holder, false)
		return holder
	var inst := scene.instantiate() as Node3D
	holder.add_child(inst)
	var box := RCRig.bounds(inst)
	var k := 1.9 / maxf(maxf(box.size.x, box.size.z), 0.001)
	inst.scale = Vector3.ONE * k
	var center := box.get_center() * k
	inst.position = Vector3(-center.x, -box.position.y * k, -center.z)
	return holder


# ------------------------------------------------------------ the race
func _race() -> void:
	var rx := size.x * 0.36
	var rz := size.y * 0.38
	_curve = Curve3D.new()
	var n := 48
	for i in n + 1:
		var a := TAU * float(i) / n
		_curve.add_point(Vector3(cos(a) * rx, 0.05, sin(a) * rz))
	_len = _curve.get_baked_length()
	# The road: segments round the oval, curbs inside and out.
	var road := _mat(Color(0.16, 0.16, 0.17))
	var red := _mat(Color(0.85, 0.12, 0.1))
	var white := _mat(Color(0.92, 0.92, 0.9))
	var steps := 64
	for i in steps:
		var a0 := _curve.sample_baked(_len * i / steps)
		var a1 := _curve.sample_baked(_len * (i + 1) / steps)
		var mid := (a0 + a1) * 0.5
		var seg := a0.distance_to(a1)
		var b := Basis.looking_at((a1 - a0).normalized(), Vector3.UP)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(6.0, 0.08, seg + 0.3)
		mi.mesh = bm
		mi.material_override = road
		mi.transform = Transform3D(b, mid + Vector3.UP * 0.02)
		add_child(mi)
		for s: float in [-1.0, 1.0]:
			var cm := MeshInstance3D.new()
			var cb := BoxMesh.new()
			cb.size = Vector3(0.5, 0.18, seg + 0.3)
			cm.mesh = cb
			cm.material_override = red if i % 2 == 0 else white
			cm.transform = Transform3D(b, mid + b.x * s * 3.2 + Vector3.UP * 0.08)
			add_child(cm)
	# Start line, banner over it, a grandstand of boxes.
	var start := _curve.sample_baked(0.0)
	_box(Vector3(6.0, 0.1, 0.8), Color(0.95, 0.95, 0.95), start + Vector3(0, 0.05, 0))
	for s: float in [-1.0, 1.0]:
		_box(Vector3(0.3, 6.0, 0.3), Color(0.3, 0.3, 0.32), start + Vector3(s * 3.6, 3.0, 0))
	_box(Vector3(7.6, 1.2, 0.2), Color(0.95, 0.45, 0.07), start + Vector3(0, 6.2, 0), 0.6)
	var l := Label3D.new()
	l.text = "MERRY DEN MALL RC GRAND PRIX"
	l.font_size = 96
	l.pixel_size = 0.009
	l.position = start + Vector3(0, 6.2, 0.15)
	l.rotation.y = PI * 0.5
	add_child(SignArt.swap_free(l))   # (Nov 26: the painted banner)
	for k in 3:
		_box(Vector3(2.0, 1.0 + k, size.y * 0.5), Color(0.25, 0.3, 0.45), Vector3(-size.x * 0.5 + 1.5 + k * 2.0, (1.0 + k) * 0.5, 0))
	for i in 6:
		var c := _car(i)
		_cars.append(c)
		_speeds.append(_rng.randf_range(15.0, 19.0))
		_offs.append(_len * i / 6.0 + _rng.randf_range(0, 3))


# ------------------------------------------------------------ the pitch
func _soccar() -> void:
	var w := size.x * 0.8
	var h := size.y * 0.8
	var line := Color(0.92, 0.95, 0.9)
	for s: float in [-1.0, 1.0]:
		_box(Vector3(w, 0.05, 0.3), line, Vector3(0, 0.03, s * h * 0.5))
		_box(Vector3(0.3, 0.05, h), line, Vector3(s * w * 0.5, 0.03, 0))
		# Goals at the ends.
		_box(Vector3(8.0, 0.3, 0.3), Color(1, 1, 1), Vector3(0, 4.0, s * (h * 0.5 + 1.5)), 0.3)
		for x: float in [-4.0, 4.0]:
			_box(Vector3(0.3, 4.0, 0.3), Color(1, 1, 1), Vector3(x, 2.0, s * (h * 0.5 + 1.5)), 0.3)
		_box(Vector3(8.0, 4.0, 0.1), Color(0.9, 0.9, 0.95, 1), Vector3(0, 2.0, s * (h * 0.5 + 3.0)))
		_box(Vector3(w, 1.6, 0.6), Color(0.85, 0.3, 0.1) if s < 0 else Color(0.15, 0.35, 0.9), Vector3(0, 0.8, s * (size.y * 0.5 - 0.5)), 0.4)
	_box(Vector3(w, 0.05, 0.3), line, Vector3(0, 0.03, 0))
	var circle := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 4.6
	tm.outer_radius = 4.9
	circle.mesh = tm
	circle.material_override = _mat(line)
	circle.scale = Vector3(1, 0.05, 1)
	circle.position.y = 0.03
	add_child(circle)
	var l := Label3D.new()
	l.text = "WHEELBALL  ·  MALL LEAGUE"
	l.font_size = 120
	l.pixel_size = 0.01
	# (On the side towards the concourse: the west, facing it.)
	l.position = Vector3(-size.x * 0.5 + 0.6, 4.0, 0)
	l.rotation.y = -PI * 0.5
	add_child(SignArt.swap_free(l))   # (Nov 26: the painted banner)
	_ball = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.1
	sm.height = 2.2
	(_ball as MeshInstance3D).mesh = sm
	(_ball as MeshInstance3D).material_override = _mat(Color(0.95, 0.95, 0.95), 0.2)
	_ball.position = Vector3(0, 1.1, 0)
	add_child(_ball)
	_ball_v = Vector3(6, 0, 9)
	for i in 4:
		var c := _car(i + 3)
		c.position = Vector3(_rng.randf_range(-w * 0.4, w * 0.4), 0, _rng.randf_range(-h * 0.4, h * 0.4))
		_cars.append(c)
		_speeds.append(_rng.randf_range(10.0, 14.0))
		_offs.append(_rng.randf_range(-3.0, 3.0))


func _process(delta: float) -> void:
	_t += delta
	if kind == "race":
		for i in _cars.size():
			_offs[i] = fmod(_offs[i] + _speeds[i] * delta, _len)
			var p := _curve.sample_baked(_offs[i])
			var q := _curve.sample_baked(fmod(_offs[i] + 1.0, _len))
			_cars[i].position = p
			if q.distance_to(p) > 0.01:
				_cars[i].basis = Basis.looking_at((q - p).normalized(), Vector3.UP)
		return
	# The ball rolls and bounces off the boards; the cars chase it, and one
	# that gets to it knocks it on.
	var w := size.x * 0.4 - 1.2
	var h := size.y * 0.4 - 1.2
	_ball.position += _ball_v * delta
	_ball_v *= 1.0 - 0.15 * delta
	if absf(_ball.position.x) > w:
		_ball_v.x = -_ball_v.x
		_ball.position.x = clampf(_ball.position.x, -w, w)
	if absf(_ball.position.z) > h:
		_ball_v.z = -_ball_v.z
		_ball.position.z = clampf(_ball.position.z, -h, h)
	_ball.rotate(Vector3(_ball_v.z, 0, -_ball_v.x).normalized() if _ball_v.length() > 0.1 else Vector3.RIGHT, _ball_v.length() * delta / 1.1)
	for i in _cars.size():
		var c := _cars[i]
		var aim := _ball.position + Vector3(_offs[i], 0, -_offs[i]) * (0.3 if i % 2 == 0 else -0.3)
		aim.y = 0.0
		var to := aim - c.position
		to.y = 0.0
		if to.length() > 0.5:
			var fwd := -c.basis.z
			var want := to.normalized()
			var nf := fwd.slerp(want, clampf(3.0 * delta, 0.0, 1.0)).normalized()
			c.basis = Basis.looking_at(nf, Vector3.UP)
			c.position += nf * _speeds[i] * delta
		var d := Vector2(_ball.position.x - c.position.x, _ball.position.z - c.position.z)
		if d.length() < 2.2:
			var push := d.normalized() * _rng.randf_range(10.0, 16.0)
			_ball_v = Vector3(push.x, 0, push.y)
