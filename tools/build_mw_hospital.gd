extends "res://tools/track_kit.gd"
## Track: Meriden-Wallingford Hospital Deserted (Meriden, CT), from the
## Connecticut track bible part 3. Structural decay: the cracked lot → the
## emergency department (ceiling debris that always warns first) → the
## patient wing's long corridors (a sagging, half-collapsed stretch) → the
## dark, slick operating wing → down into the flooded basement (boilers,
## steam, pipes) → a temporary ramp spiralling up the gutted service core →
## the rooftop (a missing section: go round, or take the cracked ramp and
## jump it) → the exterior fire escape in switchbacks → the lot and the line.
## The damage grows each lap; the racing line never changes.
## Concept pass (M7c, Oct 9; design/concepts/mw_hospital.jpg): a golden
## autumn evening; the hospital in cream stone with framed windows (some
## boarded), ivy hanging off the roof, a canopy over the ER entrance with
## its lights still on, an overgrown ambulance, tyre stacks, autumn trees
## and fallen leaves, a blue stripe down the corridors, lanterns in the
## flooded basement.
## Run: godot --headless --path . --script res://tools/build_mw_hospital.gd

const Y := 0.4
const GY := 0.2
const RY := 26.6                         # the roof road
const BY := -8.0                         # the basement road
const HOSP := [Vector3(0, 13.05, -110), Vector3(200, 26.1, 220)]   # x -100..100, z -220..0
const PIT := Rect2(-105, -335, 210, 113)     # the basement, under the back lot
const SHAFT := Vector2(-60, -246)
const SHAFT_R := 16.0
const HOLE := Rect2(-16, -142, 30, 24)       # the missing roof section
const LANE_A := 106.0
const LANE_B := 124.0
const FLIGHTS := 4
const CP := preload("res://tools/concept_parts.gd")


func _configure() -> void:
	OUT = "res://scenes/tracks/mw_hospital.tscn"
	TRACK_ID = "mw_hospital"
	TRACK_NAME = "Meriden-Wallingford Hospital"
	MUSIC = "hospital"
	KILL_HEIGHT = -20.0
	GRID_X0 = -260.0
	GRID_Z0 = -420.0
	GRID_X1 = 300.0
	GRID_Z1 = 280.0
	TERRAIN_SURFACE = "asphalt"
	TERRAIN_PARAMS = {"volcano": Vector2(9999, 9999), "lake": Vector3(9999, 9999, 1),
		"gravel_zone": Vector4(-120, -345, 150, 170), "gravel": Color(0.33, 0.33, 0.32)}
	SKY = {"top": Color(0.42, 0.46, 0.52), "horizon": Color(0.7, 0.7, 0.68), "ground": Color(0.28, 0.28, 0.26), "saturation": 0.6}
	SUN = {"color": Color(0.95, 0.92, 0.85), "energy": 0.85, "rot": Vector3(-35, 210, 0)}
	LOOK = {"sky": "table_mountain_2_puresky", "warmth": 0.85, "sun_el": 15.0, "min_sun": 14.0, "haze": 0.001, "saturation": 1.15, "nature": true,
		"asphalt": Color(0.74, 0.72, 0.7), "asphalt_gain": 1.6}
	AMBIENT = 0.65
	FOG = {"color": Color(0.85, 0.72, 0.58), "density": 0.0014}
	CHECKPOINTS = ["start", "er", "triage", "ward", "cross", "sag", "or2", "basement", "boilers", "shaft1", "shaft_top", "roof2", "roof_east", "escape", "lot_east"]
	PADS = [["lot", 0.0, 0.0], ["ward", 10.0, 0.0], ["roof_east", 0.0, 0.0], ["lot_east", 10.0, 0.0]]
	ITEM_ROWS = [[0, 1, 0.5], [3, 4, 0.5], [7, 8, 0.5], [11, 12, 0.5]]
	AMBIENCE_SPOTS = [["Lot", Vector3(40, 0, 80)]]
	WIND_DB = -18.0
	ROAD_SIDE_COLOR = Color(0.45, 0.45, 0.43)


## The ER detour (Rauel, Oct 9): split off right just inside the doors and
## slalom down the treatment bays, clear of the falling ceiling, back in
## before the patient wing. About a quarter longer than the main line
## through the two drops, and twistier.
func _side_roads() -> void:
	var s: Array = []
	# (Oct 11: a metre wider, except along the ER's back wall at the end.)
	_sp(s, 41, Y, -3, 10, 10, "", 0, 1, 0)
	_sp(s, 50, Y, -8, 10, 10, "detour_in", 0, 1, 3)
	_sp(s, 60, Y, -15, 10, 10, "", 0, 1, 3)
	_sp(s, 64, Y, -27, 10, 10, "", 0, 1, 3)
	_sp(s, 58, Y, -38, 10, 10, "", 0, 1, 3)
	_sp(s, 63, Y, -49, 10, 10, "", 0, 1, 3)
	_sp(s, 60, Y, -60, 10, 10, "", 0, 1, 3)
	_sp(s, 52, Y, -68, 10, 10, "", 0, 1, 3)
	_sp(s, 38, Y, -71.5, 9, 10, "detour_out", 0, 1, 3)
	_sp(s, 28, Y, -71, 9, 10, "", 0, 1, 0)
	_sp(s, 20, Y, -70.5, 9, 10, "", 0, 1, 0)
	_side_road("ERDetour", s)


# ---------------------------------------------------------------- route
func _route() -> void:
	# Sector 1: the lot. The building fills the view.
	_pt(40, Y, 125, 18, 6, "grid")
	_pt(40, Y, 98, 18, 6, "start")
	_pt(40, Y, 60, 18, 6, "lot")
	_pt(40, Y, 24, 14, 6, "")
	# (Oct 11: the tight stretches a little wider: the ER, the wards, the
	# operating wing, the basement, the core and the fire escape.)
	_pt(40, Y, 6, 13, 10, "er", 0, 1, 1)          # (open on the right: the detour)
	# Sector 2: the emergency department.
	_pt(38, Y, -14, 14, 10, "reception")
	_pt(22, Y, -32, 14, 10, "")
	_pt(40, Y, -50, 14, 10, "triage")
	_pt(24, Y, -66, 13, 10, "", 0, 1, 1)          # (the detour comes back in here)
	# Sector 3: the patient wing: long corridors, a cross-corridor, the sag.
	_pt(8, Y, -80, 12.5, 10, "ward_in")
	_pt(-30, Y, -82, 12.5, 10, "ward")
	_pt(-62, Y, -80, 12.5, 10, "")
	_pt(-84, Y, -88, 12.5, 10, "")
	_pt(-86, Y, -110, 12.5, 10, "cross")
	_pt(-84, Y, -136, 12.5, 10, "")
	_pt(-70, Y, -150, 12.5, 10, "")
	_pt(-48, Y, -150, 12.5, 10, "sag_in")
	_pt(-31, -1.0, -151, 12.5, 10, "sag")
	_pt(-14, Y, -150, 12.5, 10, "sag_out")
	# Sector 4: the operating wing: dark, wet, compact rooms.
	_pt(6, Y, -152, 13, 10, "")
	_pt(22, Y, -165, 13, 10, "or1")
	_pt(40, Y, -152, 13, 10, "")
	_pt(56, Y, -166, 13, 10, "or2")
	_pt(72, Y, -156, 13, 10, "")
	_pt(83, Y, -174, 13, 10, "or3")
	_pt(83, Y, -198, 12, 13, "ramp_top")
	# Sector 5: down into the flooded basement.
	_pt(82, -3.2, -222, 12, 13, "")
	_pt(78, BY, -246, 13, 18, "basement")
	_pt(60, BY, -266, 13, 18, "")
	_pt(28, BY, -258, 13, 13, "")
	_pt(-2, BY, -284, 13, 18, "boilers")
	_pt(-24, BY, -304, 13, 18, "")
	_pt(-42, BY, -294, 13, 13, "")
	_pt(-44, BY, -270, 12, 13, "shaft_in")
	# Sector 6: the spiral up the gutted service core: three turns.
	var n := 36
	for i in n + 1:
		var a := deg_to_rad(1080.0 * i / n)
		var y := lerpf(BY, RY, float(i) / n)
		var nm := ""
		if i == 0:
			nm = "shaft"
		elif i == 12:
			nm = "shaft1"
		elif i == 24:
			nm = "shaft2"
		elif i == n:
			nm = "shaft_top"
		_pt(SHAFT.x + SHAFT_R * cos(a), y, SHAFT.y + SHAFT_R * sin(a), 12, 25, nm, 0, 0, 3)
	# Sector 7: the rooftop. Round the missing section (or jump it).
	_pt(-44, RY, -224, 12, 6, "", 0, 0, 3)
	_pt(-44, RY, -204, 14, 6, "roof", 0, 0, 3)
	_pt(-36, RY, -180, 16, 6, "", 0, 0, 3)
	_pt(-20, RY, -162, 18, 6, "roof2", 0, 0, 3)
	_pt(10, RY, -153, 14, 6, "", 0, 0, 3)
	_pt(26, RY, -130, 13, 6, "beams", 0, 0, 3)
	_pt(16, RY, -107, 14, 6, "", 0, 0, 3)
	_pt(-4, RY, -94, 15, 6, "roof_out", 0, 0, 3)
	_pt(4, RY, -66, 15, 6, "", 0, 0, 3)
	_pt(46, RY, -50, 15, 6, "roof_east", 0, 0, 3)
	_pt(84, RY, -34, 13, 6, "", 0, 0, 3)
	_pt(99, RY, -30, 11, 25, "", 0, 0, 3)
	# Sector 8: the fire escape: four flights, three landings.
	var y := RY
	var drop := (RY - Y) / FLIGHTS
	_pt(LANE_A, y, -38, 10, 25, "escape", 0, 0, 3)
	for f in FLIGHTS:
		var down := f % 2 == 0          # flights on lane A head -z
		var lane := LANE_A if down else LANE_B
		y -= drop
		var z_end := -102.0 if down else -38.0
		_pt(lane, lerpf(y + drop, y, 0.5), (-38.0 - 102.0) * 0.5, 10, 25, "", 0, 0, 3)
		_pt(lane, y, z_end, 10, 25, "", 0, 0, 3)
		if f < FLIGHTS - 1:
			# The landing: a 180 round the corner of the stair tower.
			var cz := -102.0 if down else -38.0
			var s := -1.0 if down else 1.0
			var cx := (LANE_A + LANE_B) * 0.5
			var r := (LANE_B - LANE_A) * 0.5
			# (Ending square on the next lane: without the last point the
			# curve kinked into the next flight and folded the inside edge.)
			var offs := [Vector2(-0.707, 0.707), Vector2(0, 1), Vector2(0.707, 0.707), Vector2(1, 0)]
			for k in 4:
				var o: Vector2 = offs[k]
				var ox := o.x if down else -o.x
				_pt(cx + ox * r, y, cz + s * o.y * r, 11, 25, "landing%d" % f if k == 1 else "", 0, 0, 3)
	# Sector 9: back across the lot to the line.
	_pt(LANE_B, Y, -18, 12, 6, "escape_out")
	_pt(122, Y, 20, 16, 6, "lot_east")
	_pt(112, Y, 90, 18, 6, "")
	_pt(90, Y, 130, 18, 6, "")
	_pt(62, Y, 142, 18, 6, "")
	_pt(44, Y, 140, 18, 6, "")
	_close()


