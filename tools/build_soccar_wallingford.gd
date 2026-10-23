extends "res://tools/build_soccar_trinity.gd"
## WheelBall arena 10: Wallingford Farm (Oct 23; Rauel's thumbnail,
## assets/ui/soccar/thumbs/wallingford_farm.jpg). A fresh country morning in
## the barn: Trinity's field on the barn's grass-and-straw floor among
## everything toy-scale giant: hay bales, a workbench with a red toolbox,
## crates, a wagon wheel, a pitchfork, lanterns and bunting on the beams;
## through the big open doors the farm: the red farmhouse, a silo, a
## windmill, fields, and Quaternius' cows, a horse and pigs grazing. A grass
## field. Scenery only (the field's shell is the arena).
## Run: godot --headless --path . --script res://tools/build_soccar_wallingford.gd

const BX := 210.0        # the barn's half length (x)
const BZ := 170.0        # half width (z)
const EAVE := 120.0
const RIDGE := 190.0


func _configure() -> void:
	OUT = "res://scenes/soccar/wallingford_farm.tscn"
	TRACK_ID = "soccar_wallingford_farm"
	TRACK_NAME = "Wallingford Farm"
	ARENA = true
	USE_TERRAIN = false
	SUN = {"color": Color(1.0, 0.9, 0.72), "energy": 1.2, "rot": Vector3(-30, 95, 0)}
	SKY = {"top": Color(0.35, 0.58, 0.88), "horizon": Color(0.9, 0.86, 0.75), "ground": Color(0.35, 0.4, 0.25)}
	LOOK = {"sky": "rural_asphalt_road", "warmth": 0.3, "haze": 0.0005, "min_sun": 28.0}
	FIELD = {"mat_a": Color(0.24, 0.46, 0.17), "mat_b": Color(0.28, 0.52, 0.2), "line": Color(0.97, 0.95, 0.88)}
	BOARDS = Color(0.62, 0.42, 0.26)


## The barn floor (straw) and the farm's grass outside.
func _platform(g0: Node) -> void:
	var g := _group("Floor", g0)
	_part(_box(Vector3(1800, 1.0, 1800)), _tex_mat(Color(0.38, 0.55, 0.25), "sand", 0.03, 0.95), Transform3D(Basis.IDENTITY, Vector3(0, -1.1, 0)))
	_part(_box(Vector3(BX * 2.0, 1.0, BZ * 2.0)), _tex_mat(Color(0.82, 0.7, 0.42), "planks", 0.04, 0.95), Transform3D(Basis.IDENTITY, Vector3(0, -0.55, 0)))
	_light("BarnWarm", Vector3(0, 90, 0), Color(1.0, 0.82, 0.55), 1.2, 220.0, g).shadow_enabled = false
	_light("BarnWarmW", Vector3(-140, 70, 0), Color(1.0, 0.82, 0.55), 1.0, 160.0, g).shadow_enabled = false


