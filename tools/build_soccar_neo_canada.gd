extends "res://tools/build_soccar_trinity.gd"
## WheelBall arena 06: Neo Canada (Oct 23; Rauel's thumbnail,
## assets/ui/soccar/thumbs/neo_canada.jpg). Late-night neon city: Trinity's
## field on a dark plaza ringed by steel gantries strung with neon, skyscraper
## towers lit pink, cyan and violet, a needle tower with a glowing pod, a big
## red maple-leaf sign and a city skyline behind. A dark violet field with
## cyan lines. Scenery only (the field's shell is the arena).
## Run: godot --headless --path . --script res://tools/build_soccar_neo_canada.gd

const NEON := [Color(1.0, 0.25, 0.7), Color(0.2, 0.85, 1.0), Color(0.65, 0.3, 1.0), Color(1.0, 0.55, 0.15)]


func _configure() -> void:
	OUT = "res://scenes/soccar/neo_canada.tscn"
	TRACK_ID = "soccar_neo_canada"
	TRACK_NAME = "Neo Canada"
	ARENA = true
	USE_TERRAIN = false
	SUN = {"color": Color(0.7, 0.75, 1.0), "energy": 0.35, "rot": Vector3(-40, 200, 0)}
	SKY = {"top": Color(0.03, 0.03, 0.1), "horizon": Color(0.25, 0.12, 0.35), "ground": Color(0.04, 0.04, 0.08)}
	LOOK = {"sky": "qwantani_moonrise_puresky", "warmth": 0.0, "haze": 0.0006, "min_sun": 25.0, "ambient": 0.4, "sky_energy": 0.3}
	FIELD = {"mat_a": Color(0.1, 0.07, 0.18), "mat_b": Color(0.13, 0.09, 0.22), "line": Color(0.3, 0.95, 1.0)}
	BOARDS = Color(0.1, 0.1, 0.14)
	GLASS = {"tint": Color(0.85, 0.6, 1.0)}


## A dark plaza with a neon edge, the wet street below.
func _platform(g0: Node) -> void:
	var g := _group("Plaza", g0)
	var m := 18.0
	var w := F.L + F.GOAL_D * 2.0 + m * 2.0
	var d := F.W + m * 2.0
	_part(_box(Vector3(w, 4.0, d)), _tex_mat(Color(0.12, 0.12, 0.15), "asphalt", 0.06, 0.25, 0.3), Transform3D(Basis.IDENTITY, Vector3(0, -2.05, 0)))
	for s: float in [-1.0, 1.0]:
		_part(_box(Vector3(w, 0.5, 0.6)), _mat(NEON[1], 0.3, 0.0, 3.0), Transform3D(Basis.IDENTITY, Vector3(0, 0.1, s * d * 0.5)))
		_part(_box(Vector3(0.6, 0.5, d)), _mat(NEON[0], 0.3, 0.0, 3.0), Transform3D(Basis.IDENTITY, Vector3(s * w * 0.5, 0.1, 0)))
	_part(_box(Vector3(1600, 1.0, 1600)), _tex_mat(Color(0.08, 0.08, 0.1), "asphalt", 0.02, 0.2, 0.4), Transform3D(Basis.IDENTITY, Vector3(0, -40.0, 0)))
	_light("PlazaPink", Vector3(-60, 30, 0), NEON[0], 1.4, 110.0, g).shadow_enabled = false
	_light("PlazaCyan", Vector3(60, 30, 0), NEON[1], 1.4, 110.0, g).shadow_enabled = false


