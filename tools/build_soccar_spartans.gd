extends "res://tools/build_soccar_trinity.gd"
## WheelBall arena 03: Spartan's Field (Oct 23; Rauel's thumbnail,
## assets/ui/soccar/thumbs/spartans_field.jpg). Finals night: Trinity's
## platform and stands under a dusky night sky, the floodlights on, and a
## championship stage round the field: steel truss gantries with lamps
## behind both goals, team-coloured light walls, a giant gold trophy on a
## plinth over the north stand, searchlight beams, palms on the skyline. A
## turf field. Scenery only (the field's shell is the arena).
## Run: godot --headless --path . --script res://tools/build_soccar_spartans.gd


func _configure() -> void:
	OUT = "res://scenes/soccar/spartans_field.tscn"
	TRACK_ID = "soccar_spartans_field"
	TRACK_NAME = "Spartan's Field"
	ARENA = true
	USE_TERRAIN = false
	SUN = {"color": Color(0.75, 0.8, 1.0), "energy": 0.55, "rot": Vector3(-50, 200, 0)}
	SKY = {"top": Color(0.05, 0.07, 0.16), "horizon": Color(0.35, 0.25, 0.4), "ground": Color(0.06, 0.07, 0.1)}
	LOOK = {"sky": "qwantani_dusk_2_puresky", "warmth": 0.0, "haze": 0.0004, "min_sun": 30.0, "ambient": 0.55}
	FIELD = {"mat_a": Color(0.17, 0.42, 0.16), "mat_b": Color(0.2, 0.47, 0.18), "line": Color(0.95, 0.96, 0.92)}
	BOARDS = Color(0.16, 0.17, 0.2)


