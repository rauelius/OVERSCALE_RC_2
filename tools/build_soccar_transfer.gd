extends "res://tools/build_soccar_trinity.gd"
## WheelBall arena 07: Meriden Transfer Station (Oct 23; Rauel's thumbnail,
## assets/ui/soccar/thumbs/meriden_transfer_station.jpg). A dusty showdown
## at the dump on a bright day: Trinity's field on packed dirt among
## everything toy-scale giant: green dumpsters, scrap piles with crushed
## cars, an excavator with its grab, shipping containers, yellow-and-black
## concrete barriers, traffic cones, oil drums, tyre racks, floodlight poles
## and trees past the fence. A dirt field. Scenery only (the field's shell is
## the arena). Run: godot --headless --path . --script res://tools/build_soccar_transfer.gd


func _configure() -> void:
	OUT = "res://scenes/soccar/meriden_transfer_station.tscn"
	TRACK_ID = "soccar_meriden_transfer_station"
	TRACK_NAME = "Meriden Transfer Station"
	ARENA = true
	USE_TERRAIN = false
	SUN = {"color": Color(1.0, 0.93, 0.8), "energy": 1.25, "rot": Vector3(-50, 130, 0)}
	SKY = {"top": Color(0.3, 0.52, 0.85), "horizon": Color(0.8, 0.84, 0.86), "ground": Color(0.35, 0.3, 0.24)}
	LOOK = {"sky": "table_mountain_2_puresky", "warmth": 0.2, "haze": 0.0007, "min_sun": 48.0}
	FIELD = {"mat_a": Color(0.4, 0.34, 0.25), "mat_b": Color(0.44, 0.37, 0.27), "line": Color(0.95, 0.94, 0.88)}
	BOARDS = Color(0.62, 0.62, 0.6)


## Packed dirt everywhere, darker tyre tracks.
func _platform(g0: Node) -> void:
	var _g := g0
	_part(_box(Vector3(1600, 1.0, 1600)), _tex_mat(Color(0.55, 0.47, 0.36), "sand", 0.03, 0.95), Transform3D(Basis.IDENTITY, Vector3(0, -0.6, 0)))
	var track := _mat(Color(0.38, 0.32, 0.25), 0.95)
	for k in 6:
		var a := k * 0.55 + 0.2
		_part(_box(Vector3(500.0, 0.1, 6.0)), track, Transform3D(Basis(Vector3.UP, a), Vector3(cos(a) * 30.0, -0.075, sin(a) * 30.0)))