func _base_height(x: float, z: float) -> float:
	return GY + _noise(x, z) * 2.0 * smoothstep(40.0, 120.0, _rect_dist(x, z, Rect2(-120, -345, 270, 515)))


func _ground_post(x: float, z: float, h: float, _dmin: float, _nearest: Dictionary) -> float:
	if PIT.has_point(Vector2(x, z)):
		return BY - 0.6
	if _rect_dist(x, z, Rect2(-120, -345, 270, 515)) < 10.0:
		return minf(h, GY) if h > BY + 1.0 else h
	return h


func _edge_y(_x: float, _z: float) -> float:
	return GY


func _rect_dist(x: float, z: float, r: Rect2) -> float:
	var dx := maxf(r.position.x - x, x - r.end.x)
	var dz := maxf(r.position.y - z, z - r.end.y)
	if dx <= 0.0 and dz <= 0.0:
		return maxf(dx, dz)
	return Vector2(maxf(dx, 0.0), maxf(dz, 0.0)).length()


# ---------------------------------------------------------------- features
func _features() -> void:
	_building()
	_lot()
	_emergency()
	_wards()
	_operating()
	_basement()
	_shaft()
	_roof()
	_fire_escape()
	_decay()
	_seal_open_edges()
	# (Concept pass: autumn, orange and red with some green left.)
	var tree_ok := func(x, z, _gy): return _rect_dist(x, z, Rect2(-120, -345, 270, 515)) > 4.0 and _road_clear(x, z) > 8.0
	_trees(70, GRID_X0, GRID_Z0, GRID_X1, GRID_Z1, tree_ok, _root, Color(0.85, 0.45, 0.12), Color(0.72, 0.25, 0.1), 8.0)
	_trees(60, GRID_X0, GRID_Z0, GRID_X1, GRID_Z1, tree_ok, _root, Color(0.25, 0.38, 0.16), Color(0.85, 0.65, 0.18), 8.0)
	_concept()
	_sfx_loop("Drips", "res://assets/sfx/drips_loop.wav", Vector3(0, -5, -280), -6.0, 40.0, _root)
	_sfx_loop("Creak", "res://assets/sfx/creak_loop.wav", Vector3(-40, 4, -110), -10.0, 50.0, _root)
	_sfx_loop("RoofWind", "res://assets/sfx/wind_loop.wav", Vector3(10, RY + 3, -120), -8.0, 60.0, _root)


## A wall from a to b (x, z) with doorways wherever a road crosses.
func _wall(node_name: String, a: Vector2, b: Vector2, h: float, mat: Material, parent: Node, thick := 1.0, y0 := GY) -> void:
	var length := a.distance_to(b)
	var n := maxi(1, ceili(length))
	var dir := (b - a) / length
	var run_start := -1
	for i in n + 1:
		var open := true
		if i < n:
			var m := a + dir * (float(i) + 0.5) * (length / n)
			# (Or where the ER detour, now wider, would have it standing on
			# the road: right next to the detour's edge it stays.)
			open = _clear3(Vector3(m.x, y0 + 1.0, m.y)) < 0.6 or _side_clear(Vector3(m.x, y0 + 1.0, m.y)) < -0.4
		if not open and run_start < 0:
			run_start = i
		elif open and run_start >= 0:
			var p0 := a + dir * float(run_start) * (length / n)
			var p1 := a + dir * float(i) * (length / n)
			var mid := (p0 + p1) * 0.5
			_solid_box(node_name, Vector3(thick, h, p0.distance_to(p1)), Transform3D(Basis.looking_at(Vector3(dir.x, 0, dir.y), Vector3.UP), Vector3(mid.x, y0 + h * 0.5, mid.y)), mat, parent)
			# (Concept pass: a blue stripe along the corridor walls.)
			_own(_mi("Stripe", _box(Vector3(thick + 0.08, 0.5, p0.distance_to(p1))), _mat(Color(0.25, 0.42, 0.62), 0.7), Transform3D(Basis.looking_at(Vector3(dir.x, 0, dir.y), Vector3.UP), Vector3(mid.x, y0 + 1.3, mid.y))), parent)
			run_start = -1


## Like _clear3, for the side roads (the ER detour).
func _side_clear(p: Vector3) -> float:
	var best := 9999.0
	for r: Dictionary in side_roads:
		for smp: Dictionary in r.dense:
			var q: Vector3 = smp.p
			if absf(q.y - p.y) > 5.0:
				continue
			best = minf(best, Vector2(q.x - p.x, q.z - p.z).length() - float(smp.w) * 0.5)
	return best


## Is this point on (or within `pad` of) the surface of that road?
func _on_road_surface(path: Path3D, q: Vector3, pad := 0.3) -> bool:
	var c := path.curve
	var off := c.get_closest_offset(path.to_local(q))
	var cp := path.to_global(c.sample_baked(off, true))
	return absf(cp.y - q.y) < 3.0 and Vector2(cp.x - q.x, cp.z - q.z).length() < float(path.call("width_at", off)) * 0.5 + pad


