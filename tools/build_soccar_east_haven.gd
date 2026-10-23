extends "res://tools/build_soccar_trinity.gd"
## WheelBall arena 12: East Haven Beaches (Oct 23; Rauel's thumbnail,
## assets/ui/soccar/thumbs/east_haven_beaches.jpg). Summer holiday: Trinity's
## field on the sand by the water, everything toy-scale giant round it: a
## wooden boardwalk with its rail, beach umbrellas and towels, palms, the
## sea with a sailboat, a red-and-white lighthouse on the rocky point,
## floodlight towers, gulls overhead. A sand field. Scenery only (the
## field's shell is the arena).
## Run: godot --headless --path . --script res://tools/build_soccar_east_haven.gd


func _configure() -> void:
	OUT = "res://scenes/soccar/east_haven_beaches.tscn"
	TRACK_ID = "soccar_east_haven_beaches"
	TRACK_NAME = "East Haven Beaches"
	ARENA = true
	USE_TERRAIN = false
	SUN = {"color": Color(1.0, 0.96, 0.88), "energy": 1.3, "rot": Vector3(-55, 150, 0)}
	SKY = {"top": Color(0.25, 0.5, 0.9), "horizon": Color(0.8, 0.88, 0.95), "ground": Color(0.6, 0.55, 0.42)}
	LOOK = {"sky": "table_mountain_2_puresky", "warmth": 0.2, "haze": 0.0004, "min_sun": 50.0}
	FIELD = {"mat_a": Color(0.72, 0.62, 0.44), "mat_b": Color(0.76, 0.66, 0.47), "line": Color(1.0, 1.0, 0.98)}
	BOARDS = Color(0.96, 0.96, 0.94)


## The beach and the sea (the water to the north).
func _platform(g0: Node) -> void:
	var g := _group("Beach", g0)
	_part(_box(Vector3(1800, 1.0, 700)), _tex_mat(Color(0.88, 0.78, 0.58), "sand", 0.03, 0.95), Transform3D(Basis.IDENTITY, Vector3(0, -0.6, 150.0)))
	var sea := _mat(Color(0.12, 0.45, 0.62), 0.08, 0.2)
	_part(_box(Vector3(3000, 1.0, 2000)), sea, Transform3D(Basis.IDENTITY, Vector3(0, -3.0, -1200.0)))
	_part(_box(Vector3(1800, 0.6, 30)), _mat(Color(0.9, 0.95, 0.98), 0.5), Transform3D(Basis.IDENTITY, Vector3(0, -2.0, -200.0)))
	_part(_box(Vector3(1800, 1.0, 60)), _tex_mat(Color(0.7, 0.62, 0.46), "sand", 0.03, 0.9), Transform3D(Basis.IDENTITY, Vector3(0, -1.2, -180.0)))


