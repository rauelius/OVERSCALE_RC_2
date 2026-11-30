extends "res://tools/concept_kit.gd"
## Battlesville arena 6: Flurry Ridge, "The Drop Zone" (Rauel's Battlesville
## doc, arena 6; concept-art direction A6). A ruined ski hill after a winter
## storm; the mountain falls from the summit in the west (x -190) to the
## base in the east (x 150), z south:
##   the summit (y ~24, x -190..-152): a narrow snowfield along the top with
##     the ski-patrol hut (health), the broken lift terminal (a snapped,
##     sparking cable), the Drop Zone gate (turbo) and the run signs
##   the Drop Zone (north edge, z -88..-74): the icy chute off the summit,
##     its turn shelf with the bail-out to the main-slope shelf, the
##     commitment run, the lip, the lethal gorge, and the marked, lit snow
##     pile beside the lodge (its roof). Missing it is the gorge wall. The
##     north side is the outer cliff (lethal, a broken trail fence)
##   the main slope (z -68..-12): the upper run, the shelf (a spawn, turbo,
##     timber huts, the glowing ice slick), the lower run (moguls, fallen
##     pines, rocks, ice, an avalanche strip) down to the access-road
##     junction at the foot
##   the lift ridge (z -12..6): a raised spine under the dead chairlift, two
##     reinforced tower platforms (the special charge up the flagged ramp,
##     the drop back to the crest the fallback)
##   the black diamond (south, x -150..-82): steep, narrow glades between
##     pine stands, dark rocks (contact damage), powder, its own avalanche
##   the terrain park (x -80..-22, south): kickers with flags, fun boxes
##     (weapons on one), rails, the snowmaking line (steam), the half-buried
##     snowcat (it smokes, then blows)
##   the access road (south edge): plowed, from the base along the foot and
##     the lower road up three sheltered switchbacks to the summit, so every
##     car gets back up without the chute
##   the base (x -15..150): the boarded lodge (open front deck, dark hall
##     with the fireplace and loose ceiling, the corridor, the rear room with
##     health and the rear door; the roof reached from the snow pile and the
##     service ramp), the base lift terminal, the giant snowman, the frozen
##     snowmaking pond (thin ice: lethal; the shore, the dock and the pump
##     house always safe), the cracked parking lot (plows, buses, cars)
## Spawns: the summit hut's side pad, the main-slope shelf, the terrain-park
## entrance, the base parking. The doc's 180 x 90 m at about 1.9x: 340 x 184.
## Run: godot --headless --path . --script res://tools/build_battle_powder_ridge.gd

const X0 := -190.0
const X1 := 150.0
const Z0 := -92.0
const Z1 := 92.0
const TX0 := -270.0
const TX1 := 230.0
const TDX := 0.5
const CHUTE_Z := -81.0
const CHUTE_HW := 7.0
const LIP_X := -57.0
const KICK_H := 1.6
const GORGE_Y := -14.0
const PILE_W := -22.0       # the pile's west face (the gorge's far wall)
const PILE_E := 10.0        # it meets the lodge roof
const PILE_TOP := 9.0
const ROOF_Y := 7.5
const FLOOR_Y := 1.2
const LODGE := Rect2(10, -90, 50, 30)       # x 10..60, z -90..-60
const POND_C := Vector2(98, 4)
const POND_R := Vector2(38, 30)
const LOT := Rect2(14, 50, 106, 40)         # the parking: x 14..120, z 50..90
const RIDGE_Z := -3.0
const FOOT_X := -9.0                        # the foot road

var _pm := PackedFloat32Array()   # the main slope's profile along x
var _pb := PackedFloat32Array()   # the south runs' (black diamond, park)
var _pc := PackedFloat32Array()   # the Drop Zone chute's
var TOP := 24.0
var _benches: Array = []          # [points (x, y, z), half width, reach, bbox]
var _thin: Array[Vector3] = []    # thin ice: x, z, radius

var snow_m: Material
var snow_dark: Material
var ice_m: Material
var glow_ice: Material
var asphalt: Material
var granite: Material
var dark_rock: Material
var steel: Material
var red: Material
var white: Material
var yellow: Material
var black: Material
var orange: Material
var amber: Material
var blue_glow: Material
var timber: Array = []


func _configure() -> void:
	OUT = "res://scenes/battle/powder_ridge.tscn"
	TRACK_ID = "battle_powder_ridge"
	TRACK_NAME = "Flurry Ridge"
	ARENA = true
	USE_TERRAIN = true
	HORIZON = false
	# (under 65536 points: the ground mesh keeps 16-bit indices)
	GRID_X0 = -310.0
	GRID_X1 = 280.0
	GRID_Z0 = -210.0
	GRID_Z1 = 210.0
	CELL = 2.0
	TERRAIN_SURFACE = "snow"
	TERRAIN_PARAMS = {"volcano": Vector2(9999, 9999), "lake": Vector3(9999, 9999, 1),
		"grass_a": Color(0.93, 0.95, 1.0), "grass_b": Color(0.84, 0.88, 0.96),
		"rock_a": Color(0.5, 0.5, 0.55), "rock_b": Color(0.3, 0.3, 0.34)}
	SUN = {"color": Color(1.0, 0.95, 0.88), "energy": 1.2, "rot": Vector3(-30, 62, 0)}
	SKY = {"top": Color(0.42, 0.56, 0.78), "horizon": Color(0.8, 0.85, 0.92), "ground": Color(0.75, 0.78, 0.85)}
	LOOK = {"sky": "horn_koppe_snow", "sky_energy": 1.0, "warmth": 0.25, "min_sun": 22.0, "haze": 0.0012,
		"saturation": 1.1, "ao": 2.2, "sun_energy": 1.5, "ambient": 0.75}
	_tables()
	_bench_list()


# ================================================================ the ground
func _ss(a: float, b: float, x: float) -> float:
	var t := clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _grade(segs: Array, x: float) -> float:
	var g: float = segs[0][1]
	for k in range(1, segs.size()):
		var xk: float = segs[k][0]
		g += (float(segs[k][1]) - float(segs[k - 1][1])) * _ss(xk - 6.0, xk + 6.0, x)
	return g


## A height profile along x from grades (dy/dx from each x on), starting at
## `top` in the far west.
func _table(segs: Array, top: float) -> PackedFloat32Array:
	var n := int((TX1 - TX0) / TDX) + 1
	var t := PackedFloat32Array()
	t.resize(n)
	var y := top
	for i in n:
		t[i] = y
		y += _grade(segs, TX0 + (i + 0.5) * TDX) * TDX
	return t


func _at(t: PackedFloat32Array, x: float) -> float:
	var f := clampf((x - TX0) / TDX, 0.0, t.size() - 1.001)
	var i := int(f)
	return lerpf(t[i], t[i + 1], f - i)


func _tables() -> void:
	var main := [[TX0, 0.0], [-156.0, -0.235], [-118.0, -0.04], [-96.0, -0.19], [-30.0, -0.06], [-12.0, 0.0]]
	_pm = _table(main, 0.0)
	var off := 0.4 - _at(_pm, 200.0)
	for i in _pm.size():
		_pm[i] += off
	TOP = _at(_pm, -220.0)
	# (the south runs drop as far, steeper at the top, no shelf)
	var g2 := ((TOP - 0.4) - 0.21 * 76.0) / 58.0
	_pb = _table([[TX0, 0.0], [-156.0, -0.21], [-80.0, -g2], [-22.0, 0.0]], TOP)
	_pc = _table([[TX0, 0.0], [-150.0, -0.30], [-118.0, -0.03], [-100.0, -0.06], [-58.0, 0.0]], TOP)


## The mountain before the roads are cut in.
func _natural(x: float, z: float) -> float:
	var pm := _at(_pm, x)
	var pb := _at(_pb, x) - 0.08 * maxf(z - 30.0, 0.0) * _ss(-80.0, -100.0, x)
	var h := lerpf(pm, pb, _ss(-8.0, 8.0, z))
	# The switchback face under the summit's south end.
	var face := 20.4 - 0.2 * (z - 48.0) - 0.03 * (x + 156.0)
	h = lerpf(h, face, _ss(-126.0, -136.0, x) * _ss(36.0, 46.0, z))
	# Moguls on the main slope's lower run and down the black diamond.
	var mog := _ss(-96.0, -88.0, x) * (1.0 - _ss(-48.0, -40.0, x)) * _ss(-66.0, -60.0, z) * (1.0 - _ss(-26.0, -20.0, z))
	mog += _ss(-146.0, -138.0, x) * (1.0 - _ss(-96.0, -88.0, x)) * _ss(10.0, 16.0, z) * (1.0 - _ss(36.0, 42.0, z)) * 1.2
	h += 0.26 * sin(x * 0.8 + z * 0.25) * sin(z * 0.9 - x * 0.15) * mog
	# A little unevenness on the mountain (the base stays flat).
	h += _noise(x * 1.7, z * 1.7) * 0.22 * (1.0 - _ss(-24.0, -10.0, x))
	return h


## Benches cut into the slope: [points (x, y, z)], half width, bank reach.
func _bench(pts: Array, hw: float, reach: float) -> void:
	var pk := PackedVector3Array(pts)
	var lo := Vector2(INF, INF)
	var hi := -lo
	for p in pk:
		lo = lo.min(Vector2(p.x, p.z))
		hi = hi.max(Vector2(p.x, p.z))
	var m := hw + reach
	_benches.append([pk, hw, reach, Rect2(lo - Vector2(m, m), hi - lo + Vector2(m, m) * 2.0)])


func _arc(c: Vector2, r: float, a0: float, a1: float, y0: float, y1: float, steps := 8) -> Array:
	var out: Array = []
	for i in steps + 1:
		var t := float(i) / steps
		var a := deg_to_rad(lerpf(a0, a1, t))
		out.append(Vector3(c.x + cos(a) * r, lerpf(y0, y1, t), c.y + sin(a) * r))
	return out


## The road and the chute (also used for the draped asphalt and ice).
var ROADS := {}

func _bench_list() -> void:
	var chute: Array = []
	var x := -162.0
	while x <= LIP_X + 0.01:
		chute.append(Vector3(x, _at(_pc, x), CHUTE_Z))
		x += 3.0
	_bench(chute, CHUTE_HW, 5.0)
	ROADS["lower"] = [Vector3(-12, 0.8, 84), Vector3(-60, 5.4, 84), Vector3(-110, 10.0, 84)]
	ROADS["legA"] = [Vector3(-110, 10.0, 84), Vector3(-172, 14.0, 84)]
	ROADS["w1"] = _arc(Vector2(-172, 75), 9.0, 90.0, 270.0, 14.0, 14.6)
	ROADS["legB"] = [Vector3(-172, 14.6, 66), Vector3(-140, 17.8, 66)]
	ROADS["e1"] = _arc(Vector2(-140, 57), 9.0, 90.0, -90.0, 17.8, 18.4)
	ROADS["legC"] = [Vector3(-140, 18.4, 48), Vector3(-164, 22.0, 48), Vector3(-172, 23.2, 40), Vector3(-174, TOP, 30)]
	var foot: Array = []
	var z := -44.0
	while z <= 84.01:
		foot.append(Vector3(FOOT_X, _natural(FOOT_X, z), z))
		z += 8.0
	ROADS["foot"] = foot
	for k in ROADS:
		_bench(ROADS[k], 5.5 if k == "lower" or k == "foot" else 5.0, 8.0)
	# The terrain-park entrance's spawn pad.
	var py := _natural(-90.0, 24.0)
	_bench([Vector3(-95, py, 24), Vector3(-86, py, 24)], 5.0, 7.0)


func _bench_h(x: float, z: float, h: float) -> float:
	var wsum := 1.0
	var hsum := h
	var p2 := Vector2(x, z)
	for b in _benches:
		var bb: Rect2 = b[3]
		if not bb.has_point(p2):
			continue
		var pts: PackedVector3Array = b[0]
		var hw: float = b[1]
		var reach: float = b[2]
		var best := INF
		var by := 0.0
		for i in pts.size() - 1:
			var a := pts[i]
			var c := pts[i + 1]
			var ab := Vector2(c.x - a.x, c.z - a.z)
			var ap := Vector2(x - a.x, z - a.z)
			var t := clampf(ap.dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
			var d := (ap - ab * t).length()
			if d < best:
				best = d
				by = lerpf(a.y, c.y, t)
		var de := maxf(best - hw, 0.0)
		if de >= reach:
			continue
		if de < 0.02:
			return by
		var w := pow(1.0 - _ss(0.0, reach, de), 2.0) * pow(reach / de, 2.0)
		wsum += w
		hsum += w * by
	return hsum / wsum


## The ridge between the chute and the main slope, the lift ridge, the
## gorge, the pond, and the edges.
func _carve(x: float, z: float, h0: float) -> float:
	var h := h0
	var pm := _at(_pm, x)
	# The rock rib along the chute's south side (open at the bail-out).
	var amt := _ss(-152.0, -146.0, x) * (1.0 - _ss(-116.0, -112.0, x)) + _ss(-100.0, -96.0, x) * (1.0 - _ss(-61.0, -57.5, x))
	if amt > 0.0:
		var top := maxf(_at(_pc, x), pm) + 2.2
		h = maxf(h, top - 1.4 * maxf(absf(z + 71.0) - 0.8, 0.0) - (1.0 - amt) * 12.0)
	# The lift ridge: a crest 14 m wide, 3.5 m over the runs either side.
	h = maxf(h, _crest(x) - 0.55 * maxf(absf(z - RIDGE_Z) - 7.0, 0.0))
	# The gorge under the Drop Zone's flight.
	var g := _ss(-56.5, -53.5, x) * (1.0 - _ss(-22.5, -20.0, x)) * (1.0 - _ss(-68.5, -66.0, z))
	h = lerpf(h, GORGE_Y + _noise(x * 3.0, z * 3.0) * 0.6, g)
	# The pond's basin (the ice lies over it at y 0).
	var e := Vector2((x - POND_C.x) / POND_R.x, (z - POND_C.y) / POND_R.y).length()
	h = lerpf(-2.6, h, _ss(0.92, 1.1, e))
	# The edges: the outer cliff north, the peak west, hills south and east.
	h -= 30.0 * _ss(-93.0, -101.0, z)
	h += (58.0 + _noise(x * 0.8, z * 0.8) * 9.0) * _ss(-191.0, -224.0, x) * (1.0 - _ss(-262.0, -300.0, x) * 0.6)
	h += (9.0 + _noise(x * 0.7, z) * 4.0) * _ss(93.0, 114.0, z)
	h += (5.0 + _noise(x, z * 0.7) * 3.0) * _ss(151.0, 172.0, x)
	return h


func _crest(x: float) -> float:
	var mid := (_at(_pm, x) + _at(_pb, x)) * 0.5
	return mid + 3.5 * _ss(-158.0, -128.0, x) * (1.0 - _ss(-42.0, -26.0, x))


func _terrain_h(x: float, z: float) -> float:
	var h := _bench_h(x, z, _natural(x, z))
	h = _carve(x, z, h)
	var edge := minf(minf(x - GRID_X0, GRID_X1 - x), minf(z - GRID_Z0, GRID_Z1 - z))
	return lerpf(-32.0, h, _ss(4.0, 100.0, edge))


## The ground under (x, z) on the drawn mesh's own triangles.
func _gy(x: float, z: float) -> float:
	var fx := clampf((x - GRID_X0) / CELL, 0.0, nx - 1.001)
	var fz := clampf((z - GRID_Z0) / CELL, 0.0, nz - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx - ix
	var tz := fz - iz
	var a := heights[iz * nx + ix]
	var b := heights[iz * nx + ix + 1]
	var c := heights[(iz + 1) * nx + ix]
	var d := heights[(iz + 1) * nx + ix + 1]
	if tx + tz <= 1.0:
		return a + (b - a) * tx + (c - a) * tz
	return d + (c - d) * (1.0 - tx) + (b - d) * (1.0 - tz)


func _g(x: float, z: float, lift := 0.0) -> Vector3:
	return Vector3(x, _gy(x, z) + lift, z)


# ================================================================ helpers
## A mesh lying on the ground (`lift` above it) through rows of points.
func _drape(node_name: String, rows: Array, lift: float, mat: Material, parent: Node, surface := "", collide := true) -> Node3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var verts := PackedVector3Array()
	var w := (rows[0] as PackedVector2Array).size()
	for r: PackedVector2Array in rows:
		for p in r:
			var v := Vector3(p.x, _gy(p.x, p.y) + lift, p.y)
			verts.append(v)
			st.set_uv(Vector2(p.x, p.y) * 0.25)
			st.add_vertex(v)
	var faces := PackedVector3Array()
	for j in rows.size() - 1:
		for i in w - 1:
			var a := j * w + i
			var b := a + 1
			var c := a + w
			var d := c + 1
			for tri: Array in [[a, c, b], [b, c, d]]:
				var p0 := verts[tri[0]]
				var p1 := verts[tri[1]]
				var p2 := verts[tri[2]]
				if (p1 - p0).cross(p2 - p0).length() < 0.0001:
					continue
				# (facing up)
				if (p1 - p0).cross(p2 - p0).y < 0.0:
					st.add_index(tri[0]); st.add_index(tri[1]); st.add_index(tri[2])
					faces.append_array([p0, p1, p2])
				else:
					st.add_index(tri[0]); st.add_index(tri[2]); st.add_index(tri[1])
					faces.append_array([p0, p2, p1])
	st.generate_normals()
	var mesh := st.commit()
	if not collide:
		var mi := _mi(node_name, mesh, mat)
		_own(mi, parent)
		return mi
	var sb := StaticBody3D.new()
	sb.name = node_name
	if surface != "":
		sb.set_meta("surface", surface)
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	cs.shape = shape
	sb.add_child(cs)
	sb.add_child(_mi("Mesh", mesh, mat))
	_own(sb, parent)
	return sb


## Rows across a polyline (x, z), `width` wide, every `step` along it.
func _strip_rows(pts: Array, width: float, step := 1.5, across := 1.5) -> Array:
	var rows: Array = []
	var dense: Array[Vector2] = []
	for i in pts.size() - 1:
		var a := Vector2((pts[i] as Vector3).x, (pts[i] as Vector3).z)
		var b := Vector2((pts[i + 1] as Vector3).x, (pts[i + 1] as Vector3).z)
		var n := maxi(1, ceili(a.distance_to(b) / step))
		for k in n:
			dense.append(a.lerp(b, float(k) / n))
	var last: Vector3 = pts[pts.size() - 1]
	dense.append(Vector2(last.x, last.z))
	var na := maxi(1, ceili(width / across))
	for i in dense.size():
		var t := (dense[mini(i + 1, dense.size() - 1)] - dense[maxi(i - 1, 0)]).normalized()
		var side := Vector2(-t.y, t.x)
		var row := PackedVector2Array()
		for k in na + 1:
			row.append(dense[i] + side * lerpf(-width * 0.5, width * 0.5, float(k) / na))
		rows.append(row)
	return rows


## Rows for a round patch (rings out from the middle, a wobbly edge).
func _blob_rows(c: Vector2, r: float, seed_n: int, rings := 5, segs := 28) -> Array:
	var r2 := RandomNumberGenerator.new()
	r2.seed = seed_n
	var wob: Array[float] = []
	for k in segs:
		wob.append(r2.randf_range(0.78, 1.12))
	var rows: Array = []
	for j in rings + 1:
		var row := PackedVector2Array()
		for k in segs + 1:
			var a := TAU * k / segs
			var ww := lerpf(wob[k % segs], wob[(k + 1) % segs], 0.5)
			row.append(c + Vector2(cos(a), sin(a)) * r * ww * (float(j) / rings))
		rows.append(row)
	return rows


## A ramp (solid) from `a` to `b` (world, their tops), `width` wide, its
## underside going down `deep` (into the ground).
func _ramp(node_name: String, a: Vector3, b: Vector3, width: float, mat: Material, parent: Node, surface := "concrete", deep := 1.5) -> StaticBody3D:
	var d := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	var s := Vector3(-d.z, 0, d.x) * width * 0.5
	var lo := minf(a.y, b.y) - deep
	var pts := PackedVector3Array([a - s, a + s, b - s, b + s,
		Vector3(a.x, lo, a.z) - s, Vector3(a.x, lo, a.z) + s, Vector3(b.x, lo, b.z) - s, Vector3(b.x, lo, b.z) + s])
	return _hull_body(node_name, pts, Transform3D.IDENTITY, mat, parent, surface)


## A snow-laden pine, 1 m tall (trunk, four snowy tiers), vertex colours.
var _pine: ArrayMesh

func _pine_mesh() -> ArrayMesh:
	if _pine:
		return _pine
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
		for v: Vector3 in [a, b, c]:
			st.set_color(col)
			st.add_vertex(v)
	var bark := Color(0.3, 0.2, 0.13)
	for k in 6:
		var a0 := TAU * k / 6.0
		var a1 := TAU * (k + 1) / 6.0
		var b0 := Vector3(cos(a0), 0, sin(a0)) * 0.05
		var b1 := Vector3(cos(a1), 0, sin(a1)) * 0.05
		tri.call(b0, b1 + Vector3.UP * 0.18, b1, bark)
		tri.call(b0, b0 + Vector3.UP * 0.18, b1 + Vector3.UP * 0.18, bark)
	var greens := [Color(0.11, 0.28, 0.18), Color(0.15, 0.34, 0.21)]
	var snow := Color(0.95, 0.97, 1.0)
	var sides := 9
	for t in 4:
		var yb := 0.13 + t * 0.19
		var yt := yb + 0.36
		var rb := 0.4 - t * 0.08
		var ym := yb + (yt - yb) * 0.45
		var rm := rb * 0.52
		for k in sides:
			var a0 := TAU * (k + 0.5 * (t % 2)) / sides
			var a1 := TAU * (k + 1 + 0.5 * (t % 2)) / sides
			var lo0 := Vector3(cos(a0) * rb, yb - 0.035 * float(k % 2), sin(a0) * rb)
			var lo1 := Vector3(cos(a1) * rb, yb - 0.035 * float((k + 1) % 2), sin(a1) * rb)
			var mi0 := Vector3(cos(a0) * rm, ym, sin(a0) * rm)
			var mi1 := Vector3(cos(a1) * rm, ym, sin(a1) * rm)
			var gc: Color = greens[k % 2]
			tri.call(lo0, mi1, lo1, gc)
			tri.call(lo0, mi0, mi1, gc)
			# Snow from the middle ring up, and a lip of it on the branch ends.
			var sc := snow.darkened(0.03 * float(k % 3))
			tri.call(mi0, Vector3(0, yt, 0), mi1, sc)
			tri.call(lo0 + Vector3.UP * 0.012, mi1 + Vector3.UP * 0.02, lo1 + Vector3.UP * 0.012, sc if k % 3 == 0 else gc.lightened(0.15))
			tri.call(lo0, lo1, Vector3(0, yb + 0.03, 0), (greens[0] as Color).darkened(0.35))
	st.generate_normals()
	_pine = st.commit()
	return _pine


var _net_m: StandardMaterial3D
var _pine_xf: Array = []
var _pine_col: Array = []

## A pine (drawn with all the others at the end): base on the ground.
func _tree(x: float, z: float, h: float) -> void:
	var w := rng.randf_range(0.85, 1.15)
	_pine_xf.append(Transform3D(Basis.from_scale(Vector3(w, 1.0, w) * h).rotated(Vector3.UP, rng.randf() * TAU), _g(x, z, -0.3)))
	var v := rng.randf_range(0.86, 1.05)
	_pine_col.append(Color(v, v, v))


## A packed stand of pines with one collider round it (a visible wall of
## trunks, no gaps to get wedged in).
func _stand(node_name: String, c: Vector2, r: float, n: int, parent: Node, tall := Vector2(9.0, 15.0)) -> void:
	for k in n:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * r * 0.85
		_tree(c.x + cos(a) * d, c.y + sin(a) * d, rng.randf_range(tall.x, tall.y))
	_collider(node_name, _cyl_shape(r, 8.0), Transform3D(Basis.IDENTITY, _g(c.x, c.y, 3.0)), parent, "wood")


## A row of pines packed along a line (a bank between road legs), one box
## collider along it.
func _tree_row(node_name: String, a: Vector2, b: Vector2, parent: Node, spacing := 2.6, tall := Vector2(9.0, 14.0)) -> void:
	var n := maxi(2, int(a.distance_to(b) / spacing) + 1)
	for k in n:
		var p := a.lerp(b, float(k) / (n - 1)) + Vector2(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.6, 0.6))
		_tree(p.x, p.y, rng.randf_range(tall.x, tall.y))
	var mid := (a + b) * 0.5
	var d := (b - a)
	var yaw := atan2(d.x, d.y)
	var ya := _gy(a.x, a.y)
	var yb := _gy(b.x, b.y)
	var pitch := atan2(yb - ya, d.length())
	_collider(node_name, _box_shape(Vector3(1.6, 6.0, d.length() + 1.6)), Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch), Vector3(mid.x, (ya + yb) * 0.5 + 2.0, mid.y)), parent, "wood")