## (Oct 11, Rauel: "a few parts of the track in the brown area go to a dead
## end".) Where the ER detour leaves the main road and where it comes back,
## both roads' edges are left open so they can meet, and the brown floor
## beyond them led into pockets between the two and into the empty rooms
## behind the ER, none of which go anywhere. Barrier blocks now run along
## every open edge there except where the other road joins.
func _seal_open_edges() -> void:
	var g := _group("DeadEndBarriers")
	var det: Dictionary = side_roads[0]
	var dp: Path3D = det.path
	var red := _mat(Color(0.92, 0.32, 0.14), 0.7)
	var white := _mat(Color(0.93, 0.93, 0.9), 0.7)
	# [road, the other road, from, to, side (+1 right, -1 left)]
	var runs := [
		[main_path, dp, _nd("er", -4.0), _nd("reception", 4.0), 1.0],
		[main_path, dp, _nd("triage", 8.0), _nd("ward_in", 2.0), 1.0],
		[dp, main_path, 0.0, _snd(det, "detour_in", 2.0), -1.0],
		[dp, main_path, 0.0, _snd(det, "detour_in", 2.0), 1.0],
		[dp, main_path, _snd(det, "detour_out", -2.0), float(det.len), -1.0],
		[dp, main_path, _snd(det, "detour_out", -2.0), float(det.len), 1.0],
	]
	var n := 0
	for run: Array in runs:
		var path: Path3D = run[0]
		var other: Path3D = run[1]
		var c := path.curve
		var d := float(run[2])
		var step := 0.75
		while d < float(run[3]) - 0.01:
			var dn := minf(d + step, float(run[3]))
			var ends: Array = []
			for dd: float in [d, (d + dn) * 0.5, dn]:
				var f := _frame_on(c, dd)
				ends.append((f[0] as Vector3) + (f[2] as Vector3) * float(run[4]) * (float(path.call("width_at", dd)) * 0.5 + 0.3))
			var covered := false
			for e: Vector3 in ends:
				if _on_road_surface(other, e, 0.2):
					covered = true
			if not covered:
				var a: Vector3 = ends[0]
				var b: Vector3 = ends[2]
				var along := b - a
				along.y = 0.0
				if along.length() > 0.05:
					var xf := Transform3D(Basis.looking_at(along.normalized(), Vector3.UP), (a + b) * 0.5 + Vector3(0, 0.7, 0))
					_solid_box("Block%d" % n, Vector3(0.5, 1.4, along.length() + 0.2), xf, red if int(d / 3.0) % 2 == 0 else white, g)
					n += 1
			d = dn
	print("dead-end barrier blocks: %d" % n)
	# The ER's back wall used to stand on the detour's last stretch (2 m in
	# from its edge): it's left out there now (see _wall), and this one
	# follows the detour's edge instead, just behind its barrier.
	var plaster := _mat(Color(0.78, 0.8, 0.74), 0.9)
	var stripe := _mat(Color(0.25, 0.42, 0.62), 0.7)
	var dc := dp.curve
	var d := _snd(det, "detour_out", -18.0)
	var k := 0
	while d < float(det.len) - 0.01:
		var dn := minf(d + 2.0, float(det.len))
		var a: Vector3 = _frame_on(dc, d)[0] + (_frame_on(dc, d)[2] as Vector3) * (float(dp.call("width_at", d)) * 0.5 + 1.0)
		var b: Vector3 = _frame_on(dc, dn)[0] + (_frame_on(dc, dn)[2] as Vector3) * (float(dp.call("width_at", dn)) * 0.5 + 1.0)
		var along := b - a
		along.y = 0.0
		if not _on_road_surface(main_path, a, 1.0) and not _on_road_surface(main_path, b, 1.0) and along.length() > 0.05 and _side_clear(Vector3(a.x, Y, a.z)) > 0.5:
			var bas := Basis.looking_at(along.normalized(), Vector3.UP)
			var mid := (a + b) * 0.5
			_solid_box("ERBackWall%d" % k, Vector3(0.8, 7.8, along.length() + 0.3), Transform3D(bas, Vector3(mid.x, GY + 3.9, mid.z)), plaster, g)
			_own(_mi("Stripe", _box(Vector3(0.88, 0.5, along.length() + 0.3)), stripe, Transform3D(bas, Vector3(mid.x, GY + 1.3, mid.z))), g)
			k += 1
		d = dn


func _beam(node_name: String, d: float, phase: float, parent: Node, height := 7.0) -> void:
	var f := _frame(d)
	var fb := Node3D.new()
	fb.name = node_name
	fb.set_script(load("res://scripts/falling_beam.gd"))
	fb.set("span", _width_at(d) + 2.0)
	fb.set("phase", phase)
	fb.set("height", height)
	fb.transform = Transform3D(Basis.looking_at(Vector3(f[1].x, 0, f[1].z).normalized(), Vector3.UP), f[0])
	_own(fb, parent)


func _flicker_light(node_name: String, pos: Vector3, col: Color, energy: float, rng_m: float, parent: Node, flick := 0.4, from_lap := 1) -> void:
	var holder := Node3D.new()
	holder.name = node_name
	holder.set_script(load("res://scripts/lap_glow.gd"))
	holder.set("flicker", flick)
	holder.set("from_lap", from_lap)
	holder.set("seed_val", rng.randi_range(0, 999))
	holder.position = pos
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng_m
	holder.add_child(l)
	holder.add_child(_mi("Fixture", _box(Vector3(0.8, 0.15, 2.4)), _mat(col, 0.3, 0.0, 2.0), Transform3D(Basis.IDENTITY, Vector3(0, 0.3, 0))))
	_own(holder, parent)


# ---- the building
func _building() -> void:
	var g := _group("Hospital")
	# (Concept pass: cream stone.)
	var brick := CP.blocks(Color(0.84, 0.79, 0.7), Color(0.78, 0.73, 0.64), Color(0.6, 0.55, 0.48), Vector2(1.6, 0.8), 0.04)
	var top_holes := [HOLE]
	_hull("Shell", HOSP, brick, g, top_holes, 7.5, false)
	# Floors of dark, broken windows on every face.
	var glass := _mat(Color(0.08, 0.09, 0.1), 0.2, 0.3)
	var broken := _mat(Color(0.02, 0.02, 0.02), 1.0)
	for fl in 3:
		var wy := 4.0 + fl * 8.0
		for i in 18:
			var x := -92.0 + i * 10.8
			if absf(x - 40.0) < 8.0 and fl == 0:
				continue
			_own(_mi("Win", _box(Vector3(6.0, 3.6, 0.2)), broken if rng.randf() < 0.35 else glass, Transform3D(Basis.IDENTITY, Vector3(x, wy, 0.55))), g)
			_own(_mi("WinBack", _box(Vector3(6.0, 3.6, 0.2)), broken if rng.randf() < 0.35 else glass, Transform3D(Basis.IDENTITY, Vector3(x, wy, -220.55))), g)
		for i in 20:
			var z := -212.0 + i * 10.8
			_own(_mi("WinW", _box(Vector3(0.2, 3.6, 6.0)), broken if rng.randf() < 0.35 else glass, Transform3D(Basis.IDENTITY, Vector3(-100.55, wy, z))), g)
			if fl > 0 or z < -110.0:
				_own(_mi("WinE", _box(Vector3(0.2, 3.6, 6.0)), broken if rng.randf() < 0.35 else glass, Transform3D(Basis.IDENTITY, Vector3(100.55, wy, z))), g)
	# The emergency sign, a letter gone.
	# (Concept pass: the sign sits on the front of the ER canopy now.)
	_own(_mi("SignBox", _box(Vector3(20, 2.2, 0.6)), _mat(Color(0.9, 0.9, 0.88), 0.6), Transform3D(Basis.IDENTITY, Vector3(40, 10.7, 15.4))), g)
	_label("EMERGEN Y", Vector3(40, 10.7, 15.75), Vector3(0, 0, 1), 170, Color(0.8, 0.1, 0.1), g)
	_label("MERIDEN-WALLINGFORD HOSPITAL", Vector3(-30, 24.4, 0.95), Vector3(0, 0, 1), 200, Color(0.85, 0.85, 0.82), g)
	# The ground floor's ceiling (it's falling in), and the interior walls.
	var tiles := _mat(Color(0.7, 0.7, 0.66), 0.95)
	for ix in 10:
		for iz in 11:
			if rng.randf() < 0.12:
				continue    # missing panels
			_own(_mi("CeilingTile", _box(Vector3(20.0, 0.3, 20.0)), tiles, Transform3D(Basis.IDENTITY, Vector3(-90.0 + ix * 20.0, 8.2, -10.0 - iz * 20.0))), g)
	var plaster := _mat(Color(0.78, 0.8, 0.74), 0.9)
	var walls := [
		[Vector2(0, -74), Vector2(70, -74)], [Vector2(0, 0), Vector2(0, -74)], [Vector2(70, -74), Vector2(70, 0)],
		[Vector2(0, -74), Vector2(0, -92)], [Vector2(-93, -73), Vector2(0, -73)], [Vector2(-93, -73), Vector2(-93, -158)],
		[Vector2(-78, -92), Vector2(0, -92)], [Vector2(-78, -92), Vector2(-78, -142)], [Vector2(-78, -142), Vector2(0, -142)],
		[Vector2(-93, -158), Vector2(0, -158)], [Vector2(0, -142), Vector2(0, -140)], [Vector2(0, -175), Vector2(0, -142)],
		[Vector2(0, -175), Vector2(92, -175)], [Vector2(0, -142), Vector2(76, -142)], [Vector2(76, -142), Vector2(76, -168)],
		[Vector2(92, -175), Vector2(92, -142)], [Vector2(76, -168), Vector2(76, -220)], [Vector2(92, -175), Vector2(92, -220)],
		[Vector2(31, -142), Vector2(31, -160)], [Vector2(48, -175), Vector2(48, -158)], [Vector2(64, -142), Vector2(64, -160)],
	]
	for w in walls:
		_wall("Wall", w[0], w[1], 7.8, plaster, g, 0.8)