## Trinity's stands, then the finals dressing.
func _stadium(g0: Node) -> void:
	super._stadium(g0)
	var g := _group("Finals", g0)
	var steel := _mat(Color(0.18, 0.19, 0.22), 0.4, 0.7)
	var lamp := _mat(Color(1.0, 0.95, 0.8), 0.3, 0.0, 5.0)
	var hx := F.L * 0.5 + F.GOAL_D + 30.0
	# Truss gantries behind both goals: two towers and a bridge, lamps on
	# the bridge, a light wall in the team's colour beneath.
	for sx: float in [-1.0, 1.0]:
		var team := BLUE if sx < 0.0 else ORANGE
		for sz: float in [-1.0, 1.0]:
			var base := Vector3(sx * hx, PLATFORM_Y, sz * 46.0)
			_truss(base, base + Vector3(0, 62.0, 0), 4.0, steel)
		_truss(Vector3(sx * hx, PLATFORM_Y + 62.0, -46.0), Vector3(sx * hx, PLATFORM_Y + 62.0, 46.0), 4.0, steel)
		for k in 7:
			var p := Vector3(sx * hx - sx * 2.6, PLATFORM_Y + 58.0, -36.0 + k * 12.0)
			_part(_cyl(1.6, 2.4, 1.2, 10), steel, Transform3D(Basis(Vector3.FORWARD, sx * PI * 0.5), p))
			_part(_cyl(1.25, 0.3, 1.25, 10), lamp, Transform3D(Basis(Vector3.FORWARD, sx * PI * 0.5), p - Vector3(sx * 1.3, 0, 0)))
		for k in 6:
			_part(_box(Vector3(1.0, 30.0, 12.0)), _mat(team, 0.4, 0.0, 1.5 if k % 2 == 0 else 0.6), Transform3D(Basis.IDENTITY, Vector3(sx * (hx + 3.0), PLATFORM_Y + 26.0, -33.0 + k * 13.2)))
	# The trophy over the north stand: a plinth, a gold cup with handles.
	var gold := _mat(Color(1.0, 0.78, 0.3), 0.2, 1.0, 0.35)
	var tp := Vector3(0, PLATFORM_Y + 140.0, -330.0)
	_part(_box(Vector3(40.0, 14.0, 40.0)), _mat(Color(0.1, 0.1, 0.12), 0.4, 0.3), Transform3D(Basis.IDENTITY, tp + Vector3(0, -7.0, 0)))
	_part(_cyl(14.0, 4.0, 10.0, 20), gold, Transform3D(Basis.IDENTITY, tp + Vector3(0, 2.0, 0)))
	_part(_cyl(3.0, 18.0, 3.0, 12), gold, Transform3D(Basis.IDENTITY, tp + Vector3(0, 13.0, 0)))
	_part(_cyl(8.0, 20.0, 22.0, 24), gold, Transform3D(Basis.IDENTITY, tp + Vector3(0, 32.0, 0)))
	_part(_cyl(22.5, 2.0, 22.5, 24), gold, Transform3D(Basis.IDENTITY, tp + Vector3(0, 43.0, 0)))
	for sx: float in [-1.0, 1.0]:
		var ring := _torus(6.0, 8.5)
		_part(ring, gold, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), tp + Vector3(sx * 24.0, 32.0, 0)))
	_light("TrophyLight", tp + Vector3(0, 30.0, 40.0), Color(1.0, 0.85, 0.6), 2.0, 90.0, g).shadow_enabled = false
	# Searchlight beams from behind the stands, leaning in.
	var beam := _mat(Color(0.55, 0.75, 1.0, 0.12), 0.0, 0.0, 1.2)
	beam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam.cull_mode = BaseMaterial3D.CULL_DISABLED
	for k in 6:
		var a := TAU * k / 6.0 + 0.4
		var foot := Vector3(cos(a) * 330.0, PLATFORM_Y + 30.0, sin(a) * 300.0)
		var tilt := Basis(Vector3(-sin(a), 0, cos(a)), 0.35 * (1.0 if k % 2 == 0 else -1.0))
		var cone := _mi("Searchlight%d" % k, _cyl(3.0, 420.0, 26.0, 10), beam, Transform3D(tilt, foot + tilt * Vector3(0, 210.0, 0)))
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_own(cone, g)
	# Palms on the skyline behind the stands.
	var trunk := _mat(Color(0.45, 0.35, 0.25), 0.9)
	var frond := _mat(Color(0.12, 0.25, 0.12), 0.9)
	for k in 14:
		var a := TAU * k / 14.0 + rng.randf_range(-0.1, 0.1)
		var p := Vector3(cos(a) * 470.0, PLATFORM_Y, sin(a) * 430.0)
		var h := rng.randf_range(70.0, 100.0)
		_part(_cyl(2.4, h, 1.6, 6), trunk, Transform3D(Basis(Vector3(sin(a), 0, -cos(a)), 0.08), p + Vector3(0, h * 0.5, 0)))
		for f in 6:
			var fa := TAU * f / 6.0
			_part(_box(Vector3(26.0, 0.8, 5.0)), frond, Transform3D(Basis(Vector3.UP, fa) * Basis(Vector3.FORWARD, -0.35), p + Vector3(0, h, 0) + Vector3(cos(fa), -0.4, -sin(fa)) * 11.0))


## A square truss from a to b: four chords and zigzag braces.
func _truss(a: Vector3, b: Vector3, w: float, mat: Material) -> void:
	var d := (b - a)
	var up := Vector3.UP if absf(d.normalized().y) < 0.9 else Vector3.RIGHT
	var x := d.cross(up).normalized() * (w * 0.5)
	var y := x.cross(d.normalized()).normalized() * (w * 0.5)
	var corners := [x + y, x - y, -x - y, -x + y]
	for c: Vector3 in corners:
		_beam(a + c, b + c, 0.35, mat, 6)
	var n := maxi(int(d.length() / w), 1)
	for i in n:
		var p0 := a + d * (float(i) / n)
		var p1 := a + d * (float(i + 1) / n)
		for k in 4:
			_beam(p0 + corners[k], p1 + corners[(k + 1) % 4], 0.22, mat, 4)