func _collider(node_name: String, shape: Shape3D, xf: Transform3D, parent: Node, surface := "") -> void:
	var sb := StaticBody3D.new()
	sb.name = node_name
	sb.transform = xf
	if surface != "":
		sb.set_meta("surface", surface)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	sb.add_child(cs)
	_own(sb, parent)


func _cyl_shape(r: float, h: float) -> CylinderShape3D:
	var s := CylinderShape3D.new()
	s.radius = r
	s.height = h
	return s


func _box_shape(size: Vector3) -> BoxShape3D:
	var s := BoxShape3D.new()
	s.size = size
	return s


## Granite boulders (snow on their tops), solid: [x, z, size] each.
var _boulders: Array[ArrayMesh] = []

func _rocks_at(node_name: String, spots: Array, parent: Node, mat: Material = null, solid := true) -> void:
	if _boulders.is_empty():
		for i in 6:
			_boulders.append(_boulder_mesh(i * 13 + 5))
	var buckets: Array = [[], [], [], [], [], []]
	for s: Array in spots:
		var x: float = s[0]
		var z: float = s[1]
		var r: float = s[2]
		var k := rng.randi() % 6
		var gy := _gy(x, z)
		(buckets[k] as Array).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(r, r * rng.randf_range(0.6, 0.85), r * rng.randf_range(0.8, 1.1))), Vector3(x, gy - r * 0.12, z)))
		if solid:
			_collider(node_name + "Col", _cyl_shape(r * 0.42, r * 0.7), Transform3D(Basis.IDENTITY, Vector3(x, gy + r * 0.25, z)), parent, "concrete")
	for k in 6:
		if not (buckets[k] as Array).is_empty():
			_scatter("%s%d" % [node_name, k], _boulders[k], mat if mat else granite, buckets[k], [], parent)


## A trail sign: a post and a board with the run's symbol.
func _run_sign(node_name: String, pos: Vector3, facing: Vector3, kind: String, parent: Node) -> void:
	var f := Vector3(facing.x, 0, facing.z).normalized()
	var b := Basis(Vector3.UP, atan2(f.x, f.z))
	_solid_cyl(node_name + "Post", 0.14, 4.2, pos + Vector3.UP * 2.1, _timber(1), parent)
	_own(_mi(node_name + "Board", _box(Vector3(2.6, 2.0, 0.14)), white, Transform3D(b, pos + Vector3.UP * 3.7)), parent)
	var at := pos + Vector3.UP * 3.7 + f * 0.09
	match kind:
		"green":
			_own(_mi(node_name + "Mark", _cyl(0.7, 0.05, -1.0, 20), _mat(Color(0.1, 0.55, 0.2), 0.6), Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), at)), parent)
		"blue":
			_own(_mi(node_name + "Mark", _box(Vector3(1.25, 1.25, 0.05)), _mat(Color(0.1, 0.3, 0.8), 0.6), Transform3D(b, at)), parent)
		"black":
			_own(_mi(node_name + "Mark", _box(Vector3(1.0, 1.0, 0.05)), black, Transform3D(b * Basis(Vector3.BACK, PI * 0.25), at)), parent)
		"park":
			_own(_mi(node_name + "Mark", _box(Vector3(1.6, 0.9, 0.05)), orange, Transform3D(b, at)), parent)
		"drop":
			_own(_mi(node_name + "Mark", _box(Vector3(1.0, 1.0, 0.05)), red, Transform3D(b * Basis(Vector3.BACK, PI * 0.25), at)), parent)
			_own(_mi(node_name + "Mark2", _box(Vector3(0.5, 0.5, 0.05)), red, Transform3D(b * Basis(Vector3.BACK, PI * 0.25), at + Vector3.UP * 0.0 + b.x * 0.0 + f * 0.01 + Vector3.UP * 0.75)), parent)
		_:
			# (a warning: yellow, a black bar)
			_own(_mi(node_name + "Mark", _box(Vector3(2.2, 1.6, 0.05)), yellow, Transform3D(b, at)), parent)
			_own(_mi(node_name + "Bar", _box(Vector3(0.22, 1.0, 0.06)), black, Transform3D(b, at + f * 0.02)), parent)


func _timber(i: int) -> StandardMaterial3D:
	if timber.is_empty():
		for c: Color in [Color(0.62, 0.42, 0.26), Color(0.5, 0.32, 0.19), Color(0.7, 0.5, 0.32)]:
			timber.append(_tex_mat(c, "planks", 0.3, 0.85))
	return timber[i % timber.size()]


## A snow-roofed timber hut (solid cover): footprint `size`, door facing.
func _hut(node_name: String, c: Vector2, yaw: float, size: Vector3, parent: Node, lit := false) -> void:
	var gy := minf(minf(_gy(c.x - size.x * 0.5, c.y), _gy(c.x + size.x * 0.5, c.y)), minf(_gy(c.x, c.y - size.z * 0.5), _gy(c.x, c.y + size.z * 0.5)))
	var b := Basis(Vector3.UP, yaw)
	var base := Vector3(c.x, gy, c.y)
	var h := size.y + 1.0
	_solid_box(node_name, Vector3(size.x, h, size.z), Transform3D(b, base + Vector3.UP * (h * 0.5 - 1.0)), _timber(rng.randi()), parent, "wood")
	# The roof: two snowy slopes and the eaves.
	var rise := size.z * 0.35
	var roof := PackedVector3Array([
		Vector3(-size.x * 0.5 - 0.6, size.y, -size.z * 0.5 - 0.7), Vector3(size.x * 0.5 + 0.6, size.y, -size.z * 0.5 - 0.7),
		Vector3(-size.x * 0.5 - 0.6, size.y, size.z * 0.5 + 0.7), Vector3(size.x * 0.5 + 0.6, size.y, size.z * 0.5 + 0.7),
		Vector3(-size.x * 0.5 - 0.6, size.y + rise, 0), Vector3(size.x * 0.5 + 0.6, size.y + rise, 0)])
	_hull_body(node_name + "Roof", roof, Transform3D(b, base), snow_m, parent, "snow")
	_own(_mi(node_name + "Eave", _box(Vector3(size.x + 1.3, 0.25, size.z + 1.5)), _timber(2), Transform3D(b, base + Vector3.UP * (size.y - 0.1))), parent)
	# A boarded window and a door on the front (+z local).
	var front := b * Vector3(0, 0, size.z * 0.5 + 0.06)
	_own(_mi(node_name + "Door", _box(Vector3(1.8, 3.0, 0.1)), _timber(1), Transform3D(b, base + front + Vector3(0, 1.5, 0) + b * Vector3(-size.x * 0.22, 0, 0))), parent)
	var win := amber if lit else _mat(Color(0.15, 0.14, 0.13), 0.8)
	_own(_mi(node_name + "Win", _box(Vector3(1.8, 1.3, 0.1)), win, Transform3D(b, base + front + Vector3(0, 2.6, 0) + b * Vector3(size.x * 0.22, 0, 0))), parent)
	for k: float in [-0.3, 0.3]:
		_own(_mi(node_name + "Board", _box(Vector3(2.2, 0.3, 0.08)), _timber(0), Transform3D(b * Basis(Vector3.BACK, k), base + front + b * Vector3(size.x * 0.22, 2.6, 0.06))), parent)


# ================================================================ build
func _features() -> void:
	var g := _group("PowderRidge")
	snow_m = _tex_mat(Color(0.94, 0.96, 1.0), "snow", 0.14, 0.75)
	snow_dark = _tex_mat(Color(0.82, 0.86, 0.94), "snow", 0.14, 0.8)
	asphalt = _tex_mat(Color(0.3, 0.31, 0.33), "asphalt", 0.1, 0.9)
	var ice := ShaderMaterial.new()
	ice.shader = load("res://shaders/ice.gdshader")
	ice.set_shader_parameter("deep", Color(0.36, 0.55, 0.72))
	ice.set_shader_parameter("light", Color(0.78, 0.9, 1.0))
	ice.set_shader_parameter("glow", 0.12)
	ice_m = ice
	var gi := ShaderMaterial.new()
	gi.shader = load("res://shaders/ice.gdshader")
	gi.set_shader_parameter("deep", Color(0.1, 0.45, 0.85))
	gi.set_shader_parameter("light", Color(0.55, 0.9, 1.0))
	gi.set_shader_parameter("glow", 0.75)
	glow_ice = gi
	var gr := ShaderMaterial.new()
	gr.shader = load("res://shaders/granite.gdshader")
	gr.set_shader_parameter("wet_y", -100.0)
	gr.set_shader_parameter("light_col", Color(0.58, 0.58, 0.6))
	gr.set_shader_parameter("dark_col", Color(0.36, 0.36, 0.39))
	gr.set_shader_parameter("moss", Color(0.95, 0.97, 1.0))
	gr.set_shader_parameter("moss_amount", 1.0)
	gr.set_shader_parameter("moss_lo", 0.25)
	gr.set_shader_parameter("moss_hi", 0.55)
	granite = gr
	var dr := ShaderMaterial.new()
	dr.shader = load("res://shaders/granite.gdshader")
	dr.set_shader_parameter("wet_y", -100.0)
	dr.set_shader_parameter("light_col", Color(0.26, 0.25, 0.25))
	dr.set_shader_parameter("dark_col", Color(0.12, 0.12, 0.13))
	dr.set_shader_parameter("moss", Color(0.9, 0.93, 1.0))
	dr.set_shader_parameter("moss_amount", 0.5)
	dr.set_shader_parameter("moss_lo", 0.6)
	dr.set_shader_parameter("moss_hi", 0.85)
	dark_rock = dr
	steel = _mat(Color(0.4, 0.42, 0.45), 0.5, 0.7)
	red = _mat(Color(0.82, 0.12, 0.1), 0.55)
	white = _mat(Color(0.93, 0.93, 0.9), 0.6)
	yellow = _mat(Color(0.98, 0.78, 0.12), 0.6, 0.0, 0.5)
	black = _mat(Color(0.06, 0.06, 0.07), 0.7)
	orange = _mat(Color(1.0, 0.45, 0.08), 0.6, 0.0, 0.4)
	amber = _mat(Color(1.0, 0.7, 0.35), 0.4, 0.0, 2.4)
	blue_glow = _mat(Color(0.35, 0.75, 1.0), 0.3, 0.0, 2.2)
	_summit(g)
	_chute(g)
	_gorge_and_pile(g)
	_main_slope(g)
	_lift_ridge(g)
	_black_diamond(g)
	_terrain_park(g)
	_access_road(g)
	_lodge(g)
	_base(g)
	_pond(g)
	_parking(g)
	_boundary(g)
	_far_view(g)
	_spawns(g)
	_pickups(g)
	_navs(g)
	_scatter("SnowPines", _pine_mesh(), _vertex_color_mat(0.9), _pine_xf, _pine_col, g)
	_flush_parts(g)
	_manager("BattleManager", "res://scripts/battle/battle_manager.gd", {
		"arena_id": "powder_ridge", "arena_name": "Flurry Ridge", "arena_title": "The Drop Zone",
		"music_track": "powder", "kill_height": -20.0})


# ================================================================ the summit
func _summit(g0: Node) -> void:
	var g := _group("Summit", g0)
	var y := TOP
	# The ski-patrol hut (lit), its porch roof east: the health under it.
	_hut("PatrolHut", Vector2(-174, -30), PI * 0.5, Vector3(10, 5.5, 8), g, true)
	var porch := _timber(1)
	for z: float in [-33.6, -26.4]:
		_solid_cyl("PorchPost", 0.22, 4.4, Vector3(-163.4, y + 2.2, z), porch, g)
	_own(_mi("PorchRoof", _box(Vector3(7.4, 0.35, 8.6)), snow_m, Transform3D(Basis(Vector3.BACK, 0.12), Vector3(-166.6, y + 4.6, -30))), g)
	_own(_mi("PorchBeam", _box(Vector3(7.4, 0.3, 8.4)), _timber(2), Transform3D(Basis(Vector3.BACK, 0.12), Vector3(-166.6, y + 4.35, -30))), g)
	# (a red cross on white: the patrol)
	_own(_mi("PatrolSign", _box(Vector3(0.1, 2.0, 2.0)), white, Transform3D(Basis.IDENTITY, Vector3(-169.9, y + 3.9, -33.0))), g)
	_own(_mi("CrossV", _box(Vector3(0.12, 1.4, 0.45)), red, Transform3D(Basis.IDENTITY, Vector3(-169.85, y + 3.9, -33.0))), g)
	_own(_mi("CrossH", _box(Vector3(0.12, 0.45, 1.4)), red, Transform3D(Basis.IDENTITY, Vector3(-169.85, y + 3.9, -33.0))), g)
	_light("PorchLamp", Vector3(-165.5, y + 3.8, -30), Color(1.0, 0.78, 0.5), 1.4, 11.0, g)
	_own(_mi("PorchBulb", _sphere(0.25, 8), amber, Transform3D(Basis.IDENTITY, Vector3(-165.5, y + 4.1, -30))), g)
	# Rescue sleds and a stack of padded poles by the hut.
	for k in 2:
		_part(_box(Vector3(1.2, 0.5, 3.0)), red, Transform3D(Basis(Vector3.UP, 0.2 * k), Vector3(-179.6, y + 0.25, -24.0 + k * 1.6)))
	# The broken top terminal: the concrete base, the bullwheel fallen off it,
	# the bent frame; the first tower snapped, its cable on the snow, live.
	var tc := Vector3(-172, y, RIDGE_Z - 3.0)
	var conc := _tex_mat(Color(0.66, 0.65, 0.62), "stone", 0.18, 0.95)
	_solid_box("TerminalBase", Vector3(9, 2.6, 10), Transform3D(Basis.IDENTITY, tc + Vector3(0, 1.0, 0)), conc, g, "concrete")
	_own(_mi("TerminalCap", _box(Vector3(9.4, 0.3, 10.4)), snow_m, Transform3D(Basis.IDENTITY, tc + Vector3(0, 2.45, 0))), g)
	for s: float in [-1.0, 1.0]:
		_beam(tc + Vector3(-3, 2.3, s * 3.5), tc + Vector3(-1.0, 9.0, s * 2.6), 0.3, steel)
		_beam(tc + Vector3(3, 2.3, s * 3.5), tc + Vector3(1.6, 6.5, s * 3.2), 0.3, steel)
	_beam(tc + Vector3(-1.0, 9.0, -2.6), tc + Vector3(-1.0, 9.0, 2.6), 0.3, steel)
	var wheel := TorusMesh.new()
	wheel.inner_radius = 3.0
	wheel.outer_radius = 3.5
	wheel.rings = 24
	wheel.ring_segments = 8
	_own(_mi("Bullwheel", wheel, _mat(Color(0.72, 0.14, 0.1), 0.5, 0.4), Transform3D(Basis(Vector3.BACK, 1.05) * Basis(Vector3.UP, 0.3), tc + Vector3(6.8, 1.9, 1.0))), g)
	_collider("BullwheelCol", _box_shape(Vector3(2.0, 3.4, 6.4)), Transform3D(Basis(Vector3.UP, 0.3), tc + Vector3(6.6, 1.7, 1.0)), g, "metal")
	for k in 6:
		var a := TAU * k / 6.0
		_beam(tc + Vector3(6.8, 1.9, 1.0), tc + Vector3(6.8, 1.9, 1.0) + Basis(Vector3.BACK, 1.05) * Basis(Vector3.UP, 0.3) * Vector3(cos(a) * 3.1, 0, sin(a) * 3.1), 0.09, steel)
	# The snapped cable across the snow, sparking now and then.
	var cab := _mat(Color(0.08, 0.08, 0.09), 0.5, 0.6)
	_tube("SnappedCable", [tc + Vector3(4.5, 2.6, -2.6), Vector3(-163, y + 0.15, -1.0), Vector3(-160, y + 0.12, 3.5), Vector3(-163.5, y + 0.12, 7.0), Vector3(-166.0, y + 0.1, 5.0)], 0.12, cab, g)
	_hazard("LiveCable", "damage", Vector3(-162.5, y + 0.9, 3.0), Vector3(3.0, 1.0, 4.0), g, {"dps": 16.0, "pulse_on": 0.9, "pulse_off": 2.4, "fx": "sparks"})
	_sfx_loop("CableBuzz", "res://assets/sfx/buzz_loop.wav", Vector3(-162.5, y + 1.0, 3.0), -16.0, 10.0, g)
	_run_sign("CableSign", Vector3(-157.5, y, 9.0), Vector3(1, 0, 0), "warn", g)
	# Summit wind, signs to the runs.
	_sfx_loop("SummitWind", "res://assets/sfx/wind_loop.ogg", Vector3(-170, y + 6, -20), -6.0, 40.0, g)
	_run_sign("SignMain", _g(-154.5, -62.0), Vector3(-1, 0, 0), "blue", g)
	_run_sign("SignBlack", _g(-154.0, 30.0), Vector3(-1, 0, 0), "black", g)
	_run_sign("SignRoad", _g(-180.0, 34.0), Vector3(0, 0, -1), "green", g)
	# Snow fences, a few rocks along the back, the summit marker cairn.
	_rocks_at("SummitRocks", [[-186.0, -70.0, 4.0], [-187.0, -8.0, 5.0], [-186.0, 18.0, 3.6], [-183.0, -86.0, 3.0]], g)
	_rocks_at("Cairn", [[-183.0, -40.0, 2.0]], g)
	# A parked patrol snowmobile, drifts against the hut and the terminal.
	var sled := Vector3(-181.0, y, -18.0)
	_solid_box("Snowmobile", Vector3(1.6, 1.2, 3.4), Transform3D(Basis.IDENTITY, sled + Vector3(0, 0.75, 0)), red, g, "metal")
	_part(_box(Vector3(1.2, 0.5, 1.2)), black, Transform3D(Basis.IDENTITY, sled + Vector3(0, 1.6, 0.4)))
	_part(_box(Vector3(1.0, 0.6, 0.1)), _mat(Color(0.2, 0.25, 0.3, 0.7), 0.1), Transform3D(Basis(Vector3.RIGHT, -0.5), sled + Vector3(0, 1.7, -0.9)))
	for s: float in [-1.0, 1.0]:
		_part(_box(Vector3(0.12, 0.1, 3.6)), black, Transform3D(Basis.IDENTITY, sled + Vector3(s * 0.7, 0.08, -0.4)))
	var drifts: Array = []
	for p: Vector3 in [Vector3(-178.6, 0, -30), Vector3(-176.8, 0, -3), Vector3(-167.2, 0, -11.5), Vector3(-185, 0, -55), Vector3(-185, 0, 10)]:
		for k in 3:
			var sz := rng.randf_range(1.4, 2.6)
			drifts.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(sz * 1.5, sz * 0.5, sz)), Vector3(p.x + rng.randf_range(-1, 1), y - 0.2, p.z + rng.randf_range(-4, 4))))
	_scatter("SummitDrifts", _sphere(1.0, 10), snow_m, drifts, [], g)
	_solid_cyl("CairnPole", 0.12, 4.0, Vector3(-183, y + 2.6, -40), steel, g)
	_own(_mi("CairnFlag", _box(Vector3(0.05, 1.0, 1.6)), red, Transform3D(Basis.IDENTITY, Vector3(-183, y + 4.2, -39.2))), g)