# ---- Sector 1: the lot
func _lot() -> void:
	var g := _group("Lot")
	var paint := _mat(Color(0.75, 0.74, 0.65), 0.9)
	for row in 3:
		var rz := 40.0 + row * 34.0
		var x := -90.0
		while x < 140.0:
			var p := Vector3(x, GY, rz)
			if _road_clear(p.x, p.z) > 3.0:
				_own(_mi("Bay", _box(Vector3(0.15, 0.04, 5.0)), paint, Transform3D(Basis.IDENTITY, p + Vector3(0, 0.03, 0))), g)
			x += 3.6
	# Abandoned cars: flat tyres, dull paint.
	for i in 12:
		var p := Vector3(rng.randf_range(-90, 140), GY, rng.randf_range(30, 160))
		if _road_clear(p.x, p.z) < 5.0:
			continue
		var c := Color(0.45, 0.42, 0.38).lerp(FUN[i % FUN.size()], 0.25)
		var b := Basis(Vector3.UP, rng.randf_range(-0.3, 0.3) + (PI * 0.5 if i % 3 == 0 else 0.0)) * Basis(Vector3.FORWARD, rng.randf_range(-0.06, 0.06))
		_solid_box("Wreck%d" % i, Vector3(2.3, 1.0, 4.8), Transform3D(b, p + Vector3(0, 0.55, 0)), _mat(c, 0.9), g)
		_own(_mi("WreckCabin", _box(Vector3(2.0, 0.8, 2.4)), _mat(Color(0.12, 0.12, 0.12), 0.5), Transform3D(b, p + Vector3(0, 1.4, 0.2))), g)
	# Broken lamps, leaning.
	var pole := _mat(Color(0.4, 0.38, 0.35), 0.6, 0.5)
	for i in 8:
		var p := Vector3(-70.0 + i * 28.0, GY, 92.0 if i % 2 == 0 else 22.0)
		if _road_clear(p.x, p.z) < 3.0:
			continue
		var lean := Basis(Vector3.FORWARD, rng.randf_range(-0.25, 0.25))
		_own(_mi("Lamp", _cyl(0.18, 9.0, 0.14, 8), pole, Transform3D(lean, p + Vector3(0, 4.5, 0))), g)
	# Weeds through the asphalt, chain-link fences, a fallen sign.
	var weeds: Array = []
	for i in 400:
		var p := Vector3(rng.randf_range(-110, 150), GY, rng.randf_range(2, 170))
		if _road_clear(p.x, p.z) < 0.5:
			continue
		var s := rng.randf_range(0.3, 0.9)
		weeds.append(Transform3D(Basis.from_scale(Vector3(s, s * 1.6, s)), p + Vector3(0, s * 0.5, 0)))
	_scatter("Weeds", _sphere(0.6, 5), _mat(Color(0.3, 0.42, 0.18), 0.9), weeds, [], g, false)
	var fence := _mat(Color(0.6, 0.62, 0.6, 0.35), 0.5, 0.6)
	for i in 10:
		var p := Vector3(-110.0 + i * 12.0, GY, 168.0)
		_own(_mi("Fence", _box(Vector3(12.0, 3.0, 0.1)), fence, Transform3D(Basis.IDENTITY, p + Vector3(0, 1.5, 0))), g)
	_own(_mi("FallenSign", _box(Vector3(6.0, 2.0, 0.3)), _mat(Color(0.15, 0.3, 0.7), 0.6), Transform3D(Basis(Vector3.RIGHT, -1.45), Vector3(-10, GY + 0.3, 30))), g)
	_label("PARKING", Vector3(-10, GY + 0.5, 30), Vector3(0, 1, 0.1).normalized(), 70, Color(1, 1, 1), g)


# ---- Sector 2: the emergency department
func _emergency() -> void:
	var g := _group("Emergency")
	var steel := _mat(Color(0.7, 0.72, 0.74), 0.4, 0.6)
	var sheet := _mat(Color(0.85, 0.85, 0.8), 0.9)
	# Abandoned gurneys, chairs, the reception desk: off the line.
	for i in 16:
		var p := Vector3(rng.randf_range(4, 66), GY, rng.randf_range(-70, -4))
		if _road_clear(p.x, p.z) < 2.5:
			continue
		var b := Basis(Vector3.UP, rng.randf() * TAU)
		if i % 2 == 0:
			_solid_box("Gurney", Vector3(1.4, 1.0, 3.2), Transform3D(b, p + Vector3(0, 0.6, 0)), steel, g)
			_own(_mi("Sheet", _box(Vector3(1.3, 0.15, 3.0)), sheet, Transform3D(b, p + Vector3(0, 1.15, 0))), g)
		else:
			_solid_box("Chair", Vector3(1.2, 1.0, 1.2), Transform3D(b * Basis(Vector3.FORWARD, 1.4 if i % 4 == 1 else 0.0), p + Vector3(0, 0.6, 0)), _mat(Color(0.35, 0.45, 0.55), 0.8), g)
	_solid_box("Reception", Vector3(8.0, 1.6, 2.0), Transform3D(Basis.IDENTITY, Vector3(12, GY + 0.8, -10)), _mat(Color(0.6, 0.55, 0.45), 0.7), g)
	# The detour's sign at the split.
	var sp := Vector3(47, GY, 2.5)
	_own(_mi("DetourPost", _cyl(0.12, 3.2, -1.0, 6), _mat(Color(0.4, 0.4, 0.4), 0.5, 0.5), Transform3D(Basis.IDENTITY, sp + Vector3(0, 1.6, 0))), g)
	_own(_mi("DetourBoard", _box(Vector3(5.0, 1.2, 0.12)), _mat(Color(1.0, 0.55, 0.1), 0.6, 0.0, 0.5), Transform3D(Basis.IDENTITY, sp + Vector3(0, 3.4, 0))), g)
	_label("DETOUR  >", sp + Vector3(0, 3.4, 0.08), Vector3(0, 0, 1), 60, Color(0.05, 0.05, 0.05), g)
	_label("TRIAGE", Vector3(56, 6.2, -73.5), Vector3(0, 0, 1), 80, Color(0.2, 0.35, 0.6), g)
	# Curtains on rails for the treatment bays.
	for i in 4:
		var p := Vector3(6.0, GY, -36.0 - i * 9.0)
		_own(_mi("Curtain", _box(Vector3(0.1, 4.0, 7.0)), _mat(Color(0.55, 0.7, 0.68), 0.9), Transform3D(Basis.IDENTITY, p + Vector3(0, 2.4, 0))), g)
	# Light through the broken doors; flickering tubes; debris (warned).
	for i in 4:
		_flicker_light("ERLight%d" % i, Vector3(15.0 + (i % 2) * 34.0, 7.6, -18.0 - (i / 2) * 36.0), Color(0.85, 0.95, 0.9), 1.4, 22.0, g, 0.3 + i * 0.1)
	_beam("ERBeam1", _nd("reception", 4.0), 0.0, g)
	_beam("ERBeam2", _nd("triage", 2.0), 0.5, g)


# ---- Sector 3: the patient wing
func _wards() -> void:
	var g := _group("Wards")
	var door := _mat(Color(0.55, 0.6, 0.58), 0.8)
	# Rooms on both sides: doors, some hanging open.
	for d in range(int(_nd("ward_in")) + 4, int(_nd("sag_out")), 9):
		var f := _frame(float(d))
		for s: float in [-1.0, 1.0]:
			var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * s * (_width_at(float(d)) * 0.5 + 1.0)
			if _clear3(p + Vector3(0, 1, 0)) < 0.5:
				continue
			_own(_mi("Door", _box(Vector3(0.15, 3.4, 2.0)), door, Transform3D(Basis.looking_at(f[1], Vector3.UP) * Basis(Vector3.UP, rng.randf_range(-0.8, 0.0) if rng.randf() < 0.3 else 0.0), p + Vector3(0, 1.9, 0))), g)
	# The nurses' station on the cross-corridor.
	var nf := _frame(_nd("cross"))
	_solid_box("NurseStation", Vector3(2.0, 1.4, 8.0), Transform3D(Basis.IDENTITY, (nf[0] as Vector3) + Vector3(7.5, 0.7, 0)), _mat(Color(0.65, 0.62, 0.55), 0.7), g)
	for i in 5:
		_flicker_light("WardLight%d" % i, _frame(lerpf(_nd("ward_in"), _nd("sag_in"), float(i) / 4.0))[0] + Vector3(0, 7.2, 0), Color(0.9, 0.95, 0.85), 1.2, 18.0, g, 0.2 + 0.1 * i)
	_beam("WardBeam", _nd("ward", 12.0), 0.25, g)
	_beam("CrossBeam", _nd("cross", 8.0), 0.75, g)
	# The sag: cracked tile, warning paint, rebar, the room beneath showing.
	var sf := _frame(_nd("sag"))
	var sp: Vector3 = sf[0]
	_own(_mi("Hole", _box(Vector3(9.0, 0.05, 5.0)), _mat(Color(0.01, 0.01, 0.01), 1.0), Transform3D(Basis.looking_at(sf[1], Vector3.UP), sp + (sf[2] as Vector3) * 8.5 + Vector3(0, 1.3, 0))), g)
	var orange := _mat(Color(1.0, 0.45, 0.05), 0.6, 0.0, 0.4)
	for k in 6:
		# (On the road where it dips, not at floor height floating over it.)
		var pxf := _xform_on(_nd("sag", -6.0), (k - 2.5) * 1.8, 0.03)
		_own(_mi("Paint", _box(Vector3(0.3, 0.03, 1.5)), orange, Transform3D(pxf.basis * Basis(Vector3.UP, 0.5 * (k % 2)), pxf.origin)), g)
	for k in 8:
		_own(_mi("Rebar", _cyl(0.06, 3.0, -1.0, 4), _mat(Color(0.45, 0.3, 0.2), 0.7, 0.5), Transform3D(Basis(Vector3.FORWARD, rng.randf_range(0.5, 1.2)), sp + (sf[2] as Vector3) * (maxf(6.0, _width_at(_nd("sag")) * 0.5 + 1.2) + k * 0.6) + Vector3(0, 1.6, rng.randf_range(-2, 2)))), g)   # (past the road's edge)
	_label("UNSAFE - DO NOT ENTER", sp + (sf[2] as Vector3) * -6.4 + Vector3(0, 4.2, 0), (sf[2] as Vector3), 40, Color(1.0, 0.5, 0.1), g)


