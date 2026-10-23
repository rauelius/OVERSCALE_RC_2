extends "res://tools/build_soccar_trinity.gd"
## WheelBall arena 05: Cresponia Coliseum (Oct 23; Rauel's thumbnail,
## assets/ui/soccar/thumbs/cresponia_coliseum.jpg). Sun-baked and
## gladiatorial: Trinity's field on the sand floor of a great stone
## coliseum at sunset: tiers of arches all round, columns, statues on
## plinths, red and blue banners with gold laurels, fire bowls burning, a
## grand stair. A sandstone field. Scenery only (the field's shell is the
## arena). Run: godot --headless --path . --script res://tools/build_soccar_cresponia.gd


func _configure() -> void:
	OUT = "res://scenes/soccar/cresponia_coliseum.tscn"
	TRACK_ID = "soccar_cresponia_coliseum"
	TRACK_NAME = "Cresponia Coliseum"
	ARENA = true
	USE_TERRAIN = false
	SUN = {"color": Color(1.0, 0.75, 0.5), "energy": 1.1, "rot": Vector3(-22, 250, 0)}
	SKY = {"top": Color(0.35, 0.45, 0.7), "horizon": Color(1.0, 0.7, 0.45), "ground": Color(0.35, 0.28, 0.2)}
	# (Oct 23, Rauel: the floor "a bit dark": the sun was so low the coliseum's
	# walls shaded the field; now it's higher (still golden), a lighter field.)
	LOOK = {"sky": "victoria_sunset", "warmth": 0.35, "haze": 0.0004, "min_sun": 45.0, "ambient": 0.8}
	FIELD = {"mat_a": Color(0.76, 0.62, 0.43), "mat_b": Color(0.8, 0.66, 0.46), "line": Color(1.0, 0.95, 0.78)}
	BOARDS = Color(0.92, 0.88, 0.8)


## The coliseum's sand floor, and a low stone ring round the field.
func _platform(g0: Node) -> void:
	var g := _group("Floor", g0)
	_part(_cyl(330.0, 2.0, 330.0, 48), _tex_mat(Color(0.78, 0.66, 0.48), "sand", 0.03, 0.95), Transform3D(Basis.IDENTITY, Vector3(0, -1.2, 0)))
	var stone := _tex_mat(Color(0.82, 0.76, 0.66), "stone", 0.04, 0.85)
	var hx := F.L * 0.5 + F.GOAL_D + 14.0
	var hz := F.W * 0.5 + 14.0
	for s: float in [-1.0, 1.0]:
		_part(_box(Vector3(hx * 2.0 + 4.0, 3.0, 4.0)), stone, Transform3D(Basis.IDENTITY, Vector3(0, 0.3, s * hz)))
		_part(_box(Vector3(4.0, 3.0, hz * 2.0)), stone, Transform3D(Basis.IDENTITY, Vector3(s * hx, 0.3, 0)))
	_light("SandGlow", Vector3(0, 40, 0), Color(1.0, 0.8, 0.55), 1.0, 140.0, g).shadow_enabled = false
	# (Oct 23) A warm fill everywhere, half the sky's, half sunlit sand.
	var we := _root.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we:
		we.environment.ambient_light_sky_contribution = 0.5
		we.environment.ambient_light_color = Color(1.0, 0.86, 0.66)
		we.environment.ambient_light_energy = 1.0


