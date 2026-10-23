extends "res://tools/build_soccar_trinity.gd"
## WheelBall arena 02: Butternut Hollow Park (Oct 23; Rauel's thumbnail,
## assets/ui/soccar/thumbs/butternut_hollow_park.jpg). Trinity's field on a
## lazy Sunday in the park: the field set on a picnic blanket in the grass,
## with everything round it toy-scale giant (the field stands for a 5 m
## tabletop, so a picnic table is 40 m long): the picnic table and its
## bench, a wicker basket, a cooler, a water bottle, a huge oak whose
## trunk stands by the blanket, and the park's trees all round. A grass
## field. Scenery only: none of it is solid (the field's shell is the
## arena). Run: godot --headless --path . --script res://tools/build_soccar_butternut.gd


func _configure() -> void:
	OUT = "res://scenes/soccar/butternut_hollow_park.tscn"
	TRACK_ID = "soccar_butternut_hollow_park"
	TRACK_NAME = "Butternut Hollow Park"
	ARENA = true
	USE_TERRAIN = false
	SUN = {"color": Color(1.0, 0.95, 0.85), "energy": 1.25, "rot": Vector3(-55, 120, 0)}
	SKY = {"top": Color(0.32, 0.55, 0.88), "horizon": Color(0.82, 0.88, 0.9), "ground": Color(0.25, 0.32, 0.18)}
	LOOK = {"sky": "table_mountain_2_puresky", "warmth": 0.25, "haze": 0.0005, "min_sun": 50.0}
	FIELD = {"mat_a": Color(0.2, 0.46, 0.16), "mat_b": Color(0.24, 0.52, 0.19), "line": Color(0.95, 0.96, 0.92)}
	BOARDS = Color(0.95, 0.93, 0.88)


## The ground: grass, and a red-and-white checked blanket under the field.
func _platform(g0: Node) -> void:
	var g := _group("Picnic", g0)
	var grass := _tex_mat(Color(0.3, 0.5, 0.2), "sand", 0.04, 0.95)
	_part(_box(Vector3(1600, 1.0, 1600)), grass, Transform3D(Basis.IDENTITY, Vector3(0, -0.9, 0)))
	var red := _mat(Color(0.82, 0.16, 0.14), 0.95)
	var white := _mat(Color(0.95, 0.93, 0.88), 0.95)
	var sq := 12.0
	var nx := 15
	var nz := 12
	for i in nx:
		for k in nz:
			var p := Vector3((i - (nx - 1) * 0.5) * sq, -0.36, (k - (nz - 1) * 0.5) * sq)
			_part(_box(Vector3(sq, 0.12, sq)), red if (i + k) % 2 == 0 else white, Transform3D(Basis.IDENTITY, p))
	# A fold along one edge of the blanket.
	_part(_box(Vector3(nx * sq, 1.2, 4.0)), red, Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0, 0.0, nz * sq * 0.5 + 1.0)))


## The park: the picnic table and its bench, the big oak, trees all round.
func _stadium(g0: Node) -> void:
	var g := _group("Park", g0)
	var wood := _tex_mat(Color(0.62, 0.42, 0.26), "planks", 0.03, 0.85)
	var dark_wood := _tex_mat(Color(0.42, 0.28, 0.17), "planks", 0.03, 0.9)
	# The picnic table behind the north side (top 15 m up, 70 m long).
	var tz := -(F.W * 0.5 + 70.0)
	_part(_box(Vector3(150, 3.0, 36)), wood, Transform3D(Basis.IDENTITY, Vector3(0, 28.0, tz - 20.0)))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_part(_box(Vector3(5.0, 30.0, 5.0)), dark_wood, Transform3D(Basis(Vector3.RIGHT, sz * 0.28), Vector3(sx * 62.0, 13.0, tz - 20.0 + sz * 12.0)))
	# Its bench, on our side of it.
	_part(_box(Vector3(150, 2.4, 14)), wood, Transform3D(Basis.IDENTITY, Vector3(0, 16.0, tz + 14.0)))
	for sx: float in [-1.0, 1.0]:
		_part(_box(Vector3(4.0, 16.0, 4.0)), dark_wood, Transform3D(Basis.IDENTITY, Vector3(sx * 62.0, 8.0, tz + 14.0)))
	# On the table: the water bottle (green, a silver cap) and a paper plate.
	_part(_cyl(5.0, 28.0, 5.0, 16), _mat(Color(0.25, 0.6, 0.35), 0.35, 0.3), Transform3D(Basis.IDENTITY, Vector3(-40, 29.5 + 14.0, tz - 14.0)))
	_part(_cyl(3.6, 4.0, 3.6, 16), _mat(Color(0.8, 0.82, 0.85), 0.3, 0.8), Transform3D(Basis.IDENTITY, Vector3(-40, 29.5 + 30.0, tz - 14.0)))
	_part(_cyl(12.0, 0.6, 12.0, 24), _mat(Color(0.97, 0.96, 0.93), 0.8), Transform3D(Basis.IDENTITY, Vector3(20, 29.8, tz - 18.0)))
	# The oak by the blanket's east corner: a trunk you could park a bus in,
	# roots, a crown high over everything.
	var bark := _tex_mat(Color(0.42, 0.3, 0.2), "stone", 0.04, 0.95)
	var oak := Vector3(F.L * 0.5 + 75.0, 0, -50.0)
	_part(_cyl(16.0, 140.0, 11.0, 14), bark, Transform3D(Basis.IDENTITY, oak + Vector3(0, 70.0, 0)))
	for k in 5:
		var a := TAU * k / 5.0 + 0.3
		_part(_cyl(5.0, 34.0, 1.0, 8), bark, Transform3D(Basis(Vector3(cos(a + PI * 0.5), 0, sin(a + PI * 0.5)), 1.2), oak + Vector3(cos(a), 0, sin(a)) * 18.0 + Vector3(0, 4.0, 0)))
	var leaves := [_mat(Color(0.32, 0.6, 0.22), 0.9), _mat(Color(0.4, 0.68, 0.26), 0.9), _mat(Color(0.28, 0.54, 0.2), 0.9)]
	for k in 9:
		var a := TAU * k / 9.0
		var r := 40.0 + (k % 3) * 14.0
		_part(_sphere(52.0 - (k % 3) * 8.0, 10), leaves[k % 3], Transform3D(Basis.IDENTITY, oak + Vector3(cos(a) * r - 30.0, 150.0 + (k % 2) * 26.0, sin(a) * r + 20.0)))
	_part(_sphere(64.0, 12), leaves[1], Transform3D(Basis.IDENTITY, oak + Vector3(-30.0, 180.0, 20.0)))
	# The park: big round trees in a ring well back, bushes nearer in.
	var trees: Array = []
	var tints: Array = []
	for k in 22:
		var a := TAU * k / 22.0 + rng.randf_range(-0.08, 0.08)
		var d := rng.randf_range(250.0, 420.0)
		var s := rng.randf_range(34.0, 50.0)
		trees.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * s), Vector3(cos(a) * d, -0.4, sin(a) * d)))
		var v := rng.randf_range(0.85, 1.05)
		tints.append(Color(v, v, v * 0.95))
	_kit_scatter("ParkTrees", KIT_ROUND, trees, tints, g)
	var bushes: Array = []
	for k in 26:
		var a := TAU * k / 26.0 + rng.randf_range(-0.1, 0.1)
		var d := rng.randf_range(160.0, 280.0)
		if absf(Vector3(cos(a) * d, 0, sin(a) * d).z - tz) < 40.0:
			continue
		bushes.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * rng.randf_range(12.0, 20.0)), Vector3(cos(a) * d, -0.4, sin(a) * d)))
	_kit_scatter("ParkBushes", KIT_BUSHES, bushes, [], g)