# ================================================================ the Drop Zone
func _chute(g0: Node) -> void:
	var g := _group("DropZone", g0)
	var zn := CHUTE_Z - CHUTE_HW
	var zs := CHUTE_Z + CHUTE_HW
	# Ice down the steep drop and the commitment run; the turn shelf between
	# them is snow (grip to turn into the bail-out).
	_drape("ChuteIceTop", _strip_rows([Vector3(-150, 0, CHUTE_Z), Vector3(-118, 0, CHUTE_Z)], CHUTE_HW * 2.0), 0.09, ice_m, g, "ice")
	_drape("ChuteIceRun", _strip_rows([Vector3(-100, 0, CHUTE_Z), Vector3(LIP_X - 5.5, 0, CHUTE_Z)], CHUTE_HW * 2.0), 0.09, ice_m, g, "ice")
	# The gate at the top: striped poles, the banner.
	var gx := -151.0
	for z: float in [zn - 0.5, zs + 0.5]:
		for k in 6:
			_part(_cyl(0.18, 1.0, -1.0, 10), red if k % 2 == 0 else white, Transform3D(Basis.IDENTITY, _g(gx, z, 0.5 + k)))
		_collider("GatePole", _cyl_shape(0.2, 6.0), Transform3D(Basis.IDENTITY, _g(gx, z, 3.0)), g)
	var by := _gy(gx, CHUTE_Z) + 6.3
	_own(_mi("GateBanner", _box(Vector3(0.12, 1.4, CHUTE_HW * 2.0 + 1.0)), red, Transform3D(Basis.IDENTITY, Vector3(gx, by, CHUTE_Z))), g)
	var l := _label("THE DROP ZONE", Vector3(gx - 0.1, by, CHUTE_Z), Vector3(-1, 0, 0), 64, Color(1, 1, 1), g)
	l.outline_size = 10
	l.pixel_size = 0.016
	# Chevron speed markers both sides and blue edge lights all the way down.
	for x: float in [-140.0, -128.0, -96.0, -86.0, -76.0, -68.0]:
		for z: float in [zn - 1.2, zs + 1.2]:
			var p := _g(x, z)
			_solid_cyl("ChevPost", 0.1, 2.6, p + Vector3.UP * 1.3, steel, g)
			_part(_box(Vector3(0.1, 1.0, 1.4)), yellow, Transform3D(Basis.IDENTITY, p + Vector3(0, 2.4, 0)))
			for s: float in [-1.0, 1.0]:
				_part(_box(Vector3(0.12, 0.2, 0.75)), black, Transform3D(Basis(Vector3.BACK, s * 0.6), p + Vector3(0.06, 2.4 + s * 0.2, 0)))
	var x := -148.0
	while x < LIP_X - 2.0:
		for z: float in [zn + 0.3, zs - 0.3]:
			_part(_box(Vector3(0.5, 0.18, 0.5)), blue_glow, Transform3D(Basis.IDENTITY, _g(x, z, 0.18)))
		x += 6.0
	# The commitment line (red) after the turn shelf, the bail-out arrows.
	var cx := -99.0
	_part(_box(Vector3(0.9, 0.05, CHUTE_HW * 2.0)), red, Transform3D(Basis(Vector3.BACK, atan(0.06)), _g(cx, CHUTE_Z, 0.13)))
	var green := _mat(Color(0.2, 0.75, 0.3), 0.6, 0.0, 0.6)
	for k in 3:
		var p := _g(-108.0 + k * 0.0, CHUTE_Z + 1.0 + k * 3.2, 0.12)
		_part(_box(Vector3(2.8, 0.04, 0.45)), green, Transform3D(Basis(Vector3.UP, 0.7), p + Vector3(-0.9, 0, 0)))
		_part(_box(Vector3(2.8, 0.04, 0.45)), green, Transform3D(Basis(Vector3.UP, -0.7), p + Vector3(0.9, 0, 0)))
	_run_sign("BailSign", _g(-117.0, CHUTE_Z + 4.0), Vector3(1, 0, 0), "green", g)
	_run_sign("CommitSign", _g(-101.5, zs + 1.5), Vector3(-1, 0, 0), "drop", g)
	# The lip: an ice kicker with a striped edge and flags.
	var a := _g(LIP_X - 6.0, CHUTE_Z)
	var b := _g(LIP_X, CHUTE_Z, KICK_H)
	b.y = _at(_pc, LIP_X) + KICK_H
	a.y = _at(_pc, LIP_X - 6.0) + 0.02
	_ramp("Lip", a, b, CHUTE_HW * 2.0, ice_m, g, "ice", 2.0)
	for k in 7:
		_part(_box(Vector3(0.4, 0.14, 2.0)), red if k % 2 == 0 else white, Transform3D(Basis.IDENTITY, Vector3(LIP_X - 0.2, b.y + 0.02, zn + 1.0 + k * 2.0)))
	for z: float in [zn - 0.2, zs + 0.2]:
		_solid_cyl("LipFlagPole", 0.1, 4.0, Vector3(LIP_X - 0.5, b.y + 1.5, z), steel, g)
		_part(_box(Vector3(1.4, 0.9, 0.06)), red, Transform3D(Basis.IDENTITY, Vector3(LIP_X - 1.2, b.y + 3.1, z)))
	# Rocks framing the lip, along the rib and the cliff edge.
	_rocks_at("LipRocks", [[LIP_X - 2.0, zn - 3.2, 4.0], [LIP_X - 3.0, zs + 3.4, 4.6], [LIP_X - 9.0, zs + 3.0, 3.0]], g)
	var rib: Array = []
	x = -146.0
	while x < -60.0:
		if x < -116.0 or x > -98.0:
			rib.append([x + rng.randf_range(-2, 2), -71.0 + rng.randf_range(-0.6, 0.6), rng.randf_range(1.8, 3.2)])
		x += 6.5
	_rocks_at("RibRocks", rib, g, null, false)
	# Pines along the rib (one collider each run), framing the chute.
	_tree_row("RibPinesA", Vector2(-146, -71.4), Vector2(-119, -71.4), g, 3.0, Vector2(8.0, 13.0))
	_tree_row("RibPinesB", Vector2(-94, -71.4), Vector2(-62, -71.4), g, 3.0, Vector2(8.0, 13.0))
	# Snow cornices hanging off the cliff side.
	var lumps: Array = []
	x = -150.0
	while x < LIP_X:
		var p := _g(x, -91.2, -0.4)
		var s := rng.randf_range(1.6, 2.8)
		lumps.append(Transform3D(Basis.from_scale(Vector3(s * 1.6, s * 0.5, s)), p))
		x += 3.4
	_scatter("Cornice", _sphere(1.0, 10), snow_m, lumps, [], g)


# ================================================================ the gorge, the pile
func _gorge_and_pile(g0: Node) -> void:
	var g := _group("Landing", g0)
	_hazard("Gorge", "lethal", Vector3(-39, -9.0, -83), Vector3(16, 5.0, 16), g)
	# The frozen creek at the bottom, icicles and dark rock down the walls,
	# mist.
	_drape("Creek", _strip_rows([Vector3(-50, 0, -96), Vector3(-36, 0, -82), Vector3(-30, 0, -70)], 7.0), 0.05, ice_m, g, "ice", false)
	var spikes: Array = []
	for k in 60:
		var side := rng.randi() % 3
		var p := Vector3.ZERO
		if side == 0:
			p = Vector3(-54.0 + rng.randf() * 1.2, rng.randf_range(-9.0, 8.0), rng.randf_range(-92, -70))
		elif side == 1:
			p = Vector3(PILE_W - 0.4, rng.randf_range(-10.0, 6.0), rng.randf_range(-90, -62))
		else:
			p = Vector3(rng.randf_range(-52, -24), rng.randf_range(-9.0, 0.0), -66.8)
		var hh := rng.randf_range(0.8, 2.6)
		spikes.append(Transform3D(Basis(Vector3.RIGHT, PI) * Basis.from_scale(Vector3(0.22, hh, 0.22)), p))
	_scatter("Icicles", _cyl(0.0, 1.0, 1.0, 5), _mat(Color(0.78, 0.9, 1.0, 0.85), 0.1, 0.1, 0.3), spikes, [], g, false)
	_rocks_at("GorgeRocks", [[-46.0, -86.0, 5.0], [-30.0, -76.0, 4.0], [-40.0, -70.0, 3.4], [-52.0, -74.0, 4.4]], g, dark_rock, false)
	var mist := Weapons.puffs(Color(0.85, 0.9, 0.97, 0.3), 24, 5.0, 3.0)
	mist.direction = Vector3.UP
	mist.gravity = Vector3(0.3, 0.4, 0)
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	mist.emission_box_extents = Vector3(14, 1, 12)
	mist.position = Vector3(-39, GORGE_Y + 2.0, -82)
	mist.name = "GorgeMist"
	_own(mist, g)
	mist.emitting = true
	# The rim on the main-slope side: a red and white barrier (solid).
	var solid := _group("Terrain", g)
	var x := -56.0
	while x < PILE_W - 0.5:
		var x2 := minf(x + 4.0, PILE_W - 0.4)
		var p1 := _g(x, -65.6)
		var p2 := _g(x2, -65.6)
		var mid := (p1 + p2) * 0.5
		var d := p2 - p1
		var bs := Basis(Vector3.UP, 0.0) * Basis(Vector3.BACK, atan2(d.y, d.x))
		_solid_box("RimRail", Vector3(d.length() + 0.1, 0.3, 0.25), Transform3D(bs, mid + Vector3.UP * 1.1), red if int(x) % 8 == 0 else white, solid, "metal")
		_own(_mi("RimRailLo", _box(Vector3(d.length() + 0.1, 0.2, 0.2)), white if int(x) % 8 == 0 else red, Transform3D(bs, mid + Vector3.UP * 0.55)), solid)
		_collider("RimBlock", _box_shape(Vector3(d.length() + 0.1, 1.4, 0.3)), Transform3D(bs, mid + Vector3.UP * 0.7), solid, "metal")
		_part(_cyl(0.09, 1.3, -1.0, 6), steel, Transform3D(Basis.IDENTITY, p1 + Vector3.UP * 0.65))
		x = x2
	_run_sign("GorgeSign", _g(-40.0, -63.0), Vector3(0, 0, 1), "drop", g)
	# The snow pile: its west face is the gorge's far wall, its top runs on
	# to the lodge roof, its south side slopes down to the base.
	var zb := LODGE.position.y
	var ze := LODGE.end.y
	var pts := PackedVector3Array([
		Vector3(PILE_W, GORGE_Y - 0.5, zb), Vector3(PILE_W, GORGE_Y - 0.5, -36.0),
		Vector3(PILE_W, PILE_TOP, zb), Vector3(PILE_W, PILE_TOP, ze),
		Vector3(PILE_E, ROOF_Y, zb), Vector3(PILE_E, ROOF_Y, ze),
		Vector3(PILE_W, 0.25, -36.0), Vector3(PILE_E, 0.25, -36.0),
		Vector3(PILE_E, -1.0, zb), Vector3(PILE_E, -1.0, -36.0)])
	var pile_m := _tex_mat(Color(0.96, 0.97, 1.0), "snow", 0.05, 0.85)
	pile_m.normal_scale = 0.3
	_hull_body("SnowPile", pts, Transform3D.IDENTITY, pile_m, g, "snow")
	# Soft lumps along its edges (looks), and the landing target, lit.
	var lumps: Array = []
	for k in 26:
		var z := lerpf(zb + 1.0, ze - 1.0, rng.randf())
		var s := rng.randf_range(1.0, 2.2)
		lumps.append(Transform3D(Basis.from_scale(Vector3(s * 0.7, s * 0.6, s * 1.4)), Vector3(PILE_W + 0.2, _pile_y(PILE_W, z) - s * 0.35, z)))
	# (the face itself: packed snow in slabs and bulges)
	for k in 70:
		var z := lerpf(zb + 1.5, ze - 1.0, rng.randf())
		var yy := rng.randf_range(GORGE_Y + 1.0, PILE_TOP - 1.5)
		var s := rng.randf_range(1.2, 2.6)
		lumps.append(Transform3D(Basis(Vector3.RIGHT, rng.randf() * PI) * Basis.from_scale(Vector3(s * 0.45, s * 0.8, s * 1.3)), Vector3(PILE_W - 0.1, yy, z)))
	for k in 18:
		var xx := lerpf(PILE_W + 1.0, PILE_E - 1.0, rng.randf())
		var s := rng.randf_range(1.0, 2.0)
		lumps.append(Transform3D(Basis.from_scale(Vector3(s * 1.4, s * 0.55, s * 0.8)), Vector3(xx, 0.0, -36.5)))
		lumps.append(Transform3D(Basis.from_scale(Vector3(s * 1.4, s * 0.5, s * 0.7)), Vector3(xx, _pile_y(xx, zb + 0.5) - s * 0.3, zb + 0.2)))
	_scatter("PileLumps", _sphere(1.0, 10), pile_m, lumps, [], g)
	var tc := Vector3(-6.0, 0.0, (zb + ze) * 0.5)
	tc.y = _pile_y(tc.x, tc.z)
	var tilt := Basis(Vector3.BACK, -atan((PILE_TOP - ROOF_Y) / (PILE_E - PILE_W)))
	var rings := [[8.0, red], [6.2, white], [4.4, red], [2.6, white], [1.0, red]]
	for k in rings.size():
		var r: float = rings[k][0]
		_own(_mi("Target%d" % k, _cyl(r, 0.02, -1.0, 40), rings[k][1], Transform3D(tilt, tc + Vector3.UP * (0.03 + k * 0.012))), g)
	var lamp := _mat(Color(1.0, 0.85, 0.3), 0.4, 0.0, 3.0)
	for k in 12:
		var a := TAU * k / 12.0
		var p := tc + Vector3(cos(a) * 9.4, 0, sin(a) * 9.4)
		p.y = _pile_y(p.x, p.z) + 0.15
		_part(_sphere(0.3, 8), lamp, Transform3D(Basis.IDENTITY, p))
	# The spot on it from a mast at the gorge's rim.
	var mast := Vector3(-24.5, 0.0, -63.5)
	mast.y = _gy(mast.x, mast.z)
	_solid_cyl("TargetMast", 0.25, 14.0, mast + Vector3.UP * 7.0, steel, g)
	var head := mast + Vector3.UP * 14.0
	var dir := (tc - head).normalized()
	var hb := Basis.looking_at(dir, Vector3.UP)
	_own(_mi("TargetLampHead", _box(Vector3(1.6, 1.0, 0.8)), steel, Transform3D(hb, head)), g)
	_own(_mi("TargetLampLens", _box(Vector3(1.4, 0.8, 0.1)), lamp, Transform3D(hb, head + dir * 0.42)), g)
	var sl := SpotLight3D.new()
	sl.name = "TargetSpot"
	sl.light_color = Color(1.0, 0.92, 0.75)
	sl.light_energy = 6.0
	sl.spot_range = 40.0
	sl.spot_angle = 20.0
	sl.transform = Transform3D(hb, head + dir * 0.6)
	_own(sl, g)
	for p: Vector3 in [Vector3(PILE_W + 0.6, 0, zb + 1.0), Vector3(PILE_W + 0.6, 0, ze - 1.0)]:
		p.y = _pile_y(p.x, p.z)
		_solid_cyl("PileFlagPole", 0.1, 4.0, p + Vector3.UP * 2.0, steel, g)
		_part(_box(Vector3(0.06, 0.9, 1.4)), orange, Transform3D(Basis.IDENTITY, p + Vector3(0, 3.6, 0.7)))
	# A rail along its north edge (the outer cliff behind).
	var ra := Vector3(PILE_W + 0.4, _pile_y(PILE_W + 0.4, zb + 0.4), zb + 0.4)
	var rb := Vector3(PILE_E, ROOF_Y, zb + 0.4)
	var rd := rb - ra
	_solid_box("PileRail", Vector3(rd.length(), 1.2, 0.3), Transform3D(Basis(Vector3.BACK, atan2(rd.y, rd.x)), (ra + rb) * 0.5 + Vector3.UP * 0.6), _timber(1), solid, "wood")


## The pile's top (and south slope) height at (x, z).
func _pile_y(x: float, z: float) -> float:
	var top := PILE_TOP + (ROOF_Y - PILE_TOP) * (x - PILE_W) / (PILE_E - PILE_W)
	var ze := LODGE.end.y
	if z <= ze:
		return top
	return lerpf(top, 0.25, clampf((z - ze) / (-36.0 - ze), 0.0, 1.0))


