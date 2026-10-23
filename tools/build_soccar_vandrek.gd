extends "res://tools/build_soccar_trinity.gd"
## WheelBall arena 09: VanDrek Observatory (Oct 23; Rauel's thumbnail,
## assets/ui/soccar/thumbs/vandrek_observatory.jpg). Quiet sci-fi wonder at
## night: Trinity's field on the observatory floor under a glass dome on
## brass ribs, the great telescope on its mount aimed through the slit,
## planets hanging from the dome, glowing star charts round the walls,
## brass rails and warm lamps. A navy field with gold lines. Scenery only
## (the field's shell is the arena).
## Run: godot --headless --path . --script res://tools/build_soccar_vandrek.gd

const HALL_R := 210.0
const WALL_H := 70.0


func _configure() -> void:
	OUT = "res://scenes/soccar/vandrek_observatory.tscn"
	TRACK_ID = "soccar_vandrek_observatory"
	TRACK_NAME = "VanDrek Observatory"
	ARENA = true
	USE_TERRAIN = false
	SUN = {"color": Color(0.7, 0.75, 1.0), "energy": 0.4, "rot": Vector3(-55, 210, 0)}
	SKY = {"top": Color(0.02, 0.03, 0.08), "horizon": Color(0.12, 0.12, 0.25), "ground": Color(0.04, 0.04, 0.06)}
	# (Oct 23, Rauel: "a bit dark": a full moon high over the open dome, its
	# light steep through it (the sun light comes from the moon), more fill,
	# a lighter field.)
	LOOK = {"sky": "qwantani_moonrise_puresky", "warmth": 0.0, "haze": 0.0003, "min_sun": 62.0, "ambient": 0.85, "sky_energy": 0.14, "sun_energy": 1.5}
	FIELD = {"mat_a": Color(0.13, 0.2, 0.48), "mat_b": Color(0.16, 0.24, 0.55), "line": Color(1.0, 0.8, 0.38)}
	BOARDS = Color(0.12, 0.13, 0.2)


## The floor: dark stone with a gold compass ring.
func _platform(g0: Node) -> void:
	var g := _group("Floor", g0)
	_part(_cyl(HALL_R + 6.0, 2.0, HALL_R + 6.0, 48), _tex_mat(Color(0.26, 0.26, 0.34), "stone", 0.04, 0.4, 0.2), Transform3D(Basis.IDENTITY, Vector3(0, -1.1, 0)))
	var gold := _mat(Color(1.0, 0.78, 0.35), 0.3, 0.9, 0.6)
	_part(_torus(HALL_R - 34.0, HALL_R - 31.0), gold, Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0)))
	_part(_torus(HALL_R - 46.0, HALL_R - 44.5), gold, Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0)))
	_light("LampWarmA", Vector3(-100, 40, 60), Color(1.0, 0.8, 0.55), 1.3, 140.0, g).shadow_enabled = false
	_light("LampWarmB", Vector3(100, 40, -60), Color(1.0, 0.8, 0.55), 1.3, 140.0, g).shadow_enabled = false
	# A cool moonlit fill everywhere: the night sky is too dark to give any
	# (ambient light here is mostly a set colour, not the sky's).
	var we := _root.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we:
		we.environment.ambient_light_sky_contribution = 0.3
		we.environment.ambient_light_color = Color(0.6, 0.66, 0.9)
		we.environment.ambient_light_energy = 1.1
	# Moonlight pooling on the field (the sky's too dark to light it alone).
	for x: float in [-35.0, 35.0]:
		_light("Moonglow", Vector3(x, 70, 0), Color(0.78, 0.85, 1.0), 2.2, 150.0, g).shadow_enabled = false


