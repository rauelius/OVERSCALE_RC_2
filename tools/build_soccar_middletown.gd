extends "res://tools/build_soccar_trinity.gd"
## WheelBall arena 04: Middletown Industrial (Oct 23; Rauel's thumbnail,
## assets/ui/soccar/thumbs/middletown_industrial.jpg). A shop-floor
## tournament: Trinity's field set on a giant steel workbench in a factory
## hall, everything toy-scale giant round it: red parts bins full of nuts,
## bolts, a wrench, a yellow tape measure, a bench vice, a drill press, a
## crane hook on its chain overhead; the hall's columns, roof trusses,
## hanging lamps and tall windows. A dark steel field with yellow lines.
## Scenery only (the field's shell is the arena).
## Run: godot --headless --path . --script res://tools/build_soccar_middletown.gd


func _configure() -> void:
	OUT = "res://scenes/soccar/middletown_industrial.tscn"
	TRACK_ID = "soccar_middletown_industrial"
	TRACK_NAME = "Middletown Industrial"
	ARENA = true
	USE_TERRAIN = false
	SUN = {"color": Color(1.0, 0.95, 0.88), "energy": 1.0, "rot": Vector3(-62, 150, 0)}
	SKY = {"top": Color(0.45, 0.55, 0.68), "horizon": Color(0.75, 0.78, 0.8), "ground": Color(0.25, 0.25, 0.26)}
	LOOK = {"sky": "kloppenheim_07_puresky", "warmth": 0.05, "haze": 0.0006, "min_sun": 55.0}
	FIELD = {"mat_a": Color(0.2, 0.21, 0.23), "mat_b": Color(0.24, 0.25, 0.27), "line": Color(1.0, 0.8, 0.15)}
	BOARDS = Color(0.95, 0.75, 0.15)
	GLASS = {"tint": Color(0.85, 0.9, 1.0)}


## The workbench: a steel top round the field, its edge and legs, the
## factory floor far below.
func _platform(g0: Node) -> void:
	var g := _group("Workbench", g0)
	var plate := _tex_mat(Color(0.5, 0.52, 0.55), "asphalt", 0.05, 0.45, 0.6)
	var edge := _mat(Color(0.95, 0.75, 0.15), 0.5, 0.2)
	var bw := 300.0
	var bd := 210.0
	_part(_box(Vector3(bw, 6.0, bd)), plate, Transform3D(Basis.IDENTITY, Vector3(0, -3.05, 0)))
	_part(_box(Vector3(bw + 1.0, 2.0, bd + 1.0)), edge, Transform3D(Basis.IDENTITY, Vector3(0, -5.0, 0)))
	var leg := _mat(Color(0.25, 0.3, 0.35), 0.5, 0.6)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_part(_box(Vector3(10.0, 180.0, 10.0)), leg, Transform3D(Basis.IDENTITY, Vector3(sx * (bw * 0.5 - 10.0), -96.0, sz * (bd * 0.5 - 10.0))))
	_part(_box(Vector3(bw - 20.0, 6.0, 8.0)), leg, Transform3D(Basis.IDENTITY, Vector3(0, -150.0, 0)))
	# The factory floor, painted lanes.
	_part(_box(Vector3(1400, 2.0, 1400)), _tex_mat(Color(0.42, 0.42, 0.4), "asphalt", 0.02, 0.8), Transform3D(Basis.IDENTITY, Vector3(0, -187.0, 0)))
	for z: float in [-160.0, 160.0]:
		_part(_box(Vector3(1200, 0.2, 6.0)), _mat(Color(1.0, 0.8, 0.15), 0.6), Transform3D(Basis.IDENTITY, Vector3(0, -185.9, z)))