# ================================================================ the main slope
func _main_slope(g0: Node) -> void:
	var g := _group("MainSlope", g0)
	# Ice: the glowing slick on the shelf and patches down the runs.
	_drape("ShelfSlick", _blob_rows(Vector2(-102, -50), 6.5, 3), 0.1, glow_ice, g, "ice")
	var k := 0
	for spot: Vector3 in [Vector3(-136, -46, 6.0), Vector3(-72, -30, 7.0), Vector3(-50, -52, 6.0), Vector3(-84, -57, 5.0), Vector3(-126, -22, 4.5)]:
		_drape("IcePatch%d" % k, _blob_rows(Vector2(spot.x, spot.y), spot.z, 11 + k), 0.1, ice_m, g, "ice")
		k += 1
	# Huts on the shelf (cover), the shelf spawn's bay beside one.
	_hut("ShelfHut", Vector2(-112, -47), 0.0, Vector3(5, 4.5, 6), g, false)
	_hut("WaxHut", Vector2(-90, -64), PI, Vector3(6, 4.0, 5), g, true)
	# Fallen pines across parts of the slope.
	_log("Log1", Vector2(-79.5, -49), 0.15, 8.0, g)
	_log("Log2", Vector2(-57.5, -32), -0.3, 8.0, g)
	_log("Log3", Vector2(-131.5, -31), 0.2, 8.0, g)
	_log("Log4", Vector2(-46.5, -46), 1.2, 8.0, g)
	# Rocks (cover) and pine clumps at the edges.
	_rocks_at("SlopeRocks", [[-89.0, -32.0, 3.6], [-88.0, -28.6, 2.4], [-58.0, -46.0, 3.6], [-121.0, -63.0, 3.2], [-36.0, -31.0, 3.8], [-142.0, -64.0, 2.8], [-68.0, -63.5, 3.0]], g)
	_stand("SlopeStand1", Vector2(-131, -66), 3.0, 5, g)
	_stand("SlopeStand2", Vector2(-78, -16), 3.0, 5, g)
	_stand("SlopeStand3", Vector2(-48, -18), 3.0, 4, g)
	_stand("SlopeStand4", Vector2(-128, -16), 3.0, 5, g)
	_stand("SlopeStand5", Vector2(-104, -17), 2.6, 4, g)
	# Orange trail markers down both edges, snow guns.
	var x := -146.0
	while x < -30.0:
		for z: float in [-66.0, -15.0]:
			var p := _g(x, z)
			_part(_cyl(0.1, 2.2, -1.0, 6), orange, Transform3D(Basis.IDENTITY, p + Vector3.UP * 1.1))
			_part(_cyl(0.11, 0.3, -1.0, 6), black, Transform3D(Basis.IDENTITY, p + Vector3.UP * 2.0))
		x += 9.0
	_snow_gun("Gun1", Vector2(-134, -14.5), PI * 0.8, g)
	_snow_gun("Gun2", Vector2(-66, -66.0), PI * 0.2, g)
	# The avalanche strip on the lower run (stops above the junction).
	_avalanche("AvalancheMain", Vector2(-92, -50), 50.0, 18.0, 0.3, 34.0, g)


## A fallen pine lying on the slope (solid, snow along its top).
func _log(node_name: String, c: Vector2, yaw: float, length: float, parent: Node) -> void:
	var d := Vector2(cos(yaw), sin(yaw))
	var a := c - d * length * 0.5
	var b := c + d * length * 0.5
	var pa := _g(a.x, a.y, 0.55)
	var pb := _g(b.x, b.y, 0.55)
	var axis := (pb - pa).normalized()
	var bs := Basis(Quaternion(Vector3.UP, axis))
	var mid := (pa + pb) * 0.5
	var sb := StaticBody3D.new()
	sb.name = node_name
	sb.set_meta("surface", "wood")
	sb.transform = Transform3D(bs, mid)
	var cs := CollisionShape3D.new()
	cs.shape = _cyl_shape(0.6, pa.distance_to(pb))
	sb.add_child(cs)
	sb.add_child(_mi("Trunk", _cyl(0.55, pa.distance_to(pb), 0.4, 10), _mat(Color(0.34, 0.23, 0.15), 0.9)))
	_own(sb, parent)
	_part(_cyl(0.42, pa.distance_to(pb) * 0.9, 0.3, 8), snow_m, Transform3D(bs, mid + Vector3.UP * 0.32))
	# Broken branches sticking up, the root plate at one end.
	for k in 5:
		var p := pa.lerp(pb, 0.15 + 0.17 * k)
		_beam(p, p + Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(0.9, 1.6), rng.randf_range(-0.6, 0.6)), 0.08, _mat(Color(0.3, 0.2, 0.13), 0.9))
	_part(_cyl(0.9, 0.4, -1.0, 10), _mat(Color(0.5, 0.36, 0.24), 0.95), Transform3D(bs, pa - axis * 0.15))
	_part(_cyl(0.75, 0.42, -1.0, 10), snow_m, Transform3D(bs, pa - axis * 0.15 + Vector3.UP * 0.25))


func _snow_gun(node_name: String, c: Vector2, yaw: float, parent: Node) -> void:
	var p := _g(c.x, c.y)
	_solid_cyl(node_name + "Mast", 0.18, 5.0, p + Vector3.UP * 2.5, steel, parent)
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, 0.35)
	_own(_mi(node_name + "Fan", _cyl(0.9, 1.8, 0.7, 14), _mat(Color(0.9, 0.9, 0.86), 0.5, 0.3), Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), p + Vector3.UP * 5.2)), parent)
	_own(_mi(node_name + "Ring", _cyl(0.95, 0.2, -1.0, 14), red, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), p + Vector3.UP * 5.2 + b * Vector3(0, 0, -0.9))), parent)


func _avalanche(node_name: String, top: Vector2, length: float, width: float, phase: float, period: float, parent: Node) -> void:
	var av := Node3D.new()
	av.name = node_name
	av.set_script(load("res://scripts/battle/powder_ridge_avalanche.gd"))
	av.set("length", length)
	av.set("width", width)
	av.set("phase", phase)
	av.set("period", period)
	av.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), _g(top.x, top.y))
	_own(av, parent)
	# The fracture line's tell: a crown of cracked snow slabs, warning
	# signs at both ends.
	var slabs: Array = []
	for k in int(width / 1.6):
		var z := top.y - width * 0.5 + 0.8 + k * 1.6
		slabs.append(Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.25, 0.1)) * Basis.from_scale(Vector3(0.9, 0.5, 1.5)), _g(top.x - 1.2, z, 0.15)))
	_scatter(node_name + "Crown", _box(Vector3.ONE), snow_dark, slabs, [], parent)
	for s: float in [-1.0, 1.0]:
		_run_sign(node_name + "Sign", _g(top.x - 3.0, top.y + s * (width * 0.5 + 2.0)), Vector3(1, 0, 0), "warn", parent)


# ================================================================ the lift ridge
func _lift_ridge(g0: Node) -> void:
	var g := _group("LiftRidge", g0)
	var conc := _tex_mat(Color(0.62, 0.61, 0.58), "stone", 0.18, 0.95)
	var tower_m := _mat(Color(0.36, 0.38, 0.42), 0.5, 0.6)
	# The towers along the crest, the cable from the broken top to the base.
	var tops: Array[Vector3] = []
	var tz := RIDGE_Z - 3.0
	tops.append(Vector3(-166.5, TOP + 6.0, tz))
	for x: float in [-146.0, -122.0, -100.0, -80.0, -58.0, -36.0]:
		var p := _g(x, tz)
		_solid_box("TowerFoot", Vector3(2.6, 1.2, 2.6), Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.3), conc, g, "concrete")
		_solid_cyl("Tower", 0.5, 14.0, p + Vector3.UP * 7.0, tower_m, g, 0.4)
		_own(_mi("Crossarm", _box(Vector3(1.0, 0.6, 7.0)), tower_m, Transform3D(Basis.IDENTITY, p + Vector3.UP * 14.0)), g)
		for s: float in [-1.0, 1.0]:
			_part(_cyl(0.45, 0.3, -1.0, 10), black, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), p + Vector3(0, 13.6, s * 2.8)))
		tops.append(p + Vector3.UP * 13.6)
	tops.append(Vector3(10.0, 9.6, tz))
	var cab := _mat(Color(0.1, 0.1, 0.11), 0.5, 0.6)
	var chair := _mat(Color(0.85, 0.12, 0.1), 0.45)
	var roofm := _mat(Color(0.95, 0.95, 0.97), 0.5)
	var glass := _mat(Color(0.2, 0.27, 0.33), 0.15, 0.3)
	var crate := _mat(Color(0.3, 0.85, 1.0), 0.4, 0.0, 1.6)
	var ci := 0
	for i in tops.size() - 1:
		var p0: Vector3 = tops[i]
		var p1: Vector3 = tops[i + 1]
		for s: float in [-2.8, 2.8]:
			var q0 := p0 + Vector3(0, 0, s)
			var q1 := p1 + Vector3(0, 0, s)
			# (sagging a little between towers)
			var mid := (q0 + q1) * 0.5 + Vector3.DOWN * 0.8
			_beam(q0, mid, 0.06, cab, 5)
			_beam(mid, q1, 0.06, cab, 5)
			var n := int(q0.distance_to(q1) / 9.0)
			for k in n:
				var t := (k + 0.5) / n
				var cp := q0.lerp(q1, t) + Vector3.DOWN * 0.8 * 4.0 * t * (1.0 - t) * 0.9
				ci += 1
				var cb := Basis(Vector3.UP, rng.randf_range(-0.1, 0.1))
				_beam(cp, cp + Vector3.DOWN * 2.2, 0.04, cab, 4)
				_part(_box(Vector3(1.6, 1.4, 1.6)), chair, Transform3D(cb, cp + Vector3(0, -3.0, 0)))
				_part(_box(Vector3(1.66, 0.5, 1.3)), glass, Transform3D(cb, cp + Vector3(0, -2.8, 0)))
				_part(_box(Vector3(1.8, 0.2, 1.8)), roofm, Transform3D(cb, cp + Vector3(0, -2.2, 0)))
				if ci % 3 == 0:
					# (a supply crate glowing under it: the lift drops supplies)
					_part(_box(Vector3(1.0, 0.8, 1.0)), crate, Transform3D(cb, cp + Vector3(0, -4.2, 0)))
	_sfx_loop("LiftCreak", "res://assets/sfx/creak_loop.wav", _g(-100, tz, 12.0), -14.0, 18.0, g)
	# The reinforced tower platforms: solid timber-cribbed decks over the
	# flanks, a flagged ramp up from the crest, the open end the drop back.
	_platform("Plat1", -112.0, -1.0, g)
	_platform("Plat2", -60.0, 1.0, g)
	# The base terminal (cover): the housing over the bullwheel, its deck.
	var bt := _g(10.0, tz)
	_solid_box("BaseTerminal", Vector3(7, 3.2, 10), Transform3D(Basis.IDENTITY, bt + Vector3(0, 1.3, 0)), conc, g, "concrete")
	_own(_mi("BaseTerminalSnow", _box(Vector3(7.4, 0.35, 10.4)), snow_m, Transform3D(Basis.IDENTITY, bt + Vector3(0, 3.05, 0))), g)
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			_part(_cyl(0.25, 6.0, -1.0, 8), steel, Transform3D(Basis.IDENTITY, bt + Vector3(s * 2.5, 6.0, t * 4.0)))
	_own(_mi("Housing", _box(Vector3(8, 2.6, 11)), _mat(Color(0.82, 0.16, 0.12), 0.5, 0.3), Transform3D(Basis.IDENTITY, bt + Vector3(0, 9.8, 0))), g)
	_own(_mi("HousingSnow", _box(Vector3(8.4, 0.4, 11.4)), snow_m, Transform3D(Basis.IDENTITY, bt + Vector3(0, 11.3, 0))), g)
	_light("TerminalLamp", bt + Vector3(-4.5, 4.5, 0), Color(1.0, 0.8, 0.55), 1.2, 12.0, g)
	_own(_mi("TerminalBulb", _box(Vector3(0.3, 0.3, 1.2)), amber, Transform3D(Basis.IDENTITY, bt + Vector3(-3.6, 4.0, 0))), g)


func _platform(node_name: String, xc: float, side: float, parent: Node) -> void:
	var zc := RIDGE_Z + side * 10.5
	var x0 := xc - 6.0
	var x1 := xc + 6.0
	var dy := _crest(xc) + 4.2
	var zi := zc - side * 4.5     # the edge towards the crest
	var zo := zc + side * 4.5
	var pts := PackedVector3Array()
	for x: float in [x0, x1]:
		for z: float in [zi, zo]:
			pts.append(Vector3(x, dy, z))
			pts.append(Vector3(x, _gy(x, z) - 1.5, z))
	var crib := _timber(1)
	_hull_body(node_name, pts, Transform3D.IDENTITY, crib, parent, "wood")
	_floor(node_name + "Deck", Rect2(x0 - 0.1, minf(zi, zo) - 0.1, 12.2, 9.2), dy + 0.05, _tex_mat(Color(0.55, 0.38, 0.24), "planks", 0.35), parent, "wood", 0.3)
	# Steel bands round the crib (the reinforcing).
	for k in 3:
		var yy := dy - 1.0 - k * 2.2
		_part(_box(Vector3(12.3, 0.3, 9.3)), steel, Transform3D(Basis.IDENTITY, Vector3(xc, yy, zc)))
	# The ramp up from the crest's edge (west), flags on it.
	var foot := Vector3(x0 - 16.0, 0, zc - side * 1.5)
	foot.y = _gy(foot.x, foot.z) + 0.05
	_ramp(node_name + "Ramp", foot, Vector3(x0 + 0.2, dy + 0.05, zc - side * 1.5), 5.5, crib, parent, "wood", 2.5)
	for k in 3:
		var p := foot.lerp(Vector3(x0, dy, zc - side * 1.5), 0.2 + 0.35 * k)
		for s: float in [-1.0, 1.0]:
			var q := p + Vector3(0, 0, s * 3.0)
			_part(_cyl(0.07, 2.4, -1.0, 6), steel, Transform3D(Basis.IDENTITY, q + Vector3.UP * 1.2))
			_part(_box(Vector3(0.9, 0.6, 0.05)), orange, Transform3D(Basis.IDENTITY, q + Vector3(0.45, 2.2, 0)))
	# Rails on the long sides (the open east end is the way back down).
	var solid := _group("Terrain", parent)
	for z: float in [zi + side * 0.15, zo - side * 0.15]:
		_solid_box(node_name + "Rail", Vector3(12.0, 1.1, 0.25), Transform3D(Basis.IDENTITY, Vector3(xc, dy + 0.65, z)), steel, solid, "metal")
	_solid_box(node_name + "RailW", Vector3(0.25, 1.1, 3.0), Transform3D(Basis.IDENTITY, Vector3(x0 + 0.15, dy + 0.65, zo - side * 1.6)), steel, solid, "metal")
	# Warning stripes along the drop.
	for k in 5:
		_part(_box(Vector3(0.4, 0.06, 1.8)), yellow if k % 2 == 0 else black, Transform3D(Basis.IDENTITY, Vector3(x1 - 0.3, dy + 0.11, minf(zi, zo) + 0.9 + k * 1.8)))


# ================================================================ the black diamond
func _black_diamond(g0: Node) -> void:
	var g := _group("BlackDiamond", g0)
	# Glades: packed pine stands with lanes (10 m and more) between them.
	var stands := [[-104.0, 41.0, 3.5], [-92.0, 7.0, 3.0], [-116.0, 66.0, 3.5], [-92.0, 66.0, 3.5], [-130.0, 74.0, 3.0]]
	var i := 0
	for s: Array in stands:
		_stand("Glade%d" % i, Vector2(s[0], s[1]), s[2], int(float(s[2]) * 2.2), g)
		i += 1
	# Exposed dark rock (contact damage): jagged black outcrops.
	for c: Vector2 in [Vector2(-128, 40), Vector2(-104, 50)]:
		_rocks_at("DarkRock", [[c.x, c.y, 3.4], [c.x + 1.8, c.y - 1.4, 2.2], [c.x - 1.8, c.y + 1.2, 2.0]], g, dark_rock)
		var spikes: Array = []
		for k in 9:
			var a := TAU * k / 9.0
			var p := _g(c.x + cos(a) * 2.6, c.y + sin(a) * 2.6, -0.2)
			spikes.append(Transform3D(Basis(Vector3(sin(a), 0, -cos(a)), rng.randf_range(-0.4, 0.4)) * Basis.from_scale(Vector3(0.6, rng.randf_range(1.4, 2.6), 0.6)), p))
		_scatter("RockSpikes", _cyl(0.0, 1.0, 1.0, 4), _mat(Color(0.1, 0.1, 0.11), 0.6, 0.2), spikes, [], g)
		_hazard("SharpRock", "damage", _g(c.x, c.y, 1.2), Vector3(3.5, 1.4, 3.0), g, {"dps": 12.0})
	# Deep powder (slow) in the glades, an ice sheet at the top.
	var powder := _mat(Color(0.99, 0.995, 1.0), 1.0)
	_drape("Powder1", _blob_rows(Vector2(-122, 14), 7.0, 41), 0.12, powder, g, "powder")
	_drape("Powder2", _blob_rows(Vector2(-108, 72), 6.0, 42), 0.12, powder, g, "powder")
	_drape("BDIce", _blob_rows(Vector2(-146, 34), 5.0, 43), 0.1, ice_m, g, "ice")
	# Moguls are in the ground; a few rocks and the run's signs.
	_rocks_at("BDRocks", [[-140.0, 9.0, 2.6], [-115.0, 52.0, 2.4]], g)
	_run_sign("SignBD", _g(-147.0, 12.0), Vector3(-1, 0, 0), "black", g)
	_run_sign("SignBD2", _g(-111.0, 47.0), Vector3(-1, 0, 0), "black", g)
	# Its avalanche strip (the open lane down the upper glade).
	_avalanche("AvalancheBD", Vector2(-146, 22), 48.0, 14.0, 0.7, 38.0, g)
	# The cliff under the E1 hairpin: granite blocks along its foot.
	var blocks: Array = []
	for k in 8:
		var a := deg_to_rad(lerpf(-70.0, 70.0, k / 7.0))
		blocks.append([-140.0 + cos(a) * 15.5, 57.0 + sin(a) * 15.5, rng.randf_range(2.6, 4.0)])
	_rocks_at("E1Cliff", blocks, g, null, false)


# ================================================================ the terrain park
func _terrain_park(g0: Node) -> void:
	var g := _group("TerrainPark", g0)
	var ply := _tex_mat(Color(0.82, 0.62, 0.4), "planks", 0.3, 0.8)
	# The entrance arch above the spawn pad.
	var ax := -82.0
	for z: float in [11.0, 39.0]:
		_solid_cyl("ArchPost", 0.35, 7.0, _g(ax, z, 3.5), _timber(0), g)
	var ay := _gy(ax, 25.0) + 7.2
	_own(_mi("ArchBanner", _box(Vector3(0.3, 1.6, 28.6)), orange, Transform3D(Basis.IDENTITY, Vector3(ax, ay, 25))), g)
	var l := _label("TERRAIN PARK", Vector3(ax - 0.2, ay, 25), Vector3(-1, 0, 0), 64, Color(1, 1, 1), g)
	l.outline_size = 10
	l.pixel_size = 0.018
	# Kickers with red flags, facing down the hill (east).
	_park_kicker("Kicker1", Vector2(-58, 26), 7.0, 6.0, 1.8, ply, g)
	_park_kicker("Kicker2", Vector2(-35, 46), 7.0, 6.0, 1.6, ply, g)
	# Fun boxes: a table (weapons on it) and a broken one.
	_fun_box("FunBox", Vector2(-58, 46), 10.0, 5.0, 1.4, false, ply, g)
	_fun_box("BrokenBox", Vector2(-66, 64.5), 8.0, 4.0, 1.2, true, ply, g)
	# Rails (rigid, low): cover and hops.
	_park_rail("Rail1", Vector2(-50, 26), Vector2(-42, 26), g)
	_park_rail("Rail2", Vector2(-35, 20), Vector2(-33, 30), g)
	# The snowmaking line along the ridge's foot, hissing.
	var pipe := _mat(Color(0.25, 0.42, 0.62), 0.5, 0.5)
	var pts: Array = []
	var x := -72.0
	while x <= -48.0:
		pts.append(_g(x, 13.0, 0.12))
		x += 6.0
	# (half buried in the snow: a bump, not a wall)
	_tube("SnowPipe", pts, 0.24, pipe, g)
	for c: float in [-70.0, -50.0]:
		var p := _g(c, 11.0)
		_part(_cyl(0.5, 1.6, -1.0, 10), pipe, Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.8))
		_hazard("ParkSteam", "damage", p + Vector3.UP * 1.4, Vector3(2.4, 1.5, 2.2), g, {"dps": 14.0, "pulse_on": 1.3, "pulse_off": 3.4, "fx": "steam"})
		_sfx_loop("PipeHiss", "res://assets/sfx/spray_loop.wav", p + Vector3.UP, -18.0, 8.0, g)
	_snow_gun("ParkGun1", Vector2(-66, 15.5), 0.6, g)
	_snow_gun("ParkGun2", Vector2(-30, 10.5), 2.4, g)
	# The half-buried snowcat: a drift up its back, its roof the launch,
	# leaking fuel (it smokes, then goes up).
	_snowcat(Vector2(-40, 65.0), g)