## The yard: dumpsters, containers, scrap piles, the excavator, floodlight
## poles, the fence and trees.
func _stadium(g0: Node) -> void:
	var g := _group("Yard", g0)
	var green := _mat(Color(0.22, 0.45, 0.28), 0.7, 0.3)
	var rust := _mat(Color(0.45, 0.25, 0.15), 0.9, 0.3)
	# Big green dumpsters behind the north side and one end.
	for e: Array in [[Vector3(-40, 0, -150), 0.05], [Vector3(60, 0, -160), -0.1], [Vector3(-170, 0, 40), PI * 0.5]]:
		var p: Vector3 = e[0]
		var b := Basis(Vector3.UP, float(e[1]))
		_part(_box(Vector3(80.0, 40.0, 44.0)), green, Transform3D(b, p + Vector3(0, 20.0, 0)))
		_part(_box(Vector3(84.0, 4.0, 48.0)), _mat(Color(0.18, 0.35, 0.22), 0.7, 0.3), Transform3D(b, p + Vector3(0, 40.0, 0)))
		for k in 4:
			_part(_box(Vector3(0.8, 34.0, 2.0)), _mat(Color(0.18, 0.35, 0.22), 0.7, 0.3), Transform3D(b, p + b * Vector3(-30.0 + k * 20.0, 20.0, 22.4)))
	# Scrap heaped over the dumpsters: beams, sheets, drums, crushed cars.
	var steel := _mat(Color(0.5, 0.5, 0.52), 0.5, 0.7)
	for k in 26:
		var p := Vector3(rng.randf_range(-80, 90), 40.0 + rng.randf_range(0, 18), rng.randf_range(-175, -140))
		var b := Basis(Vector3(rng.randf(), rng.randf(), rng.randf()).normalized(), rng.randf() * TAU)
		match k % 3:
			0: _part(_box(Vector3(rng.randf_range(16, 30), 2.4, 2.4)), steel if k % 2 == 0 else rust, Transform3D(b, p))
			1: _part(_box(Vector3(rng.randf_range(10, 18), 0.6, rng.randf_range(8, 14))), rust, Transform3D(b, p))
			_: _part(_cyl(3.0, 9.0, 3.0, 10), _mat([Color(0.8, 0.2, 0.15), Color(0.2, 0.35, 0.7), Color(0.9, 0.75, 0.2)][k % 3], 0.6, 0.3), Transform3D(b, p))
	var wrecks: Array = []
	for e: Array in [[Vector3(-60, 44, -150), 0.4], [Vector3(30, 46, -158), -0.7], [Vector3(75, 44, -160), 1.9]]:
		wrecks.append(Transform3D(Basis(Vector3.UP, float(e[1])) * Basis(Vector3.FORWARD, 0.25) * Basis.from_scale(Vector3(7.0, 4.0, 7.0)), e[0]))
	_scatter("CrushedCars", load("res://assets/models/rgsdev/sedan_static.res") as Mesh, null, wrecks, [], g)
	# The excavator past the east end: tracks, cab, boom, stick and grab.
	var ex := Vector3(210.0, 0, 70.0)
	var yel := _mat(Color(0.95, 0.72, 0.1), 0.5, 0.2)
	var dark := _mat(Color(0.15, 0.15, 0.16), 0.7, 0.3)
	for s: float in [-1.0, 1.0]:
		_part(_box(Vector3(70.0, 14.0, 16.0)), dark, Transform3D(Basis.IDENTITY, ex + Vector3(0, 7.0, s * 22.0)))
	_part(_box(Vector3(50.0, 24.0, 44.0)), yel, Transform3D(Basis.IDENTITY, ex + Vector3(6.0, 26.0, 0)))
	_part(_box(Vector3(18.0, 20.0, 20.0)), _mat(Color(0.25, 0.35, 0.45), 0.2, 0.3), Transform3D(Basis.IDENTITY, ex + Vector3(-12.0, 48.0, 10.0)))
	var b0 := ex + Vector3(-14.0, 40.0, -8.0)
	var b1 := ex + Vector3(-80.0, 120.0, -8.0)
	var b2 := ex + Vector3(-120.0, 60.0, -8.0)
	_beam(b0, b1, 6.0, yel, 6)
	_beam(b1, b2, 4.5, yel, 6)
	for k in 4:
		var a := TAU * k / 4.0
		_beam(b2, b2 + Vector3(cos(a) * 12.0, -22.0, sin(a) * 12.0), 1.6, dark, 5)
	_part(_box(Vector3(10.0, 8.0, 10.0)), dark, Transform3D(Basis.IDENTITY, b2))
	# Shipping containers stacked off the south-west corner.
	var cols := [Color(0.2, 0.35, 0.7), Color(0.75, 0.2, 0.15), Color(0.85, 0.55, 0.15)]
	for k in 5:
		var p := Vector3(-160.0 + (k % 3) * 64.0, 13.0 + (k / 3) * 26.0, 140.0)
		_part(_box(Vector3(60.0, 26.0, 24.0)), _mat(cols[k % 3], 0.7, 0.3), Transform3D(Basis(Vector3.UP, 0.04 * k), p))
	# Floodlight poles and the chain-link fence on the skyline, trees past it.
	for k in 6:
		var a := TAU * k / 6.0 + 0.5
		var p := Vector3(cos(a) * 300.0, 0, sin(a) * 270.0)
		_part(_cyl(2.0, 160.0, 1.4, 8), steel, Transform3D(Basis.IDENTITY, p + Vector3(0, 80.0, 0)))
		var face := Basis.looking_at(-Vector3(p.x, 0, p.z).normalized(), Vector3.UP)
		_part(_box(Vector3(22.0, 12.0, 3.0)), dark, Transform3D(face, p + Vector3(0, 162.0, 0)))
		for j in 3:
			_part(_box(Vector3(5.0, 4.0, 0.6)), _mat(Color(1.0, 0.97, 0.88), 0.3, 0.0, 2.5), Transform3D(face, p + Vector3(0, 162.0, 0) + face * Vector3(-7.0 + j * 7.0, 0, -1.8)))
	var fence := _mat(Color(0.55, 0.58, 0.6, 0.45), 0.5, 0.6)
	fence.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fence.cull_mode = BaseMaterial3D.CULL_DISABLED
	for k in 40:
		var a := TAU * k / 40.0
		var p := Vector3(cos(a) * 380.0, 0, sin(a) * 340.0)
		var face := Basis.looking_at(-Vector3(p.x, 0, p.z).normalized(), Vector3.UP)
		_part(_box(Vector3(TAU * 360.0 / 40.0 + 2.0, 50.0, 0.4)), fence, Transform3D(face, p + Vector3(0, 25.0, 0)))
		_part(_cyl(1.0, 54.0, 1.0, 6), steel, Transform3D(Basis.IDENTITY, p + Vector3(0, 27.0, 0)))
	var trees: Array = []
	for k in 28:
		var a := TAU * k / 28.0 + rng.randf_range(-0.05, 0.05)
		var d := rng.randf_range(430.0, 560.0)
		trees.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * rng.randf_range(30.0, 46.0)), Vector3(cos(a) * d, -0.4, sin(a) * d * 0.9)))
	_kit_scatter("Trees", KIT_ROUND, trees, [], g)