## The bowl: tiers of arches round an ellipse, columns, banners, statues,
## fire bowls and the grand stair.
func _stadium(g0: Node) -> void:
	var g := _group("Coliseum", g0)
	var stone := _tex_mat(Color(0.84, 0.77, 0.66), "stone", 0.03, 0.85)
	var shade := _mat(Color(0.22, 0.17, 0.13), 0.95)
	var ax := 330.0
	var az := 290.0
	var n := 56
	for tier in 3:
		var y0 := tier * 46.0
		var k := 1.0 + tier * 0.12
		for i in n:
			var a := TAU * i / n
			var p := Vector3(cos(a) * ax * k, y0, sin(a) * az * k)
			var b := Basis.looking_at(-Vector3(p.x, 0, p.z).normalized(), Vector3.UP)
			var seg := TAU * ax * k / n + 2.0
			# The wall with its arch (a dark opening), the pier between.
			_part(_box(Vector3(seg, 46.0, 10.0)), stone, Transform3D(b, p + Vector3(0, 23.0, 0)))
			_part(_box(Vector3(seg * 0.55, 30.0, 10.4)), shade, Transform3D(b, p + Vector3(0, 15.0, 0) + b.z * -0.2))
			_part(_cyl(seg * 0.275, 10.4, seg * 0.275, 10), shade, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), p + Vector3(0, 30.0, 0) + b.z * -0.2))
			# A half column on each pier, and a cornice.
			_part(_cyl(2.2, 42.0, 2.0, 8), stone, Transform3D(b, p + b.x * (seg * 0.5) + b.z * -5.6 + Vector3(0, 21.0, 0)))
			_part(_box(Vector3(seg + 1.0, 3.0, 13.0)), stone, Transform3D(b, p + Vector3(0, 47.5, 0)))
	# Seating terraces inside the lowest tier, stepping down to the floor.
	var seat := _tex_mat(Color(0.74, 0.68, 0.58), "stone", 0.03, 0.9)
	for step in 8:
		var k := 0.92 - step * 0.03
		var h := 4.0 + (7 - step) * 5.0
		for i in n:
			var a := TAU * i / n
			var p := Vector3(cos(a) * ax * k, 0, sin(a) * az * k)
			var b := Basis.looking_at(-Vector3(p.x, 0, p.z).normalized(), Vector3.UP)
			_part(_box(Vector3(TAU * ax * k / n + 2.0, h, 10.0)), seat, Transform3D(b, p + Vector3(0, h * 0.5 - 1.0, 0)))
	# Banners: red and blue, gold laurels, hanging from the second tier.
	var gold := _mat(Color(1.0, 0.78, 0.3), 0.25, 0.9, 0.3)
	for i in 16:
		var a := TAU * i / 16.0 + 0.1
		var p := Vector3(cos(a) * (ax * 1.1 - 12.0), 50.0, sin(a) * (az * 1.1 - 12.0))
		var b := Basis.looking_at(-Vector3(p.x, 0, p.z).normalized(), Vector3.UP)
		var col := Color(0.75, 0.12, 0.12) if i % 2 == 0 else Color(0.12, 0.25, 0.65)
		_part(_box(Vector3(16.0, 44.0, 0.8)), _mat(col, 0.8), Transform3D(b, p + Vector3(0, 22.0, 0)))
		_part(_torus(5.0, 6.2), gold, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), p + Vector3(0, 30.0, 0) + b.z * 0.6))
		_part(_box(Vector3(18.0, 1.4, 1.4)), gold, Transform3D(b, p + Vector3(0, 44.5, 0)))
	# Statues on plinths along the floor's edge, fire bowls between them.
	var marble := _mat(Color(0.92, 0.9, 0.86), 0.5)
	var fire := _mat(Color(1.0, 0.55, 0.15), 0.4, 0.0, 4.0)
	for i in 10:
		var a := TAU * i / 10.0 + 0.31
		var p := Vector3(cos(a) * 190.0, 0, sin(a) * 165.0)
		if absf(p.z) < 120.0 and absf(p.x) < 160.0:
			continue
		var face := Basis.looking_at(-Vector3(p.x, 0, p.z).normalized(), Vector3.UP)
		_part(_box(Vector3(18.0, 16.0, 18.0)), stone, Transform3D(face, p + Vector3(0, 8.0, 0)))
		# A figure with a raised arm (a toga, a wreath held high).
		_part(_cyl(5.0, 30.0, 3.4, 10), marble, Transform3D(face, p + Vector3(0, 31.0, 0)))
		_part(_sphere(3.4, 10), marble, Transform3D(face, p + Vector3(0, 49.5, 0)))
		_part(_cyl(1.2, 18.0, 1.0, 6), marble, Transform3D(face * Basis(Vector3.FORWARD, 0.5), p + face.x * 6.0 + Vector3(0, 50.0, 0)))
		_part(_torus(2.4, 3.2), gold, Transform3D(face, p + face.x * 10.5 + Vector3(0, 58.5, 0)))
		var fb := p + face.x * 22.0
		_part(_cyl(1.2, 14.0, 1.6, 8), _mat(Color(0.3, 0.25, 0.2), 0.5, 0.6), Transform3D(Basis.IDENTITY, fb + Vector3(0, 7.0, 0)))
		_part(_cyl(5.0, 3.0, 3.0, 12), _mat(Color(0.35, 0.28, 0.22), 0.5, 0.6), Transform3D(Basis.IDENTITY, fb + Vector3(0, 15.0, 0)))
		_part(_cyl(0.3, 7.0, 3.6, 8), fire, Transform3D(Basis.IDENTITY, fb + Vector3(0, 19.5, 0)))
	# The grand stair up the north side, a column-flanked gate at its top.
	var st := Vector3(0, 0, -255.0)
	for k in 10:
		_part(_box(Vector3(90.0, 4.0 + k * 4.0, 8.0)), stone, Transform3D(Basis.IDENTITY, st + Vector3(0, (4.0 + k * 4.0) * 0.5, -k * 8.0)))
	for sx: float in [-1.0, 1.0]:
		_part(_cyl(4.0, 80.0, 3.6, 12), stone, Transform3D(Basis.IDENTITY, st + Vector3(sx * 40.0, 40.0 + 40.0, -80.0)))
	_part(_box(Vector3(100.0, 12.0, 12.0)), stone, Transform3D(Basis.IDENTITY, st + Vector3(0, 126.0, -80.0)))
	_label(TRACK_NAME.to_upper(), st + Vector3(0, 126.0, -73.8), Vector3(0, 0, 1), 900, Color(1.0, 0.85, 0.45), g)


## Trinity's bench props round the field stay out: just the team banners
## folded by the walls.
func _props(g0: Node) -> void:
	var _g := g0
	var hz := F.W * 0.5
	for sx: float in [-1.0, 1.0]:
		_part(_box(Vector3(6.0, 0.4, 3.0)), _mat(BLUE if sx < 0.0 else ORANGE, 0.7), Transform3D(Basis.IDENTITY, Vector3(sx * 30.0, 0.2, -(hz + 8.0))))
