extends "res://tools/build_soccar_trinity.gd"
## WheelBall arena 08: Mythic Bay Aquarium (Oct 23; Rauel's thumbnail,
## assets/ui/soccar/thumbs/mystic_aquarium.jpg). Calm deep-blue wonder:
## Trinity's field in a round hall walled with giant fish tanks: glowing
## water, coral and rock, swaying kelp, fish, rays and a whale shark gliding
## past, a glass dome overhead on steel ribs, warm lamps round the walk. A
## deep blue field. Scenery only (the field's shell is the arena).
## Run: godot --headless --path . --script res://tools/build_soccar_mystic.gd

const HALL_R := 230.0          # the tank wall's radius
const TANK_H := 150.0


func _configure() -> void:
	OUT = "res://scenes/soccar/mystic_aquarium.tscn"
	TRACK_ID = "soccar_mystic_aquarium"
	TRACK_NAME = "Mythic Bay Aquarium"
	ARENA = true
	USE_TERRAIN = false
	SUN = {"color": Color(0.8, 0.9, 1.0), "energy": 0.7, "rot": Vector3(-70, 160, 0)}
	SKY = {"top": Color(0.1, 0.3, 0.55), "horizon": Color(0.3, 0.55, 0.75), "ground": Color(0.05, 0.12, 0.2)}
	LOOK = {"sky": "kloppenheim_07_puresky", "warmth": 0.0, "haze": 0.0005, "min_sun": 60.0, "ambient": 0.55}
	FIELD = {"mat_a": Color(0.08, 0.2, 0.42), "mat_b": Color(0.1, 0.24, 0.48), "line": Color(1.0, 0.75, 0.35)}
	BOARDS = Color(0.85, 0.88, 0.92)
	GLASS = {"tint": Color(0.6, 0.85, 1.0)}


## The hall floor: polished dark tiles with a warm ring of lamps.
func _platform(g0: Node) -> void:
	var g := _group("Hall", g0)
	_part(_cyl(HALL_R + 10.0, 2.0, HALL_R + 10.0, 48), _tex_mat(Color(0.12, 0.16, 0.22), "stone", 0.04, 0.25, 0.2), Transform3D(Basis.IDENTITY, Vector3(0, -1.1, 0)))
	_part(_torus(HALL_R - 26.0, HALL_R - 22.0), _mat(Color(1.0, 0.7, 0.35), 0.3, 0.0, 2.5), Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0)))
	_light("HallBlueA", Vector3(-120, 60, 0), Color(0.3, 0.6, 1.0), 1.6, 160.0, g).shadow_enabled = false
	_light("HallBlueB", Vector3(120, 60, 0), Color(0.3, 0.6, 1.0), 1.6, 160.0, g).shadow_enabled = false


