extends "res://tools/build_soccar_trinity.gd"
## WheelBall arena 11: Secret Temple (Oct 23; Rauel's thumbnail,
## assets/ui/soccar/thumbs/secret_temple.jpg). A mysterious private club at
## night: Trinity's field on the polished floor of a hidden temple court:
## colonnades, tall blue banners with a gold eye-in-a-triangle, a stepped
## shrine with the great emblem, obelisks, stone lions on plinths, braziers
## burning, gold inlay. A dark marble field with gold lines. Scenery only
## (the field's shell is the arena).
## Run: godot --headless --path . --script res://tools/build_soccar_temple.gd


func _configure() -> void:
	OUT = "res://scenes/soccar/secret_temple.tscn"
	TRACK_ID = "soccar_secret_temple"
	TRACK_NAME = "Secret Temple"
	ARENA = true
	USE_TERRAIN = false
	SUN = {"color": Color(0.7, 0.75, 1.0), "energy": 0.4, "rot": Vector3(-45, 220, 0)}
	SKY = {"top": Color(0.03, 0.04, 0.1), "horizon": Color(0.15, 0.15, 0.3), "ground": Color(0.05, 0.05, 0.08)}
	LOOK = {"sky": "qwantani_moonrise_puresky", "warmth": 0.15, "haze": 0.0005, "min_sun": 28.0, "ambient": 0.45, "sky_energy": 0.4}
	FIELD = {"mat_a": Color(0.1, 0.1, 0.14), "mat_b": Color(0.13, 0.13, 0.18), "line": Color(1.0, 0.78, 0.3)}
	BOARDS = Color(0.16, 0.15, 0.2)


## The court's floor: dark polished stone, gold inlay rings.
func _platform(g0: Node) -> void:
	var g := _group("Court", g0)
	_part(_box(Vector3(560, 2.0, 480)), _tex_mat(Color(0.14, 0.13, 0.17), "stone", 0.04, 0.3, 0.2), Transform3D(Basis.IDENTITY, Vector3(0, -1.1, 0)))
	var gold := _mat(Color(1.0, 0.75, 0.3), 0.3, 0.9, 0.7)
	for r: float in [118.0, 124.0]:
		_part(_torus(r - 0.8, r + 0.8), gold, Transform3D(Basis.from_scale(Vector3(1, 1, 0.82)), Vector3(0, 0.05, 0)))
	_light("CourtGoldA", Vector3(-110, 30, 70), Color(1.0, 0.7, 0.35), 1.4, 120.0, g).shadow_enabled = false
	_light("CourtGoldB", Vector3(110, 30, -70), Color(1.0, 0.7, 0.35), 1.4, 120.0, g).shadow_enabled = false