func _park_kicker(node_name: String, c: Vector2, length: float, width: float, height: float, mat: Material, parent: Node) -> void:
	var a := _g(c.x - length * 0.5, c.y, 0.02)
	var b := _g(c.x + length * 0.5, c.y, height)
	_ramp(node_name, a, b, width, mat, parent, "wood", 2.0)
	for s: float in [-1.0, 1.0]:
		var p := b + Vector3(0.2, -height, s * (width * 0.5 + 0.6))
		_solid_cyl(node_name + "Pole", 0.08, 3.4, p + Vector3.UP * 1.7, steel, parent)
		_part(_box(Vector3(1.2, 0.8, 0.05)), red, Transform3D(Basis.IDENTITY, p + Vector3(-0.6, 3.0, 0)))
	_part(_box(Vector3(0.3, 0.1, width)), red, Transform3D(Basis.IDENTITY, b + Vector3(-0.15, 0.02, 0)))


## A fun box: up a ramp, along its top (it follows the slope), down again.
func _fun_box(node_name: String, c: Vector2, length: float, width: float, height: float, broken: bool, mat: Material, parent: Node) -> void:
	var hl := length * 0.5
	var hw := width * 0.5
	var ramp := 3.5
	var pts := PackedVector3Array()
	for z: float in [c.y - hw, c.y + hw]:
		var lo_a := _gy(c.x - hl - ramp, z)
		var lo_b := _gy(c.x + hl + ramp, z)
		pts.append(Vector3(c.x - hl - ramp, lo_a, z))
		pts.append(Vector3(c.x - hl, _gy(c.x - hl, z) + height, z))
		pts.append(Vector3(c.x + hl, _gy(c.x + hl, z) + height * (0.55 if broken and z > c.y else 1.0), z))
		pts.append(Vector3(c.x + hl + ramp, lo_b, z))
		pts.append(Vector3(c.x - hl - ramp, lo_a - 1.5, z))
		pts.append(Vector3(c.x + hl + ramp, lo_b - 1.5, z))
	_hull_body(node_name, pts, Transform3D.IDENTITY, mat, parent, "wood")
	# Painted edges, and (broken) splintered boards.
	for s: float in [-1.0, 1.0]:
		var p0 := _g(c.x - hl, c.y + s * (hw - 0.15), height + 0.03)
		var p1 := _g(c.x + hl, c.y + s * (hw - 0.15), height + 0.03)
		_beam(p0, p1, 0.12, orange, 6)
	if broken:
		for k in 5:
			var p := _g(c.x + rng.randf_range(-hl, hl), c.y + rng.randf_range(-hw, hw) + 3.0 * (1 if k % 2 == 0 else -1), 0.2)
			_part(_box(Vector3(2.2, 0.12, 0.4)), mat, Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.2, 0.2))), p))


func _park_rail(node_name: String, a: Vector2, b: Vector2, parent: Node) -> void:
	var pa := _g(a.x, a.y, 0.75)
	var pb := _g(b.x, b.y, 0.75)
	_tube(node_name, [pa, pb], 0.12, yellow, parent)
	for p: Vector3 in [pa, (pa + pb) * 0.5, pb]:
		_part(_cyl(0.08, 0.8, -1.0, 6), steel, Transform3D(Basis.IDENTITY, p + Vector3.DOWN * 0.4))
	var d := pb - pa
	var yaw := atan2(d.x, d.z)
	_collider(node_name + "Col", _box_shape(Vector3(0.35, 0.9, d.length() + 0.3)), Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -atan2(d.y, Vector2(d.x, d.z).length())), (pa + pb) * 0.5 + Vector3.DOWN * 0.3), parent, "metal")


func _snowcat(c: Vector2, parent: Node) -> void:
	var g := _group("Snowcat", parent)
	var gy := _gy(c.x, c.y)
	var body_m := _mat(Color(0.86, 0.18, 0.12), 0.55, 0.3)
	var base := Vector3(c.x, gy, c.y)
	# The body, half sunk (its roof at +2.8), tracks, the cab glass.
	_solid_box("CatBody", Vector3(8.0, 4.0, 4.6), Transform3D(Basis.IDENTITY, base + Vector3(0, 0.8, 0)), body_m, g, "metal")
	for s: float in [-1.0, 1.0]:
		_own(_mi("Track", _box(Vector3(8.4, 1.4, 1.2)), _mat(Color(0.12, 0.12, 0.13), 0.8), Transform3D(Basis.IDENTITY, base + Vector3(0, 0.1, s * 2.9))), g)
	_own(_mi("CatGlass", _box(Vector3(0.1, 1.2, 4.0)), _mat(Color(0.16, 0.2, 0.25), 0.15, 0.3), Transform3D(Basis.IDENTITY, base + Vector3(4.05, 2.0, 0))), g)
	_own(_mi("CatRoofSnow", _box(Vector3(7.6, 0.25, 4.4)), snow_m, Transform3D(Basis.IDENTITY, base + Vector3(-0.4, 2.92, 0))), g)
	# The blade up at the front: the launch lip.
	_own(_mi("Blade", _box(Vector3(0.4, 1.6, 6.2)), yellow, Transform3D(Basis(Vector3.BACK, 0.5), base + Vector3(4.9, 1.0, 0))), g)
	# The drift piled up its back (west): drive up, off the roof.
	_ramp("CatDrift", _g(c.x - 13.0, c.y, 0.02), base + Vector3(-3.9, 2.82, 0), 4.6, snow_m, g, "snow", 2.0)
	var bl := Node3D.new()
	bl.name = "SnowcatBlast"
	bl.set_script(load("res://scripts/battle/battle_blast.gd"))
	bl.set("kind", "car")
	bl.set("trigger", 7.0)
	bl.set("radius", 10.0)
	bl.set("damage", 24.0)
	bl.set("knock", 13.0)
	bl.set("warn", 1.8)
	bl.set("rearm", 30.0)
	bl.position = base + Vector3(0, 0.6, 0)
	_own(bl, g)


# ================================================================ the access road
func _access_road(g0: Node) -> void:
	var g := _group("AccessRoad", g0)
	var k := 0
	for key: String in ["foot", "lower", "legA", "w1", "legB", "e1", "legC"]:
		var w := 11.0 if key == "foot" or key == "lower" else 10.0
		_drape("Road_" + key, _strip_rows(ROADS[key], w, 1.5, 1.6), 0.07 + 0.012 * k, asphalt, g, "asphalt")
		k += 1
	# Faded centre dashes and plowed snow on the uphill shoulders.
	var dash: Array = []
	var lumps: Array = []
	for key: String in ["lower", "legA", "legB", "legC"]:
		var pts: Array = ROADS[key]
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var n := int(a.distance_to(b) / 5.0)
			var dir := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
			var side := Vector3(-dir.z, 0, dir.x)
			for j in n:
				var p := a.lerp(b, (j + 0.5) / n)
				var q := _g(p.x, p.z, 0.16)
				dash.append(Transform3D(Basis.looking_at(dir, Vector3.UP) * Basis.from_scale(Vector3(0.22, 0.02, 2.2)), q))
				if j % 2 == 0:
					for s: float in [-1.0, 1.0]:
						var e := Vector3(p.x, 0, p.z) + side * s * 6.4
						var gy := _gy(e.x, e.z)
						if gy > p.y + 0.4:
							var sz := rng.randf_range(1.0, 1.8)
							lumps.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(sz * 1.4, sz * 0.45, sz)), Vector3(e.x, gy - 0.1, e.z)))
	_scatter("RoadDash", _box(Vector3.ONE), _mat(Color(0.9, 0.78, 0.25, 0.8), 0.7), dash, [], g, false)
	_scatter("PlowedSnow", _sphere(1.0, 8), snow_m, lumps, [], g)
	# The pine rows on the banks between the legs (sheltered turns).
	_tree_row("BankAB", Vector2(-165, 75), Vector2(-136, 75), g)
	_tree_row("BankBC", Vector2(-166, 57), Vector2(-146, 57), g)
	# Guard rails round the outsides of the hairpins, chevrons.
	var solid := _group("Terrain", g)
	_guard_arc("E1Rail", Vector2(-140, 57), 14.6, 70.0, -70.0, solid)
	for p: Vector2 in [Vector2(-187.2, 75), Vector2(-124.8, 57)]:
		var q := _g(p.x, p.y)
		var f := Vector3(-172.0 - p.x if p.x < -150 else -140.0 - p.x, 0, 0).normalized()
		for s: float in [-3.0, 0.0, 3.0]:
			var pp := q + Vector3(0, 0, s)
			_part(_cyl(0.08, 1.8, -1.0, 6), steel, Transform3D(Basis.IDENTITY, pp + Vector3.UP * 0.9))
			_part(_box(Vector3(0.08, 0.9, 1.1)), yellow, Transform3D(Basis.IDENTITY, pp + Vector3(f.x * 0.06, 1.9, 0)))
	# Lamps along the lower road (glowing heads, no lights).
	var lamp := _mat(Color(1.0, 0.85, 0.6), 0.4, 0.0, 2.6)
	for x: float in [-24.0, -50.0, -76.0, -102.0, -128.0, -154.0]:
		var p := _g(x, 91.8)
		_solid_cyl("RoadLampPost", 0.16, 6.0, p + Vector3.UP * 3.0, steel, g)
		_part(_box(Vector3(0.3, 0.2, 2.4)), steel, Transform3D(Basis.IDENTITY, p + Vector3(0, 5.9, -1.1)))
		_part(_box(Vector3(0.5, 0.2, 0.6)), lamp, Transform3D(Basis.IDENTITY, p + Vector3(0, 5.75, -2.1)))
	_run_sign("SignSwitch", _g(-116.0, 79.0), Vector3(1, 0, 0), "warn", g)


func _guard_arc(node_name: String, c: Vector2, r: float, a0: float, a1: float, parent: Node) -> void:
	var n := 8
	for i in n:
		var t0 := deg_to_rad(lerpf(a0, a1, float(i) / n))
		var t1 := deg_to_rad(lerpf(a0, a1, float(i + 1) / n))
		var p0 := _g(c.x + cos(t0) * r, c.y + sin(t0) * r)
		var p1 := _g(c.x + cos(t1) * r, c.y + sin(t1) * r)
		var mid := (p0 + p1) * 0.5
		var d := p1 - p0
		var bs := Basis(Vector3.UP, atan2(d.x, d.z))
		_solid_box(node_name, Vector3(0.3, 0.5, d.length() + 0.2), Transform3D(bs, mid + Vector3.UP * 0.75), _mat(Color(0.75, 0.77, 0.8), 0.35, 0.8), parent, "metal")
		_collider(node_name + "Col", _box_shape(Vector3(0.3, 1.2, d.length() + 0.2)), Transform3D(bs, mid + Vector3.UP * 0.6), parent, "metal")
		_part(_cyl(0.1, 0.9, -1.0, 6), steel, Transform3D(Basis.IDENTITY, p0 + Vector3.UP * 0.45))


# ================================================================ the lodge
func _wallb(node_name: String, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, mat: Material, parent: Node, surface := "wood") -> void:
	_solid_box(node_name, Vector3(x1 - x0, y1 - y0, z1 - z0), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)), mat, parent, surface)


func _lodge(g0: Node) -> void:
	var g := _group("Lodge", g0)
	var wall := _tex_mat(Color(0.56, 0.37, 0.22), "planks", 0.3, 0.85)
	var inner := _tex_mat(Color(0.42, 0.29, 0.19), "planks", 0.3, 0.9)
	var planks := _tex_mat(Color(0.6, 0.44, 0.3), "planks", 0.35, 0.85)
	var stone := _blocks(Color(0.6, 0.58, 0.55), Color(0.5, 0.49, 0.47), Color(0.3, 0.29, 0.28), Vector2(1.6, 0.8), 0.06)
	var x0 := LODGE.position.x
	var x1 := LODGE.end.x
	var z0 := LODGE.position.y
	var z1 := LODGE.end.y
	var hh := ROOF_Y - 0.5
	_floor("LodgeFloor", LODGE, FLOOR_Y, inner, g, "wood", 1.8)
	# The walls (doors: two in front, the rear door east).
	_wallb("WallS", x0, 20, z1 - 1, z1, 0, hh, wall, g)
	_wallb("WallS", 30, 46, z1 - 1, z1, 0, hh, wall, g)
	_wallb("WallS", 54, x1, z1 - 1, z1, 0, hh, wall, g)
	_wallb("Lintel", 20, 30, z1 - 1, z1, 5.8, hh, wall, g)
	_wallb("Lintel", 46, 54, z1 - 1, z1, 5.6, hh, wall, g)
	_wallb("WallN", x0, x1, z0, z0 + 1, 0, hh, wall, g)
	_wallb("WallW", x0, x0 + 1, z0 + 1, z1 - 1, 0, hh, wall, g)
	_wallb("WallE", x1 - 1, x1, z0 + 1, -86, 0, hh, wall, g)
	_wallb("WallE", x1 - 1, x1, -78, z1 - 1, 0, hh, wall, g)
	_wallb("Lintel", x1 - 1, x1, -86, -78, 5.6, hh, wall, g)
	# Inside: the hall | the rear room and the corridor.
	_wallb("Partition", 40, 41, z0 + 1, -74, FLOOR_Y, hh, inner, g)
	_wallb("Partition", 41, 50, -74, -73, FLOOR_Y, hh, inner, g)
	_floor("LodgeRoof", Rect2(x0 - 0.5, z0 - 0.5, x1 - x0 + 1.0, z1 - z0 + 1.0), ROOF_Y, _tex_mat(Color(0.5, 0.4, 0.32), "planks", 0.3), g, "wood", 0.5)
	# A stone course round the bottom outside, boarded windows (a few lit).
	for seg: Array in [[x0, 20.0], [30.0, 46.0], [54.0, x1]]:
		var a: float = seg[0]
		var b: float = seg[1]
		_own(_mi("StoneCourse", _box(Vector3(b - a, 1.5, 0.3)), stone, Transform3D(Basis.IDENTITY, Vector3((a + b) * 0.5, 0.75, z1 + 0.1))), g)
	_own(_mi("StoneCourseE", _box(Vector3(0.3, 1.5, 26.0)), stone, Transform3D(Basis.IDENTITY, Vector3(x1 + 0.1, 0.75, -73.0))), g)
	var pane := _mat(Color(0.1, 0.1, 0.11), 0.4, 0.2)
	var k := 0
	for wx: float in [15.0, 34.5, 41.5, 57.0]:
		var lit := k == 1 or k == 3
		_own(_mi("Window", _box(Vector3(3.2, 2.2, 0.12)), amber if lit else pane, Transform3D(Basis.IDENTITY, Vector3(wx, 3.9, z1 + 0.04))), g)
		for t: float in [-0.25, 0.1, 0.35]:
			_part(_box(Vector3(3.8, 0.35, 0.1)), _timber(0), Transform3D(Basis(Vector3.BACK, t), Vector3(wx, 3.9 + t * 1.6, z1 + 0.14)))
		k += 1
	for wz: float in [-70.0, -66.0]:
		_own(_mi("WindowE", _box(Vector3(0.12, 2.0, 2.8)), amber if wz < -68 else pane, Transform3D(Basis.IDENTITY, Vector3(x1 + 0.04, 3.9, wz))), g)
		_part(_box(Vector3(0.1, 0.35, 3.4)), _timber(0), Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(x1 + 0.14, 3.9, wz)))
	var l := _label("FLURRY RIDGE LODGE", Vector3(25, 6.4, z1 + 0.1), Vector3(0, 0, 1), 70, Color(1.0, 0.9, 0.7), g)
	l.outline_size = 12
	l.pixel_size = 0.016
	# The front deck: open, its whole front a ramp down to the snow.
	var dpts := PackedVector3Array([Vector3(x0 + 0.05, -0.5, z1), Vector3(x1, -0.5, z1), Vector3(x0 + 0.05, FLOOR_Y, z1), Vector3(x1, FLOOR_Y, z1),
		Vector3(x0 + 0.05, FLOOR_Y, z1 + 7.0), Vector3(x1, FLOOR_Y, z1 + 7.0), Vector3(x0 + 0.05, 0.28, z1 + 14.0), Vector3(x1, 0.28, z1 + 14.0),
		Vector3(x0 + 0.05, -0.5, z1 + 14.0), Vector3(x1, -0.5, z1 + 14.0)])
	_hull_body("FrontDeck", dpts, Transform3D.IDENTITY, planks, g, "wood")
	# The rear door's step down to the snow.
	_ramp("RearStep", Vector3(x1, FLOOR_Y, -82), Vector3(x1 + 5.0, 0.32, -82), 8.0, planks, g, "wood", 0.8)
	# The roof: a firing deck (railed), the chalet gable as cover, the
	# chimney; the pile on the west, the service ramp's landing south-east.
	var solid := _group("Terrain", g)
	var rail := _timber(2)
	_solid_box("RoofRailN", Vector3(x1 - x0 + 1.0, 1.1, 0.3), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, ROOF_Y + 0.55, z0 - 0.35)), rail, solid, "wood")
	_solid_box("RoofRailE", Vector3(0.3, 1.1, z1 - z0 + 1.0), Transform3D(Basis.IDENTITY, Vector3(x1 + 0.35, ROOF_Y + 0.55, (z0 + z1) * 0.5)), rail, solid, "wood")
	_solid_box("RoofRailS", Vector3(54.0 - x0 + 0.5, 1.1, 0.3), Transform3D(Basis.IDENTITY, Vector3((x0 - 0.5 + 54.0) * 0.5, ROOF_Y + 0.55, z1 + 0.35)), rail, solid, "wood")
	var gable := PackedVector3Array()
	for gx: float in [26.0, 40.0]:
		for gz: float in [-82.0, -68.0]:
			gable.append(Vector3(gx, ROOF_Y, gz))
			gable.append(Vector3(gx, ROOF_Y + 3.0, gz))
		gable.append(Vector3(gx, ROOF_Y + 5.6, -75.0))
	_hull_body("Gable", gable, Transform3D.IDENTITY, wall, g, "wood")
	var groof := PackedVector3Array()
	for gx: float in [25.4, 40.6]:
		groof.append(Vector3(gx, ROOF_Y + 2.9, -82.8))
		groof.append(Vector3(gx, ROOF_Y + 2.9, -67.2))
		groof.append(Vector3(gx, ROOF_Y + 6.0, -75.0))
		groof.append(Vector3(gx, ROOF_Y + 5.5, -75.0))
	_own(_mi("GableSnow", _hull_mesh(groof), snow_m), g)
	_own(_mi("GableWindow", _box(Vector3(0.12, 1.6, 3.0)), amber, Transform3D(Basis.IDENTITY, Vector3(40.05, ROOF_Y + 2.4, -75))), g)
	_solid_box("Chimney", Vector3(3.0, 5.0, 3.4), Transform3D(Basis.IDENTITY, Vector3(12.2, ROOF_Y + 2.5, -74)), stone, g, "concrete")
	var smoke := Weapons.puffs(Color(0.5, 0.5, 0.52, 0.4), 14, 4.0, 1.0)
	smoke.direction = Vector3.UP
	smoke.gravity = Vector3(0.8, 1.0, 0.2)
	smoke.position = Vector3(12.2, ROOF_Y + 5.3, -74)
	smoke.name = "ChimneySmoke"
	_own(smoke, g)
	smoke.emitting = true
	# The service ramp up to the roof's south-east corner, its landing.
	_ramp("ServiceRamp", Vector3(x1, ROOF_Y, -55.5), Vector3(x1 + 30.0, 0.3, -55.5), 8.0, planks, g, "wood", 1.0)
	_floor("Landing", Rect2(54, -59.5, 6, 8), ROOF_Y, planks, g, "wood", 0.5)
	for p: Vector3 in [Vector3(54.4, 0, -52.0), Vector3(54.4, 0, -59.0)]:
		_solid_cyl("LandingPost", 0.25, ROOF_Y - FLOOR_Y, Vector3(p.x, (ROOF_Y + FLOOR_Y) * 0.5 - 0.25, p.z), _timber(1), g)
	_solid_box("LandingRailS", Vector3(6.0, 1.1, 0.3), Transform3D(Basis.IDENTITY, Vector3(57, ROOF_Y + 0.55, -51.65)), rail, solid, "wood")
	_solid_box("LandingRailW", Vector3(0.3, 1.1, 8.0), Transform3D(Basis.IDENTITY, Vector3(54.15, ROOF_Y + 0.55, -55.5)), rail, solid, "wood")
	var slope := atan2(ROOF_Y - 0.3, 30.0)
	for z: float in [-59.35, -51.65]:
		var c := Vector3(x1 + 9.0, ROOF_Y - (ROOF_Y - 0.3) * 9.0 / 30.0 + 0.55, z)
		_solid_box("RampRail", Vector3(18.0 / cos(slope), 1.1, 0.25), Transform3D(Basis(Vector3.BACK, -slope), c), rail, solid, "wood")
	# String lights along the roof's front and the ramp.
	var bulbs: Array = []
	var bcol: Array = []
	var cols := [Color(1.0, 0.75, 0.35), Color(1.0, 0.3, 0.25), Color(0.4, 0.8, 1.0), Color(0.5, 1.0, 0.5)]
	var line := [Vector3(x0, ROOF_Y + 1.6, z1 + 0.4), Vector3(54, ROOF_Y + 1.6, z1 + 0.4), Vector3(x1 + 0.4, ROOF_Y + 1.6, z1 + 0.4), Vector3(x1 + 0.4, ROOF_Y + 1.6, z0)]
	for i in line.size() - 1:
		var a: Vector3 = line[i]
		var b: Vector3 = line[i + 1]
		var n := int(a.distance_to(b) / 1.2)
		for j in n:
			var t := float(j) / n
			var p := a.lerp(b, t) + Vector3.DOWN * 0.5 * sin(fmod(t * a.distance_to(b), 6.0) / 6.0 * PI)
			bulbs.append(Transform3D(Basis.from_scale(Vector3.ONE * 0.16), p))
			bcol.append(cols[j % 4])
	var bm := _vertex_color_mat(0.4)
	bm.emission_enabled = true
	bm.emission_energy_multiplier = 2.4
	bm.emission = Color(1.0, 0.8, 0.5)
	_scatter("StringLights", _sphere(1.0, 6), bm, bulbs, bcol, g, false)
	# Inside: the damaged fireplace (it still burns), the bar, the furniture
	# knocked about, the loose ceiling.
	_wallb("Hearth", x0 + 1, x0 + 3.2, -78, -70, FLOOR_Y, FLOOR_Y + 4.2, stone, g, "concrete")
	_own(_mi("Firebox", _box(Vector3(0.2, 1.8, 3.4)), _mat(Color(0.05, 0.04, 0.04), 1.0), Transform3D(Basis.IDENTITY, Vector3(x0 + 3.25, FLOOR_Y + 1.0, -74))), g)
	var fire := Node3D.new()
	fire.name = "Fireplace"
	fire.set_script(load("res://scripts/battle/trailer_park_fire.gd"))
	fire.set("kind", "pit")
	fire.set("radius", 2.0)
	fire.set("dps", 8.0)
	fire.set("glow", 2.2)
	fire.set("flame_size", 0.6)
	fire.position = Vector3(x0 + 4.2, FLOOR_Y, -74)
	_own(fire, g)
	for kk in 4:
		_part(_box(Vector3(0.9, 0.5, 0.7)), stone, Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf())), Vector3(x0 + 5.0 + rng.randf() * 2.0, FLOOR_Y + 0.25, -79.0 + kk * 3.0)))
	_wallb("Bar", 16, 34, z0 + 1, z0 + 3, FLOOR_Y, FLOOR_Y + 1.3, _timber(2), g)
	var furn := [[Vector3(20, 0, -68), Vector3(2.6, 1.0, 1.6), 0.4], [Vector3(30, 0, -71), Vector3(2.6, 1.0, 1.6), 1.2], [Vector3(25, 0, -82), Vector3(2.6, 1.0, 1.6), 2.6],
		[Vector3(35, 0, -78), Vector3(0.9, 1.2, 0.9), 0.3], [Vector3(17, 0, -77), Vector3(0.9, 1.2, 0.9), 1.0], [Vector3(33, 0, -64), Vector3(0.9, 1.2, 0.9), 2.2],
		[Vector3(46, 0, -67), Vector3(1.4, 2.0, 0.8), 0.1], [Vector3(55, 0, -86), Vector3(2.0, 1.4, 0.9), 0.0]]
	for f: Array in furn:
		var p: Vector3 = f[0]
		var sz: Vector3 = f[1]
		_prop("box", Vector3(p.x, FLOOR_Y + sz.y * 0.5 + 0.02, p.z), sz, Color(0.45, 0.3, 0.18), g, f[2])
	_drop_piece("LooseCeiling1", Vector3(24, FLOOR_Y, -80), 4.6, g)
	_drop_piece("LooseCeiling2", Vector3(32, FLOOR_Y, -66), 4.6, g)
	# Hanging boards where the ceiling's going.
	for p: Vector3 in [Vector3(22, hh - 0.6, -82), Vector3(27, hh - 0.8, -79), Vector3(34, hh - 0.7, -65)]:
		_part(_box(Vector3(3.0, 0.15, 0.5)), inner, Transform3D(Basis(Vector3.BACK, rng.randf_range(0.3, 0.7)), p))
	_light("HallLamp", Vector3(26, 5.6, -75), Color(1.0, 0.72, 0.45), 0.9, 17.0, g)
	_light("CorridorLamp", Vector3(50, 5.4, -66), Color(1.0, 0.75, 0.5), 0.8, 12.0, g)
	_light("RearLamp", Vector3(50, 5.4, -82), Color(1.0, 0.75, 0.5), 0.8, 12.0, g)
	# The rear room: shelves and first-aid boxes along the walls.
	_wallb("Shelves", 43, 57, z0 + 1, z0 + 2.4, FLOOR_Y, FLOOR_Y + 2.6, _timber(1), g)
	for kk in 5:
		_part(_box(Vector3(1.0, 0.7, 0.8)), white if kk % 2 == 0 else red, Transform3D(Basis.IDENTITY, Vector3(44.5 + kk * 2.6, FLOOR_Y + 2.95, z0 + 1.7)))
	_sfx_loop("LodgeCreak", "res://assets/sfx/creak_loop.wav", Vector3(30, 4, -75), -10.0, 14.0, g)