## The hall: columns, roof trusses with skylights between, hanging lamps,
## tall windows, the crane hook over the field.
func _stadium(g0: Node) -> void:
	var g := _group("Hall", g0)
	var steel := _mat(Color(0.3, 0.33, 0.36), 0.5, 0.6)
	var yellow := _mat(Color(0.95, 0.75, 0.15), 0.5, 0.2)
	var floor_y := -186.0
	var roof_y := 260.0
	# Columns in two rows, I-beam style.
	for sz: float in [-1.0, 1.0]:
		for k in 7:
			var x := -540.0 + k * 180.0
			var p := Vector3(x, floor_y, sz * 380.0)
			_part(_box(Vector3(14.0, roof_y - floor_y, 4.0)), steel, Transform3D(Basis.IDENTITY, p + Vector3(0, (roof_y - floor_y) * 0.5, 0)))
			_part(_box(Vector3(4.0, roof_y - floor_y, 14.0)), steel, Transform3D(Basis.IDENTITY, p + Vector3(0, (roof_y - floor_y) * 0.5, 0)))
			_part(_box(Vector3(16.0, 24.0, 16.0)), yellow, Transform3D(Basis.IDENTITY, p + Vector3(0, 12.0, 0)))
	# The walls: grey panels with a band of tall windows.
	var wall := _mat(Color(0.55, 0.57, 0.6), 0.8)
	var glass := _mat(Color(0.75, 0.88, 1.0), 0.2, 0.0, 1.1)
	for sz: float in [-1.0, 1.0]:
		_part(_box(Vector3(1200, roof_y - floor_y, 4.0)), wall, Transform3D(Basis.IDENTITY, Vector3(0, (roof_y + floor_y) * 0.5, sz * 400.0)))
		for k in 12:
			_part(_box(Vector3(60.0, 120.0, 1.0)), glass, Transform3D(Basis.IDENTITY, Vector3(-550.0 + k * 100.0, 120.0, sz * 397.5)))
	for sx: float in [-1.0, 1.0]:
		_part(_box(Vector3(4.0, roof_y - floor_y, 800)), wall, Transform3D(Basis.IDENTITY, Vector3(sx * 600.0, (roof_y + floor_y) * 0.5, 0)))
		for k in 6:
			_part(_box(Vector3(1.0, 120.0, 90.0)), glass, Transform3D(Basis.IDENTITY, Vector3(sx * 597.5, 120.0, -300.0 + k * 120.0)))
	# Roof trusses (open between: the light comes in) and hanging lamps.
	for k in 7:
		var x := -540.0 + k * 180.0
		_beam(Vector3(x, roof_y, -380.0), Vector3(x, roof_y, 380.0), 3.0, steel)
		_beam(Vector3(x, roof_y - 40.0, -380.0), Vector3(x, roof_y - 40.0, 380.0), 2.0, steel)
		for j in 8:
			var z0 := -380.0 + j * 95.0
			_beam(Vector3(x, roof_y, z0), Vector3(x, roof_y - 40.0, z0 + 95.0), 1.2, steel, 4)
	var shade := _mat(Color(0.2, 0.35, 0.3), 0.5, 0.4)
	var bulb := _mat(Color(1.0, 0.95, 0.85), 0.3, 0.0, 4.0)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p := Vector3(sx * 120.0, 150.0, sz * 110.0)
			_beam(p, p + Vector3(0, roof_y - 40.0 - 150.0, 0), 0.4, steel, 4)
			_part(_cyl(4.0, 9.0, 16.0, 16), shade, Transform3D(Basis.IDENTITY, p))
			_part(_sphere(5.0, 10), bulb, Transform3D(Basis.IDENTITY, p - Vector3(0, 5.0, 0)))
	# The crane: a girder across the hall, its trolley, the chain, the hook.
	var cz := 30.0
	_part(_box(Vector3(1180, 18.0, 12.0)), yellow, Transform3D(Basis.IDENTITY, Vector3(0, roof_y - 70.0, cz)))
	_part(_box(Vector3(30.0, 16.0, 30.0)), _mat(Color(0.25, 0.25, 0.28), 0.5, 0.5), Transform3D(Basis.IDENTITY, Vector3(-30.0, roof_y - 86.0, cz)))
	var chain := _mat(Color(0.35, 0.35, 0.37), 0.35, 0.9)
	var top_y := roof_y - 94.0
	var hook_y := 70.0
	var links := int((top_y - hook_y) / 5.0)
	for i in links:
		var ring := _torus(1.2, 2.2)
		_part(ring, chain, Transform3D(Basis(Vector3.UP, (i % 2) * PI * 0.5) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(-30.0, top_y - i * 5.0, cz)))
	_part(_box(Vector3(10.0, 12.0, 6.0)), _mat(Color(0.25, 0.25, 0.28), 0.5, 0.5), Transform3D(Basis.IDENTITY, Vector3(-30.0, hook_y, cz)))
	var hook := _torus(5.0, 8.0)
	_part(hook, yellow, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-30.0, hook_y - 12.0, cz)))