# ---- Sector 4: the operating wing
func _operating() -> void:
	var g := _group("Operating")
	var dz := Area3D.new()
	dz.name = "ORDark"
	dz.set_script(load("res://scripts/dark_zone.gd"))
	dz.set("size", Vector3(92, 9, 34))
	dz.set("ambient", 0.18)
	dz.set("sun", 0.1)
	dz.position = Vector3(46, 4, -158)
	_own(dz, g)
	var steel := _mat(Color(0.6, 0.65, 0.68), 0.3, 0.7)
	for nm in ["or1", "or2", "or3"]:
		var f := _frame(_nd(nm))
		var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * (_width_at(_nd(nm)) * 0.5 + 3.0)
		if _road_clear(p.x, p.z) > 1.5:
			_solid_box("Table", Vector3(1.6, 1.2, 3.6), Transform3D(Basis.IDENTITY, p + Vector3(0, 0.6, 0)), steel, g)
			_own(_mi("Lamp", _cyl(1.2, 0.5, 0.6, 12), _mat(Color(0.85, 0.88, 0.9), 0.3, 0.4), Transform3D(Basis.IDENTITY, p + Vector3(0, 6.5, 0))), g)
	# Backup lighting: weak red, the green EXIT signs that show the way.
	for i in 5:
		_light("Backup%d" % i, Vector3(8.0 + i * 18.0, 6.8, -158), Color(1.0, 0.25, 0.2), 0.9, 14.0, g)
	for nm in ["or1", "or2", "or3", "ramp_top"]:
		var f := _frame(_nd(nm, 6.0))
		var p: Vector3 = (f[0] as Vector3) + Vector3(0, 6.6, 0)
		_own(_mi("Exit", _box(Vector3(2.4, 0.9, 0.2)), _mat(Color(0.1, 0.9, 0.3), 0.3, 0.0, 3.0), Transform3D(Basis.looking_at(-(f[1] as Vector3), Vector3.UP), p)), g)
		_label("EXIT", p - (f[1] as Vector3) * 0.15, -(f[1] as Vector3), 40, Color(1, 1, 1), g)
	# Water on the tile (slick), a small fire in a utility closet.
	var water := _mat(Color(0.25, 0.32, 0.35, 0.5), 0.05, 0.3)
	for nm in ["or1", "or2"]:
		var f := _frame(_nd(nm))
		_own(_mi("Puddle", _cyl(4.0, 0.03, -1.0, 16), water, Transform3D(Basis.IDENTITY, (f[0] as Vector3) + Vector3(0, 0.06, 0))), g)
	var fire := Node3D.new()
	fire.name = "ClosetFire"
	fire.set_script(load("res://scripts/fire_jet.gd"))
	fire.set("blocking", false)
	fire.set("radius", 1.4)
	fire.set("height", 3.0)
	fire.set("period", 3.0)
	fire.set("burn", 1.4)
	var cf := _frame(_nd("or2", 6.0))
	fire.position = (cf[0] as Vector3) + (cf[2] as Vector3) * (_width_at(_nd("or2", 6.0)) * 0.5 + 2.5)
	_own(fire, g)
	_audio_zone("OREcho", Vector3(46, 4, -158), Vector3(92, 9, 34), ["echo"], g)
	# The ramp down: walls hide the cut.
	var concrete := _mat(Color(0.45, 0.45, 0.43), 0.9)
	_corridor("RampWalls", _nd("ramp_top", -4.0), _nd("basement", -2.0), 7.0, concrete, g, 0.4)


# ---- Sector 5: the flooded basement
func _basement() -> void:
	var g := _group("Basement")
	var concrete := _mat(Color(0.38, 0.38, 0.36), 0.9)
	# The pit's walls and the slab over it (the back lot), with openings for
	# the ramp and the service core.
	var y0 := BY - 0.6
	var h := -y0 + GY
	for spec in [[Vector3(PIT.position.x, 0, PIT.get_center().y), Vector3(1.0, h, PIT.size.y)], [Vector3(PIT.end.x, 0, PIT.get_center().y), Vector3(1.0, h, PIT.size.y)],
			[Vector3(PIT.get_center().x, 0, PIT.position.y), Vector3(PIT.size.x, h, 1.0)], [Vector3(PIT.get_center().x, 0, PIT.end.y), Vector3(PIT.size.x, h, 1.0)]]:
		var c: Vector3 = spec[0]
		var s: Vector3 = spec[1]
		# The north face has the ramp coming through it.
		if s.z < 2.0 and absf(c.z - PIT.end.y) < 0.1:
			for seg in [[PIT.position.x, 70.0], [92.0, PIT.end.x]]:
				_solid_box("PitWall", Vector3(float(seg[1]) - float(seg[0]), h, 1.0), Transform3D(Basis.IDENTITY, Vector3((float(seg[0]) + float(seg[1])) * 0.5, y0 + h * 0.5, c.z)), concrete, g)
			continue
		_solid_box("PitWall", s, Transform3D(Basis.IDENTITY, Vector3(c.x, y0 + h * 0.5, c.z)), concrete, g)
	var holes := [Rect2(68, -240, 26, 18), Rect2(SHAFT.x - 25.0, SHAFT.y - 25.0, 50.0, 50.0)]
	var xs := [PIT.position.x, PIT.end.x]
	var zs := [PIT.position.y, PIT.end.y]
	for r: Rect2 in holes:
		xs.append_array([r.position.x, r.end.x])
		zs.append_array([r.position.y, r.end.y])
	xs.sort()
	zs.sort()
	for i in xs.size() - 1:
		for j in zs.size() - 1:
			var cx := (float(xs[i]) + float(xs[i + 1])) * 0.5
			var cz := (float(zs[j]) + float(zs[j + 1])) * 0.5
			var open := false
			for r: Rect2 in holes:
				if r.has_point(Vector2(cx, cz)):
					open = true
			var sx := float(xs[i + 1]) - float(xs[i])
			var sz := float(zs[j + 1]) - float(zs[j])
			if open or sx < 0.1 or sz < 0.1:
				continue
			_solid_box("Slab", Vector3(sx, 0.6, sz), Transform3D(Basis.IDENTITY, Vector3(cx, GY - 0.3, cz)), concrete, g)
	# The water, deeper off the line (darker), dry raised walkways.
	_own(_mi("Water", _box(Vector3(PIT.size.x - 2.0, 0.1, PIT.size.y - 2.0)), _mat(Color(0.12, 0.2, 0.22, 0.75), 0.05, 0.3), Transform3D(Basis.IDENTITY, Vector3(PIT.get_center().x, BY - 0.25, PIT.get_center().y))), g)
	for i in 12:
		var p := Vector3(rng.randf_range(PIT.position.x + 6, PIT.end.x - 6), BY - 0.1, rng.randf_range(PIT.position.y + 6, PIT.end.y - 6))
		if _road_clear(p.x, p.z) < 3.0 or _clear3(p) < 6.0:
			continue
		_own(_mi("Floating", _box(Vector3(rng.randf_range(1, 3), 0.4, rng.randf_range(1, 3))), _mat(Color(0.5, 0.42, 0.32), 0.9), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p)), g)
	# Boilers, pumps, laundry machines; pipes overhead; steam (warned).
	var rust := _mat(Color(0.45, 0.3, 0.22), 0.8, 0.4)
	var bf := _frame(_nd("boilers"))
	for s: float in [-1.0, 1.0]:
		for k in 2:
			var p: Vector3 = (bf[0] as Vector3) + (bf[2] as Vector3) * s * (_width_at(_nd("boilers")) * 0.5 + 5.0) + (bf[1] as Vector3) * (k * 12.0 - 6.0)
			if _road_clear(p.x, p.z) > 2.0:
				_solid_box("Boiler", Vector3(5.0, 6.0, 8.0), Transform3D(Basis.looking_at(bf[1], Vector3.UP), p + Vector3(0, 3.0, 0)), rust, g)
	for i in 6:
		var p := Vector3(rng.randf_range(-90, 90), BY, rng.randf_range(-325, -232))
		if _road_clear(p.x, p.z) > 4.0 and _clear3(p) > 8.0:
			_solid_box("Machine", Vector3(3.0, 3.4, 3.0), Transform3D(Basis.IDENTITY, p + Vector3(0, 1.1, 0)), _mat(Color(0.75, 0.75, 0.72), 0.6, 0.3), g)
	var pipe := _mat(Color(0.5, 0.48, 0.45), 0.5, 0.6)
	for k in 3:
		var d := _nd("basement") + k * 8.0
		while d < _nd("shaft_in") - 4.0:
			var f := _frame(d)
			var dn := minf(d + 8.0, _nd("shaft_in") - 4.0)
			var f2 := _frame(dn)
			var a: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * (k - 1) * 3.0 + Vector3(0, 6.0 + k * 0.5, 0)
			var b: Vector3 = (f2[0] as Vector3) + (f2[2] as Vector3) * (k - 1) * 3.0 + Vector3(0, 6.0 + k * 0.5, 0)
			if a.distance_to(b) > 0.5:
				_own(_mi("Pipe", _cyl(0.35, a.distance_to(b) + 0.3, -1.0, 8), pipe, Transform3D(Basis.looking_at((b - a).normalized(), Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5), (a + b) * 0.5)), g)
			d = dn + 20.0
	for spec in [["basement", 20.0, 1.0, 0.0], ["boilers", -8.0, -1.0, 0.4], ["boilers", 12.0, 1.0, 0.7]]:
		var d := _nd(spec[0], float(spec[1]))
		var f := _frame(d)
		var st := Node3D.new()
		st.name = "Steam"
		st.set_script(load("res://scripts/fire_jet.gd"))
		st.set("steam", true)
		st.set("blocking", false)
		st.set("radius", 1.6)
		st.set("height", 5.0)
		st.set("period", 3.6)
		st.set("burn", 1.3)
		st.set("phase", float(spec[3]))
		st.position = (f[0] as Vector3) + (f[2] as Vector3) * float(spec[2]) * (_width_at(d) * 0.5 - 2.0)
		_own(st, g)
	for i in 6:
		var d := lerpf(_nd("basement"), _nd("shaft_in"), float(i) / 5.0)
		_flicker_light("BasementLight%d" % i, _frame(d)[0] + Vector3(0, 6.8, 0), Color(1.0, 0.85, 0.6), 1.3, 20.0, g, 0.25)
	var dz := Area3D.new()
	dz.name = "BasementDark"
	dz.set_script(load("res://scripts/dark_zone.gd"))
	dz.set("size", Vector3(PIT.size.x, 9, PIT.size.y))
	dz.set("ambient", 0.15)
	dz.set("sun", 0.0)
	dz.position = Vector3(PIT.get_center().x, BY + 4.0, PIT.get_center().y)
	_own(dz, g)
	_audio_zone("BasementEcho", Vector3(PIT.get_center().x, BY + 4.0, PIT.get_center().y), Vector3(PIT.size.x, 9, PIT.size.y), ["echo"], g)