## The barn: plank walls with the big doors open east, posts, beams, the
## roof; the farm through the doors.
func _stadium(g0: Node) -> void:
	var g := _group("Barn", g0)
	var plank := _tex_mat(Color(0.55, 0.32, 0.2), "planks", 0.04, 0.9)
	var beam := _tex_mat(Color(0.45, 0.3, 0.2), "planks", 0.06, 0.9)
	var roof := _tex_mat(Color(0.35, 0.22, 0.16), "planks", 0.04, 0.9)
	# Walls: north and south whole, west whole, east open in the middle.
	for s: float in [-1.0, 1.0]:
		_part(_box(Vector3(BX * 2.0, EAVE, 6.0)), plank, Transform3D(Basis.IDENTITY, Vector3(0, EAVE * 0.5, s * BZ)))
	_part(_box(Vector3(6.0, EAVE, BZ * 2.0)), plank, Transform3D(Basis.IDENTITY, Vector3(-BX, EAVE * 0.5, 0)))
	for s: float in [-1.0, 1.0]:
		_part(_box(Vector3(6.0, EAVE, BZ - 90.0)), plank, Transform3D(Basis.IDENTITY, Vector3(BX, EAVE * 0.5, s * (90.0 + (BZ - 90.0) * 0.5))))
	_part(_box(Vector3(6.0, EAVE - 100.0, 180.0)), plank, Transform3D(Basis.IDENTITY, Vector3(BX, 110.0, 0)))
	# The open doors, swung out, with their white X braces.
	var white := _mat(Color(0.95, 0.93, 0.88), 0.8)
	for s: float in [-1.0, 1.0]:
		var hinge := Vector3(BX + 3.0, 0, s * 90.0)
		var db := Basis(Vector3.UP, -s * 1.2)
		_part(_box(Vector3(4.0, 100.0, 90.0)), plank, Transform3D(db, hinge + db * Vector3(0, 50.0, -s * 45.0)))
		_part(_box(Vector3(4.4, 132.0, 5.0)), white, Transform3D(db * Basis(Vector3.RIGHT, 0.73), hinge + db * Vector3(0, 50.0, -s * 45.0)))
		_part(_box(Vector3(4.4, 132.0, 5.0)), white, Transform3D(db * Basis(Vector3.RIGHT, -0.73), hinge + db * Vector3(0, 50.0, -s * 45.0)))
	# Posts and tie beams, the roof slopes and the gable ends.
	for k in 5:
		var x := -BX + 70.0 + k * 70.0
		for s: float in [-1.0, 1.0]:
			_part(_box(Vector3(6.0, EAVE, 6.0)), beam, Transform3D(Basis.IDENTITY, Vector3(x, EAVE * 0.5, s * (BZ - 30.0))))
		_part(_box(Vector3(5.0, 6.0, BZ * 2.0)), beam, Transform3D(Basis.IDENTITY, Vector3(x, EAVE - 4.0, 0)))
		_beam(Vector3(x, EAVE, -BZ), Vector3(x, RIDGE, 0), 2.6, beam, 6)
		_beam(Vector3(x, EAVE, BZ), Vector3(x, RIDGE, 0), 2.6, beam, 6)
	var slope := Vector2(BZ, RIDGE - EAVE).length()
	var ang := atan2(RIDGE - EAVE, BZ)
	for s: float in [-1.0, 1.0]:
		_part(_box(Vector3(BX * 2.0 + 20.0, 4.0, slope + 10.0)), roof, Transform3D(Basis(Vector3.RIGHT, s * ang), Vector3(0, (EAVE + RIDGE) * 0.5 + 3.0, s * BZ * 0.5)))
	for sx: float in [-1.0, 1.0]:
		var pr := PrismMesh.new()
		pr.size = Vector3(BZ * 2.0, RIDGE - EAVE, 6.0)
		_part(pr, plank, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(sx * BX, (EAVE + RIDGE) * 0.5, 0)))
	# Bunting and lanterns on the tie beams.
	var flags := [Color(0.85, 0.2, 0.15), Color(0.95, 0.85, 0.3), Color(0.25, 0.45, 0.8), Color(0.95, 0.95, 0.9)]
	for k in 5:
		var x := -BX + 70.0 + k * 70.0
		for j in 16:
			var z := -BZ + 20.0 + j * (BZ * 2.0 - 40.0) / 15.0
			var tri := PrismMesh.new()
			tri.size = Vector3(5.0, 7.0, 0.3)
			_part(tri, _mat(flags[(j + k) % flags.size()], 0.8), Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, PI), Vector3(x, EAVE - 12.0 - absf(sin(j * 0.4)) * 4.0, z)))
		_part(_box(Vector3(3.0, 5.0, 3.0)), _mat(Color(1.0, 0.75, 0.4), 0.3, 0.0, 3.0), Transform3D(Basis.IDENTITY, Vector3(x, EAVE - 22.0, 0)))
	# The farm outside the doors: farmhouse, silo, windmill.
	var red := _mat(Color(0.7, 0.15, 0.12), 0.85)
	var fh := Vector3(520.0, 0, -160.0)
	_part(_box(Vector3(120.0, 70.0, 90.0)), red, Transform3D(Basis.IDENTITY, fh + Vector3(0, 35.0, 0)))
	var hr := PrismMesh.new()
	hr.size = Vector3(126.0, 50.0, 96.0)
	_part(hr, _mat(Color(0.3, 0.3, 0.32), 0.8), Transform3D(Basis.IDENTITY, fh + Vector3(0, 95.0, 0)))
	for k in 3:
		_part(_box(Vector3(1.0, 16.0, 12.0)), white, Transform3D(Basis.IDENTITY, fh + Vector3(-60.5, 40.0, -30.0 + k * 30.0)))
	var silo := Vector3(470.0, 0, 120.0)
	_part(_cyl(30.0, 170.0, 30.0, 20), _mat(Color(0.75, 0.75, 0.72), 0.5, 0.5), Transform3D(Basis.IDENTITY, silo + Vector3(0, 85.0, 0)))
	_part(_sphere(30.0, 16), _mat(Color(0.6, 0.6, 0.6), 0.4, 0.6), Transform3D(Basis.from_scale(Vector3(1, 0.6, 1)), silo + Vector3(0, 170.0, 0)))
	var wm := Vector3(640.0, 0, 20.0)
	_beam(wm + Vector3(-14, 0, -14), wm + Vector3(0, 170, 0), 2.0, white, 4)
	_beam(wm + Vector3(14, 0, -14), wm + Vector3(0, 170, 0), 2.0, white, 4)
	_beam(wm + Vector3(0, 0, 18), wm + Vector3(0, 170, 0), 2.0, white, 4)
	for k in 12:
		var a := TAU * k / 12.0
		_part(_box(Vector3(2.0, 34.0, 7.0)), white, Transform3D(Basis(Vector3.RIGHT, a), wm + Vector3(-6.0, 170.0, 0) + Vector3(0, cos(a), sin(a)) * 18.0))
	# Animals in the pasture (Quaternius, CC0), giant like everything here.
	for e: Array in [["cow", Vector3(380, 0, 80), 0.6], ["cow", Vector3(420, 0, -40), 2.4], ["horse", Vector3(340, 0, -110), 1.2],
			["pig", Vector3(300, 0, 140), -0.8], ["pig", Vector3(325, 0, 158), 0.4], ["sheep", Vector3(460, 0, 30), 1.9]]:
		_animal("Farm" + str(e[0]).capitalize(), str(e[0]), Transform3D(Basis(Vector3.UP, float(e[2])) * Basis.from_scale(Vector3.ONE * 14.0), e[1]), g)
	var trees: Array = []
	for k in 30:
		var a := rng.randf_range(-1.2, 1.2)
		var d := rng.randf_range(650.0, 850.0)
		trees.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * rng.randf_range(30.0, 45.0)), Vector3(cos(a) * d, -0.6, sin(a) * d)))
	_kit_scatter("Trees", KIT_ROUND, trees, [], g)