## The tanks all round, what swims in them, the dome.
func _stadium(g0: Node) -> void:
	var g := _group("Tanks", g0)
	var n := 40
	var water := _mat(Color(0.1, 0.45, 0.75), 0.1, 0.0, 0.9)
	var frame := _mat(Color(0.2, 0.22, 0.26), 0.4, 0.7)
	var sand := _mat(Color(0.75, 0.68, 0.5), 0.95)
	for i in n:
		var a := TAU * i / n
		var p := Vector3(cos(a) * HALL_R, 0, sin(a) * HALL_R)
		var b := Basis.looking_at(-Vector3(p.x, 0, p.z).normalized(), Vector3.UP)
		var seg := TAU * HALL_R / n + 1.0
		# The water (a lit panel behind the glass), the window frame, sand.
		_part(_box(Vector3(seg, TANK_H, 2.0)), water, Transform3D(b, p + b.z * 40.0 + Vector3(0, TANK_H * 0.5, 0)))
		_part(_box(Vector3(seg, 12.0, 42.0)), sand, Transform3D(b, p + b.z * 20.0 + Vector3(0, 6.0, 0)))
		_part(_box(Vector3(2.0, TANK_H, 3.0)), frame, Transform3D(b, p + b.x * (seg * 0.5) + Vector3(0, TANK_H * 0.5, 0)))
		if i % 2 == 0:
			_part(_box(Vector3(seg, 3.0, 3.0)), frame, Transform3D(b, p + Vector3(0, TANK_H, 0)))
	# Coral, rocks and kelp along the tank floors.
	var corals := [Color(1.0, 0.45, 0.4), Color(1.0, 0.75, 0.3), Color(0.75, 0.4, 1.0), Color(0.3, 0.9, 0.7)]
	var kelp := _mat(Color(0.2, 0.55, 0.3), 0.8)
	for k in 70:
		var a := TAU * k / 70.0 + rng.randf_range(-0.03, 0.03)
		var d := HALL_R + rng.randf_range(-36.0, -6.0) * -1.0
		var p := Vector3(cos(a) * d, 12.0, sin(a) * d)
		match k % 3:
			0: _part(_sphere(rng.randf_range(5.0, 11.0), 8), _mat(corals[k % corals.size()], 0.7), Transform3D(Basis.from_scale(Vector3(1, 0.7, 1)), p))
			1: _part(_box(Vector3(rng.randf_range(8, 16), rng.randf_range(6, 14), rng.randf_range(8, 16))), _mat(Color(0.35, 0.33, 0.3), 0.9), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p + Vector3(0, 3, 0)))
			_:
				var h := rng.randf_range(40.0, 100.0)
				_part(_box(Vector3(2.0, h, 0.6)), kelp, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.FORWARD, rng.randf_range(-0.1, 0.1)), p + Vector3(0, h * 0.5, 0)))
	# Fish: little schools, rays, and the whale shark.
	var fish_cols := [Color(1.0, 0.6, 0.15), Color(1.0, 0.9, 0.3), Color(0.3, 0.8, 1.0), Color(0.95, 0.95, 1.0)]
	for k in 60:
		var a := TAU * k / 60.0 + rng.randf_range(-0.05, 0.05)
		var d := HALL_R + rng.randf_range(8.0, 30.0)
		var p := Vector3(cos(a) * d, rng.randf_range(30.0, 130.0), sin(a) * d)
		var fb := Basis(Vector3.UP, a + PI * 0.5)
		var s := rng.randf_range(2.0, 4.0)
		var col: Color = fish_cols[k % fish_cols.size()]
		_part(_sphere(1.0, 8), _mat(col, 0.5), Transform3D(fb * Basis.from_scale(Vector3(0.6, 1.0, 2.0) * s), p))
		_part(_box(Vector3(0.3, 1.6, 1.0) * s), _mat(col, 0.5), Transform3D(fb, p + fb.z * 2.4 * s))
	var ray := _mat(Color(0.35, 0.38, 0.45), 0.6)
	for k in 4:
		var a := TAU * k / 4.0 + 0.6
		var p := Vector3(cos(a) * (HALL_R + 22.0), 80.0 + k * 12.0, sin(a) * (HALL_R + 22.0))
		_part(_sphere(1.0, 10), ray, Transform3D(Basis(Vector3.UP, a + PI * 0.5) * Basis.from_scale(Vector3(18.0, 2.0, 12.0)), p))
		_part(_box(Vector3(0.6, 0.6, 16.0)), ray, Transform3D(Basis(Vector3.UP, a + PI * 0.5), p + Basis(Vector3.UP, a + PI * 0.5) * Vector3(0, 0, 18.0)))
	var shark := _mat(Color(0.3, 0.38, 0.48), 0.6)
	var sa := 2.2
	var sp := Vector3(cos(sa) * (HALL_R + 24.0), 95.0, sin(sa) * (HALL_R + 24.0))
	var sb := Basis(Vector3.UP, sa + PI * 0.5)
	_part(_sphere(1.0, 12), shark, Transform3D(sb * Basis.from_scale(Vector3(9.0, 8.0, 34.0)), sp))
	_part(_box(Vector3(1.2, 14.0, 8.0)), shark, Transform3D(sb * Basis(Vector3.RIGHT, -0.4), sp + sb * Vector3(0, 9.0, 4.0)))
	_part(_box(Vector3(1.2, 18.0, 6.0)), shark, Transform3D(sb, sp + sb * Vector3(0, 0, 36.0)))
	for k in 30:
		_part(_sphere(0.9, 6), _mat(Color(0.9, 0.95, 1.0), 0.5), Transform3D(Basis.IDENTITY, sp + sb * Vector3(rng.randf_range(-7, 7), rng.randf_range(0, 7), rng.randf_range(-25, 25))))
	# The dome: steel ribs over the hall, glass between.
	var rib := _mat(Color(0.25, 0.27, 0.3), 0.4, 0.7)
	for k in 12:
		var a := TAU * k / 12.0
		var prev := Vector3(cos(a) * HALL_R, TANK_H, sin(a) * HALL_R)
		for j in range(1, 7):
			var t := float(j) / 6.0
			var r := HALL_R * cos(t * PI * 0.5)
			var q := Vector3(cos(a) * r, TANK_H + sin(t * PI * 0.5) * 110.0, sin(a) * r)
			_beam(prev, q, 1.6, rib, 6)
			prev = q
	for k in 4:
		var t := (k + 1) / 5.0
		var r := HALL_R * cos(t * PI * 0.5)
		_part(_torus(r - 1.2, r + 1.2), rib, Transform3D(Basis.IDENTITY, Vector3(0, TANK_H + sin(t * PI * 0.5) * 110.0, 0)))
	_label(TRACK_NAME.to_upper(), Vector3(0, TANK_H - 18.0, -HALL_R + 6.0), Vector3(0, 0, 1), 800, Color(1.0, 0.85, 0.5), g)


## A few lamps on posts round the walk.
func _props(g0: Node) -> void:
	var _g := g0
	for k in 10:
		var a := TAU * k / 10.0
		var p := Vector3(cos(a) * (HALL_R - 40.0), 0, sin(a) * (HALL_R - 40.0))
		_part(_cyl(0.8, 14.0, 0.6, 8), _mat(Color(0.2, 0.22, 0.26), 0.4, 0.7), Transform3D(Basis.IDENTITY, p + Vector3(0, 7.0, 0)))
		_part(_sphere(2.0, 10), _mat(Color(1.0, 0.8, 0.5), 0.3, 0.0, 3.0), Transform3D(Basis.IDENTITY, p + Vector3(0, 15.0, 0)))