## The gantries round the plaza, the towers, the needle and the leaf sign.
func _stadium(g0: Node) -> void:
	var g := _group("City", g0)
	var steel := _mat(Color(0.12, 0.12, 0.15), 0.4, 0.7)
	# Gantries: posts round the plaza, a beam along the top, neon tubes.
	var hx := F.L * 0.5 + F.GOAL_D + 22.0
	var hz := F.W * 0.5 + 22.0
	for s: float in [-1.0, 1.0]:
		for k in 7:
			var x := -hx + k * hx / 3.0
			_part(_box(Vector3(2.0, 40.0, 2.0)), steel, Transform3D(Basis.IDENTITY, Vector3(x, 20.0, s * hz)))
		_part(_box(Vector3(hx * 2.0, 3.0, 3.0)), steel, Transform3D(Basis.IDENTITY, Vector3(0, 40.0, s * hz)))
		_part(_box(Vector3(hx * 2.0, 0.6, 0.6)), _mat(NEON[1 if s < 0.0 else 0], 0.3, 0.0, 3.5), Transform3D(Basis.IDENTITY, Vector3(0, 38.0, s * (hz - 1.8))))
		for k in 4:
			var z := -hz + (k + 0.5) * hz / 2.0
			_part(_box(Vector3(2.0, 32.0, 2.0)), steel, Transform3D(Basis.IDENTITY, Vector3(s * hx, 16.0, z)))
		# A screen on each end with a neon frame.
		var sc := Vector3(s * (hx + 3.0), 22.0, 0)
		_part(_box(Vector3(1.0, 24.0, 44.0)), _mat(Color(0.05, 0.05, 0.08), 0.3), Transform3D(Basis.IDENTITY, sc))
		_part(_box(Vector3(1.2, 20.0, 40.0)), _mat(NEON[2] if s < 0.0 else NEON[3], 0.3, 0.0, 1.6), Transform3D(Basis.IDENTITY, sc + Vector3(-s * 0.2, 0, 0)))
	# Skyscrapers all round, lit windows in neon bands.
	var glass := _mat(Color(0.06, 0.07, 0.12), 0.2, 0.6)
	for i in 30:
		var a := TAU * i / 30.0 + rng.randf_range(-0.05, 0.05)
		var dist := rng.randf_range(260.0, 520.0)
		var p := Vector3(cos(a) * dist, -40.0, sin(a) * dist * 0.9)
		var w := rng.randf_range(34.0, 60.0)
		var h := rng.randf_range(140.0, 420.0)
		var b := Basis(Vector3.UP, a + rng.randf_range(-0.3, 0.3))
		_part(_box(Vector3(w, h, w)), glass, Transform3D(b, p + Vector3(0, h * 0.5, 0)))
		var col: Color = NEON[i % NEON.size()]
		var lit := _mat(col, 0.3, 0.0, 1.8)
		var bands := int(h / 28.0)
		for k in bands:
			if (k + i) % 3 == 0:
				continue
			_part(_box(Vector3(w + 0.6, 2.0, w + 0.6)), lit, Transform3D(b, p + Vector3(0, 14.0 + k * 28.0, 0)))
		if i % 4 == 0:
			_part(_cyl(0.6, 30.0, 0.2, 6), steel, Transform3D(Basis.IDENTITY, p + Vector3(0, h + 15.0, 0)))
			_part(_sphere(1.6, 8), _mat(Color(1.0, 0.2, 0.2), 0.3, 0.0, 5.0), Transform3D(Basis.IDENTITY, p + Vector3(0, h + 30.0, 0)))
	# The needle tower behind the north side: a tall shaft, the pod, a spire.
	var nt := Vector3(80.0, -40.0, -420.0)
	var conc := _mat(Color(0.55, 0.55, 0.6), 0.6)
	_part(_cyl(14.0, 420.0, 6.0, 12), conc, Transform3D(Basis.IDENTITY, nt + Vector3(0, 210.0, 0)))
	_part(_cyl(22.0, 26.0, 26.0, 16), conc, Transform3D(Basis.IDENTITY, nt + Vector3(0, 352.0, 0)))
	_part(_cyl(27.0, 6.0, 27.0, 16), _mat(NEON[0], 0.3, 0.0, 3.0), Transform3D(Basis.IDENTITY, nt + Vector3(0, 352.0, 0)))
	_part(_cyl(3.0, 140.0, 0.6, 8), _mat(Color(0.75, 0.75, 0.8), 0.3, 0.8), Transform3D(Basis.IDENTITY, nt + Vector3(0, 490.0, 0)))
	_part(_cyl(5.0, 3.0, 5.0, 12), _mat(NEON[0], 0.3, 0.0, 4.0), Transform3D(Basis.IDENTITY, nt + Vector3(0, 450.0, 0)))
	# The maple-leaf sign over the south gantry: a red neon leaf in a frame.
	var sign_c := Vector3(-60.0, 80.0, hz + 30.0)
	var red := _mat(Color(1.0, 0.15, 0.2), 0.3, 0.0, 3.5)
	_part(_box(Vector3(70.0, 70.0, 1.0)), _mat(Color(0.06, 0.05, 0.08), 0.4), Transform3D(Basis.IDENTITY, sign_c))
	for e: Array in [[Vector3(0, 0, 0), Vector3(28, 2, 2), 0.0], [Vector3(0, 0, 0), Vector3(28, 2, 2), PI * 0.5],
			[Vector3(-8, 10, 0), Vector3(16, 2, 2), PI * 0.3], [Vector3(8, 10, 0), Vector3(16, 2, 2), -PI * 0.3],
			[Vector3(-12, -2, 0), Vector3(14, 2, 2), -PI * 0.18], [Vector3(12, -2, 0), Vector3(14, 2, 2), PI * 0.18],
			[Vector3(0, -22, 0), Vector3(2, 14, 2), 0.0]]:
		_part(_box(e[1]), red, Transform3D(Basis(Vector3.BACK, float(e[2])), sign_c + (e[0] as Vector3) + Vector3(0, 6, -1.2)))
	_part(_box(Vector3(72.0, 1.6, 1.6)), _mat(NEON[1], 0.3, 0.0, 3.0), Transform3D(Basis.IDENTITY, sign_c + Vector3(0, 35.0, -1.0)))
	_part(_box(Vector3(72.0, 1.6, 1.6)), _mat(NEON[1], 0.3, 0.0, 3.0), Transform3D(Basis.IDENTITY, sign_c + Vector3(0, -35.0, -1.0)))
	_label(TRACK_NAME.to_upper(), sign_c + Vector3(0, -28.0, -1.6), Vector3(0, 0, -1), 700, Color(0.6, 0.95, 1.0), g)
	for s: float in [-1.0, 1.0]:
		_part(_box(Vector3(2.0, 120.0, 2.0)), steel, Transform3D(Basis.IDENTITY, sign_c + Vector3(s * 30.0, -40.0, 2.0)))