## The walls with star charts, the dome, the telescope, the planets.
func _stadium(g0: Node) -> void:
	var g := _group("Observatory", g0)
	_moon(g)
	var wall := _tex_mat(Color(0.2, 0.18, 0.24), "stone", 0.03, 0.8)
	var brass := _mat(Color(0.85, 0.62, 0.3), 0.3, 0.9)
	var chart := _mat(Color(0.12, 0.18, 0.45), 0.4, 0.0, 0.8)
	var ink := _mat(Color(1.0, 0.82, 0.45), 0.3, 0.0, 1.8)
	var n := 36
	for i in n:
		var a := TAU * i / n
		var p := Vector3(cos(a) * HALL_R, 0, sin(a) * HALL_R)
		var b := Basis.looking_at(-Vector3(p.x, 0, p.z).normalized(), Vector3.UP)
		var seg := TAU * HALL_R / n + 1.0
		_part(_box(Vector3(seg, WALL_H, 6.0)), wall, Transform3D(b, p + Vector3(0, WALL_H * 0.5, 0)))
		_part(_box(Vector3(2.0, WALL_H, 2.0)), brass, Transform3D(b, p + b.x * (seg * 0.5) + b.z * -3.2 + Vector3(0, WALL_H * 0.5, 0)))
		if i % 3 == 0:
			# A star chart: a lit panel, its circles and the constellation lines.
			var c := p + b.z * -3.4 + Vector3(0, 34.0, 0)
			_part(_box(Vector3(seg * 2.2, 40.0, 0.4)), chart, Transform3D(b, c))
			_part(_torus(14.0, 14.8), ink, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), c + b.z * -0.4))
			_part(_torus(8.0, 8.6), ink, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), c + b.z * -0.4))
			for k in 4:
				var q0 := Vector3(rng.randf_range(-12, 12), rng.randf_range(-14, 14), 0)
				var q1 := Vector3(rng.randf_range(-12, 12), rng.randf_range(-14, 14), 0)
				_beam(c + b * q0 + b.z * -0.6, c + b * q1 + b.z * -0.6, 0.25, ink, 4)
				_part(_sphere(0.9, 6), ink, Transform3D(Basis.IDENTITY, c + b * q0 + b.z * -0.7))
	_part(_torus(HALL_R - 3.5, HALL_R + 3.5), brass, Transform3D(Basis.IDENTITY, Vector3(0, WALL_H, 0)))
	# The dome: brass ribs and rings; the night sky shows between (no glass:
	# the panes would only grey it).
	for k in 16:
		var a := TAU * k / 16.0
		var prev := Vector3(cos(a) * HALL_R, WALL_H, sin(a) * HALL_R)
		for j in range(1, 8):
			var t := float(j) / 7.0
			var r := HALL_R * cos(t * PI * 0.5)
			var q := Vector3(cos(a) * r, WALL_H + sin(t * PI * 0.5) * 150.0, sin(a) * r)
			_beam(prev, q, 1.4, brass, 6)
			prev = q
	for k in 5:
		var t := (k + 1) / 6.0
		var r := HALL_R * cos(t * PI * 0.5)
		_part(_torus(r - 1.0, r + 1.0), brass, Transform3D(Basis.IDENTITY, Vector3(0, WALL_H + sin(t * PI * 0.5) * 150.0, 0)))
	# The great telescope on its mount behind the north side, aimed up.
	var white := _mat(Color(0.92, 0.92, 0.9), 0.35, 0.3)
	var tm := Vector3(-40.0, 0, -150.0)
	_part(_cyl(18.0, 30.0, 14.0, 16), _mat(Color(0.3, 0.3, 0.36), 0.5, 0.6), Transform3D(Basis.IDENTITY, tm + Vector3(0, 15.0, 0)))
	_part(_box(Vector3(10.0, 50.0, 10.0)), brass, Transform3D(Basis.IDENTITY, tm + Vector3(0, 55.0, 0)))
	var tb := Basis(Vector3.UP, 0.4) * Basis(Vector3.RIGHT, 0.75)
	var tc := tm + Vector3(0, 82.0, 0)
	_part(_cyl(13.0, 140.0, 11.0, 20), white, Transform3D(tb, tc + tb * Vector3(0, 30.0, 0)))
	for k in 4:
		_part(_cyl(14.5, 4.0, 14.5, 20), brass, Transform3D(tb, tc + tb * Vector3(0, -30.0 + k * 34.0, 0)))
	_part(_cyl(11.0, 3.0, 11.0, 20), _mat(Color(0.2, 0.4, 0.8), 0.1, 0.4, 1.2), Transform3D(tb, tc + tb * Vector3(0, 100.5, 0)))
	_part(_cyl(5.0, 30.0, 5.0, 12), white, Transform3D(tb, tc + tb * Vector3(14.0, -10.0, 0)))
	# Planets hanging from the dome on thin rods.
	var planets := [[Vector3(110, 150, 60), 22.0, Color(0.95, 0.6, 0.3)], [Vector3(-120, 170, 70), 14.0, Color(0.35, 0.55, 0.95)],
		[Vector3(60, 185, -80), 10.0, Color(0.85, 0.35, 0.25)], [Vector3(-60, 140, 120), 8.0, Color(0.85, 0.85, 0.8)]]
	for e: Array in planets:
		var c: Vector3 = e[0]
		var r: float = e[1]
		_part(_sphere(r, 16), _mat(e[2], 0.6, 0.0, 0.25), Transform3D(Basis.IDENTITY, c))
		_beam(c + Vector3(0, r, 0), Vector3(c.x, 212.0, c.z), 0.25, brass, 4)
	var ring_p: Vector3 = (planets[0] as Array)[0]
	_part(_torus(30.0, 38.0), _mat(Color(0.95, 0.8, 0.55, 0.8), 0.5), Transform3D(Basis(Vector3.FORWARD, 0.35) * Basis.from_scale(Vector3(1, 0.05, 1)), ring_p))
	_label(TRACK_NAME.to_upper(), Vector3(0, WALL_H - 10.0, HALL_R - 4.0), Vector3(0, 0, -1), 800, Color(1.0, 0.82, 0.45), g)