# ---- Sector 6: the service core
func _shaft() -> void:
	var g := _group("ServiceCore")
	var concrete := _mat(Color(0.5, 0.5, 0.48), 0.9)
	var segs := 20
	var rr := SHAFT_R + 8.0
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var p0 := Vector2(SHAFT.x + rr * cos(a0), SHAFT.y + rr * sin(a0))
		var p1 := Vector2(SHAFT.x + rr * cos(a1), SHAFT.y + rr * sin(a1))
		var mid := (p0 + p1) * 0.5
		var dir := (p1 - p0).normalized()
		# Openings where the way in (bottom) and the way out (top) cross.
		var lo := BY - 0.6
		var hi := RY + 5.0
		var cuts: Array = []
		for k in 3:
			var q := p0.lerp(p1, k * 0.5)
			for yy in [BY + 1.0, RY + 1.0]:
				if _clear3(Vector3(q.x, yy, q.y)) < 1.0:
					cuts.append(yy)
		if cuts.is_empty():
			_solid_box("CoreWall", Vector3(p0.distance_to(p1) + 0.3, hi - lo, 1.0), Transform3D(Basis.looking_at(Vector3(-dir.y, 0, dir.x), Vector3.UP), Vector3(mid.x, (lo + hi) * 0.5, mid.y)), concrete, g)
		else:
			# Leave a doorway at the crossing height only.
			var spans := [[lo, hi]]
			for yy in cuts:
				var nspans: Array = []
				for sp in spans:
					if float(yy) - 1.5 > float(sp[0]) + 0.3:
						nspans.append([sp[0], float(yy) - 1.5])
					if float(yy) + 8.0 < float(sp[1]) - 0.3:
						nspans.append([float(yy) + 8.0, sp[1]])
				spans = nspans
			for sp in spans:
				var a := float(sp[0])
				var b := float(sp[1])
				_solid_box("CoreWall", Vector3(p0.distance_to(p1) + 0.3, b - a, 1.0), Transform3D(Basis.looking_at(Vector3(-dir.y, 0, dir.x), Vector3.UP), Vector3(mid.x, (a + b) * 0.5, mid.y)), concrete, g)
		# Broken floors: ledges at each storey, with gaps.
		for fl in 3:
			if rng.randf() < 0.35:
				continue
			var fy := 1.0 + fl * 8.0
			var lc := Vector3(mid.x, fy, mid.y) - Vector3(cos((a0 + a1) * 0.5), 0, sin((a0 + a1) * 0.5)) * 1.6
			var on_road := false
			for k2 in 3:
				var q2 := p0.lerp(p1, k2 * 0.5)
				var qq := Vector3(q2.x, fy + 0.6, q2.y) - Vector3(cos((a0 + a1) * 0.5), 0, sin((a0 + a1) * 0.5)) * 1.6
				if _clear3(qq) < 2.0 or _clear3(lc + Vector3(0, 0.6, 0)) < 2.0:
					on_road = true
			if on_road:
				continue   # (a ledge across the way in or out: cars drove through it)
			_own(_mi("Ledge", _box(Vector3(p0.distance_to(p1) + 0.2, 0.5, 3.0)), concrete, Transform3D(Basis.looking_at(Vector3(-dir.y, 0, dir.x), Vector3.UP), Vector3(mid.x, fy, mid.y) - Vector3(cos((a0 + a1) * 0.5), 0, sin((a0 + a1) * 0.5)) * 1.6)), g)
	# The old elevator core in the middle, cables hanging.
	_solid_cyl("Core", SHAFT_R - 7.5, RY + 6.0 - BY, Vector3(SHAFT.x, (RY + 6.0 + BY) * 0.5, SHAFT.y), _mat(Color(0.42, 0.42, 0.4), 0.9), g)
	for i in 6:
		var a := TAU * i / 6.0
		_own(_mi("Cable", _cyl(0.06, 20.0, -1.0, 4), _mat(Color(0.15, 0.15, 0.15), 0.6, 0.6), Transform3D(Basis.IDENTITY, Vector3(SHAFT.x + cos(a) * (SHAFT_R - 6.8), RY - 4.0, SHAFT.y + sin(a) * (SHAFT_R - 6.8)))), g)
	# Work lights strapped on, all the way up.
	for i in 9:
		var a := TAU * i / 3.0 + 0.5
		var y := lerpf(BY + 4.0, RY + 2.0, float(i) / 8.0)
		_flicker_light("CoreLight%d" % i, Vector3(SHAFT.x + cos(a) * (rr - 1.5), y, SHAFT.y + sin(a) * (rr - 1.5)), Color(1.0, 0.85, 0.55), 1.6, 22.0, g, 0.15)
	_audio_zone("CoreEcho", Vector3(SHAFT.x, (BY + RY) * 0.5, SHAFT.y), Vector3(rr * 2.0, RY - BY + 6.0, rr * 2.0), ["echo"], g)