## On the blanket round the field: the wicker basket, the cooler, napkins,
## a fallen apple.
func _props(g0: Node) -> void:
	var _g := g0
	var hz := F.W * 0.5
	var wicker := _tex_mat(Color(0.72, 0.52, 0.3), "planks", 0.08, 0.9)
	var b := Vector3(-(F.L * 0.5 + 36.0), 0, hz + 30.0)
	_part(_box(Vector3(36, 22, 24)), wicker, Transform3D(Basis(Vector3.UP, 0.25), b + Vector3(0, 11.0, 0)))
	_part(_box(Vector3(37, 2.0, 25)), _tex_mat(Color(0.6, 0.42, 0.24), "planks", 0.08, 0.9), Transform3D(Basis(Vector3.UP, 0.25), b + Vector3(0, 23.0, 0)))
	_beam(b + Basis(Vector3.UP, 0.25) * Vector3(-12, 24, 0), b + Vector3(0, 36, 0), 1.0, wicker)
	_beam(b + Vector3(0, 36, 0), b + Basis(Vector3.UP, 0.25) * Vector3(12, 24, 0), 1.0, wicker)
	_part(_box(Vector3(30, 0.6, 18)), _mat(Color(0.82, 0.16, 0.14), 0.9), Transform3D(Basis(Vector3.UP, 0.25), b + Vector3(-1.0, 23.4, 1.0)))
	# The cooler (blue, a white lid) across the field.
	var c := Vector3(F.L * 0.5 + 30.0, 0, hz + 34.0)
	_part(_box(Vector3(30, 18, 20)), _mat(Color(0.15, 0.4, 0.8), 0.4), Transform3D(Basis(Vector3.UP, -0.2), c + Vector3(0, 9.0, 0)))
	_part(_box(Vector3(31, 3.0, 21)), _mat(Color(0.95, 0.95, 0.95), 0.4), Transform3D(Basis(Vector3.UP, -0.2), c + Vector3(0, 19.5, 0)))
	_part(_box(Vector3(14, 1.2, 2.0)), _mat(Color(0.95, 0.95, 0.95), 0.4), Transform3D(Basis(Vector3.UP, -0.2), c + Vector3(0, 21.6, 0)))
	# Napkins and an apple.
	_part(_box(Vector3(14, 0.5, 14)), _mat(Color(0.97, 0.95, 0.9), 0.9), Transform3D(Basis(Vector3.UP, 0.6), Vector3(-30, -0.1, -(hz + 22.0))))
	_part(_sphere(5.0, 12), _mat(Color(0.8, 0.12, 0.1), 0.4), Transform3D(Basis.IDENTITY, Vector3(34, 4.6, -(hz + 24.0))))
	_part(_cyl(0.4, 2.4, 0.3, 5), _mat(Color(0.35, 0.22, 0.12), 0.8), Transform3D(Basis.IDENTITY, Vector3(34, 10.4, -(hz + 24.0))))