## Brass rails round the floor's ring.
func _props(g0: Node) -> void:
	var _g := g0
	var brass := _mat(Color(0.85, 0.62, 0.3), 0.3, 0.9)
	var r := HALL_R - 40.0
	for k in 24:
		var a := TAU * k / 24.0
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		_part(_cyl(0.5, 6.0, 0.5, 6), brass, Transform3D(Basis.IDENTITY, p + Vector3(0, 3.0, 0)))
	_part(_torus(r - 0.4, r + 0.4), brass, Transform3D(Basis.IDENTITY, Vector3(0, 6.0, 0)))


## The full moon, big, right where the light comes from (the sun light here
## is the moonlight: its direction from SUN.rot's yaw and LOOK.min_sun).
func _moon(g: Node) -> void:
	var el := deg_to_rad(float(LOOK.min_sun))
	var yaw := deg_to_rad(float(SUN.rot.y))
	var to_light := Basis.from_euler(Vector3(-el, yaw, 0)) * Vector3(0, 0, 1)   # (back along the light)
	var c := to_light * 1500.0
	var moon := _mat(Color(0.92, 0.92, 0.88), 0.9, 0.0, 1.6)
	moon.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var m := _mi("Moon", _sphere(150.0, 32), moon, Transform3D(Basis.IDENTITY, c))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(m, g)
	# Its maria: darker patches on the side facing us.
	var mare := _mat(Color(0.62, 0.62, 0.6), 0.9)
	mare.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var face := -to_light
	var side := face.cross(Vector3.UP).normalized()
	var up := side.cross(face).normalized()
	for e: Array in [[Vector2(-40, 50), 46.0], [Vector2(35, 30), 34.0], [Vector2(10, -45), 52.0], [Vector2(-55, -20), 26.0]]:
		var o: Vector2 = e[0]
		var p := c + side * o.x + up * o.y + face * (sqrt(150.0 * 150.0 - o.length_squared()) + 2.0)
		var d := _mi("Mare", _sphere(float(e[1]), 16), mare, Transform3D(Basis.looking_at(-(p - c).normalized(), Vector3.UP) * Basis.from_scale(Vector3(1, 1, 0.08)), p))
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_own(d, g)