func _drop_piece(node_name: String, at: Vector3, drop: float, parent: Node) -> void:
	var bl := Node3D.new()
	bl.name = node_name
	bl.set_script(load("res://scripts/battle/battle_blast.gd"))
	bl.set("kind", "drop")
	bl.set("trigger", 4.5)
	bl.set("radius", 4.5)
	bl.set("damage", 18.0)
	bl.set("knock", 6.0)
	bl.set("warn", 1.3)
	bl.set("rearm", 18.0)
	bl.set("drop_height", drop)
	bl.position = at
	bl.add_child(_mi("Piece", _box(Vector3(4.2, 0.45, 3.2)), _tex_mat(Color(0.45, 0.32, 0.22), "planks", 0.3), Transform3D(Basis(Vector3.BACK, 0.08), Vector3.UP * drop)))
	_own(bl, parent)


# ================================================================ the base
func _base(g0: Node) -> void:
	var g := _group("Base", g0)
	# The giant snowman.
	var sm := Vector3(34, 0.2, -20)
	var parts := [[5.5, 4.6], [4.0, 11.6], [2.9, 17.0]]
	for p: Array in parts:
		var r: float = p[0]
		var c := sm + Vector3.UP * float(p[1])
		var sb := StaticBody3D.new()
		sb.name = "Snowman"
		sb.position = c
		sb.set_meta("surface", "snow")
		var cs := CollisionShape3D.new()
		var sh := SphereShape3D.new()
		sh.radius = r
		cs.shape = sh
		sb.add_child(cs)
		sb.add_child(_mi("Ball", _sphere(r, 20), snow_m))
		_own(sb, g)
	var coal := _mat(Color(0.05, 0.05, 0.06), 0.8)
	for k in 3:
		_part(_sphere(0.45, 8), coal, Transform3D(Basis.IDENTITY, sm + Vector3(0, 9.6 + k * 1.5, 3.9 - absf(k - 1) * 0.35)))
	for s: float in [-1.0, 1.0]:
		_part(_sphere(0.4, 8), coal, Transform3D(Basis.IDENTITY, sm + Vector3(s * 1.0, 17.8, 2.55)))
		_beam(sm + Vector3(s * 3.6, 12.6, 0), sm + Vector3(s * 8.5, 15.5, 0.5), 0.22, _mat(Color(0.32, 0.22, 0.14), 0.9))
	_own(_mi("Carrot", _cyl(0.0, 2.6, 0.42, 10), orange, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), sm + Vector3(0, 17.0, 3.9))), g)
	_own(_mi("HatBrim", _cyl(3.0, 0.3, -1.0, 20), coal, Transform3D(Basis.IDENTITY, sm + Vector3(0, 19.4, 0))), g)
	_own(_mi("Hat", _cyl(2.0, 3.0, -1.0, 20), coal, Transform3D(Basis.IDENTITY, sm + Vector3(0, 21.0, 0))), g)
	_own(_mi("HatBand", _cyl(2.05, 0.5, -1.0, 20), red, Transform3D(Basis.IDENTITY, sm + Vector3(0, 19.9, 0))), g)
	var scarf := TorusMesh.new()
	scarf.inner_radius = 2.9
	scarf.outer_radius = 3.6
	_own(_mi("Scarf", scarf, red, Transform3D(Basis.IDENTITY, sm + Vector3(0, 14.6, 0))), g)
	_own(_mi("ScarfEnd", _box(Vector3(0.9, 3.2, 0.3)), red, Transform3D(Basis(Vector3.BACK, 0.2), sm + Vector3(2.0, 13.0, 3.0))), g)
	# The winter-festival bonfire in the middle of the base (it burns: keep
	# off it), log benches round it, bunting strung over the square.
	var fire := Node3D.new()
	fire.name = "Bonfire"
	fire.set_script(load("res://scripts/battle/trailer_park_fire.gd"))
	fire.set("kind", "pit")
	fire.set("radius", 3.2)
	fire.set("dps", 10.0)
	fire.set("glow", 3.0)
	fire.set("flame_size", 1.2)
	fire.position = Vector3(74, 0.4, -6)
	_own(fire, g)
	var logs := _mat(Color(0.36, 0.24, 0.15), 0.9)
	for k in 6:
		var a := TAU * k / 6.0
		_part(_cyl(0.5, 2.2, -1.0, 8), logs, Transform3D(Basis(Vector3(cos(a), 0, sin(a)).cross(Vector3.UP).normalized(), 0.0) * Basis(Vector3.BACK, 0.7) * Basis(Vector3.UP, a), Vector3(74 + cos(a) * 1.2, 1.0, -6 + sin(a) * 1.2)))
	_rocks_at("FireRing", [[71.4, -6.0, 1.2], [76.6, -6.0, 1.2], [74.0, -8.6, 1.2], [74.0, -3.4, 1.2]], g, null, false)
	var poles := [Vector3(48, 0.4, -46), Vector3(66, 0.4, -24), Vector3(84, 0.4, -24), Vector3(62, 0.4, 14), Vector3(56, 0.4, 34), Vector3(28, 0.4, 48), Vector3(38, 0.4, 8)]
	for p: Vector3 in poles:
		_solid_cyl("BuntingPole", 0.18, 9.0, p + Vector3.UP * 4.5, _timber(1), g)
		_part(_sphere(0.35, 8), red, Transform3D(Basis.IDENTITY, p + Vector3.UP * 9.1))
	var flags: Array = []
	var fcol: Array = []
	var fc := [Color(0.9, 0.15, 0.12), Color(1.0, 0.8, 0.15), Color(0.2, 0.5, 0.95), Color(0.25, 0.75, 0.35), Color(1.0, 1.0, 1.0)]
	for pr: Array in [[0, 1], [1, 2], [2, 4], [4, 3], [3, 1], [3, 6], [6, 0], [6, 5]]:
		var a: Vector3 = poles[pr[0]] + Vector3.UP * 8.6
		var b: Vector3 = poles[pr[1]] + Vector3.UP * 8.6
		var n := int(a.distance_to(b) / 1.3)
		var prev := a
		for k in range(1, n + 1):
			var t := float(k) / n
			var q := a.lerp(b, t) + Vector3.DOWN * 1.6 * 4.0 * t * (1.0 - t)
			_beam(prev, q, 0.03, black, 4)
			prev = q
			flags.append(Transform3D(Basis.looking_at((b - a).normalized(), Vector3.UP) * Basis(Vector3.FORWARD, PI) * Basis.from_scale(Vector3(0.05, 0.75, 0.6)), q + Vector3.DOWN * 0.4))
			fcol.append(fc[k % fc.size()])
	var fm := _vertex_color_mat(0.7)
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	_scatter("Bunting", _cyl(1.0, 1.0, 0.0, 3), fm, flags, fcol, g, false)
	# Huts (cover) about the base, ski racks against the pile.
	_hut("TicketHut", Vector2(24, 22), PI, Vector3(7, 4.0, 5), g, true)
	_hut("RentalHut", Vector2(46, 34), -PI * 0.5, Vector3(9, 4.5, 7), g, true)
	_hut("SchoolHut", Vector2(62, -26), PI, Vector3(6, 4.0, 5), g, false)
	for k in 3:
		var p := Vector3(11.0, 0.4, -48.0 + k * 4.2)
		_solid_box("SkiRack", Vector3(1.0, 1.6, 3.6), Transform3D(Basis.IDENTITY, p + Vector3(0.5, 0.8, 0)), _timber(1), g, "wood")
		for j in 6:
			_part(_box(Vector3(0.1, 3.2, 0.14)), cols_ski(j), Transform3D(Basis(Vector3.BACK, -0.12), p + Vector3(1.15, 1.6, -1.5 + j * 0.6)))
	# The maintenance garage in the north-east corner (cover), a fuel tank
	# leaking beside it.
	var gc := Vector3(128, 0.3, -74)
	_solid_box("Garage", Vector3(22, 9, 14), Transform3D(Basis.IDENTITY, gc + Vector3(0, 4.3, 0)), _tex_mat(Color(0.62, 0.64, 0.66), "asphalt", 0.08), g, "metal")
	_own(_mi("GarageSnow", _box(Vector3(22.6, 0.5, 14.6)), snow_m, Transform3D(Basis.IDENTITY, gc + Vector3(0, 8.95, 0))), g)
	for k in 2:
		_own(_mi("RollDoor", _box(Vector3(7.0, 6.0, 0.12)), _mat(Color(0.75, 0.62, 0.2), 0.6, 0.3), Transform3D(Basis.IDENTITY, gc + Vector3(-5.0 + k * 10.0, 3.0, 7.05))), g)
	var tank := Vector3(108, 0.4, -72)
	_own(_mi("FuelTank", _cyl(1.6, 6.0, -1.0, 16), _mat(Color(0.9, 0.9, 0.86), 0.5, 0.4), Transform3D(Basis(Vector3.BACK, PI * 0.5), tank + Vector3(0, 1.8, 0))), g)
	_collider("FuelTankCol", _box_shape(Vector3(6.0, 3.2, 3.2)), Transform3D(Basis.IDENTITY, tank + Vector3(0, 1.8, 0)), g, "metal")
	var bl := Node3D.new()
	bl.name = "FuelTankBlast"
	bl.set_script(load("res://scripts/battle/battle_blast.gd"))
	bl.set("kind", "car")
	bl.set("trigger", 7.0)
	bl.set("radius", 10.0)
	bl.set("damage", 24.0)
	bl.set("knock", 12.0)
	bl.set("warn", 1.6)
	bl.set("rearm", 30.0)
	bl.position = tank
	_own(bl, g)
	# Pines round the base's edges (stands, solid).
	var stands := [[130.0, 58.0, 3.5], [6.0, 50.0, 3.0]]
	var i := 0
	for s: Array in stands:
		_stand("BaseStand%d" % i, Vector2(s[0], s[1]), s[2], int(float(s[2]) * 2.0), g)
		i += 1


func cols_ski(j: int) -> Material:
	return [red, _mat(Color(0.2, 0.4, 0.9), 0.5), yellow, white, orange, _mat(Color(0.2, 0.7, 0.4), 0.5)][j % 6]