## Colonnades round three sides, the shrine at the north, banners,
## obelisks, lions, braziers.
func _stadium(g0: Node) -> void:
	var g := _group("Temple", g0)
	var stone := _tex_mat(Color(0.55, 0.52, 0.5), "stone", 0.03, 0.75)
	var dark := _tex_mat(Color(0.25, 0.24, 0.28), "stone", 0.03, 0.8)
	var gold := _mat(Color(1.0, 0.75, 0.3), 0.3, 0.9, 0.5)
	var blue := _mat(Color(0.1, 0.16, 0.4), 0.8)
	var fire := _mat(Color(1.0, 0.55, 0.15), 0.4, 0.0, 4.0)
	# Colonnades: east, west and south, a roof beam along each.
	var sides := [[Vector3(0, 0, 210), Vector3(1, 0, 0), 460.0], [Vector3(-250, 0, 0), Vector3(0, 0, 1), 400.0], [Vector3(250, 0, 0), Vector3(0, 0, 1), 400.0]]
	for sd: Array in sides:
		var c: Vector3 = sd[0]
		var along: Vector3 = sd[1]
		var ln: float = sd[2]
		var n := int(ln / 30.0)
		for k in n + 1:
			var p := c + along * (-ln * 0.5 + k * ln / n)
			_part(_cyl(5.0, 80.0, 4.4, 12), stone, Transform3D(Basis.IDENTITY, p + Vector3(0, 44.0, 0)))
			_part(_box(Vector3(13.0, 4.0, 13.0)), dark, Transform3D(Basis.IDENTITY, p + Vector3(0, 2.0, 0)))
			_part(_box(Vector3(13.0, 4.0, 13.0)), gold, Transform3D(Basis.IDENTITY, p + Vector3(0, 86.0, 0)))
		var bb := Basis(Vector3.UP, 0.0 if along.x != 0.0 else PI * 0.5)
		_part(_box(Vector3(ln + 16.0, 12.0, 16.0)), stone, Transform3D(bb, c + Vector3(0, 94.0, 0)))
		_part(_box(Vector3(ln + 16.0, 1.6, 16.4)), gold, Transform3D(bb, c + Vector3(0, 88.6, 0)))
		# A back wall behind the columns with banners.
		var out := Vector3(c.x, 0, c.z).normalized()
		_part(_box(Vector3(ln + 16.0, 100.0, 4.0)), dark, Transform3D(bb, c + out * 24.0 + Vector3(0, 50.0, 0)))
		for k in 4:
			var bp := c + along * (-ln * 0.36 + k * ln * 0.24) + out * 21.0 + Vector3(0, 52.0, 0)
			_part(_box(Vector3(22.0, 64.0, 1.0)), blue, Transform3D(bb, bp))
			_emblem(bp - out * 0.8 + Vector3(0, 10.0, 0), Basis.looking_at(-out, Vector3.UP), 8.0, gold)
	# The shrine at the north: stepped, the great emblem over its door.
	var sh := Vector3(0, 0, -230.0)
	for k in 6:
		_part(_box(Vector3(240.0 - k * 20.0, 6.0, 60.0 - k * 4.0)), stone, Transform3D(Basis.IDENTITY, sh + Vector3(0, 3.0 + k * 6.0, k * 4.0)))
	_part(_box(Vector3(160.0, 90.0, 30.0)), dark, Transform3D(Basis.IDENTITY, sh + Vector3(0, 81.0, -10.0)))
	var pr := PrismMesh.new()
	pr.size = Vector3(176.0, 46.0, 34.0)
	_part(pr, stone, Transform3D(Basis.IDENTITY, sh + Vector3(0, 149.0, -10.0)))
	_part(_box(Vector3(40.0, 54.0, 1.0)), _mat(Color(0.05, 0.05, 0.07), 0.9), Transform3D(Basis.IDENTITY, sh + Vector3(0, 63.0, 5.6)))
	_emblem(sh + Vector3(0, 108.0, 6.0), Basis(Vector3.UP, PI), 22.0, gold)
	_label(TRACK_NAME.to_upper(), sh + Vector3(0, 41.0, 6.2), Vector3(0, 0, 1), 700, Color(1.0, 0.82, 0.45), g)
	# Obelisks either side of the shrine.
	for s: float in [-1.0, 1.0]:
		var ob := sh + Vector3(s * 150.0, 0, 30.0)
		_part(_box(Vector3(16.0, 8.0, 16.0)), dark, Transform3D(Basis.IDENTITY, ob + Vector3(0, 4.0, 0)))
		_part(_cyl(5.0, 150.0, 3.0, 4), stone, Transform3D(Basis(Vector3.UP, PI * 0.25), ob + Vector3(0, 83.0, 0)))
		_part(_cyl(0.1, 12.0, 4.2, 4), gold, Transform3D(Basis(Vector3.UP, PI * 0.25), ob + Vector3(0, 164.0, 0)))
	# Stone lions on plinths flanking the court, braziers between.
	for e: Array in [[Vector3(-170, 0, -120), 0.6], [Vector3(170, 0, -120), -0.6], [Vector3(-170, 0, 140), 2.5], [Vector3(170, 0, 140), -2.5]]:
		var p: Vector3 = e[0]
		var lb := Basis(Vector3.UP, float(e[1]))
		_part(_box(Vector3(26.0, 14.0, 16.0)), dark, Transform3D(lb, p + Vector3(0, 7.0, 0)))
		_part(_box(Vector3(22.0, 10.0, 11.0)), stone, Transform3D(lb, p + Vector3(0, 19.0, 0)))
		_part(_sphere(7.5, 10), stone, Transform3D(lb, p + lb * Vector3(-9.0, 28.0, 0)))
		_part(_sphere(5.0, 8), stone, Transform3D(lb, p + lb * Vector3(-13.0, 26.0, 0)))
		for s: float in [-1.0, 1.0]:
			_part(_box(Vector3(4.0, 8.0, 3.5)), stone, Transform3D(lb, p + lb * Vector3(-8.0, 18.0, s * 3.5)))
		var fb := p + lb * Vector3(0, 0, 30.0)
		_part(_cyl(1.4, 18.0, 1.8, 8), gold, Transform3D(Basis.IDENTITY, fb + Vector3(0, 9.0, 0)))
		_part(_cyl(6.0, 4.0, 3.5, 12), gold, Transform3D(Basis.IDENTITY, fb + Vector3(0, 19.0, 0)))
		_part(_cyl(0.3, 9.0, 4.2, 8), fire, Transform3D(Basis.IDENTITY, fb + Vector3(0, 25.0, 0)))


## The eye in a triangle, `size` tall, facing `b`'s -z.
func _emblem(c: Vector3, b: Basis, size: float, gold: Material) -> void:
	var h := size
	var w := size * 1.15
	var pts := [Vector3(-w * 0.5, -h * 0.5, 0), Vector3(w * 0.5, -h * 0.5, 0), Vector3(0, h * 0.5, 0)]
	for k in 3:
		_beam(c + b * pts[k], c + b * pts[(k + 1) % 3], size * 0.05, gold, 4)
	_part(_sphere(1.0, 10), _mat(Color(0.95, 0.92, 0.85), 0.4), Transform3D(b * Basis.from_scale(Vector3(size * 0.28, size * 0.14, size * 0.06)), c + b * Vector3(0, -h * 0.08, 0)))
	_part(_sphere(size * 0.08, 8), _mat(Color(0.1, 0.2, 0.5), 0.3, 0.0, 1.0), Transform3D(Basis.IDENTITY, c + b * Vector3(0, -h * 0.08, -size * 0.05)))


## Nothing extra round the field: the court's own dressing is enough.
func _props(g0: Node) -> void:
	var _g := g0