## On the bench round the field: parts bins with nuts, bolts, a wrench, the
## tape measure, a vice, the drill press.
func _props(g0: Node) -> void:
	var _g := g0
	var hz := F.W * 0.5
	var red := _mat(Color(0.8, 0.12, 0.1), 0.5)
	var zinc := _mat(Color(0.72, 0.74, 0.78), 0.3, 0.9)
	var brass := _mat(Color(0.85, 0.68, 0.3), 0.3, 0.9)
	# Parts bins along the south edge, nuts and washers in them.
	for i in 5:
		var p := Vector3(-80.0 + i * 40.0, 0, hz + 44.0)
		_part(_box(Vector3(32.0, 12.0, 24.0)), red, Transform3D(Basis.IDENTITY, p + Vector3(0, 6.0, 0)))
		_part(_box(Vector3(28.0, 1.0, 20.0)), _mat(Color(0.25, 0.08, 0.06), 0.7), Transform3D(Basis.IDENTITY, p + Vector3(0, 11.6, 0)))
		for k in 6:
			var q := p + Vector3(rng.randf_range(-11.0, 11.0), 12.6, rng.randf_range(-7.0, 7.0))
			var m: Material = zinc if (i + k) % 3 != 0 else brass
			if k % 2 == 0:
				_part(_cyl(3.0, 2.0, 3.0, 6), m, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.4, 0.4)), q))
			else:
				var w := _torus(1.4, 3.2)
				_part(w, m, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), q))
	# Loose nuts and bolts on the bench.
	for k in 8:
		var a := TAU * k / 8.0 + 0.2
		var p := Vector3(cos(a) * 110.0, 0, sin(a) * 82.0)
		if absf(p.z) < hz + 12.0 and absf(p.x) < F.L * 0.5 + F.GOAL_D + 10.0:
			continue
		if k % 2 == 0:
			_part(_cyl(4.0, 3.0, 4.0, 6), zinc, Transform3D(Basis(Vector3.UP, a), p + Vector3(0, 1.5, 0)))
		else:
			# A bolt lying down: the hex head and the shank with its thread.
			var b := Basis(Vector3.UP, a) * Basis(Vector3.FORWARD, PI * 0.5)
			_part(_cyl(3.6, 2.4, 3.6, 6), zinc, Transform3D(b, p + Vector3(0, 3.6, 0)))
			_part(_cyl(2.0, 16.0, 2.0, 10), zinc, Transform3D(b, p + Vector3(0, 3.6, 0) + Basis(Vector3.UP, a) * Vector3(9.0, 0, 0)))
			for t in 8:
				var ring := _torus(1.8, 2.4)
				_part(ring, zinc, Transform3D(b, p + Vector3(0, 3.6, 0) + Basis(Vector3.UP, a) * Vector3(5.0 + t * 1.8, 0, 0)))
	# The wrench, lying across the north-west corner.
	var wr := Basis(Vector3.UP, 0.5)
	var wc := Vector3(-(F.L * 0.5 + 10.0), 1.2, -(hz + 40.0))
	_part(_box(Vector3(70.0, 2.4, 7.0)), zinc, Transform3D(wr, wc))
	var jaw := _torus(5.0, 9.0)
	_part(jaw, zinc, Transform3D(wr, wc + wr * Vector3(-38.0, 0, 0)))
	_part(_box(Vector3(14.0, 2.4, 14.0)), zinc, Transform3D(wr, wc + wr * Vector3(38.0, 0, 0)))
	_part(_box(Vector3(8.0, 2.6, 7.0)), _mat(Color(0.5, 0.52, 0.55), 0.6), Transform3D(wr, wc + wr * Vector3(43.0, 0, 0)))
	# The tape measure (yellow case, a black grip, the blade run out).
	var tm := Vector3(F.L * 0.5 + 34.0, 0, hz + 30.0)
	var tb := Basis(Vector3.UP, -0.4)
	_part(_box(Vector3(22.0, 22.0, 9.0)), _mat(Color(1.0, 0.82, 0.1), 0.4), Transform3D(tb, tm + Vector3(0, 11.0, 0)))
	_part(_box(Vector3(12.0, 10.0, 9.4)), _mat(Color(0.1, 0.1, 0.1), 0.6), Transform3D(tb, tm + Vector3(0, 9.0, 0)))
	_part(_box(Vector3(60.0, 0.3, 3.0)), _mat(Color(1.0, 0.85, 0.3), 0.4, 0.4), Transform3D(tb, tm + tb * Vector3(-41.0, 0.4, 0)))
	# A bench vice at the north-east corner.
	var vc := Vector3(F.L * 0.5 + 40.0, 0, -(hz + 30.0))
	var blue := _mat(Color(0.15, 0.3, 0.6), 0.5, 0.4)
	_part(_box(Vector3(26.0, 8.0, 18.0)), blue, Transform3D(Basis.IDENTITY, vc + Vector3(0, 4.0, 0)))
	for sx: float in [-1.0, 1.0]:
		_part(_box(Vector3(6.0, 14.0, 18.0)), blue, Transform3D(Basis.IDENTITY, vc + Vector3(sx * 7.0, 15.0, 0)))
	_part(_cyl(1.2, 40.0, 1.2, 8), zinc, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), vc + Vector3(0, 12.0, 0)))
	# The drill press behind the north side: column, head, chuck.
	var dp := Vector3(30.0, 0, -(hz + 70.0))
	var green := _mat(Color(0.2, 0.42, 0.32), 0.5, 0.3)
	_part(_box(Vector3(30.0, 4.0, 30.0)), green, Transform3D(Basis.IDENTITY, dp + Vector3(0, 2.0, 0)))
	_part(_cyl(4.0, 110.0, 4.0, 12), zinc, Transform3D(Basis.IDENTITY, dp + Vector3(0, 55.0, -6.0)))
	_part(_box(Vector3(22.0, 24.0, 34.0)), green, Transform3D(Basis.IDENTITY, dp + Vector3(0, 92.0, 4.0)))
	_part(_cyl(2.4, 16.0, 1.6, 10), zinc, Transform3D(Basis.IDENTITY, dp + Vector3(0, 72.0, 12.0)))
	_part(_box(Vector3(20.0, 3.0, 20.0)), green, Transform3D(Basis.IDENTITY, dp + Vector3(0, 40.0, 8.0)))