# ---- Sector 7: the rooftop
func _roof() -> void:
	var g := _group("Roof")
	var gravel := _mat(Color(0.45, 0.44, 0.42), 0.95)
	# Dead HVAC units, vents, a water tank. Off the line.
	var metal := _mat(Color(0.6, 0.6, 0.58), 0.5, 0.5)
	for i in 14:
		var p := Vector3(rng.randf_range(-92, 92), 26.1, rng.randf_range(-212, -8))
		if _road_clear(p.x, p.z) < 4.0 or HOLE.grow(3.0).has_point(Vector2(p.x, p.z)):
			continue
		var s := Vector3(rng.randf_range(4, 9), rng.randf_range(2, 4), rng.randf_range(4, 9))
		_solid_box("HVAC", s, Transform3D(Basis.IDENTITY, p + Vector3(0, s.y * 0.5, 0)), metal, g)
	# The missing section: broken edges, exposed beams (the safe way round
	# follows the intact beams), a catch below.
	for k in 4:
		var z := HOLE.position.y + 2.0 + k * 6.5
		_own(_mi("Beam", _box(Vector3(HOLE.size.x + 2.0, 0.6, 0.6)), _mat(Color(0.4, 0.3, 0.25), 0.7, 0.5), Transform3D(Basis.IDENTITY, Vector3(HOLE.get_center().x, 25.6, z))), g)
	_catch("HoleCatch", Vector3(HOLE.get_center().x, 18.0, HOLE.get_center().y), Vector3(HOLE.size.x, 4.0, HOLE.size.y), 0.0, g)
	# The fast way: a cracked slab tilted up into a ramp straight across.
	var lf := _frame(_nd("roof2", 4.0))
	var lp: Vector3 = (lf[0] as Vector3) + (lf[2] as Vector3) * 4.5
	var target: Vector3 = _frame(_nd("roof_out"))[0] + Vector3(0, 0.6, 0)
	var l := Area3D.new()
	l.name = "CrackedRamp"
	l.set_script(load("res://scripts/launcher.gd"))
	l.transform = Transform3D(Basis.looking_at(Vector3(target.x - lp.x, 0, target.z - lp.z).normalized(), Vector3.UP), lp)
	l.set("target", target)
	l.set("flight_time", 1.6)
	l.set("land_speed", 30.0)
	l.set("size", Vector3(6.0, 3.0, 4.0))
	l.set("color", Color(1.0, 0.55, 0.1))
	_own(l, g)
	_own(_mi("RampSlab", _box(Vector3(6.0, 0.5, 5.0)), gravel, Transform3D(Basis.looking_at(Vector3(target.x - lp.x, 0, target.z - lp.z).normalized(), Vector3.UP) * Basis(Vector3.RIGHT, 0.12), lp + Vector3(0, 0.1, 0))), g)
	# Cracks and soft patches along the line (visual).
	for i in 30:
		var d := rng.randf_range(_nd("roof"), _nd("roof_east"))
		var f := _frame(d)
		_own(_mi("Crack", _box(Vector3(rng.randf_range(0.2, 0.5), 0.03, rng.randf_range(2.0, 6.0))), _mat(Color(0.12, 0.12, 0.12), 1.0), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), (f[0] as Vector3) + (f[2] as Vector3) * rng.randf_range(-4, 4) + Vector3(0, 0.03, 0))), g)
	# Wind across the roof.
	var w := Area3D.new()
	w.name = "RoofWind"
	w.set_script(load("res://scripts/wind_zone.gd"))
	w.set("size", Vector3(190, 8, 200))
	w.set("direction", Vector3(1, 0, 0.3).normalized())
	w.set("strength", 8.0)
	w.set("gust", 0.6)
	w.set("gust_period", 5.0)
	w.position = Vector3(0, RY + 3.0, -110)
	_own(w, g)


# ---- Sector 8: the fire escape
func _fire_escape() -> void:
	var g := _group("FireEscape")
	var iron := _mat(Color(0.25, 0.22, 0.2), 0.6, 0.6)
	# Posts and the stair stringers: the road itself is the metal deck.
	var d := _nd("escape")
	var d1 := _nd("escape_out")
	while d < d1:
		var f := _frame(d)
		for s: float in [-1.0, 1.0]:
			var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * s * (_width_at(d) * 0.5 + 0.4)
			var hgt := p.y - GY
			# (Not where it would go down through a flight below.)
			var below := Transform3D(Basis.IDENTITY, Vector3(p.x, (GY + p.y - 2.0) * 0.5, p.z))
			if hgt > 1.5 and _box_clear(below, Vector3(0.25, maxf(p.y - 2.0 - GY, 0.1), 0.25), 0.3):
				_own(_mi("Post", _box(Vector3(0.25, hgt, 0.25)), iron, Transform3D(Basis.IDENTITY, Vector3(p.x, GY + hgt * 0.5, p.z))), g)
		d += 8.0
	# Brackets into the wall, under the flights on the wall side (they follow
	# the stairs down, so none pokes up through a deck).
	d = _nd("escape")
	while d < d1:
		var c: Vector3 = _frame(d)[0]
		if absf(c.x - LANE_A) < 1.5:
			_own(_mi("Bracket", _box(Vector3(6.0, 0.4, 0.4)), iron, Transform3D(Basis(Vector3.FORWARD, 0.5), Vector3(103.0, c.y - 2.8, c.z))), g)
		d += 14.0
	_sfx_loop("Rattle", "res://assets/sfx/creak_loop.wav", Vector3(115, 13, -70), -10.0, 25.0, g)
	_rumble("StairShake", Transform3D(Basis.IDENTITY, Vector3(115, 13, -70)), Vector3(30, 28, 90), g, 0.5)


# ---- the damage, getting worse each lap
func _decay() -> void:
	var g := _group("Decay")
	var rubble := _mat(Color(0.55, 0.54, 0.5), 0.95)
	for lap in [2, 3]:
		var holder := Node3D.new()
		holder.name = "Lap%dDamage" % lap
		holder.set_script(load("res://scripts/lap_glow.gd"))
		holder.set("from_lap", lap)
		for i in 26:
			var d := rng.randf_range(_nd("er"), _nd("ramp_top"))
			var f := _frame(d)
			var side := -1.0 if i % 2 == 0 else 1.0
			var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * side * (_width_at(d) * 0.5 + rng.randf_range(1.0, 3.0))
			# Fallen ceiling: tiles and chunks piled at the edges.
			holder.add_child(_mi("Rubble", _box(Vector3(rng.randf_range(1, 3), rng.randf_range(0.4, 1.2), rng.randf_range(1, 3))), rubble, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3)), p + Vector3(0, 0.4, 0))))
			if lap == 3 and i % 3 == 0:
				holder.add_child(_mi("HangingTile", _box(Vector3(2.0, 0.2, 2.0)), rubble, Transform3D(Basis(Vector3.RIGHT, rng.randf_range(0.6, 1.2)), (f[0] as Vector3) + (f[2] as Vector3) * side * 3.0 + Vector3(0, 7.0, 0))))
		# Light falling through new holes.
		for i in 4:
			var d := rng.randf_range(_nd("er"), _nd("ramp_top"))
			var l := SpotLight3D.new()
			l.light_energy = 3.0
			l.spot_range = 14.0
			l.spot_angle = 18.0
			l.light_color = Color(1.0, 0.97, 0.9)
			l.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), _frame(d)[0] + Vector3(0, 9.0, 0))
			holder.add_child(l)
		_own(holder, g)


# ---------------------------------------------------------------- concept
func _concept() -> void:
	var g := _group("Concept")
	var cp: RefCounted = CP.new()
	_window_frames(cp)
	_ivy(cp)
	_er_canopy(cp, g)
	_ambulance(cp)
	_tyres_and_leaves(cp)
	_basement_lanterns(cp, g)
	cp.flush(g, _root)


## Frames, sills and crossbars on the windows; a third boarded over.
func _window_frames(cp: RefCounted) -> void:
	var wood := _mat(Color(0.42, 0.3, 0.2), 0.85)
	var trim := _mat(Color(0.9, 0.86, 0.78), 0.7)
	var faces := []
	for fl in 3:
		var wy := 4.0 + fl * 8.0
		for i in 18:
			var x := -92.0 + i * 10.8
			if not (absf(x - 40.0) < 8.0 and fl == 0):
				faces.append([Vector3(x, wy, 0.7), Vector3(0, 0, 1)])
			faces.append([Vector3(x, wy, -220.7), Vector3(0, 0, -1)])
		for i in 20:
			var z := -212.0 + i * 10.8
			faces.append([Vector3(-100.7, wy, z), Vector3(-1, 0, 0)])
			if fl > 0 or z < -110.0:
				faces.append([Vector3(100.7, wy, z), Vector3(1, 0, 0)])
	for f in faces:
		var p: Vector3 = f[0]
		var n: Vector3 = f[1]
		var b := Basis.looking_at(-n, Vector3.UP)   # +Z out of the wall
		cp.part(CP.box(Vector3(6.8, 0.35, 0.5)), trim, Transform3D(b, p - Vector3(0, 2.0, 0)))
		cp.part(CP.box(Vector3(6.6, 0.3, 0.3)), trim, Transform3D(b, p + Vector3(0, 1.95, 0)))
		cp.part(CP.box(Vector3(0.18, 3.6, 0.2)), wood, Transform3D(b, p))
		cp.part(CP.box(Vector3(6.0, 0.16, 0.2)), wood, Transform3D(b, p))
		if rng.randf() < 0.3:
			for k in 2:
				cp.part(CP.box(Vector3(7.0, 0.5, 0.12)), wood, Transform3D(b * Basis(Vector3.BACK, 0.5 if k == 0 else -0.5), p + n * 0.15))