## The boardwalk, umbrellas, palms, the lighthouse, the sailboat, gulls,
## floodlights.
func _stadium(g0: Node) -> void:
	var g := _group("Shore", g0)
	var boards := _tex_mat(Color(0.62, 0.46, 0.3), "planks", 0.05, 0.85)
	var rail := _tex_mat(Color(0.55, 0.4, 0.26), "planks", 0.08, 0.85)
	# The boardwalk along the south, on posts, its rail and lamp posts.
	var bz := F.W * 0.5 + 90.0
	_part(_box(Vector3(900, 4.0, 40)), boards, Transform3D(Basis.IDENTITY, Vector3(0, 14.0, bz)))
	for k in 31:
		var x := -450.0 + k * 30.0
		for s: float in [-1.0, 1.0]:
			_part(_box(Vector3(3.0, 14.0, 3.0)), rail, Transform3D(Basis.IDENTITY, Vector3(x, 6.0, bz + s * 18.0)))
		_part(_box(Vector3(2.0, 12.0, 2.0)), rail, Transform3D(Basis.IDENTITY, Vector3(x, 22.0, bz - 19.0)))
	_part(_box(Vector3(900, 2.0, 2.0)), rail, Transform3D(Basis.IDENTITY, Vector3(0, 28.0, bz - 19.0)))
	_part(_box(Vector3(900, 1.4, 1.4)), rail, Transform3D(Basis.IDENTITY, Vector3(0, 21.0, bz - 19.0)))
	# Umbrellas and towels on the sand either side.
	var stripes := [[Color(0.9, 0.2, 0.2), Color(0.98, 0.98, 0.95)], [Color(0.2, 0.45, 0.85), Color(0.98, 0.98, 0.95)], [Color(1.0, 0.7, 0.15), Color(0.2, 0.6, 0.6)]]
	for e: Array in [[Vector3(-170, 0, 40), 0], [Vector3(-200, 0, -60), 1], [Vector3(180, 0, 60), 2], [Vector3(210, 0, -40), 0], [Vector3(-60, 0, 120), 1], [Vector3(90, 0, 130), 2]]:
		var p: Vector3 = e[0]
		var cs: Array = stripes[int(e[1])]
		_part(_cyl(0.9, 44.0, 0.9, 6), _mat(Color(0.9, 0.9, 0.88), 0.5), Transform3D(Basis(Vector3.FORWARD, 0.12), p + Vector3(0, 22.0, 0)))
		for k in 8:
			var a := TAU * k / 8.0
			var tri := PrismMesh.new()
			tri.size = Vector3(22.0, 10.0, 0.6)
			var tb := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -1.15)
			_part(tri, _mat(cs[k % 2], 0.8), Transform3D(tb, p + Vector3(2.6, 40.0, 0) + Basis(Vector3.UP, a) * Vector3(0, 0, 9.0)))
		_part(_box(Vector3(30.0, 0.3, 14.0)), _mat(cs[0], 0.9), Transform3D(Basis(Vector3.UP, 0.4), p + Vector3(16.0, 0.0, 20.0)))
	# Palms behind the boardwalk and along the point.
	var trunk := _mat(Color(0.55, 0.42, 0.28), 0.9)
	var frond := _mat(Color(0.25, 0.55, 0.22), 0.85)
	for k in 18:
		var p := Vector3(-430.0 + k * 50.0 + rng.randf_range(-12, 12), 0, bz + 50.0 + rng.randf_range(0, 60))
		var h := rng.randf_range(90.0, 140.0)
		var lean := Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.12))
		_part(_cyl(3.0, h, 2.0, 6), trunk, Transform3D(lean, p + lean * Vector3(0, h * 0.5, 0)))
		var top := p + lean * Vector3(0, h, 0)
		for f in 7:
			var fa := TAU * f / 7.0 + k
			_part(_box(Vector3(34.0, 1.0, 7.0)), frond, Transform3D(Basis(Vector3.UP, fa) * Basis(Vector3.FORWARD, -0.4), top + Vector3(cos(fa), -0.5, -sin(fa)) * 14.0))
	# The lighthouse on the rocky point to the north-east.
	var lh := Vector3(420.0, 0, -320.0)
	var rock := _mat(Color(0.42, 0.4, 0.38), 0.95)
	for k in 7:
		_part(_sphere(rng.randf_range(24.0, 40.0), 8), rock, Transform3D(Basis.from_scale(Vector3(1.3, 0.6, 1.1)), lh + Vector3(rng.randf_range(-50, 50), 0, rng.randf_range(-40, 40))))
	var bands := [Color(0.85, 0.15, 0.12), Color(0.97, 0.97, 0.95)]
	for k in 6:
		_part(_cyl(18.0 - k * 1.4, 26.0, 18.0 - (k + 1) * 1.4, 16), _mat(bands[k % 2], 0.6), Transform3D(Basis.IDENTITY, lh + Vector3(0, 20.0 + k * 26.0, 0)))
	_part(_cyl(11.0, 18.0, 11.0, 16), _mat(Color(1.0, 0.95, 0.7), 0.2, 0.0, 3.0), Transform3D(Basis.IDENTITY, lh + Vector3(0, 186.0, 0)))
	_part(_cyl(1.0, 22.0, 14.0, 16), _mat(Color(0.2, 0.2, 0.22), 0.5, 0.5), Transform3D(Basis.IDENTITY, lh + Vector3(0, 206.0, 0)))
	# A sailboat out on the water.
	var sb := Vector3(-260.0, -2.0, -520.0)
	_part(_box(Vector3(60.0, 10.0, 18.0)), _mat(Color(0.95, 0.95, 0.95), 0.5), Transform3D(Basis.IDENTITY, sb + Vector3(0, 4.0, 0)))
	_part(_cyl(1.2, 110.0, 1.0, 6), _mat(Color(0.8, 0.8, 0.82), 0.4, 0.6), Transform3D(Basis.IDENTITY, sb + Vector3(0, 64.0, 0)))
	var sail := PrismMesh.new()
	sail.size = Vector3(50.0, 100.0, 0.6)
	sail.left_to_right = 0.0
	_part(sail, _mat(Color(0.98, 0.97, 0.94), 0.7), Transform3D(Basis.IDENTITY, sb + Vector3(26.0, 64.0, 0)))
	# Gulls overhead (little white wings).
	var gull := _mat(Color(0.97, 0.97, 0.97), 0.6)
	for k in 9:
		var p := Vector3(rng.randf_range(-250, 250), rng.randf_range(110, 190), rng.randf_range(-260, -80))
		var gb := Basis(Vector3.UP, rng.randf() * TAU)
		for s: float in [-1.0, 1.0]:
			_part(_box(Vector3(12.0, 0.6, 3.5)), gull, Transform3D(gb * Basis(Vector3.BACK, s * 0.35), p + gb * Vector3(s * 5.5, 1.5, 0)))
	# Floodlight towers at the corners.
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var base := Vector3(sx * 150.0, 0, sz * 110.0)
			_part(_cyl(1.6, 110.0, 1.2, 8), _mat(Color(0.5, 0.52, 0.55), 0.4, 0.6), Transform3D(Basis.IDENTITY, base + Vector3(0, 55.0, 0)))
			var face := Basis.looking_at(-Vector3(base.x, 0, base.z).normalized(), Vector3.UP)
			_part(_box(Vector3(20.0, 12.0, 2.0)), _mat(Color(0.25, 0.25, 0.27), 0.5), Transform3D(face, base + Vector3(0, 112.0, 0)))
			for j in 3:
				_part(_box(Vector3(5.0, 4.0, 0.6)), _mat(Color(1.0, 0.97, 0.88), 0.3, 0.0, 3.0), Transform3D(face, base + Vector3(0, 112.0, 0) + face * Vector3(-6.0 + j * 6.0, 0, -1.4)))
	_label(TRACK_NAME.to_upper(), Vector3(0, 40.0, bz - 21.0), Vector3(0, 0, -1), 700, Color(0.15, 0.4, 0.75), g)


## A beach ball, a bucket and spade by the field.
func _props(g0: Node) -> void:
	var _g := g0
	var hz := F.W * 0.5
	_part(_sphere(9.0, 12), _mat(Color(1.0, 0.3, 0.3), 0.4), Transform3D(Basis.IDENTITY, Vector3(-80.0, 9.0, hz + 30.0)))
	_part(_cyl(7.0, 14.0, 9.0, 12), _mat(Color(0.2, 0.55, 0.95), 0.5), Transform3D(Basis.IDENTITY, Vector3(85.0, 7.0, hz + 26.0)))
	_part(_box(Vector3(3.0, 1.0, 22.0)), _mat(Color(1.0, 0.8, 0.2), 0.5), Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(95.0, 6.0, hz + 30.0)))