## A few street things on the plaza: neon bollards, a vending kiosk.
func _props(g0: Node) -> void:
	var _g := g0
	var hz := F.W * 0.5
	for k in 8:
		var x := -70.0 + k * 20.0
		for s: float in [-1.0, 1.0]:
			_part(_cyl(0.8, 3.0, 0.8, 8), _mat(Color(0.12, 0.12, 0.15), 0.4, 0.6), Transform3D(Basis.IDENTITY, Vector3(x, 1.5, s * (hz + 12.0))))
			_part(_cyl(0.85, 0.6, 0.85, 8), _mat(NEON[k % 2], 0.3, 0.0, 3.0), Transform3D(Basis.IDENTITY, Vector3(x, 2.8, s * (hz + 12.0))))
	var kc := Vector3(F.L * 0.5 + 10.0, 0, -(hz + 10.0))
	_part(_box(Vector3(6.0, 7.0, 4.0)), _mat(Color(0.15, 0.12, 0.2), 0.4), Transform3D(Basis.IDENTITY, kc + Vector3(0, 3.5, 0)))
	_part(_box(Vector3(5.0, 4.0, 0.2)), _mat(NEON[2], 0.3, 0.0, 2.0), Transform3D(Basis.IDENTITY, kc + Vector3(0, 4.0, 2.05)))