# ================================================================ the pond
func _pond(g0: Node) -> void:
	var g := _group("Pond", g0)
	_thin = [Vector3(90, -8, 6.0), Vector3(114, 14, 7.0), Vector3(80, 20, 5.5)]
	# The ice: one sheet at y 0, holes where it's thin.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var x := POND_C.x - POND_R.x * 1.1
	while x < POND_C.x + POND_R.x * 1.1:
		var z := POND_C.y - POND_R.y * 1.1
		while z < POND_C.y + POND_R.y * 1.1:
			var c := Vector2(x + 0.5, z + 0.5)
			var e := Vector2((c.x - POND_C.x) / POND_R.x, (c.y - POND_C.y) / POND_R.y).length()
			var keep := e <= 1.075
			for t: Vector3 in _thin:
				if c.distance_to(Vector2(t.x, t.y)) < t.z - 0.6:
					keep = false
			if keep:
				var a := Vector3(x, 0, z)
				var b := Vector3(x + 1, 0, z)
				var cc := Vector3(x, 0, z + 1)
				var d := Vector3(x + 1, 0, z + 1)
				for v: Vector3 in [a, b, cc, b, d, cc]:
					st.set_normal(Vector3.UP)
					st.set_uv(Vector2(v.x, v.z) * 0.2)
					st.add_vertex(v)
				faces.append_array([a, b, cc, b, d, cc])
			z += 1.0
		x += 1.0
	var pond_ice := ShaderMaterial.new()
	pond_ice.shader = load("res://shaders/ice.gdshader")
	pond_ice.set_shader_parameter("deep", Color(0.42, 0.6, 0.76))
	pond_ice.set_shader_parameter("light", Color(0.85, 0.94, 1.0))
	pond_ice.set_shader_parameter("glow", 0.08)
	var sb := StaticBody3D.new()
	sb.name = "PondIce"
	sb.set_meta("surface", "ice")
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	cs.shape = shape
	sb.add_child(cs)
	sb.add_child(_mi("Mesh", st.commit(), pond_ice))
	_own(sb, g)
	var water := _mat(Color(0.03, 0.09, 0.13), 0.1, 0.2)
	_own(_mi("PondWater", _cyl(1.0, 0.1, -1.0, 40), water, Transform3D(Basis.from_scale(Vector3(POND_R.x * 1.05, 1.0, POND_R.y * 1.05)), Vector3(POND_C.x, -0.8, POND_C.y))), g)
	# Thin ice: darker, cracked in rings, flagged round; lethal through it.
	var thin_m := _mat(Color(0.28, 0.42, 0.55, 0.55), 0.1, 0.2)
	var crack := _mat(Color(0.95, 0.98, 1.0, 0.9), 0.3, 0.0, 0.4)
	var i := 0
	for t: Vector3 in _thin:
		var c := Vector3(t.x, 0, t.y)
		_own(_mi("ThinIce%d" % i, _cyl(t.z + 0.4, 0.02, -1.0, 32), thin_m, Transform3D(Basis.IDENTITY, c + Vector3.UP * 0.02)), g)
		for rr: float in [0.35, 0.65, 0.95]:
			var ring := TorusMesh.new()
			ring.inner_radius = t.z * rr
			ring.outer_radius = t.z * rr + 0.12
			ring.rings = 32
			ring.ring_segments = 3
			_own(_mi("Crack", ring, crack, Transform3D(Basis.from_scale(Vector3(1, 0.2, 1)), c + Vector3.UP * 0.04)), g)
		for k in 7:
			var a := TAU * k / 7.0 + rng.randf() * 0.3
			_part(_box(Vector3(0.1, 0.02, t.z * 0.9)), crack, Transform3D(Basis(Vector3.UP, a), c + Vector3(sin(a), 0, cos(a)) * t.z * 0.5 + Vector3.UP * 0.045))
		for k in 6:
			var a := TAU * k / 6.0
			var p := c + Vector3(cos(a), 0, sin(a)) * (t.z + 1.6)
			_solid_cyl("ThinFlag", 0.08, 2.4, p + Vector3.UP * 1.2, black, g)
			_part(_box(Vector3(0.9, 0.6, 0.05)), red, Transform3D(Basis(Vector3.UP, a), p + Vector3(0, 2.1, 0) + Vector3(-sin(a), 0, cos(a)) * 0.45))
		_hazard("ThinIce%d" % i, "lethal", Vector3(t.x, -2.2, t.y), Vector3((t.z - 0.6) * 0.85, 1.2, (t.z - 0.6) * 0.85), g)
		i += 1
	# The dock on the west shore (a low wooden pier out over the ice).
	var planks := _tex_mat(Color(0.55, 0.4, 0.27), "planks", 0.35)
	var dz0 := 1.0
	var dz1 := 7.0
	var dpts := PackedVector3Array()
	for z: float in [dz0, dz1]:
		dpts.append_array([Vector3(52, 0.3, z), Vector3(56, 0.65, z), Vector3(70, 0.65, z), Vector3(73, 0.02, z), Vector3(52, -0.6, z), Vector3(73, -0.6, z)])
	_hull_body("Dock", dpts, Transform3D.IDENTITY, planks, g, "wood")
	for k in 5:
		for z: float in [dz0 - 0.2, dz1 + 0.2]:
			_part(_cyl(0.2, 1.8, -1.0, 8), _timber(1), Transform3D(Basis.IDENTITY, Vector3(57.0 + k * 3.2, 0.5, z)))
	# The pump house on the north shore (cover), steaming, humming.
	var ph := Vector3(98, 0.35, -40)
	_solid_box("PumpHouse", Vector3(12, 6.0, 8), Transform3D(Basis.IDENTITY, ph + Vector3(0, 2.7, 0)), _blocks(Color(0.62, 0.6, 0.56), Color(0.52, 0.51, 0.48), Color(0.3, 0.3, 0.3), Vector2(1.4, 0.7), 0.05), g, "concrete")
	var proof := PackedVector3Array([Vector3(-6.8, 5.7, -4.8), Vector3(6.8, 5.7, -4.8), Vector3(-6.8, 5.7, 4.8), Vector3(6.8, 5.7, 4.8), Vector3(-6.8, 8.0, 0), Vector3(6.8, 8.0, 0)])
	_hull_body("PumpRoof", proof, Transform3D(Basis.IDENTITY, ph), snow_m, g, "snow")
	_own(_mi("PumpWin", _box(Vector3(2.4, 1.4, 0.1)), amber, Transform3D(Basis.IDENTITY, ph + Vector3(-3, 3.2, 4.05))), g)
	_own(_mi("PumpDoor", _box(Vector3(2.2, 3.4, 0.1)), _mat(Color(0.25, 0.32, 0.38), 0.6, 0.4), Transform3D(Basis.IDENTITY, ph + Vector3(2.5, 1.7, 4.05))), g)
	_tube("PumpPipe", [ph + Vector3(6.0, 1.0, 1.5), ph + Vector3(8.0, 1.0, 1.5), ph + Vector3(8.0, 4.0, 1.5)], 0.35, _mat(Color(0.25, 0.42, 0.62), 0.5, 0.5), g)
	_hazard("PumpSteam", "damage", ph + Vector3(9.2, 1.6, 1.5), Vector3(1.6, 1.6, 1.6), g, {"dps": 14.0, "pulse_on": 1.2, "pulse_off": 3.6, "fx": "steam"})
	_sfx_loop("PumpHum", "res://assets/sfx/hum_loop.wav", ph + Vector3(0, 2, 0), -14.0, 12.0, g)
	_light("PumpLamp", ph + Vector3(0, 5.0, 5.0), Color(1.0, 0.8, 0.55), 1.2, 12.0, g)
	# Snow guns round the shore, rocks.
	_snow_gun("PondGun1", Vector2(60, -22), 0.8, g)
	_snow_gun("PondGun2", Vector2(140, 22), -2.2, g)
	_snow_gun("PondGun3", Vector2(120, 38), -1.0, g)
	_rocks_at("ShoreRocks", [[134.0, -18.0, 2.2], [62.0, 26.0, 2.0], [126.0, 34.0, 1.8]], g)
	_run_sign("IceSign", _g(58.0, -26.0), Vector3(-1, 0, 0), "warn", g)
	_run_sign("IceSign2", _g(132.0, 30.0), Vector3(1, 0, 0), "warn", g)


# ================================================================ the parking
func _parking(g0: Node) -> void:
	var g := _group("Parking", g0)
	var lot := _tex_mat(Color(0.27, 0.27, 0.29), "asphalt", 0.09, 0.92)
	_curb("Lot", Vector3(LOT.get_center().x, 0.33, LOT.get_center().y), 0.0, Vector3(LOT.size.x, 0.16, LOT.size.y), lot, g, 1.2)
	var lines: Array = []
	for row: float in [56.0, 84.0]:
		var x := LOT.position.x + 4.0
		while x < LOT.end.x - 4.0:
			lines.append(Transform3D(Basis.from_scale(Vector3(0.2, 0.02, 6.0)), Vector3(x, 0.5, row)))
			x += 4.0
	_scatter("LotLines", _box(Vector3.ONE), _mat(Color(0.85, 0.85, 0.8, 0.6), 0.7), lines, [], g, false)
	var cracks: Array = []
	for k in 40:
		cracks.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(rng.randf_range(2, 6), 0.02, 0.12)), Vector3(rng.randf_range(LOT.position.x + 3, LOT.end.x - 3), 0.505, rng.randf_range(LOT.position.y + 3, LOT.end.y - 3))))
	_scatter("LotCracks", _box(Vector3.ONE), _mat(Color(0.1, 0.1, 0.1), 0.9), cracks, [], g, false)
	var drift: Array = []
	for k in 30:
		drift.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(rng.randf_range(1.5, 3.5), rng.randf_range(0.15, 0.35), rng.randf_range(1.0, 2.5))), Vector3(rng.randf_range(LOT.position.x + 2, LOT.end.x - 2), 0.45, rng.randf_range(LOT.position.y + 2, LOT.end.y - 2))))
	_scatter("LotDrifts", _sphere(1.0, 8), snow_m, drift, [], g)
	# Buses (one leaking), plows, cars under snow.
	_bus("Bus1", Vector3(40, 0.5, 58), 0.0, g)
	_bus("Bus2", Vector3(92, 0.5, 84), 0.0, g)
	var bl := Node3D.new()
	bl.name = "BusBlast"
	bl.set_script(load("res://scripts/battle/battle_blast.gd"))
	bl.set("kind", "car")
	bl.set("trigger", 7.5)
	bl.set("radius", 10.0)
	bl.set("damage", 24.0)
	bl.set("knock", 12.0)
	bl.set("warn", 1.7)
	bl.set("rearm", 28.0)
	bl.position = Vector3(92, 0.5, 84)
	_own(bl, g)
	_plow("Plow1", Vector3(66, 0.5, 82), 0.0, g)
	_plow("Plow2", Vector3(24, 0.5, 80), 0.4, g)
	var cars := [[Vector3(60, 0.5, 53.5), 0.0], [Vector3(73, 0.5, 53.5), PI], [Vector3(100, 0.5, 55), 0.1], [Vector3(116, 0.5, 63), PI * 0.5], [Vector3(34, 0.5, 87), PI], [Vector3(50, 0.5, 87), 0.05]]
	var i := 0
	for c: Array in cars:
		_parked_car("Car%d" % i, c[0], c[1], g)
		i += 1
	# Light poles (two lit), plowed piles at the corners.
	var lamp := _mat(Color(1.0, 0.88, 0.62), 0.4, 0.0, 2.8)
	var li := 0
	for p: Vector3 in [Vector3(52, 0.5, 64), Vector3(86, 0.5, 76)]:
		_solid_cyl("LotPole", 0.22, 10.0, p + Vector3.UP * 5.0, steel, g)
		_part(_box(Vector3(2.4, 0.3, 0.6)), steel, Transform3D(Basis.IDENTITY, p + Vector3(0, 9.9, 0)))
		_part(_box(Vector3(0.9, 0.25, 0.5)), lamp, Transform3D(Basis.IDENTITY, p + Vector3(0.8, 9.7, 0)))
		_light("LotLamp%d" % li, p + Vector3(0.8, 9.0, 0), Color(1.0, 0.85, 0.6), 1.5, 20.0, g)
		li += 1
	for c: Vector3 in [Vector3(16, 0.3, 88), Vector3(118, 0.3, 51)]:
		var pts := PackedVector3Array([Vector3(-5, 0, -4), Vector3(5, 0, -4), Vector3(-5, 0, 4), Vector3(5, 0, 4), Vector3(-2, 3.2, -1), Vector3(2.5, 3.6, 0.5), Vector3(-1, 3.0, 2)])
		_hull_body("PlowPile", pts, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), c), snow_m, g, "snow")


func _bus(node_name: String, at: Vector3, yaw: float, parent: Node) -> void:
	var b := Basis(Vector3.UP, yaw)
	_solid_box(node_name, Vector3(14, 3.8, 4.2), Transform3D(b, at + Vector3.UP * 2.2), _mat(Color(0.95, 0.72, 0.12), 0.55, 0.3), parent, "metal")
	_own(_mi(node_name + "Snow", _box(Vector3(13.6, 0.5, 4.0)), snow_m, Transform3D(b, at + Vector3.UP * 4.3)), parent)
	for s: float in [-1.0, 1.0]:
		_own(_mi(node_name + "Windows", _box(Vector3(11.0, 1.2, 0.08)), _mat(Color(0.12, 0.15, 0.18), 0.2, 0.3), Transform3D(b, at + b * Vector3(-0.5, 3.0, s * 2.12))), parent)
		for x: float in [-4.5, 4.0]:
			_part(_cyl(0.6, 0.5, -1.0, 12), black, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), at + b * Vector3(x, 0.6, s * 2.0)))


func _plow(node_name: String, at: Vector3, yaw: float, parent: Node) -> void:
	var b := Basis(Vector3.UP, yaw)
	var body := _mat(Color(0.95, 0.5, 0.08), 0.55, 0.3)
	_solid_box(node_name, Vector3(8.0, 2.4, 3.2), Transform3D(b, at + Vector3.UP * 1.6), body, parent, "metal")
	_solid_box(node_name + "Cab", Vector3(2.8, 2.0, 3.0), Transform3D(b, at + b * Vector3(2.4, 3.8, 0)), body, parent, "metal")
	_own(_mi(node_name + "Glass", _box(Vector3(0.08, 1.2, 2.6)), _mat(Color(0.12, 0.15, 0.18), 0.2, 0.3), Transform3D(b, at + b * Vector3(3.82, 4.0, 0))), parent)
	_own(_mi(node_name + "Blade", _box(Vector3(0.5, 1.6, 5.0)), yellow, Transform3D(b * Basis(Vector3.BACK, 0.2), at + b * Vector3(4.7, 1.0, 0))), parent)
	_collider(node_name + "BladeCol", _box_shape(Vector3(0.6, 1.6, 5.0)), Transform3D(b, at + b * Vector3(4.7, 1.0, 0)), parent, "metal")
	_own(_mi(node_name + "Snow", _box(Vector3(7.6, 0.4, 3.0)), snow_m, Transform3D(b, at + Vector3.UP * 2.95)), parent)


func _parked_car(node_name: String, at: Vector3, yaw: float, parent: Node) -> void:
	var cols := [Color(0.2, 0.32, 0.55), Color(0.5, 0.12, 0.1), Color(0.3, 0.3, 0.32), Color(0.85, 0.85, 0.82)]
	var body := _mat(cols[rng.randi() % cols.size()], 0.6, 0.4)
	var b := Basis(Vector3.UP, yaw)
	var hw := 2.3
	var pts := PackedVector3Array([Vector3(-5.2, 0.35, -hw), Vector3(-5.2, 0.35, hw), Vector3(5.2, 0.35, -hw), Vector3(5.2, 0.35, hw),
		Vector3(-5.2, 0.5, -hw), Vector3(-5.2, 0.5, hw), Vector3(-1.4, 2.3, -hw), Vector3(-1.4, 2.3, hw), Vector3(5.2, 2.3, -hw), Vector3(5.2, 2.3, hw)])
	_hull_body(node_name, pts, Transform3D(b, at), body, parent, "metal")
	var cab := PackedVector3Array([Vector3(-1.4, 2.3, -hw + 0.2), Vector3(-1.4, 2.3, hw - 0.2), Vector3(3.6, 2.3, -hw + 0.2), Vector3(3.6, 2.3, hw - 0.2),
		Vector3(0.0, 4.1, -hw + 0.4), Vector3(0.0, 4.1, hw - 0.4), Vector3(2.9, 4.1, -hw + 0.4), Vector3(2.9, 4.1, hw - 0.4)])
	_hull_body(node_name + "Cab", cab, Transform3D(b, at), body, parent, "metal")
	_own(_mi(node_name + "Snow", _box(Vector3(2.9, 0.45, hw * 2.0 - 0.8)), snow_m, Transform3D(b, at + b * Vector3(1.45, 4.3, 0))), parent)
	_own(_mi(node_name + "HoodSnow", _box(Vector3(3.6, 0.3, hw * 2.0 - 0.2)), snow_m, Transform3D(b * Basis(Vector3.BACK, 0.42), at + b * Vector3(-3.3, 1.55, 0))), parent)
	for s: float in [-1.0, 1.0]:
		for x: float in [-3.4, 3.2]:
			_part(_cyl(0.75, 0.6, -1.0, 12), black, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), at + b * Vector3(x, 0.75, s * (hw - 0.1))))


# ================================================================ the edge
## A timber trail fence along the ground from a to b (posts, two rails, a
## solid collider per bay), with broken bays (`gaps`: [t0, t1] along it).
func _fence(node_name: String, a: Vector2, b: Vector2, parent: Node, gaps: Array = [], height := 1.5, net := false) -> void:
	var n := maxi(1, int(a.distance_to(b) / 4.0))
	var wood := _timber(1)
	for i in n:
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		var broken := false
		for gp: Array in gaps:
			if t1 > float(gp[0]) and t0 < float(gp[1]):
				broken = true
		var q0 := a.lerp(b, t0)
		var q1 := a.lerp(b, t1)
		var p0 := _g(q0.x, q0.y)
		var p1 := _g(q1.x, q1.y)
		_part(_box(Vector3(0.3, height + 0.3, 0.3)), wood, Transform3D(Basis.IDENTITY, p0 + Vector3.UP * (height * 0.5)))
		if broken:
			# (a rail lying in the snow, a post leaning)
			_part(_box(Vector3(0.18, 0.18, p0.distance_to(p1))), wood, Transform3D(Basis.looking_at(p1 - p0, Vector3.UP) * Basis(Vector3.UP, 0.3), (p0 + p1) * 0.5 + Vector3.UP * 0.1))
			continue
		var d := p1 - p0
		var bs := Basis.looking_at(d.normalized(), Vector3.UP)
		for hy: float in ([height * 0.45, height * 0.9] if not net else [0.5, height - 0.1]):
			_part(_box(Vector3(0.14, 0.2, d.length())), wood, Transform3D(bs, (p0 + p1) * 0.5 + Vector3.UP * hy))
		if net:
			_part(_box(Vector3(0.05, height - 0.7, d.length())), _net_m, Transform3D(bs, (p0 + p1) * 0.5 + Vector3.UP * (height * 0.5 + 0.2)))
		_collider(node_name, _box_shape(Vector3(0.35, height + 0.4, d.length() + 0.1)), Transform3D(bs, (p0 + p1) * 0.5 + Vector3.UP * (height * 0.5)), parent, "wood")
	var pe := _g(b.x, b.y)
	_part(_box(Vector3(0.3, height + 0.3, 0.3)), wood, Transform3D(Basis.IDENTITY, pe + Vector3.UP * (height * 0.5)))


func _boundary(g0: Node) -> void:
	var g := _group("Boundary", g0)
	var solid := _group("Terrain", g)
	# North: the summit and the chute (broken over the outer cliff), then
	# the base behind the lodge.
	_fence("FenceN", Vector2(X0, -90.6), Vector2(-150, -90.6), solid, [[0.3, 0.42]])
	_fence("FenceChute", Vector2(-150, -89.6), Vector2(LIP_X - 1.0, -89.6), solid, [[0.18, 0.25], [0.68, 0.74]])
	_fence("FenceNE", Vector2(LODGE.end.x + 0.5, -90.6), Vector2(X1, -90.6), solid)
	for x: float in [-174.0, -130.0, -82.0]:
		_run_sign("CliffSign", _g(x, -87.5), Vector3(0, 0, 1), "drop", g)
	_hazard("OuterCliff", "lethal", Vector3(-20, -14, -112), Vector3(185, 12, 13), g)
	# West (the peak), south, east.
	_net_m = _mat(Color(1.0, 0.42, 0.08, 0.7), 0.7)
	_net_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_fence("FenceW", Vector2(-188.6, -90.6), Vector2(-188.6, 91.0), solid, [], 2.3, true)
	_fence("FenceS", Vector2(X0, 91.0), Vector2(X1, 91.0), solid, [], 2.3, true)
	_fence("FenceE", Vector2(X1, -90.6), Vector2(X1, 91.0), solid, [], 2.3, true)
	# Rocks heaped along the peak's foot, beyond the fence.
	var spots: Array = []
	var z := -84.0
	while z < 88.0:
		spots.append([rng.randf_range(-196.0, -192.0), z, rng.randf_range(4.0, 7.0)])
		z += 7.0
	_rocks_at("PeakRocks", spots, g, null, false)
	# The forest outside the fences (looks): on the hills south and east,
	# below the cliff, up the peak's flanks.
	var n := 0
	var tries := 0
	while n < 1700 and tries < 16000:
		tries += 1
		var x := rng.randf_range(GRID_X0 + 20.0, GRID_X1 - 20.0)
		var zz := rng.randf_range(GRID_Z0 + 20.0, GRID_Z1 - 20.0)
		var inside := x > X0 - 4.0 and x < X1 + 4.0 and zz > Z0 - 6.0 and zz < Z1 + 3.0
		if inside:
			continue
		if x < -200.0 and rng.randf() < 0.6:
			continue   # (the peak is mostly bare rock and snow)
		_tree(x, zz, rng.randf_range(10.0, 20.0))
		n += 1