## In the barn round the field: hay bales, the workbench and toolbox,
## crates, the wagon wheel, a pitchfork.
func _props(g0: Node) -> void:
	var _g := g0
	var hz := F.W * 0.5
	var hx := F.L * 0.5 + F.GOAL_D
	var hay := _tex_mat(Color(0.88, 0.75, 0.4), "sand", 0.08, 0.95)
	for e: Array in [[Vector3(-hx - 30, 0, -hz - 10), 0.1], [Vector3(-hx - 30, 0, hz + 6), -0.15], [Vector3(-hx - 42, 0, hz - 22), 0.4],
			[Vector3(10, 0, -hz - 30), 0.0], [Vector3(-26, 0, -hz - 30), 0.05], [Vector3(-8, 16, -hz - 30), -0.1], [Vector3(hx + 34, 0, hz + 20), 0.3]]:
		var p: Vector3 = e[0]
		_part(_box(Vector3(34.0, 16.0, 18.0)), hay, Transform3D(Basis(Vector3.UP, float(e[1])), p + Vector3(0, 8.0, 0)))
		for s: float in [-1.0, 1.0]:
			_part(_box(Vector3(0.6, 16.4, 18.4)), _mat(Color(0.55, 0.35, 0.2), 0.8), Transform3D(Basis(Vector3.UP, float(e[1])), p + Basis(Vector3.UP, float(e[1])) * Vector3(s * 9.0, 8.0, 0)))
	# The workbench along the north wall with the red toolbox.
	var wood := _tex_mat(Color(0.6, 0.42, 0.26), "planks", 0.06, 0.85)
	var wb := Vector3(70.0, 0, -hz - 36.0)
	_part(_box(Vector3(80.0, 3.0, 20.0)), wood, Transform3D(Basis.IDENTITY, wb + Vector3(0, 24.0, 0)))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_part(_box(Vector3(3.0, 24.0, 3.0)), wood, Transform3D(Basis.IDENTITY, wb + Vector3(sx * 36.0, 12.0, sz * 8.0)))
	_part(_box(Vector3(30.0, 14.0, 14.0)), _mat(Color(0.8, 0.12, 0.1), 0.4, 0.3), Transform3D(Basis.IDENTITY, wb + Vector3(-12.0, 32.5, 0)))
	_part(_box(Vector3(18.0, 2.0, 4.0)), _mat(Color(0.2, 0.2, 0.22), 0.4, 0.6), Transform3D(Basis.IDENTITY, wb + Vector3(-12.0, 40.5, 0)))
	# Crates and the wagon wheel leaning on them.
	var crate := _tex_mat(Color(0.7, 0.52, 0.32), "planks", 0.1, 0.85)
	for k in 3:
		_part(_box(Vector3(14.0, 14.0, 14.0)), crate, Transform3D(Basis(Vector3.UP, k * 0.3), Vector3(hx + 30.0 + k * 15.0, 7.0 + (k / 2) * 14.0, -hz - 14.0 + (k % 2) * 6.0)))
	var wheel_c := Vector3(hx + 28.0, 18.0, -hz + 2.0)
	var wb2 := Basis(Vector3.UP, 0.2) * Basis(Vector3.FORWARD, 0.15)
	_part(_torus(16.0, 18.5), _mat(Color(0.4, 0.27, 0.16), 0.8), Transform3D(wb2 * Basis(Vector3.RIGHT, PI * 0.5), wheel_c))
	for k in 6:
		var a := TAU * k / 12.0
		_part(_box(Vector3(1.2, 34.0, 1.2)), _mat(Color(0.45, 0.3, 0.18), 0.8), Transform3D(wb2 * Basis(Vector3.BACK, a), wheel_c))
	# The pitchfork against the wall.
	var pf := Vector3(-hx - 12.0, 0, -hz - 34.0)
	var pb := Basis(Vector3.RIGHT, -0.25)
	_part(_cyl(0.8, 70.0, 0.8, 6), wood, Transform3D(pb, pf + pb * Vector3(0, 35.0, 0)))
	for k in 3:
		_part(_cyl(0.35, 12.0, 0.2, 5), _mat(Color(0.5, 0.5, 0.52), 0.4, 0.8), Transform3D(pb, pf + pb * Vector3(-3.0 + k * 3.0, 76.0, 0)))