## Ivy hanging off the roof edge down the walls (and some climbing up).
func _ivy(cp: RefCounted) -> void:
	var leaf := [_mat(Color(0.22, 0.38, 0.14), 0.9), _mat(Color(0.3, 0.45, 0.16), 0.9)]
	for k in 70:
		var face := k % 4
		var p: Vector3
		var n: Vector3
		match face:
			0:
				p = Vector3(rng.randf_range(-96.0, 96.0), 0, 0.75)
				n = Vector3(0, 0, 1)
			1:
				p = Vector3(-100.75, 0, rng.randf_range(-216.0, -4.0))
				n = Vector3(-1, 0, 0)
			2:
				p = Vector3(100.75, 0, rng.randf_range(-216.0, -112.0))
				n = Vector3(1, 0, 0)
			_:
				p = Vector3(rng.randf_range(-96.0, 96.0), 0, -220.75)
				n = Vector3(0, 0, -1)
		var top := 26.1
		var l := rng.randf_range(5.0, 16.0)
		var b := Basis.looking_at(-n, Vector3.UP)
		var y := top
		var x := 0.0
		while y > top - l:
			x += rng.randf_range(-0.25, 0.25)
			cp.part(CP.box(Vector3(rng.randf_range(0.6, 1.4), 0.9, 0.15)), leaf[int(y) % 2], Transform3D(b, p + b.x * x + Vector3(0, y - 0.45, 0) + n * 0.05))
			y -= 0.8


## The canopy over the ER doors: a slab on two square pillars, ceiling
## lights still on underneath, ivy over its edge.
func _er_canopy(cp: RefCounted, g: Node) -> void:
	var stone := CP.blocks(Color(0.84, 0.79, 0.7), Color(0.78, 0.73, 0.64), Color(0.6, 0.55, 0.48), Vector2(1.6, 0.8), 0.04)
	var light := _mat(Color(1.0, 0.92, 0.75), 0.3, 0.0, 3.0)
	var leaf := _mat(Color(0.24, 0.4, 0.15), 0.9)
	var c := Vector3(40, GY, 8.0)
	for sx: float in [-1.0, 1.0]:
		var pp := c + Vector3(sx * 11.5, 0, 5.0)
		if _road_clear(pp.x, pp.z) < 1.0:
			pp.x += sx * (1.0 - _road_clear(pp.x, pp.z) + 0.5)
		_solid_box("CanopyPillar", Vector3(1.8, 8.6, 1.8), Transform3D(Basis.IDENTITY, Vector3(pp.x, GY + 4.3, pp.z)), stone, g)
		cp.part(CP.box(Vector3(1.9, 0.5, 1.9)), _mat(Color(0.25, 0.42, 0.62), 0.7), Transform3D(Basis.IDENTITY, Vector3(pp.x, GY + 1.6, pp.z)))
	cp.part(CP.box(Vector3(26.0, 1.0, 15.0)), stone, Transform3D(Basis.IDENTITY, c + Vector3(0, 9.1, 0)))
	for k in 3:
		cp.part(CP.box(Vector3(3.0, 0.12, 0.8)), light, Transform3D(Basis.IDENTITY, c + Vector3(-7.0 + k * 7.0, 8.55, 1.0)))
	_light("CanopyLight", c + Vector3(0, 7.0, 1.0), Color(1.0, 0.9, 0.72), 1.6, 16.0, g)
	for k in 12:
		var x := c.x - 12.5 + k * 2.2
		var l := rng.randf_range(1.0, 3.5)
		cp.part(CP.box(Vector3(1.0, l, 0.2)), leaf, Transform3D(Basis.IDENTITY, Vector3(x, c.y + 8.6 - l * 0.5, c.z + 7.6)))


## An old ambulance in the lot, ivy and weeds over it.
func _ambulance(cp: RefCounted) -> void:
	for p: Vector3 in [Vector3(72, GY, 22), Vector3(10, GY, 24), Vector3(80, GY, 50)]:
		if _road_clear(p.x, p.z) < 5.0:
			continue
		var b := Basis(Vector3.UP, 0.3)
		var white := _mat(Color(0.9, 0.9, 0.86), 0.7)
		var red := _mat(Color(0.8, 0.15, 0.12), 0.6)
		var dark := _mat(Color(0.08, 0.08, 0.08), 0.6)
		var leaf := _mat(Color(0.24, 0.4, 0.15), 0.9)
		cp.part(CP.box(Vector3(2.6, 2.8, 4.6)), white, Transform3D(b, p + b * Vector3(0, 1.9, 1.0)))
		cp.part(CP.box(Vector3(2.5, 1.8, 2.0)), white, Transform3D(b, p + b * Vector3(0, 1.4, -2.3)))
		cp.part(CP.box(Vector3(2.62, 0.35, 4.62)), red, Transform3D(b, p + b * Vector3(0, 2.0, 1.0)))
		cp.part(CP.box(Vector3(2.2, 0.8, 0.1)), dark, Transform3D(b, p + b * Vector3(0, 1.9, -3.32)))
		cp.part(CP.box(Vector3(1.6, 0.3, 0.4)), _mat(Color(0.2, 0.4, 0.9), 0.4, 0.0, 0.6), Transform3D(b, p + b * Vector3(0, 3.45, -1.0)))
		for wz: float in [-2.0, 2.2]:
			for wx: float in [-1.0, 1.0]:
				cp.part(CP.cyl(0.55, 0.4, 0.55, 10), dark, Transform3D(b * Basis(Vector3.FORWARD, PI * 0.5), p + b * Vector3(wx * 1.25, 0.5, wz)))
		for k in 8:
			cp.part(CP.box(Vector3(rng.randf_range(0.5, 1.2), rng.randf_range(0.8, 2.2), 0.2)), leaf, Transform3D(b, p + b * Vector3(rng.randf_range(-1.0, 1.0), 1.0, 3.35)))
			cp.part(CP.box(Vector3(0.2, rng.randf_range(0.8, 2.0), rng.randf_range(0.6, 1.4))), leaf, Transform3D(b, p + b * Vector3(1.35, 1.2, rng.randf_range(-1.5, 3.0))))
		return


## Tyre stacks outside the lot barriers and fallen leaves in drifts.
func _tyres_and_leaves(cp: RefCounted) -> void:
	var rubber := _mat(Color(0.07, 0.07, 0.07), 0.8)
	var d := _nd("start", -40.0)
	var k := 0
	while d < _nd("er", -6.0):
		var f := _frame(d)
		for sd: float in [-1.0, 1.0]:
			if (k + int(sd)) % 3 != 0:
				continue
			var q: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * sd * (_width_at(d) * 0.5 + 1.4)
			if _road_clear(q.x, q.z) < 0.8:
				continue
			for t in rng.randi_range(2, 4):
				cp.part(CP.cyl(0.7, 0.42, 0.7, 12), rubber, Transform3D(Basis.IDENTITY, Vector3(q.x, GY + 0.21 + t * 0.43, q.z)))
		d += 9.0
		k += 1
	var leaf_cols := [_mat(Color(0.9, 0.5, 0.12), 0.8), _mat(Color(0.8, 0.3, 0.1), 0.8), _mat(Color(0.95, 0.75, 0.2), 0.8)]
	for i in 900:
		var x := rng.randf_range(-110.0, 150.0)
		var z := rng.randf_range(2.0, 170.0)
		var c := _road_clear(x, z)
		if c < 0.6 or c > 10.0:
			continue
		cp.part(CP.box(Vector3(0.3, 0.02, 0.22)), leaf_cols[i % 3], Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(x, GY + 0.04, z)))


## Caged lanterns on the basement walls.
func _basement_lanterns(cp: RefCounted, g: Node) -> void:
	var glow := _mat(Color(1.0, 0.72, 0.38), 0.4, 0.0, 3.0)
	var iron := _mat(Color(0.1, 0.1, 0.1), 0.5, 0.6)
	var d := _nd("basement", -20.0)
	var k := 0
	var lights := 0
	while d < _nd("boilers", 30.0):
		var f := _frame(d)
		var s := 1.0 if k % 2 == 0 else -1.0
		var q: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * s * (_width_at(d) * 0.5 + 1.0) + Vector3(0, 3.0, 0)
		cp.part(CP.box(Vector3(0.5, 0.7, 0.5)), glow, Transform3D(Basis.IDENTITY, q))
		cp.part(CP.cyl(0.38, 0.2, 0.3, 6), iron, Transform3D(Basis.IDENTITY, q + Vector3(0, 0.45, 0)))
		if lights < 8 and k % 2 == 0:
			_light("BasementLantern%d" % lights, q, Color(1.0, 0.7, 0.4), 1.4, 12.0, g)
			lights += 1
		d += 14.0
		k += 1