func _far_view(g0: Node) -> void:
	var g := _group("FarView", g0)
	# The valley floor all round (the ground falls to it at the edges).
	var valley := _tex_mat(Color(0.86, 0.89, 0.95), "snow", 0.02, 0.8)
	_own(_mi("Valley", _box(Vector3(9000, 1.0, 9000)), valley, Transform3D(Basis.IDENTITY, Vector3(0, -32.7, 0))), g)
	# Snowy mountains on the horizon.
	var meshes: Array[ArrayMesh] = []
	for i in 3:
		meshes.append(_mountain_mesh(i * 37 + 3))
	var buckets: Array = [[], [], []]
	for k in 30:
		var a := TAU * k / 30.0 + rng.randf_range(-0.06, 0.06)
		var r := rng.randf_range(1100.0, 1700.0)
		var w := rng.randf_range(320.0, 600.0)
		var h := w * rng.randf_range(0.45, 0.75)
		(buckets[k % 3] as Array).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(w, h, w)), Vector3(cos(a) * r, -40.0, sin(a) * r)))
	for i in 3:
		_scatter("Mountains%d" % i, meshes[i], _vertex_color_mat(0.9), buckets[i], [], g)
	# Forest on the valley floor, a frozen lake, a little town's lights.
	var n := 0
	while n < 1100:
		var a := rng.randf() * TAU
		var r := rng.randf_range(330.0, 900.0)
		var x := cos(a) * r
		var z := sin(a) * r
		if Vector2(x - 420.0, (z + 420.0) * 1.3).length() < 170.0:
			continue
		var hh := rng.randf_range(12.0, 22.0)
		_pine_xf.append(Transform3D(Basis.from_scale(Vector3.ONE * hh).rotated(Vector3.UP, rng.randf() * TAU), Vector3(x, -32.4, z)))
		_pine_col.append(Color(0.9, 0.9, 0.9))
		n += 1
	_own(_mi("FrozenLake", _cyl(1.0, 0.2, -1.0, 40), _mat(Color(0.72, 0.82, 0.92), 0.08, 0.2), Transform3D(Basis.from_scale(Vector3(170, 1, 130)), Vector3(420, -32.1, -420))), g)
	var houses: Array = []
	var hcol: Array = []
	for k in 40:
		var p := Vector3(rng.randf_range(-520, -320), -32.2, rng.randf_range(-520, -380))
		var s := Vector3(rng.randf_range(10, 18), rng.randf_range(7, 12), rng.randf_range(9, 14))
		houses.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(s), p + Vector3.UP * s.y * 0.5))
		hcol.append(Color.from_hsv(0.07, rng.randf_range(0.2, 0.45), rng.randf_range(0.4, 0.65)))
	_scatter("Town", _box(Vector3.ONE), _vertex_color_mat(), houses, hcol, g)


func _mountain_mesh(seed_n: int) -> ArrayMesh:
	var r2 := RandomNumberGenerator.new()
	r2.seed = seed_n
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 13
	var ring0: Array[Vector3] = []
	var ring1: Array[Vector3] = []
	for k in sides:
		var a := TAU * k / sides + r2.randf_range(-0.12, 0.12)
		ring0.append(Vector3(cos(a), 0, sin(a)) * r2.randf_range(0.75, 1.15))
		var ridge := k % 2 == 0
		ring1.append(Vector3(cos(a + 0.1), 0, sin(a + 0.1)) * (r2.randf_range(0.42, 0.6) if ridge else r2.randf_range(0.2, 0.32)) + Vector3.UP * (r2.randf_range(0.48, 0.62) if ridge else r2.randf_range(0.36, 0.46)))
	var peak := Vector3(r2.randf_range(-0.15, 0.15), 1.0, r2.randf_range(-0.15, 0.15))
	var rock := Color(0.3, 0.33, 0.42)
	var snow := Color(0.93, 0.95, 1.0)
	for k in sides:
		var a0 := ring0[k]
		var a1 := ring0[(k + 1) % sides]
		var b0 := ring1[k]
		var b1 := ring1[(k + 1) % sides]
		var lc := rock.lerp(snow, 0.35 if k % 2 == 0 else 0.1)
		for v: Vector3 in [a0, b1, a1, a0, b0, b1]:
			st.set_color(lc)
			st.add_vertex(v)
		for v: Vector3 in [b0, peak, b1]:
			st.set_color(snow)
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()


# ================================================================ spawns, pickups, routes
func _spawns(g0: Node) -> void:
	var g := _group("Spawns", g0)
	var spots := [["Spawn1", Vector2(-178, -50), Vector3(1, 0, 0)], ["Spawn2", Vector2(-100.5, -32), Vector3(1, 0, 0)],
		["Spawn3", Vector2(-90, 24), Vector3(1, 0, 0)], ["Spawn4", Vector2(112, 84), Vector3(-1, 0, 0)]]
	var bay := _timber(0)
	for s: Array in spots:
		var c: Vector2 = s[1]
		var p := _g(c.x, c.y, 0.05)
		if s[0] == "Spawn4":
			p.y = 0.5
		var f: Vector3 = s[2]
		_battle_spawn(s[0], p, f, g)
		var b := Basis(Vector3.UP, atan2(-f.x, -f.z))
		_solid_box("BayBack", Vector3(7.6, 2.4, 0.7), Transform3D(b, p + b * Vector3(0, 0.6, 3.7)), bay, g, "wood")
		for k: float in [-1.0, 1.0]:
			_solid_box("BaySide", Vector3(0.7, 2.4, 5.4), Transform3D(b, p + b * Vector3(k * 3.9, 0.6, 1.4)), bay, g, "wood")
		_own(_mi("BaySnow", _box(Vector3(7.8, 0.4, 0.9)), snow_m, Transform3D(b, p + b * Vector3(0, 1.95, 3.7))), g)
		_own(_mi("BayPaint", _box(Vector3(6.6, 0.02, 6.0)), _mat(Color(0.95, 0.45, 0.1, 0.35), 0.6), Transform3D(b, p + b * Vector3(0, 0.08, 0.6))), g)


func _pickups(g0: Node) -> void:
	var g := _group("Pickups", g0)
	# The doc's plan.
	_battle_pickup("health", Vector3(52, FLOOR_Y, -83), g)          # the lodge's rear room
	_battle_pickup("health", _g(-166.0, -30.0), g)                   # the summit hut
	_battle_pickup("turbo", _g(-108.0, -50.0), g)                    # the main-slope shelf
	_battle_pickup("turbo", _g(-157.0, CHUTE_Z), g)                  # the Drop Zone approach
	_battle_pickup("weapon", _g(-58.0, 46.0, 1.4), g)                # the terrain-park box
	_battle_pickup("weapon", Vector3(50, 0.5, 72), g)                # the parking bay
	_battle_pickup("special", Vector3(-112, _crest(-112.0) + 4.25, RIDGE_Z - 10.5), g, "")   # the lift-ridge platform
	# More boxes (on route points: open, drivable ground).
	for p: Vector2 in [Vector2(-137, -40), Vector2(-63, -40), Vector2(-9, -16), Vector2(-146, 66), Vector2(-110, 34), Vector2(40, -34), Vector2(130, -56), Vector2(118, 42), Vector2(-28, 56), Vector2(-176, 8)]:
		_battle_pickup("weapon", _g(p.x, p.y), g)
	_battle_pickup("weapon", _g(-140.0, RIDGE_Z + 3.0), g, "homing")
	_battle_pickup("health", _g(98.0, -32.0), g)                    # the pump house (the pond's shore)
	_battle_pickup("health", _g(-180.0, 75.0), g)                   # the top hairpin
	_battle_pickup("health", _g(20.0, 34.0), g)                     # the ticket hut
	_battle_pickup("turbo", _g(-58.0, 84.0), g)                     # the lower road
	_battle_pickup("turbo", _g(-122.0, 14.0), g)                    # the black diamond
	_battle_pickup("turbo", _g(70.0, -20.0), g)
	_battle_pickup("special", Vector3(-60, _crest(-60.0) + 4.25, RIDGE_Z + 10.5), g, "")
	_battle_pickup("special", Vector3(68, 0.65, 4), g)              # the dock's end


func _nv(pts: Dictionary, id: String, xz: Vector2, links: Array, y := INF) -> void:
	pts[id] = [Vector3(xz.x, _gy(xz.x, xz.y) if y == INF else y, xz.y), links]


func _navs(g0: Node) -> void:
	var g := _group("Nav", g0)
	var P := {}
	# The summit.
	_nv(P, "s_n", Vector2(-170, -80), ["s_hut", "s_w"])
	_nv(P, "s_hut", Vector2(-158, -44), ["s_w", "s_c", "m0_0", "m1_0"])
	_nv(P, "s_w", Vector2(-182, -36), ["s_t"])
	_nv(P, "s_c", Vector2(-158, -14), ["s_e", "m2_0"])
	_nv(P, "s_t", Vector2(-178, 10), ["s_s", "s_e"])
	_nv(P, "s_e", Vector2(-156, 6), ["s_s", "r_0", "bd0_0"])
	_nv(P, "s_s", Vector2(-168, 24), ["c3", "bd1_0"])
	# The main slope: three rows down the fall line.
	var xs := [-148.0, -137.0, -126.0, -116.0, -108.0, -93.0, -85.0, -74.0, -63.0, -52.0, -41.0, -30.0]
	var zs := [-58.0, -40.0, -24.0]
	for r in 3:
		for i in xs.size():
			var links: Array = []
			if i + 1 < xs.size():
				links.append("m%d_%d" % [r, i + 1])
			if r + 1 < 3:
				links.append("m%d_%d" % [r + 1, i])
			_nv(P, "m%d_%d" % [r, i], Vector2(xs[i], zs[r]), links)
	(P["m2_11"][1] as Array).append("f1")
	# The chute (a car knocked in gets back out by the bail-out).
	_nv(P, "ch_0", Vector2(-146, CHUTE_Z), ["ch_1"])
	_nv(P, "ch_1", Vector2(-134, CHUTE_Z), ["ch_2"])
	_nv(P, "ch_2", Vector2(-122, CHUTE_Z), ["ch_shelf"])
	_nv(P, "ch_shelf", Vector2(-108, CHUTE_Z + 1), ["ch_bail", "ch_run"])
	_nv(P, "ch_bail", Vector2(-107, -66), ["m0_4", "m0_3"])
	_nv(P, "ch_run", Vector2(-86, CHUTE_Z), [])
	# The lift ridge's crest (the towers stand on its middle line).
	var rx := [-140.0, -128.0, -116.0, -104.0, -92.0, -80.0, -68.0, -56.0, -44.0, -32.0]
	for i in rx.size():
		var links: Array = []
		if i + 1 < rx.size():
			links.append("r_%d" % (i + 1))
		_nv(P, "r_%d" % i, Vector2(rx[i], RIDGE_Z + 3.0), links)
	(P["r_9"][1] as Array).append("f2")
	for pr: Array in [["r_0", "m2_0"], ["r_4", "m2_5"], ["r_6", "m2_7"], ["r_8", "m2_10"], ["r_0", "bd0_0"], ["r_2", "bd0_3"], ["r_4", "bd0_5"], ["r_8", "pk0_3"]]:
		(P[pr[0]][1] as Array).append(pr[1])
	# The platforms: up the flagged ramps (the drops back are not routes).
	var d1 := _crest(-112.0) + 4.25
	_nv(P, "p1_foot", Vector2(-136, RIDGE_Z - 9.0), ["r_0", "r_1", "p1_ramp"])
	_nv(P, "p1_ramp", Vector2(-126, RIDGE_Z - 9.0), ["p1_deck"], _ramp_y(-126.0, -112.0, -1.0))
	_nv(P, "p1_deck", Vector2(-112, RIDGE_Z - 10.5), [], d1)
	var d2 := _crest(-60.0) + 4.25
	_nv(P, "p2_foot", Vector2(-86, RIDGE_Z + 9.0), ["r_4", "r_5", "p2_ramp"])
	_nv(P, "p2_ramp", Vector2(-74, RIDGE_Z + 9.0), ["p2_deck"], _ramp_y(-74.0, -60.0, 1.0))
	_nv(P, "p2_deck", Vector2(-60, RIDGE_Z + 10.5), [], d2)
	# The black diamond: upper rows, lower rows.
	var bx := [-146.0, -134.0, -122.0, -110.0, -98.0, -86.0]
	for r in 2:
		for i in bx.size():
			var links: Array = []
			if i + 1 < bx.size():
				links.append("bd%d_%d" % [r, i + 1])
			if r == 0:
				links.append("bd1_%d" % i)
			_nv(P, "bd%d_%d" % [r, i], Vector2(bx[i], [14.0, 34.0][r]), links)
	var lx := [-122.0, -110.0, -98.0, -86.0]
	for r in 2:
		for i in lx.size():
			var links: Array = []
			if i + 1 < lx.size():
				links.append("bl%d_%d" % [r, i + 1])
			if r == 0:
				links.append("bl1_%d" % i)
			_nv(P, "bl%d_%d" % [r, i], Vector2(lx[i], [58.0, 74.0][r]), links)
	for pr: Array in [["bd1_3", "bl0_1"], ["bd1_4", "bl0_2"], ["bd1_5", "bl0_3"], ["bd1_0", "c1"], ["bl1_1", "rd_7"], ["bl1_3", "rd_5"], ["bl1_0", "a_0"],
			["bd0_5", "pk0_0"], ["bd1_5", "pk1_0"], ["bl0_3", "pk2_0"], ["bl1_3", "pk3_0"]]:
		(P[pr[0]][1] as Array).append(pr[1])
	# The terrain park (columns only where nothing's in the way).
	var px := [-76.0, -64.0, -52.0, -40.0, -28.0]
	var pz := [16.0, 36.0, 56.0, 74.0]
	for r in 4:
		for i in px.size():
			var links: Array = []
			if i + 1 < px.size():
				links.append("pk%d_%d" % [r, i + 1])
			if r + 1 < 4 and (i == 0 or i == 4 or (r == 0 and i != 3)):
				links.append("pk%d_%d" % [r + 1, i])
			_nv(P, "pk%d_%d" % [r, i], Vector2(px[i], pz[r]), links)
	for pr: Array in [["pk0_4", "f3"], ["pk1_4", "f4"], ["pk2_4", "f5"], ["pk3_4", "rd_1"], ["pk3_3", "rd_2"], ["pk3_0", "rd_4"], ["pk3_1", "rd_3"]]:
		(P[pr[0]][1] as Array).append(pr[1])
	# The lower road and the switchbacks.
	var rdx := [-16.0, -30.0, -44.0, -58.0, -72.0, -86.0, -100.0, -112.0]
	for i in rdx.size():
		_nv(P, "rd_%d" % i, Vector2(rdx[i], 84.0), ["rd_%d" % (i + 1)] if i + 1 < rdx.size() else ["a_0"])
	(P["rd_0"][1] as Array).append("f6")
	var ax := [-124.0, -138.0, -152.0, -166.0]
	for i in ax.size():
		_nv(P, "a_%d" % i, Vector2(ax[i], 84.0), ["a_%d" % (i + 1)] if i + 1 < ax.size() else ["w1a"])
	_nv(P, "w1a", Vector2(-178.4, 81.4), ["w1"])
	_nv(P, "w1", Vector2(-181, 75), ["w1b"])
	_nv(P, "w1b", Vector2(-178.4, 68.6), ["b1"])
	_nv(P, "b1", Vector2(-166, 66), ["b2"])
	_nv(P, "b2", Vector2(-154, 66), ["b3"])
	_nv(P, "b3", Vector2(-144, 66), ["e1a"])
	_nv(P, "e1a", Vector2(-133.6, 63.4), ["e1"])
	_nv(P, "e1", Vector2(-131, 57), ["e1b"])
	_nv(P, "e1b", Vector2(-133.6, 50.6), ["c1"])
	_nv(P, "c1", Vector2(-146, 48), ["c2"])
	_nv(P, "c2", Vector2(-158, 48), ["c3"])
	_nv(P, "c3", Vector2(-169, 43), ["s_s"])
	# The foot road.
	var fz := [-32.0, -16.0, 2.0, 20.0, 38.0, 56.0, 72.0]
	for i in fz.size():
		_nv(P, "f%d" % i, Vector2(FOOT_X, fz[i]), ["f%d" % (i + 1)] if i + 1 < fz.size() else [])
	# The pile, the lodge, its roof and ramp.
	_nv(P, "pile_f", Vector2(-6, -38), ["f0", "pile_m", "b1"], _pile_y(-6.0, -38.0))
	_nv(P, "pile_m", Vector2(-6, -50), ["pile_t"], _pile_y(-6.0, -50.0))
	_nv(P, "pile_t", Vector2(-6, -66), ["pile_w", "roof_sw"], _pile_y(-6.0, -66.0))
	_nv(P, "pile_w", Vector2(-16, -80), ["roof_w"], _pile_y(-16.0, -80.0))
	_nv(P, "roof_w", Vector2(18, -84), ["roof_sw", "roof_n"], ROOF_Y)
	_nv(P, "roof_sw", Vector2(22, -64), ["roof_c"], ROOF_Y)
	_nv(P, "roof_c", Vector2(34, -64), ["roof_se"], ROOF_Y)
	_nv(P, "roof_n", Vector2(34, -86), ["roof_ne"], ROOF_Y)
	_nv(P, "roof_ne", Vector2(50, -84), ["roof_se"], ROOF_Y)
	_nv(P, "roof_se", Vector2(54, -64), ["land"], ROOF_Y)
	_nv(P, "land", Vector2(57, -55.5), ["ramp_m"], ROOF_Y)
	_nv(P, "ramp_m", Vector2(75, -55.5), ["ramp_f"], ROOF_Y - (ROOF_Y - 0.3) * 15.0 / 30.0)
	_nv(P, "ramp_f", Vector2(94, -55.5), ["b3", "b4"])
	_nv(P, "deck_f", Vector2(35, -44), ["deck_w", "deck_e", "b1", "b2"])
	_nv(P, "deck_w", Vector2(22, -56), ["hall"], FLOOR_Y)
	_nv(P, "deck_e", Vector2(50, -56), ["corr"], FLOOR_Y)
	_nv(P, "hall", Vector2(25, -72), ["corr", "hall2"], FLOOR_Y)
	_nv(P, "hall2", Vector2(30, -84), [], FLOOR_Y)
	_nv(P, "corr", Vector2(54, -66), ["rear"], FLOOR_Y)
	_nv(P, "rear", Vector2(54, -81), ["rear_o"], FLOOR_Y)
	_nv(P, "rear_o", Vector2(68, -82), ["b7"])
	# The base.
	_nv(P, "b1", Vector2(14, -34), ["b2", "b8", "f0", "f1"])
	_nv(P, "b2", Vector2(46, -36), ["b3", "b9"])
	_nv(P, "b3", Vector2(76, -40), ["b4", "pn1"])
	_nv(P, "b4", Vector2(112, -52), ["b5", "pn2", "b7"])
	_nv(P, "b5", Vector2(138, -58), ["b5b", "pe"])
	_nv(P, "b5b", Vector2(145, -74), ["b6"])
	_nv(P, "b6", Vector2(128, -86), ["b7"])
	_nv(P, "b7", Vector2(96, -84), [])
	_nv(P, "b8", Vector2(20, 10), ["b9", "b10", "f2", "f3"])
	_nv(P, "b9", Vector2(52, -4), ["pw", "b11"])
	_nv(P, "b10", Vector2(14, 40), ["b11", "f4", "k1"])
	_nv(P, "b11", Vector2(50, 24), ["pw", "ps2"])
	_nv(P, "pw", Vector2(50, 4), ["dock"])
	_nv(P, "dock", Vector2(68, 4), ["i1"], 0.65)
	_nv(P, "i1", Vector2(92, 8), ["i2"], 0.0)
	_nv(P, "i2", Vector2(110, -10), ["pe"], 0.0)
	_nv(P, "pn1", Vector2(80, -32), ["pn2", "pw"])
	_nv(P, "pn2", Vector2(118, -30), ["pe"])
	_nv(P, "pe", Vector2(144, 4), ["ps1", "e1x"])
	_nv(P, "ps1", Vector2(118, 42), ["ps2", "k4"])
	_nv(P, "ps2", Vector2(80, 42), ["k3", "k2"])
	_nv(P, "e1x", Vector2(140, 74), ["k4"])
	_nv(P, "k1", Vector2(24, 64), ["k2", "f5", "f6"], 0.5)
	_nv(P, "k2", Vector2(50, 72), ["k3"], 0.5)
	_nv(P, "k3", Vector2(80, 64), ["k4"], 0.5)
	_nv(P, "k4", Vector2(106, 72), [], 0.5)
	for id in P:
		_nav(id, P[id][0], P[id][1], g)
	print("  nav points: %d" % P.size())


## The platform ramp's top height at x (from its foot to the deck).
func _ramp_y(x: float, xc: float, side: float) -> float:
	var x0 := xc - 6.0
	var zc := RIDGE_Z + side * 10.5 - side * 1.5
	var foot := Vector3(x0 - 16.0, _gy(x0 - 16.0, zc) + 0.05, zc)
	var top := _crest(xc) + 4.25
	return lerpf(foot.y, top, clampf((x - foot.x) / 16.2, 0.0, 1.0))