## Round the field: concrete barriers, cones, oil drums, tyre racks
## (Designersoup's props, CC0, toy-scale giant like everything here).
func _props(g0: Node) -> void:
	var g := _group("Props", g0)
	var hz := F.W * 0.5
	var hx := F.L * 0.5 + F.GOAL_D
	var conc := _mat(Color(0.72, 0.72, 0.7), 0.8)
	var stripe := _mat(Color(0.95, 0.78, 0.1), 0.6)
	var black := _mat(Color(0.1, 0.1, 0.1), 0.7)
	for k in 8:
		var x := -hx + 8.0 + k * (hx * 2.0 - 16.0) / 7.0
		var p := Vector3(x, 0, hz + 14.0)
		_part(_box(Vector3(14.0, 8.0, 5.0)), conc, Transform3D(Basis.IDENTITY, p + Vector3(0, 4.0, 0)))
		for j in 3:
			_part(_box(Vector3(2.6, 3.0, 5.2)), stripe if (j + k) % 2 == 0 else black, Transform3D(Basis(Vector3.BACK, 0.6), p + Vector3(-4.5 + j * 4.5, 5.0, 0)))
	var cone := load("res://assets/models/designersoup/cone_0.res") as Mesh
	var drum := load("res://assets/models/designersoup/oildrum_0.res") as Mesh
	var rack := load("res://assets/models/designersoup/tire_rack_0.res") as Mesh
	var cones: Array = []
	for k in 10:
		var a := TAU * k / 10.0 + 0.2
		var p := Vector3(cos(a) * (hx + 26.0), 0, sin(a) * (hz + 28.0))
		cones.append(Transform3D(Basis(Vector3.UP, k * 1.7) * Basis.from_scale(Vector3.ONE * 40.0), p))
	_scatter("Cones", cone, null, cones, [], g)
	var drums: Array = []
	for p: Vector3 in [Vector3(-hx - 22.0, 0, -hz - 10.0), Vector3(-hx - 34.0, 0, -hz - 4.0), Vector3(-hx - 26.0, 0, -hz + 8.0), Vector3(hx + 30.0, 0, hz + 6.0)]:
		drums.append(Transform3D(Basis(Vector3.UP, p.x) * Basis.from_scale(Vector3.ONE * 20.0), p))
	_scatter("Drums", drum, null, drums, [], g)
	_scatter("TyreRacks", rack, null, [Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3.ONE * 16.0), Vector3(hx + 40.0, 0, -hz - 8.0))], [], g)
