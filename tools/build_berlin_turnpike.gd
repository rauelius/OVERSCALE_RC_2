extends "res://tools/track_kit.gd"
## Track: 67 Berlin Turnpike (Berlin, CT), from the Connecticut track bible
## part 2. The beginner speed course: a stretched loop on a divided
## commercial highway. Southern start by the go-karts, batting cages and
## mini golf → the Strip (motels, diners, gas stations, pylon signs, light
## traffic: learn to draft) → the shopping-center loop round the supermarket
## and its costumed characters → the northern straight past the big boxes →
## the interchange: overhead signs, then the cloverleaf loop (the one real
## braking test) up and over the highway → the long southern return on the
## other carriageway → the jughandle and the line.
## Run: godot --headless --path . --script res://tools/build_berlin_turnpike.gd

const Y := 0.4                     # road height on the flat
const GY := 0.2                    # the flat commercial ground
const NB := -16.0                  # northbound carriageway (racing north)
const SB := 16.0                   # southbound carriageway
const HW := 18.0                   # carriageway width
const BRIDGE_Y := 7.0
const BRIDGE_Z := 350.0
const LOOP_C := Vector2(-50, 380)  # the cloverleaf loop (x, z)
const LOOP_R := 30.0
const MARKET := [Vector3(-214, 6, 0), Vector3(74, 12, 140)]   # centre, size
const NAMES := ["TURNPIKE MOTEL", "DINER", "GOLDEN LANTERN", "TIRE WORLD", "PIZZA", "MATTRESS KING",
	"PAWN & GOLD", "CAR WASH", "LIQUORS", "DONUTS", "STEAKHOUSE", "CINEMA 6", "BOWL-A-RAMA",
	"PET SUPPLY", "DISCOUNT FURNITURE", "HOBBY SHOP", "SUBS", "BAGELS", "VACANCY", "CHINA BUFFET",
	"AUTO PARTS", "ICE CREAM", "PANCAKE HOUSE", "BIG LOTS O' STUFF", "TACOS", "FIREWORKS (CLOSED)"]


func _configure() -> void:
	OUT = "res://scenes/tracks/berlin_turnpike.tscn"
	TRACK_ID = "berlin_turnpike"
	TRACK_NAME = "67 Berlin Turnpike"
	MUSIC = "berlin"
	KILL_HEIGHT = -12.0
	GRID_X0 = -420.0
	GRID_Z0 = -640.0
	GRID_X1 = 360.0
	GRID_Z1 = 680.0
	TERRAIN_SURFACE = "asphalt"
	# Lawns everywhere (Oct 8, the concept); the lots are their own slabs.
	TERRAIN_PARAMS = {"volcano": Vector2(9999, 9999), "lake": Vector3(9999, 9999, 1),
		"grass_a": Color(0.34, 0.56, 0.2), "grass_b": Color(0.26, 0.46, 0.15)}
	SKY = {"top": Color(0.28, 0.5, 0.88), "horizon": Color(0.78, 0.86, 0.95), "ground": Color(0.3, 0.32, 0.28), "saturation": 1.05}
	SUN = {"color": Color(1.0, 0.95, 0.84), "energy": 1.2, "rot": Vector3(-42, 200, 0)}
	# Golden hour (Oct 8, Rauel's concept): the sun low in the north-west,
	# over the city, ahead and to the right up the Strip.
	SUN = {"color": Color(1.0, 0.8, 0.55), "energy": 1.2, "rot": Vector3(-14, 330, 0)}
	LOOK = {"sky": "table_mountain_2_puresky", "sky_energy": 1.2, "warmth": 1.0, "sun_el": 13.0, "min_sun": 12.0, "nature": true, "roadside": true, "kerbs": true,
		"haze": 0.0005, "saturation": 1.3, "sun_energy": 2.2, "dress_far": 240.0}
	SKY = {"top": Color(0.32, 0.5, 0.85), "horizon": Color(1.0, 0.8, 0.64), "ground": Color(0.3, 0.32, 0.28), "saturation": 1.05}
	AMBIENT = 0.85
	FOG = {"color": Color(0.78, 0.84, 0.92), "density": 0.0007}
	CHECKPOINTS = ["start", "strip1", "lot", "market", "lot_exit", "north", "loop", "bridge", "merge", "south1", "south2", "jug"]
	PADS = [["strip1", 20.0, 5.0], ["north", 10.0, -5.0], ["south1", 0.0, 5.0], ["south2", 40.0, -5.0]]
	ITEM_ROWS = [[0, 1, 0.5], [4, 5, 0.5], [8, 9, 0.5], [10, 11, 0.3]]
	AMBIENCE_SPOTS = [["Strip", Vector3(0, 0, -100)]]
	WIND_DB = -24.0
	ROAD_SIDE_COLOR = Color(0.55, 0.55, 0.53)


# ---------------------------------------------------------------- route
func _route() -> void:
	# Sector 1: the southern start, northbound. Wide, flat, far sightlines.
	_pt(NB - 0.5, Y, -380, HW, 0, "grid")
	_pt(NB, Y, -330, HW, 0, "start")
	# Sector 2: the Strip.
	_pt(NB, Y, -250, HW, 0, "strip1")
	_pt(NB, Y, -175, HW, 0, "")
	# Sector 3: into the shopping-center lot: one broad sweeping loop.
	_pt(-22, Y, -142, HW, 0, "lot_in")
	_pt(-48, Y, -120, 20, 0, "")
	_pt(-90, Y, -110, 20, 0, "lot")
	_pt(-130, Y, -86, 20, 0, "")
	_pt(-152, Y, -30, 20, 0, "")
	_pt(-142, Y, 30, 20, 0, "market")
	_pt(-108, Y, 70, 20, 0, "")
	_pt(-62, Y, 96, 20, 0, "")
	_pt(-32, Y, 130, HW, 0, "lot_exit")
	_pt(NB, Y, 178, HW, 0, "")
	# Sector 4: the northern straight.
	_pt(NB, Y, 240, HW, 0, "north")
	_pt(NB, Y, 300, HW, 0, "gantry")
	_pt(NB, Y, 345, 16, 0, "")
	# Sector 5: the interchange. Off to the right, round the cloverleaf
	# loop (270 degrees, climbing), and over the highway.
	var steps := 8
	for i in steps + 1:
		var a := deg_to_rad(270.0 * i / steps)
		var y := Y + (BRIDGE_Y - Y) * smoothstep(0.0, 1.0, float(i) / steps)
		var nm := ""
		if i == 0:
			nm = "loop_in"
		elif i == 4:
			nm = "loop"
		_pt(LOOP_C.x + LOOP_R * cos(a), y, LOOP_C.y + LOOP_R * sin(a), 14, 0, nm)
	_pt(-30, BRIDGE_Y, BRIDGE_Z, 14, 0, "bridge", 0, 0)
	_pt(8, BRIDGE_Y, BRIDGE_Z, 14, 0, "", 0, 0)
	_pt(34, BRIDGE_Y, BRIDGE_Z, 14, 0, "")
	_pt(50, 6.7, 347.5, 14, 0, "")
	_pt(61, 6.0, 338, 14, 0, "")
	_pt(66, 5.0, 322, 14, 0, "slip")
	_pt(65, 3.6, 296, 14, 0, "")
	_pt(56, 2.0, 258, 15, 0, "")
	_pt(37, 0.8, 214, 16, 0, "")
	_pt(SB + 3.0, Y, 180, HW, 0, "merge")
	# Sector 6: the long southern return.
	_pt(SB, Y, 140, HW, 0, "")
	_pt(SB, Y, 40, HW, 0, "south1")
	_pt(SB, Y, -100, HW, 0, "")
	_pt(SB, Y, -220, HW, 0, "south2")
	_pt(SB, Y, -330, HW, 0, "")
	_pt(SB + 1.0, Y, -388, HW, 0, "")
	# The jughandle round to the northbound side and the line.
	_pt(23, Y, -420, 17, 0, "")
	_pt(34, Y, -452, 16, 0, "jug")
	_pt(27, Y, -486, 16, 0, "")
	_pt(4, Y, -501, 16, 0, "")
	_pt(-21, Y, -494, 16, 0, "")
	_pt(-36, Y, -467, 16, 0, "")
	_pt(-33, Y, -436, 17, 0, "")
	_pt(-23, Y, -409, HW, 0, "")
	_close()


func _base_height(_x: float, _z: float) -> float:
	return GY


func _ground_post(x: float, z: float, h: float, _dmin: float, _nearest: Dictionary) -> float:
	# Flat commercial land everywhere but the interchange's embankments.
	var near_ix := smoothstep(30.0, 0.0, maxf(260.0 - z, 0.0)) * smoothstep(120.0, 90.0, x) * smoothstep(-140.0, -110.0, x)
	h = lerpf(minf(h, GY), h, near_ix)
	# Never up through a road that runs lower than the embankment (the
	# highway under the bridge had a grass hump across half of it).
	if _buckets.is_empty():
		_bucket_roads()
	var bx := floori(x / BUCKET)
	var bz := floori(z / BUCKET)
	for ix in range(bx - 1, bx + 2):
		for iz in range(bz - 1, bz + 2):
			var key := Vector2i(ix, iz)
			if not _buckets.has(key):
				continue
			for smp in _buckets[key]:
				var p: Vector3 = smp.p
				var reach := float(smp.w) * 0.5 + 3.0
				var dd := Vector2(p.x - x, p.z - z).length()
				if dd < reach + 4.0 and p.y < h + 0.3:
					# Down to just under the road, easing back up beyond its edge.
					var cap := p.y - 0.3 + maxf(dd - reach, 0.0) * 0.6
					h = minf(h, cap)
	return h


func _edge_y(_x: float, _z: float) -> float:
	return GY


# ---------------------------------------------------------------- features
func _features() -> void:
	_highway()
	_strip()
	_recreation()
	_shopping_center()
	_big_boxes()
	_interchange()
	_traffic()
	_concept()
	# Fewer draw calls: the hundreds of bays, dashes, doors, poles and lamps.
	var batched := 0
	for gname in ["Highway", "ShoppingCenter", "Strip", "Recreation", "BigBoxes", "Interchange"]:
		var gn := _root.get_node_or_null(gname)
		if gn:
			batched += _batch(gn)
	for gname in ["Lots", "Dealership", "NeonDiner"]:
		var gn := _root.get_node_or_null("Concept/" + gname)
		if gn:
			batched += _batch(gn)
	print("  batched into %d multimeshes" % batched)
	# Small things and signs far up the Strip aren't worth drawing (the start
	# looks the whole way up it): they fade out past a few hundred metres.
	for gname in ["Highway", "ShoppingCenter", "Strip", "Recreation", "BigBoxes", "Interchange", "Concept/Lots", "Concept/Dealership", "Concept/StreetLights", "Concept/ParkedCars", "Concept/Terraces"]:
		var gn := _root.get_node_or_null(gname)
		if gn == null:
			continue
		for n in gn.find_children("*", "GeometryInstance3D", true, false):
			var gi := n as GeometryInstance3D
			var far := 0.0
			if gi is Label3D:
				far = 300.0
			elif gi is MultiMeshInstance3D:
				far = 380.0
			elif gi is MeshInstance3D and (gi as MeshInstance3D).mesh and (gi as MeshInstance3D).mesh.get_aabb().size.length() < 12.0:
				far = 340.0
			if far > 0.0:
				gi.visibility_range_end = far
				gi.visibility_range_end_margin = far * 0.1
				gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	_sfx_loop("HighwayS", "res://assets/sfx/highway_loop.wav", Vector3(0, 2, -200), -12.0, 60.0, _root)
	_sfx_loop("HighwayN", "res://assets/sfx/highway_loop.wav", Vector3(0, 2, 220), -12.0, 60.0, _root)
	# Green everywhere between the lots (the concept): round trees, and pines.
	var tree_ok := func(x, z, _gy): return _road_clear(x, z) > 9.0 and _free(x, z) and not _in_lot(x, z) and not _reserved_hit(Rect2(x - 3, z - 3, 6, 6))
	_trees(440, GRID_X0, GRID_Z0, GRID_X1, GRID_Z1, tree_ok, _root, Color(0.2, 0.42, 0.16), Color(0.32, 0.52, 0.2), 9.0)
	_trees(170, GRID_X0, GRID_Z0, GRID_X1, GRID_Z1, tree_ok, _root, Color(0.16, 0.34, 0.14), Color(0.22, 0.4, 0.16), 9.0, Vector2(8.0, 14.0), true)
	# Far trees fade out (the haze is thick by then); saves drawing them.
	for mm in _root.find_children("*", "MultiMeshInstance3D", true, false):
		var nm := String(mm.name)
		if nm.begins_with("Trees") or nm.begins_with("Pines") or nm.begins_with("Bushes") or nm.begins_with("Grass") or nm.begins_with("Stones"):
			var far := 560.0 if nm.begins_with("Trees") or nm.begins_with("Pines") else 220.0
			(mm as GeometryInstance3D).visibility_range_end = far
			(mm as GeometryInstance3D).visibility_range_end_margin = far * 0.12
			(mm as GeometryInstance3D).visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF


## Somewhere buildings/trees don't already stand.
var _taken: Array = []    # Rect2s

func _free(x: float, z: float, pad := 3.0) -> bool:
	for r: Rect2 in _taken:
		if r.grow(pad).has_point(Vector2(x, z)):
			return false
	if _rect_dist(x, z, Rect2(-330, -560, 630, 1160)) < 0.0 and absf(x) < 70.0:
		return false   # the highway corridor itself
	return true


func _rect_dist(x: float, z: float, r: Rect2) -> float:
	var dx := maxf(r.position.x - x, x - r.end.x)
	var dz := maxf(r.position.y - z, z - r.end.y)
	if dx <= 0.0 and dz <= 0.0:
		return maxf(dx, dz)
	return Vector2(maxf(dx, 0.0), maxf(dz, 0.0)).length()


# ---- the highway itself: the stretches nobody races on, the median, poles
func _deco_road(node_name: String, x: float, z0: float, z1: float, parent: Node) -> void:
	var asphalt := _mat(Color(0.17, 0.17, 0.18), 0.9)
	var paint := _mat(Color(0.92, 0.92, 0.88), 0.8)
	_own(_mi(node_name, _box(Vector3(HW, 0.3, z1 - z0)), asphalt, Transform3D(Basis.IDENTITY, Vector3(x, Y - 0.17, (z0 + z1) * 0.5))), parent)
	var z := z0 + 2.0
	while z < z1 - 4.0:
		for o: float in [-3.0, 3.0]:
			_own(_mi("Dash", _box(Vector3(0.25, 0.05, 3.0)), paint, Transform3D(Basis.IDENTITY, Vector3(x + o, Y, z + 1.5))), parent)
		z += 9.0


func _highway() -> void:
	var g := _group("Highway")
	_deco_road("ClosedNB", NB, -150.0, 182.0, g)      # beside the lot loop
	_deco_road("NorthNB", NB, 392.0, 670.0, g)
	_deco_road("NorthSB", SB, 196.0, 670.0, g)
	_deco_road("SouthNB", NB, -630.0, -512.0, g)
	_deco_road("SouthSB", SB, -630.0, -512.0, g)
	# "Road closed" barrels and a sign where the lot detour leaves.
	var orange := _mat(Color(1.0, 0.45, 0.05), 0.6)
	for zc: float in [-128.0, 168.0]:
		for i in 5:
			_own(_mi("Barrel", _cyl(0.7, 1.4, 0.6, 10), orange, Transform3D(Basis.IDENTITY, Vector3(NB - 6.0 + i * 3.0, Y + 0.7, zc))), g)
	_own(_mi("DetourBoard", _box(Vector3(12.0, 2.2, 0.3)), orange, Transform3D(Basis.IDENTITY, Vector3(NB, 3.4, -125.6))), g)
	_label("DETOUR  >  SHOPPING CENTER", Vector3(NB, 3.4, -125.8), Vector3(0, 0, -1), 60, Color(0.05, 0.05, 0.05), g)
	for x: float in [NB - 5.0, NB + 5.0]:
		_own(_mi("DetourPost", _cyl(0.12, 2.4, -1.0, 6), _mat(Color(0.5, 0.5, 0.5)), Transform3D(Basis.IDENTITY, Vector3(x, GY + 1.2, -125.6))), g)
	# The median: grass strip, a low concrete wall, tall light poles.
	var grass := _mat(Color(0.3, 0.45, 0.2), 0.95)
	var concrete := _mat(Color(0.72, 0.71, 0.68), 0.85)
	_own(_mi("Median", _box(Vector3(12.0, 0.3, 1030.0)), grass, Transform3D(Basis.IDENTITY, Vector3(0, GY + 0.05, 145.0))), g)
	_own(_mi("MedianWall", _box(Vector3(0.8, 1.1, 1030.0)), concrete, Transform3D(Basis.IDENTITY, Vector3(0, GY + 0.55, 145.0))), g)
	var pole := _mat(Color(0.55, 0.56, 0.58), 0.4, 0.7)
	var lamp := _mat(Color(1.0, 0.95, 0.8), 0.3, 0.0, 1.5)
	var z := -370.0
	while z < 660.0:
		if absf(z - BRIDGE_Z) > 14.0:
			_own(_mi("Pole", _cyl(0.2, 12.0, 0.15, 8), pole, Transform3D(Basis.IDENTITY, Vector3(0, GY + 6.0, z))), g)
			for s: float in [-1.0, 1.0]:
				_own(_mi("Arm", _box(Vector3(5.0, 0.2, 0.3)), pole, Transform3D(Basis.IDENTITY, Vector3(s * 2.5, GY + 11.8, z))), g)
				_own(_mi("Lamp", _box(Vector3(1.4, 0.3, 0.6)), lamp, Transform3D(Basis.IDENTITY, Vector3(s * 4.8, GY + 11.6, z))), g)
		z += 40.0


# ---- the strip: storefronts, motels, diners, pylon signs
func _strip() -> void:
	var g := _group("Strip")
	var k := 0
	for side: float in [-1.0, 1.0]:
		var z := -340.0
		while z < 360.0:
			var w := rng.randf_range(26.0, 48.0)
			var zc := z + w * 0.5
			z += w + rng.randf_range(6.0, 16.0)
			if side < 0.0 and zc > -170.0 and zc < 200.0:
				continue      # the shopping-center lot is here
			if side < 0.0 and zc > 190.0:
				continue      # the big boxes and the interchange
			if side > 0.0 and zc > 175.0:
				continue      # the slip road
			var kind := k % 5
			var x0 := 46.0 + rng.randf_range(0.0, 10.0)
			if _reserved_hit(Rect2(minf(side * x0, side * (x0 + 32.0)) - 14.0, zc - w * 0.5, 46.0, w)):
				continue      # a concept hero stands here
			_building(kind, side, x0, zc, w, k, g)
			# The pylon sign by the road, readable from both directions.
			var px := side * 34.0
			var pz := zc + rng.randf_range(-w * 0.3, w * 0.3)
			if _road_clear(px, pz) > 3.0:
				_pylon(NAMES[k % NAMES.size()], Vector3(px, GY, pz), rng.randf_range(9.0, 15.0), k, g)
			k += 1
	# The back row: warehouses, offices, more stores behind the frontage.
	for side: float in [-1.0, 1.0]:
		var z := -520.0
		while z < 640.0:
			var w := rng.randf_range(30.0, 60.0)
			var d := rng.randf_range(25.0, 45.0)
			var x := side * rng.randf_range(115.0, 150.0)
			var zc := z + w * 0.5
			z += w + rng.randf_range(8.0, 30.0)
			if _free(x, zc, d * 0.5 + 4.0) and _road_clear(x, zc) > d * 0.5 + 8.0 and absf(x) + d * 0.5 < 200.0:
				var h := rng.randf_range(6.0, 16.0)
				_solid_box("BackRow", Vector3(d, h, w), Transform3D(Basis.IDENTITY, Vector3(x, GY + h * 0.5, zc)), _mat(Color(0.86, 0.72, 0.58).lerp(Color(0.72, 0.6, 0.62), rng.randf()), 0.85), g)
				# Windows catching the evening light, along the side facing the road.
				var fx := x - signf(x) * (d * 0.5 + 0.06)
				for fl in int(h / 4.0):
					_own(_mi("Windows", _box(Vector3(0.1, 1.2, w - 4.0)), _mat(Color(1.0, 0.8, 0.5), 0.3, 0.0, 0.9), Transform3D(Basis.IDENTITY, Vector3(fx, GY + 2.4 + fl * 4.0, zc))), g)
				_own(_mi("Parapet", _box(Vector3(d + 0.6, 0.6, w + 0.6)), _mat(Color(0.95, 0.93, 0.9), 0.7), Transform3D(Basis.IDENTITY, Vector3(x, GY + h + 0.3, zc))), g)
				_taken.append(Rect2(x - d * 0.5, zc - w * 0.5, d, w))


func _building(kind: int, side: float, x0: float, zc: float, w: float, k: int, g: Node) -> void:
	var cols := [Color(0.85, 0.78, 0.62), Color(0.75, 0.32, 0.25), Color(0.92, 0.9, 0.85), Color(0.45, 0.55, 0.62), Color(0.88, 0.7, 0.4)]
	var col: Color = cols[k % cols.size()]
	var face := Vector3(-side, 0, 0)
	var front := side * x0
	var nm: String = NAMES[k % NAMES.size()]
	match kind:
		0:  # strip mall: long, low, a row of shop signs
			var d := 24.0
			_solid_box("StripMall%d" % k, Vector3(d, 7, w), Transform3D(Basis.IDENTITY, Vector3(front + side * d * 0.5, GY + 3.5, zc)), _mat(col, 0.8), g)
			_own(_mi("Awning", _box(Vector3(3, 0.4, w)), _mat(Color(0.2, 0.3, 0.55)), Transform3D(Basis.IDENTITY, Vector3(front - side * 1.5, GY + 5.0, zc))), g)
			for i in int(w / 10.0):
				_label(NAMES[(k + i * 7) % NAMES.size()], Vector3(front - side * 0.1, GY + 6.0, zc - w * 0.5 + 5.0 + i * 10.0), face, 50, Color.from_hsv(fposmod(k * 0.17 + i * 0.3, 1.0), 0.6, 1.0), g)
			_taken.append(Rect2(minf(front, front + side * d), zc - w * 0.5, d, w))
		1:  # motel: two storeys of doors, a VACANCY sign
			var d := 14.0
			_solid_box("Motel%d" % k, Vector3(d, 8, w), Transform3D(Basis.IDENTITY, Vector3(front + side * d * 0.5, GY + 4.0, zc)), _mat(col, 0.8), g)
			for fl in 2:
				for i in int(w / 4.0):
					_own(_mi("Door", _box(Vector3(0.1, 2.2, 1.2)), _mat(Color.from_hsv(0.08 + (i % 3) * 0.3, 0.6, 0.6)), Transform3D(Basis.IDENTITY, Vector3(front - side * 0.05, GY + 1.2 + fl * 3.8, zc - w * 0.5 + 2.0 + i * 4.0))), g)
			_own(_mi("Walkway", _box(Vector3(2.0, 0.3, w)), _mat(Color(0.6, 0.6, 0.6)), Transform3D(Basis.IDENTITY, Vector3(front - side * 1.0, GY + 3.8, zc))), g)
			_label(nm, Vector3(front - side * 0.1, GY + 9.0, zc), face, 80, Color(1.0, 0.3, 0.3), g)
			_neon("VACANCY", Vector3(front - side * 0.2, GY + 6.4, zc + w * 0.3), face, Color(1.0, 0.25, 0.5), k, g)
			_taken.append(Rect2(minf(front, front + side * d), zc - w * 0.5, d, w))
		2:  # diner: chrome, rounded, neon
			var d := 12.0
			var chrome := _mat(Color(0.82, 0.84, 0.86), 0.2, 0.9)
			_solid_box("Diner%d" % k, Vector3(d, 4.5, minf(w, 26.0)), Transform3D(Basis.IDENTITY, Vector3(front + side * d * 0.5, GY + 2.25, zc)), chrome, g)
			_own(_mi("Stripe", _box(Vector3(d + 0.1, 0.6, minf(w, 26.0) + 0.1)), _mat(Color(0.85, 0.15, 0.15), 0.4), Transform3D(Basis.IDENTITY, Vector3(front + side * d * 0.5, GY + 1.6, zc))), g)
			_own(_mi("Windows", _box(Vector3(d + 0.12, 1.4, minf(w, 26.0) - 2.0)), _mat(Color(0.95, 0.85, 0.55), 0.2, 0.0, 0.8), Transform3D(Basis.IDENTITY, Vector3(front + side * d * 0.5, GY + 3.0, zc))), g)
			_neon("DINER  OPEN 24 HRS", Vector3(front - side * 0.2, GY + 5.6, zc), face, Color(0.3, 0.9, 1.0), k, g)
			_taken.append(Rect2(minf(front, front + side * d), zc - w * 0.5, d, w))
		3:  # gas station: canopy over the pumps, a kiosk behind
			var canopy := _mat(Color(0.95, 0.95, 0.95), 0.5)
			var cx := front + side * 9.0
			_own(_mi("Canopy", _box(Vector3(14, 1.0, minf(w, 30.0))), canopy, Transform3D(Basis.IDENTITY, Vector3(cx, GY + 6.0, zc))), g)
			_own(_mi("CanopyBand", _box(Vector3(14.1, 0.5, minf(w, 30.0) + 0.1)), _mat(Color(0.1, 0.5, 0.25), 0.4, 0.0, 0.5), Transform3D(Basis.IDENTITY, Vector3(cx, GY + 6.0, zc))), g)
			for i in 3:
				var pz := zc - 8.0 + i * 8.0
				_own(_mi("Pump", _box(Vector3(1.0, 1.8, 0.8)), _mat(Color(0.85, 0.2, 0.15)), Transform3D(Basis.IDENTITY, Vector3(cx, GY + 0.9, pz))), g)
				_own(_mi("Post", _cyl(0.3, 6.0, -1.0, 8), canopy, Transform3D(Basis.IDENTITY, Vector3(cx + 5.0, GY + 3.0, pz))), g)
			_solid_box("Kiosk%d" % k, Vector3(10, 4.5, 14), Transform3D(Basis.IDENTITY, Vector3(front + side * 25.0, GY + 2.25, zc)), _mat(col, 0.8), g)
			_label("GAS  $3.%d9" % (k % 10), Vector3(cx, GY + 7.5, zc), Vector3(0, 0, -1), 60, Color(1.0, 0.95, 0.4), g)
			_taken.append(Rect2(minf(front, front + side * 32.0), zc - w * 0.5, 32.0, w))
		_:  # theater / bowling: tall box, a marquee
			var d := 30.0
			_solid_box("Theater%d" % k, Vector3(d, 12, w), Transform3D(Basis.IDENTITY, Vector3(front + side * d * 0.5, GY + 6.0, zc)), _mat(col.darkened(0.2), 0.8), g)
			_own(_mi("Marquee", _box(Vector3(2.0, 2.4, minf(w - 4.0, 20.0))), _mat(Color(0.95, 0.9, 0.7), 0.4, 0.0, 1.2), Transform3D(Basis.IDENTITY, Vector3(front - side * 1.0, GY + 6.0, zc))), g)
			_label(nm, Vector3(front - side * 2.05, GY + 6.0, zc), face, 70, Color(0.15, 0.1, 0.1), g)
			_label("NOW SHOWING: TOY CAR MANIA", Vector3(front - side * 2.05, GY + 5.0, zc), face, 34, Color(0.6, 0.1, 0.1), g)
			_taken.append(Rect2(minf(front, front + side * d), zc - w * 0.5, d, w))
	# Frontage parking: a few cars nose-in by the store, on a lot.
	_lot_rects.append(Rect2(minf(front, front - side * 14.0), zc - w * 0.5, 14.0, w))
	var paint := _mat(Color(0.92, 0.92, 0.88), 0.8)
	for i in int(w / 4.0):
		var pz := zc - w * 0.5 + 2.0 + i * 4.0
		var px := front - side * 9.0
		_own(_mi("Bay", _box(Vector3(6.0, 0.04, 0.15)), paint, Transform3D(Basis.IDENTITY, Vector3(px, GY + 0.03, pz - 2.0))), g)
		if rng.randf() < 0.55:
			_parked(Vector3(px, GY, pz), PI * 0.5, k * 7 + i, g)


func _neon(text: String, pos: Vector3, facing: Vector3, col: Color, k: int, g: Node) -> void:
	var holder := Node3D.new()
	holder.name = "Neon%d" % k
	holder.set_script(load("res://scripts/lap_glow.gd"))
	holder.set("flicker", 0.15)
	holder.set("seed_val", 500 + k)
	holder.position = pos
	_own(holder, g)
	var l := _label(text, Vector3.ZERO, facing, 70, col, holder)
	l.position = Vector3.ZERO


func _pylon(text: String, base: Vector3, h: float, k: int, g: Node) -> void:
	var pole := _mat(Color(0.5, 0.5, 0.52), 0.5, 0.6)
	var board_col := Color.from_hsv(fposmod(k * 0.23, 1.0), 0.7, 0.85)
	# Never with its legs (or board) in a road.
	if not _box_clear(Transform3D(Basis.IDENTITY, base + Vector3(0, (h + 3.0) * 0.5, 0)), Vector3(8.0, h + 3.0, 1.0), 1.5):
		return
	for s: float in [-1.0, 1.0]:
		_solid_cyl("PylonPost", 0.35, h, base + Vector3(s * 2.2, h * 0.5, 0), pole, g)
	_own(_mi("Board", _box(Vector3(7.5, 3.2, 0.6)), _mat(board_col, 0.5, 0.0, 0.25), Transform3D(Basis.IDENTITY, base + Vector3(0, h + 1.2, 0))), g)
	for f: float in [-1.0, 1.0]:
		_label(text, base + Vector3(0, h + 1.2, f * 0.32), Vector3(0, 0, f), 64 if text.length() < 12 else 44, Color(1, 1, 1), g)
	_taken.append(Rect2(base.x - 3.0, base.z - 1.0, 6.0, 2.0))


func _parked(pos: Vector3, yaw: float, i: int, _g: Node) -> void:
	var c: Color = FUN[i % FUN.size()].darkened(rng.randf_range(0.0, 0.25))
	if i % 5 == 0:
		c = [Color(0.95, 0.95, 0.95), Color(0.15, 0.15, 0.17), Color(0.7, 0.72, 0.75)][i % 3]
	_toy_car(pos, Basis(Vector3.UP, yaw), c)


# ---- Sector 1: the recreation businesses by the start
func _recreation() -> void:
	var g := _group("Recreation")
	# Go-karts (west): a tyre-walled oval with karts going round.
	var kc := Vector3(-100, GY, -280)
	var tyres: Array = []
	for i in 64:
		var a := TAU * i / 64.0
		for r: float in [14.0, 26.0]:
			tyres.append(Transform3D(Basis.IDENTITY, kc + Vector3(cos(a) * r * 1.5, 0.4, sin(a) * r)))
	_scatter("Tyres", _cyl(0.7, 0.8, -1.0, 10), _mat(Color(0.08, 0.08, 0.08), 0.9), tyres, [], g)
	_own(_mi("KartTrack", _cyl(39.0, 0.05, -1.0, 40), _mat(Color(0.22, 0.22, 0.24), 0.9), Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 26.0 / 39.0)), kc + Vector3(0, 0.03, 0))), g)
	var karts := Node3D.new()
	karts.name = "Karts"
	karts.set_script(load("res://scripts/spinner.gd"))
	karts.set("axis", Vector3.UP)
	karts.set("speed", 0.12)
	karts.position = kc
	karts.scale = Vector3(1.5, 1.0, 1.0)
	for i in 4:
		var a := TAU * i / 4.0 + 0.3
		var p := Vector3(cos(a) * 20.0, 0.5, sin(a) * 20.0)
		karts.add_child(_mi("Kart", _box(Vector3(1.2, 0.6, 2.0)), _mat(FUN[i]), Transform3D(Basis(Vector3.UP, -a), p)))
	_own(karts, g)
	_pylon("GO-KARTS", Vector3(-38, GY, -290), 12.0, 3, g)
	_taken.append(Rect2(kc.x - 42.0, kc.z - 28.0, 84.0, 56.0))
	# Batting cages (east): netted bays, a pitching machine in each.
	var net := _mat(Color(0.2, 0.25, 0.2, 0.35), 0.9)
	for i in 4:
		var c := Vector3(92 + i * 9.0, GY, -290)
		_own(_mi("Cage", _box(Vector3(8, 6, 26)), net, Transform3D(Basis.IDENTITY, c + Vector3(0, 3, 0))), g)
		_own(_mi("Pitcher", _box(Vector3(1.4, 1.6, 1.4)), _mat(Color(0.9, 0.85, 0.2)), Transform3D(Basis.IDENTITY, c + Vector3(0, 0.8, -10))), g)
		_own(_mi("Plate", _box(Vector3(1.0, 0.05, 1.0)), _mat(Color(0.95, 0.95, 0.95)), Transform3D(Basis.IDENTITY, c + Vector3(0, 0.05, 10))), g)
	_pylon("BATTING CAGES", Vector3(36, GY, -300), 11.0, 7, g)
	_taken.append(Rect2(86, -305, 40, 30))
	# Mini golf (east, by the jughandle): greens, a windmill, a giant ape.
	var green := _mat(Color(0.2, 0.62, 0.25), 0.7)
	for i in 6:
		var c := Vector3(80 + (i % 3) * 18.0, GY, -420 - (i / 3) * 22.0)
		_own(_mi("Green", _box(Vector3(14, 0.3, 6)), green, Transform3D(Basis(Vector3.UP, i * 0.4), c + Vector3(0, 0.15, 0))), g)
	var mill := Vector3(98, GY, -445)
	_solid_box("Windmill", Vector3(5, 10, 5), Transform3D(Basis.IDENTITY, mill + Vector3(0, 5, 0)), _mat(Color(0.85, 0.3, 0.25)), g)
	var blades := Node3D.new()
	blades.name = "WindmillBlades"
	blades.set_script(load("res://scripts/spinner.gd"))
	blades.set("axis", Vector3.FORWARD)
	blades.set("speed", 0.25)
	blades.position = mill + Vector3(0, 8.5, -2.8)
	for i in 4:
		blades.add_child(_mi("Blade", _box(Vector3(1.0, 9.0, 0.2)), _mat(Color(0.95, 0.95, 0.9)), Transform3D(Basis(Vector3.FORWARD, i * PI * 0.5), Vector3(0, 0, 0)).translated_local(Vector3(0, 4.5, 0))))
	_own(blades, g)
	_pylon("MINI GOLF", Vector3(46, GY, -405), 10.0, 11, g)
	_taken.append(Rect2(70, -475, 60, 70))
	# (The roadside giant by the start is the teddy bear now: see _teddy_bear.)


# ---- Sector 3: the shopping center and the supermarket
func _shopping_center() -> void:
	var g := _group("ShoppingCenter")
	var c: Vector3 = MARKET[0]
	var s: Vector3 = MARKET[1]
	_solid_box("Supermarket", s, Transform3D(Basis.IDENTITY, c), _mat(Color(0.88, 0.84, 0.74), 0.8), g)
	var front := c.x + s.x * 0.5
	_own(_mi("Barn", _box(Vector3(2.0, 6.0, 40.0)), _mat(Color(0.75, 0.15, 0.12), 0.7), Transform3D(Basis.IDENTITY, Vector3(front + 1.0, 9.0, c.z))), g)
	_label("TURNPIKE MARKET", Vector3(front + 2.1, 9.4, c.z), Vector3(1, 0, 0), 260, Color(1.0, 0.95, 0.85), g)
	_label("FRESH  -  FAMILY  -  FUN", Vector3(front + 2.1, 7.0, c.z), Vector3(1, 0, 0), 90, Color(1.0, 0.85, 0.3), g)
	_own(_mi("Canopy", _box(Vector3(8.0, 0.6, 30.0)), _mat(Color(0.2, 0.45, 0.2)), Transform3D(Basis.IDENTITY, Vector3(front + 4.0, 4.5, c.z))), g)
	_own(_mi("Doors", _box(Vector3(0.1, 3.5, 12.0)), _mat(Color(0.5, 0.7, 0.8), 0.1, 0.3), Transform3D(Basis.IDENTITY, Vector3(front + 0.05, GY + 1.75, c.z))), g)
	_taken.append(Rect2(c.x - s.x * 0.5, c.z - s.z * 0.5, s.x + 8.0, s.z))
	# The costumed characters out front on their stage, dancing on a loop -
	# well outside the barriers.
	_own(_mi("Stage", _box(Vector3(8.0, 1.0, 34.0)), _mat(Color(0.95, 0.85, 0.3), 0.6), Transform3D(Basis.IDENTITY, Vector3(front + 10.0, GY + 0.5, c.z))), g)
	var kinds := ["cow", "carton", "banana", "cow", "chicken"]
	for i in kinds.size():
		_character(kinds[i], Vector3(front + 10.0, GY + 1.0, c.z - 14.0 + i * 7.0), i, g)
	_sfx_loop("MarketTune", "res://assets/sfx/stage_tune_loop.wav", Vector3(front + 10.0, 3.0, c.z), -10.0, 18.0, g)
	# The lot: bays, parked cars, islands, light poles, cart corrals.
	var paint := _mat(Color(0.92, 0.92, 0.88), 0.8)
	var island := _mat(Color(0.3, 0.5, 0.22), 0.9)
	var curb := _mat(Color(0.75, 0.75, 0.72), 0.8)
	var pole := _mat(Color(0.55, 0.56, 0.58), 0.4, 0.7)
	var lamp := _mat(Color(1.0, 0.95, 0.8), 0.3, 0.0, 1.5)
	var n := 0
	for row in 5:
		var rz := -64.0 + row * 28.0
		var x := -126.0
		while x < -46.0:
			for f: float in [-1.0, 1.0]:
				var p := Vector3(x, GY, rz + f * 3.2)
				if _road_clear(p.x, p.z) > 4.0:
					_own(_mi("Bay", _box(Vector3(0.15, 0.04, 6.0)), paint, Transform3D(Basis.IDENTITY, p + Vector3(-1.6, 0.03, 0))), g)
					if rng.randf() < 0.6:
						_parked(p, 0.0 if f > 0.0 else PI, n, g)
					n += 1
			x += 3.4
		# Islands at the row ends with a light pole; a cart corral midway.
		for ix: float in [-130.0, -88.0, -48.0]:
			var p := Vector3(ix, GY, rz)
			if _road_clear(p.x, p.z) > 5.0:
				_solid_box("IslandCurb", Vector3(3.4, 0.4, 7.4), Transform3D(Basis.IDENTITY, p + Vector3(0, 0.2, 0)), curb, g)
				_own(_mi("Island", _box(Vector3(3.0, 0.45, 7.0)), island, Transform3D(Basis.IDENTITY, p + Vector3(0, 0.23, 0))), g)
				_own(_mi("LotPole", _cyl(0.18, 10.0, 0.14, 8), pole, Transform3D(Basis.IDENTITY, p + Vector3(0, 5.0, 0))), g)
				_own(_mi("LotLamp", _box(Vector3(2.0, 0.3, 1.0)), lamp, Transform3D(Basis.IDENTITY, p + Vector3(0, 10.0, 0))), g)
		var cp := Vector3(-80, GY, rz)
		if _road_clear(cp.x, cp.z) > 5.0:
			_own(_mi("Corral", _box(Vector3(2.4, 1.1, 6.0)), _mat(Color(0.2, 0.35, 0.6), 0.5, 0.4), Transform3D(Basis.IDENTITY, cp + Vector3(0, 0.55, 0))), g)
			for k in 4:
				_own(_mi("Cart", _box(Vector3(1.0, 1.0, 1.4)), _mat(Color(0.75, 0.75, 0.78), 0.3, 0.8), Transform3D(Basis.IDENTITY, cp + Vector3(0, 0.6, -2.0 + k * 1.3))), g)
	# A few strays out in the lot (outside the barriers).
	for i in 10:
		var p := Vector3(rng.randf_range(-170, -40), GY, rng.randf_range(-100, 120))
		if _road_clear(p.x, p.z) > 4.0 and _free(p.x, p.z, 1.0):
			_own(_mi("StrayCart", _box(Vector3(1.0, 1.0, 1.4)), _mat(Color(0.75, 0.75, 0.78), 0.3, 0.8), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p + Vector3(0, 0.6, 0))), g)
	_sfx_loop("LotCrowd", "res://assets/sfx/crowd_murmur_loop.wav", Vector3(-165, 3, 0), -16.0, 25.0, g)


func _character(kind: String, pos: Vector3, i: int, g: Node) -> void:
	var fig := Node3D.new()
	fig.name = "Character%d" % i
	fig.set_script(load("res://scripts/animatronic.gd"))
	fig.set("tempo", 1.6 + i * 0.15)
	fig.set("offset", i * 0.7)
	fig.position = pos
	fig.rotation.y = PI * 0.5      # facing the lot (+x)
	var body_c: Color = {"cow": Color(0.95, 0.95, 0.95), "carton": Color(0.95, 0.95, 1.0), "banana": Color(1.0, 0.88, 0.2), "chicken": Color(1.0, 0.95, 0.85)}[kind]
	var body_mesh: Mesh = _box(Vector3(2.2, 3.6, 2.2))
	if kind != "carton":
		body_mesh = _cyl(1.1, 3.4, 1.2, 10)
	fig.add_child(_mi("Body", body_mesh, _mat(body_c, 0.7), Transform3D(Basis.IDENTITY, Vector3(0, 1.8, 0))))
	if kind == "cow":
		for k in 3:
			fig.add_child(_mi("Spot", _sphere(0.45, 6), _mat(Color(0.08, 0.08, 0.08)), Transform3D(Basis.IDENTITY, Vector3(-0.5 + k * 0.5, 1.3 + (k % 2) * 1.0, -1.0))))
	if kind == "carton":
		fig.add_child(_mi("Label", _box(Vector3(2.25, 1.0, 2.25)), _mat(Color(0.2, 0.45, 0.9)), Transform3D(Basis.IDENTITY, Vector3(0, 1.8, 0))))
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 4.1, 0)
	head.add_child(_mi("Face", _sphere(1.0, 10), _mat(body_c, 0.7)))
	head.add_child(_mi("EyeL", _sphere(0.18, 6), _mat(Color(0.05, 0.05, 0.05)), Transform3D(Basis.IDENTITY, Vector3(-0.35, 0.2, -0.9))))
	head.add_child(_mi("EyeR", _sphere(0.18, 6), _mat(Color(0.05, 0.05, 0.05)), Transform3D(Basis.IDENTITY, Vector3(0.35, 0.2, -0.9))))
	if kind == "cow":
		for s: float in [-1.0, 1.0]:
			head.add_child(_mi("Horn", _cyl(0.1, 0.6, 0.15, 6), _mat(Color(0.9, 0.85, 0.6)), Transform3D(Basis(Vector3.FORWARD, s * 0.5), Vector3(s * 0.6, 0.9, 0))))
	if kind == "chicken":
		head.add_child(_mi("Comb", _box(Vector3(0.2, 0.6, 0.8)), _mat(Color(0.9, 0.1, 0.1)), Transform3D(Basis.IDENTITY, Vector3(0, 1.0, 0))))
		head.add_child(_mi("Beak", _box(Vector3(0.4, 0.3, 0.6)), _mat(Color(1.0, 0.6, 0.1)), Transform3D(Basis.IDENTITY, Vector3(0, 0, -1.1))))
	fig.add_child(head)
	for s: float in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.name = "ArmL" if s < 0.0 else "ArmR"
		arm.position = Vector3(s * 1.3, 3.0, 0)
		arm.add_child(_mi("Arm", _box(Vector3(0.4, 1.8, 0.4)), _mat(body_c.darkened(0.1), 0.7), Transform3D(Basis.IDENTITY, Vector3(0, -0.8, 0))))
		fig.add_child(arm)
	_own(fig, g)


# ---- Sector 4: the northern straight's big-box stores
func _big_boxes() -> void:
	var g := _group("BigBoxes")
	var specs := [
		[Vector3(-118, 8, 250), Vector3(70, 16, 90), "MEGA HOME & GARDEN", Color(0.95, 0.5, 0.1)],
		[Vector3(150, 8, 250), Vector3(80, 16, 110), "ELECTRO CITY", Color(0.15, 0.35, 0.8)],
		[Vector3(150, 7, 420), Vector3(70, 14, 80), "WAREHOUSE CLUB", Color(0.8, 0.15, 0.15)],
		[Vector3(-150, 7, 470), Vector3(80, 14, 70), "SPORTS DEPOT", Color(0.1, 0.55, 0.3)],
		[Vector3(130, 6, 560), Vector3(70, 12, 60), "FURNITURE BARN", Color(0.55, 0.35, 0.2)],
	]
	for i in specs.size():
		var sp: Array = specs[i]
		var c: Vector3 = sp[0]
		var s: Vector3 = sp[1]
		_solid_box("BigBox%d" % i, s, Transform3D(Basis.IDENTITY, Vector3(c.x, GY + s.y * 0.5, c.z)), _mat(Color(0.82, 0.8, 0.76), 0.8), g)
		var face := Vector3(-signf(c.x), 0, 0)
		var fx := c.x - signf(c.x) * (s.x * 0.5 + 0.1)
		_own(_mi("Band", _box(Vector3(0.3, 3.0, s.z)), _mat(sp[3], 0.5), Transform3D(Basis.IDENTITY, Vector3(fx, GY + s.y - 2.0, c.z))), g)
		_label(sp[2], Vector3(fx - signf(c.x) * 0.3, GY + s.y - 2.0, c.z), face, 220, Color(1, 1, 1), g)
		_taken.append(Rect2(c.x - s.x * 0.5, c.z - s.z * 0.5, s.x, s.z))
		_pylon(String(sp[2]).get_slice(" ", 0), Vector3(signf(c.x) * 34.0 if c.z < 330.0 else c.x - signf(c.x) * (s.x * 0.5 + 12.0), GY, c.z - s.z * 0.3), 16.0, i + 3, g)


# ---- Sector 5: the interchange
func _interchange() -> void:
	var g := _group("Interchange")
	var green := _mat(Color(0.05, 0.4, 0.2), 0.6)
	var steel := _mat(Color(0.6, 0.61, 0.63), 0.4, 0.7)
	# Overhead gantries over the northbound lanes: warning, then the exit.
	for spec in [[220.0, "LOOP RAMP  1/4 MILE", "SOUTH 67  BERLIN"], [300.0, "EXIT  >  LOOP  25 MPH", "BRAKE NOW"]]:
		var z: float = spec[0]
		for x: float in [NB - HW * 0.5 - 2.0, NB + HW * 0.5 + 1.5]:
			_solid_box("GantryLeg", Vector3(0.8, 10.0, 0.8), Transform3D(Basis.IDENTITY, Vector3(x, GY + 5.0, z)), steel, g)
		_own(_mi("GantryBeam", _box(Vector3(HW + 5.0, 0.8, 0.8)), steel, Transform3D(Basis.IDENTITY, Vector3(NB, GY + 9.6, z))), g)
		for k in 2:
			var bx := NB - 4.5 + k * 9.0
			_own(_mi("GantrySign", _box(Vector3(8.0, 3.4, 0.3)), green, Transform3D(Basis.IDENTITY, Vector3(bx, GY + 8.0, z - 0.5))), g)
			_label(spec[1 + k], Vector3(bx, GY + 8.0, z - 0.7), Vector3(0, 0, -1), 28, Color(1, 1, 1), g)
	# Chevrons round the outside of the loop.
	var yellow := _mat(Color(1.0, 0.85, 0.1), 0.5, 0.0, 0.4)
	for i in 10:
		var a := deg_to_rad(20.0 + i * 25.0)
		var p := Vector3(LOOP_C.x + (LOOP_R + 11.0) * cos(a), 0.0, LOOP_C.y + (LOOP_R + 11.0) * sin(a))
		p.y = _ground_at(p.x, p.z)
		var holder := Node3D.new()
		holder.name = "Chevron%d" % i
		holder.transform = Transform3D(Basis.looking_at(Vector3(cos(a), 0, sin(a)), Vector3.UP), p)
		holder.add_child(_mi("Post", _cyl(0.12, 3.0, -1.0, 6), steel, Transform3D(Basis.IDENTITY, Vector3(0, 1.5, 0))))
		holder.add_child(_mi("Board", _box(Vector3(1.6, 1.6, 0.1)), yellow, Transform3D(Basis.IDENTITY, Vector3(0, 3.4, 0))))
		_own(holder, g)
		var l := _label(">", p + Vector3(0, 3.4, 0) - Vector3(cos(a), 0, sin(a)) * 0.08, -Vector3(cos(a), 0, sin(a)), 120, Color(0.05, 0.05, 0.05), g)
		l.outline_size = 0
	# The bridge: a pier in the median, abutments, a sign on its face.
	var concrete := _mat(Color(0.7, 0.69, 0.66), 0.85)
	_solid_box("Pier", Vector3(3.0, BRIDGE_Y - 1.0, 10.0), Transform3D(Basis.IDENTITY, Vector3(0, GY + (BRIDGE_Y - 1.0 - GY) * 0.5, BRIDGE_Z)), concrete, g)
	for x: float in [-30.0, 33.0]:
		_solid_box("Abutment", Vector3(3.0, BRIDGE_Y - 1.0, 16.0), Transform3D(Basis.IDENTITY, Vector3(x, GY + (BRIDGE_Y - 1.0 - GY) * 0.5, BRIDGE_Z)), concrete, g)
	_label("BERLIN TPKE  67", Vector3(NB, BRIDGE_Y - 1.6, BRIDGE_Z - 7.6), Vector3(0, 0, -1), 90, Color(1, 1, 1), g)
	# A last sign before the merge.
	# (beside the slip road, its face toward the cars coming down it)
	_own(_mi("MergeSign", _box(Vector3(5.0, 2.4, 0.2)), green, Transform3D(Basis.IDENTITY, Vector3(66, GY + 4.0, 236))), g)
	_label("SOUTH 67  MERGE LEFT", Vector3(66, GY + 4.0, 236.15), Vector3(0, 0, 1), 40, Color(1, 1, 1), g)
	_solid_cyl("MergePost", 0.15, 3.0, Vector3(66, GY + 1.5, 235.7), steel, g)


# ---- light, predictable traffic: shoppers in the right lane
func _traffic() -> void:
	var g := _group("Traffic")
	var fleet := [["car", 19.0, 0.55, 0.14], ["truck", 15.0, 0.5, 0.3], ["car", 20.0, -0.5, 0.47],
		["bus", 16.0, 0.5, 0.62], ["car", 18.0, 0.6, 0.78]]
	var i := 0
	for v in fleet:
		_vehicle(v[0], float(v[1]), float(v[2]), float(v[3]) * road_len, g, i)
		i += 1


func _vehicle(kind: String, speed: float, lane: float, at: float, parent: Node, i: int) -> Node:
	var size: Vector3 = {"truck": Vector3(3.0, 4.0, 12.0), "bus": Vector3(3.0, 3.6, 13.0), "car": Vector3(2.3, 1.7, 4.8)}[kind]
	var v := AnimatableBody3D.new()
	v.name = "%s%d" % [kind.capitalize(), i]
	v.set_script(load("res://scripts/traffic.gd"))
	v.set("size", size)
	v.set("speed", speed)
	v.set("lane", lane)
	v.set("start_at", at)
	var body_col: Color = FUN[(i * 2 + 1) % FUN.size()].darkened(0.15)
	match kind:
		"truck":
			v.add_child(_mi("Cab", _box(Vector3(size.x, 3.0, 3.0)), _mat(body_col, 0.4, 0.3), Transform3D(Basis.IDENTITY, Vector3(0, 1.8, -size.z * 0.5 + 1.5))))
			v.add_child(_mi("Box", _box(Vector3(size.x, size.y, size.z - 3.4)), _mat(Color(0.92, 0.92, 0.9), 0.6), Transform3D(Basis.IDENTITY, Vector3(0, size.y * 0.5 + 0.2, 1.7))))
			var tag := Label3D.new()
			tag.text = "FURNITURE BARN"
			tag.font_size = 60
			tag.pixel_size = 0.02
			tag.modulate = Color(0.55, 0.3, 0.15)
			tag.transform = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(size.x * 0.5 + 0.05, size.y * 0.6, 1.7))
			v.add_child(tag)
		"bus":
			v.add_child(_mi("Body", _box(size), _mat(Color(0.2, 0.45, 0.85), 0.5), Transform3D(Basis.IDENTITY, Vector3(0, size.y * 0.5 + 0.2, 0))))
			v.add_child(_mi("Windows", _box(Vector3(size.x + 0.05, 1.0, size.z - 2.0)), _mat(Color(0.2, 0.25, 0.3), 0.1, 0.4), Transform3D(Basis.IDENTITY, Vector3(0, size.y - 0.6, 0))))
		_:
			v.add_child(_mi("Body", _box(Vector3(size.x, 1.0, size.z)), _mat(body_col, 0.35, 0.4), Transform3D(Basis.IDENTITY, Vector3(0, 0.7, 0))))
			v.add_child(_mi("Cabin", _box(Vector3(size.x - 0.2, 0.8, size.z * 0.5)), _mat(Color(0.2, 0.25, 0.3), 0.1, 0.4), Transform3D(Basis.IDENTITY, Vector3(0, 1.5, 0.2))))
	for s: float in [-1.0, 1.0]:
		v.add_child(_mi("Tail", _box(Vector3(0.5, 0.3, 0.1)), _mat(Color(1.0, 0.1, 0.05), 0.3, 0.0, 3.0), Transform3D(Basis.IDENTITY, Vector3(s * (size.x * 0.5 - 0.4), 0.9, size.z * 0.5 + 0.05))))
	_own(v, parent)
	v.set("path", v.get_path_to(main_path))
	v.set("route", v.get_path_to(main_path))
	return v


# ================================================================ the concept look
# Rauel's level concept (Oct 7, design/concepts/berlin_turnpike.jpg): golden
# hour, green verges and planted lots, a neon diner with a giant burger and
# milkshake on its roof, a giant teddy bear in a top hat on a stone plinth,
# a Ferris wheel behind the go-karts, a car dealership with a car on its
# roof and feather flags, stone retaining walls, rows of parked toy cars,
# street lights, and the city skyline (with a TV tower) to the north.

## Spots the heroes take; strip buildings that would overlap are skipped.
const DINER_RECT := Rect2(42, -268, 34, 46)          # east side, just past the start
const DEALER_RECT := Rect2(44, 30, 50, 78)           # east side, mid-strip
const BEAR_AT := Vector3(-54, GY, -366)              # by the grid (where the tyre man was)
const WHEEL_AT := Vector3(-168, GY, -246)            # behind the go-karts
var _reserved: Array = [DINER_RECT, DEALER_RECT]

## Parked toy cars: collected, then drawn as a few MultiMeshes.
var _car_xf: Array = []
var _car_col: Array = []


func _in_lot(x: float, z: float) -> bool:
	for r: Rect2 in _lot_rects:
		if r.grow(1.5).has_point(Vector2(x, z)):
			return true
	return false


func _reserved_hit(r: Rect2) -> bool:
	for q: Rect2 in _reserved:
		if q.intersects(r):
			return true
	return false


func _concept() -> void:
	var g := _group("Concept")
	_diner_hero(g)
	_teddy_bear(g)
	_ferris_wheel(g)
	_dealership(g)
	_street_lights(g)
	_skyline(g)
	_lots(g)
	_terraces(g)
	_toy_cars(g)


func _stone_look() -> Material:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/rock.gdshader")
	m.set_shader_parameter("deep", Color(0.42, 0.39, 0.35))
	m.set_shader_parameter("burnt", Color(0.55, 0.51, 0.46))
	m.set_shader_parameter("bright", Color(0.66, 0.62, 0.56))
	m.set_shader_parameter("gold", Color(0.72, 0.67, 0.58))
	m.set_shader_parameter("layer_size", 0.9)
	return m


## A low stone wall with a lawn on top: the concept's terraced planters.
func _planter(node_name: String, rect: Rect2, h: float, g: Node) -> void:
	var c := Vector3(rect.get_center().x, GY + h * 0.5, rect.get_center().y)
	_solid_box(node_name, Vector3(rect.size.x, h, rect.size.y), Transform3D(Basis.IDENTITY, c), _stone_look(), g)
	_own(_mi(node_name + "Lawn", _box(Vector3(rect.size.x - 0.6, 0.12, rect.size.y - 0.6)), _mat(Color(0.33, 0.55, 0.2), 0.95), Transform3D(Basis.IDENTITY, c + Vector3(0, h * 0.5 + 0.05, 0))), g)


# ---- the neon diner, burger and milkshake on the roof
func _diner_hero(g0: Node) -> void:
	var g := _group("NeonDiner", g0)
	var r := DINER_RECT
	var cx := r.get_center().x + 4.0
	var cz := r.get_center().y
	var dl := 26.0
	var dep := 13.0
	var h := 6.0
	var body := _mat(Color(0.95, 0.93, 0.88), 0.35, 0.2)
	var red := _mat(Color(0.82, 0.12, 0.16), 0.4)
	var pink := _mat(Color(1.0, 0.25, 0.75), 0.3, 0.0, 3.0)
	var blue := _mat(Color(0.25, 0.75, 1.0), 0.3, 0.0, 3.0)
	var warm := _mat(Color(1.0, 0.78, 0.45), 0.3, 0.0, 1.6)
	# Rounded ends: a box and two half-round ends (whole cylinders, half inside).
	_solid_box("Diner", Vector3(dep, h, dl - dep), Transform3D(Basis.IDENTITY, Vector3(cx, GY + h * 0.5, cz)), body, g)
	for s: float in [-1.0, 1.0]:
		_solid_cyl("DinerEnd", dep * 0.5, h, Vector3(cx, GY + h * 0.5, cz + s * (dl - dep) * 0.5), body, g)
	# Red skirt, warm windows, neon bands round the roof.
	for part in [[red, 1.2, 0.6, 0.05], [warm, 2.0, 3.0, 0.08], [pink, 0.35, h - 0.6, 0.12], [blue, 0.3, h - 0.15, 0.1]]:
		var m: Material = part[0]
		var hh: float = part[1]
		var y: float = part[2]
		var grow: float = part[3]
		_own(_mi("Band", _box(Vector3(dep + grow * 2.0, hh, dl - dep)), m, Transform3D(Basis.IDENTITY, Vector3(cx, GY + y, cz))), g)
		for s: float in [-1.0, 1.0]:
			_own(_mi("BandEnd", _cyl(dep * 0.5 + grow, hh, -1.0, 24), m, Transform3D(Basis.IDENTITY, Vector3(cx, GY + y, cz + s * (dl - dep) * 0.5))), g)
	_own(_mi("Roof", _box(Vector3(dep + 0.6, 0.4, dl - dep)), red, Transform3D(Basis.IDENTITY, Vector3(cx, GY + h + 0.2, cz))), g)
	for s: float in [-1.0, 1.0]:
		_own(_mi("RoofEnd", _cyl(dep * 0.5 + 0.3, 0.4, -1.0, 24), red, Transform3D(Basis.IDENTITY, Vector3(cx, GY + h + 0.2, cz + s * (dl - dep) * 0.5))), g)
	var light := _light("DinerGlow", Vector3(cx - dep * 0.6, GY + 3.0, cz), Color(1.0, 0.45, 0.8), 2.5, 22.0, g)
	light.shadow_enabled = false
	_neon("DINER", Vector3(cx - dep * 0.5 - 0.3, GY + 4.6, cz), Vector3(-1, 0, 0), Color(1.0, 0.3, 0.8), 900, g)
	# The burger: bun, patty, cheese, lettuce, tomato, a domed top with seeds.
	var top := GY + h + 0.4
	var bx := cx + 0.5
	var bz := cz - 3.0
	var bun := _mat(Color(0.86, 0.52, 0.2), 0.55)
	var stack := [[_cyl(5.4, 1.6, 5.7, 32), bun, 0.8], [_cyl(5.9, 0.5, 6.1, 32), _mat(Color(0.3, 0.65, 0.15), 0.7), 1.85],
		[_cyl(6.0, 1.4, 6.0, 32), _mat(Color(0.32, 0.17, 0.09), 0.8), 2.75], [_cyl(5.5, 0.45, 5.5, 32), _mat(Color(0.85, 0.15, 0.1), 0.5), 3.65]]
	for st in stack:
		_own(_mi("Burger", st[0], st[1], Transform3D(Basis.IDENTITY, Vector3(bx, top + float(st[2]), bz))), g)
	_own(_mi("Cheese", _box(Vector3(10.0, 0.3, 10.0)), _mat(Color(1.0, 0.78, 0.15), 0.45), Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(bx, top + 3.45, bz))), g)
	var dome := SphereMesh.new()
	dome.radius = 5.8
	dome.height = 5.8
	dome.is_hemisphere = true
	dome.radial_segments = 32
	dome.rings = 12
	_own(_mi("BunTop", dome, bun, Transform3D(Basis.from_scale(Vector3(1.0, 0.72, 1.0)), Vector3(bx, top + 3.9, bz))), g)
	var seeds: Array = []
	for i in 48:
		var a := rng.randf() * TAU
		var rr := sqrt(rng.randf()) * 4.6
		var yy := sqrt(maxf(1.0 - pow(rr / 5.8, 2.0), 0.0)) * 5.8 * 0.72
		seeds.append(Transform3D(Basis(Vector3.UP, a).scaled(Vector3(0.35, 0.12, 0.2)), Vector3(bx + cos(a) * rr, top + 3.9 + yy, bz + sin(a) * rr)))
	_scatter("Seeds", _sphere(1.0, 6), _mat(Color(1.0, 0.95, 0.8), 0.6), seeds, [], g, false)
	# The milkshake beside it, with whipped cream, a cherry and a straw.
	var mx := cx - 1.5
	var mz := cz + 7.5
	_own(_mi("ShakeGlass", _cyl(1.9, 6.0, 2.6, 24), _mat(Color(1.0, 0.72, 0.82), 0.25), Transform3D(Basis.IDENTITY, Vector3(mx, top + 3.0, mz))), g)
	_own(_mi("ShakeBand", _cyl(2.66, 0.5, 2.7, 24), _mat(Color(0.95, 0.3, 0.5), 0.3), Transform3D(Basis.IDENTITY, Vector3(mx, top + 5.6, mz))), g)
	for k in 3:
		_own(_mi("Cream", _sphere(2.2 - k * 0.55, 14), _mat(Color(1.0, 0.98, 0.95), 0.6), Transform3D(Basis.IDENTITY, Vector3(mx, top + 6.6 + k * 1.0, mz))), g)
	_own(_mi("Cherry", _sphere(0.55, 10), _mat(Color(0.85, 0.05, 0.1), 0.25), Transform3D(Basis.IDENTITY, Vector3(mx, top + 9.3, mz))), g)
	var straw := Node3D.new()
	straw.name = "Straw"
	straw.position = Vector3(mx + 0.6, top + 8.0, mz)
	straw.rotation = Vector3(0, 0, -0.35)
	for k in 6:
		straw.add_child(_mi("StrawBit", _cyl(0.22, 0.8, -1.0, 8), _mat(Color(0.9, 0.1, 0.15) if k % 2 == 0 else Color(1, 1, 1), 0.4), Transform3D(Basis.IDENTITY, Vector3(0, k * 0.8, 0))))
	_own(straw, g)
	# The patio: umbrellas and tables; a stone planter wall in front.
	for i in 3:
		var p := Vector3(cx - dep * 0.5 - 6.0, GY, cz - 8.0 + i * 8.0)
		_own(_mi("Table", _cyl(0.9, 0.8, -1.0, 12), _mat(Color(0.95, 0.95, 0.95), 0.5), Transform3D(Basis.IDENTITY, p + Vector3(0, 0.4, 0))), g)
		_own(_mi("UmbrellaPole", _cyl(0.06, 2.6, -1.0, 6), _mat(Color(0.9, 0.9, 0.9)), Transform3D(Basis.IDENTITY, p + Vector3(0, 1.3, 0))), g)
		_own(_mi("Umbrella", _cyl(0.05, 0.6, 1.8, 12), _mat(Color(0.9, 0.12, 0.15) if i % 2 == 0 else Color(1, 1, 1), 0.6), Transform3D(Basis(Vector3.RIGHT, PI), p + Vector3(0, 2.8, 0))), g)
	_planter("DinerPlanter", Rect2(r.position.x - 2.0, cz - 16.0, 2.0, 32.0), 1.0, g)
	_taken.append(r)


# ---- the giant teddy bear in a top hat, waving from a stone plinth
func _teddy_bear(g0: Node) -> void:
	var g := _group("TeddyBear", g0)
	var p := BEAR_AT
	var s := 1.0
	var fur := _mat(Color(0.72, 0.45, 0.2), 0.95)
	var light := _mat(Color(0.9, 0.7, 0.45), 0.95)
	var dark := _mat(Color(0.08, 0.06, 0.05), 0.4)
	_solid_box("BearPlinth", Vector3(10, 3.0, 10), Transform3D(Basis.IDENTITY, p + Vector3(0, 1.5, 0)), _stone_look(), g)
	_own(_mi("BearPlinthCap", _box(Vector3(10.6, 0.4, 10.6)), _mat(Color(0.7, 0.66, 0.6), 0.8), Transform3D(Basis.IDENTITY, p + Vector3(0, 3.1, 0))), g)
	var b := Node3D.new()
	b.name = "Bear"
	b.position = p + Vector3(0, 3.3, 0)
	b.rotation.y = -PI * 0.5 + 0.35      # facing the road (+x), turned toward the grid
	var parts := [
		["Body", _sphere(3.2, 20), fur, Vector3(0, 4.2, 0), Vector3(1.0, 1.2, 0.9)],
		["Belly", _sphere(2.3, 16), light, Vector3(0, 3.9, -1.3), Vector3(1.0, 1.1, 0.6)],
		["Head", _sphere(2.5, 20), fur, Vector3(0, 9.4, 0), Vector3.ONE],
		["Muzzle", _sphere(1.1, 14), light, Vector3(0, 8.9, -2.1), Vector3(1.1, 0.8, 0.8)],
		["Nose", _sphere(0.42, 10), dark, Vector3(0, 9.3, -2.95), Vector3(1.2, 0.8, 0.8)],
		["EyeL", _sphere(0.32, 10), dark, Vector3(-0.85, 10.0, -2.2), Vector3.ONE],
		["EyeR", _sphere(0.32, 10), dark, Vector3(0.85, 10.0, -2.2), Vector3.ONE],
		["EarL", _sphere(0.95, 12), fur, Vector3(-1.9, 11.3, 0), Vector3(1.0, 1.0, 0.6)],
		["EarR", _sphere(0.95, 12), fur, Vector3(1.9, 11.3, 0), Vector3(1.0, 1.0, 0.6)],
		["LegL", _sphere(1.5, 14), fur, Vector3(-1.6, 1.3, -0.6), Vector3(1.0, 1.2, 1.3)],
		["LegR", _sphere(1.5, 14), fur, Vector3(1.6, 1.3, -0.6), Vector3(1.0, 1.2, 1.3)],
		["PawL", _sphere(0.8, 12), light, Vector3(-1.6, 0.9, -2.2), Vector3(1.0, 1.0, 0.5)],
		["PawR", _sphere(0.8, 12), light, Vector3(1.6, 0.9, -2.2), Vector3(1.0, 1.0, 0.5)],
		["ArmL", _sphere(1.0, 12), fur, Vector3(-3.2, 4.8, -0.4), Vector3(0.9, 1.9, 0.9)],
	]
	for pt in parts:
		b.add_child(_mi(pt[0], pt[1], pt[2], Transform3D(Basis.from_scale(pt[4]), pt[3] * s)))
	# The waving arm, up and out.
	b.add_child(_mi("ArmR", _sphere(1.0, 12), fur, Transform3D(Basis(Vector3.BACK, 2.3).scaled(Vector3(0.9, 1.9, 0.9)), Vector3(3.6, 7.0, -0.2))))
	b.add_child(_mi("HandR", _sphere(0.75, 12), light, Transform3D(Basis.IDENTITY, Vector3(4.9, 8.8, -0.3))))
	# The top hat (and its band).
	b.add_child(_mi("HatBrim", _cyl(2.1, 0.25, -1.0, 24), dark, Transform3D(Basis(Vector3.BACK, 0.12), Vector3(0.3, 11.7, 0))))
	b.add_child(_mi("HatCrown", _cyl(1.35, 2.2, 1.45, 24), dark, Transform3D(Basis(Vector3.BACK, 0.12), Vector3(0.43, 12.9, 0))))
	b.add_child(_mi("HatBand", _cyl(1.38, 0.4, -1.0, 24), _mat(Color(0.75, 0.12, 0.12), 0.5), Transform3D(Basis(Vector3.BACK, 0.12), Vector3(0.35, 12.05, 0))))
	_own(b, g)   # (after its parts, so they're saved with it)
	_taken.append(Rect2(p.x - 6.0, p.z - 6.0, 12.0, 12.0))


# ---- the Ferris wheel, turning slowly, lit up
func _ferris_wheel(g0: Node) -> void:
	var g := _group("FerrisWheel", g0)
	var c := WHEEL_AT
	var R := 18.0
	var hub := c + Vector3(0, R + 4.0, 0)
	var steel := _mat(Color(0.92, 0.92, 0.95), 0.35, 0.6)
	# The A-frame legs either side.
	for side: float in [-1.0, 1.0]:
		for k: float in [-1.0, 1.0]:
			var foot := c + Vector3(k * 9.0, 0, side * 3.2)
			var mid := (foot + hub + Vector3(0, 0, side * 2.5)) * 0.5
			var dir := (hub + Vector3(0, 0, side * 2.5)) - foot
			_own(_mi("Leg", _box(Vector3(0.7, dir.length(), 0.7)), steel, Transform3D(Basis(Quaternion(Vector3.UP, dir.normalized())), mid)), g)
	_own(_mi("Axle", _cyl(0.9, 6.0, -1.0, 12), steel, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), hub)), g)
	var wheel := Node3D.new()
	wheel.name = "Wheel"
	wheel.set_script(load("res://scripts/spinner.gd"))
	wheel.set("axis", Vector3.BACK)
	wheel.set("speed", 0.02)
	wheel.position = hub
	var rim := TorusMesh.new()
	rim.inner_radius = R - 0.45
	rim.outer_radius = R + 0.45
	rim.rings = 64
	rim.ring_segments = 8
	var neon := _mat(Color(1.0, 0.35, 0.8), 0.3, 0.0, 2.2)
	for z: float in [-2.2, 2.2]:
		wheel.add_child(_mi("Rim", rim, steel, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, z))))
	var glow := TorusMesh.new()
	glow.inner_radius = R * 0.62 - 0.2
	glow.outer_radius = R * 0.62 + 0.2
	glow.rings = 48
	glow.ring_segments = 6
	wheel.add_child(_mi("Glow", glow, neon, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, 2.3))))
	var n := 16
	var bulbs: Array = []
	var bc: Array = []
	for i in n:
		var a := TAU * i / n
		var dir := Vector3(cos(a), sin(a), 0)
		for z: float in [-2.2, 2.2]:
			wheel.add_child(_mi("Spoke", _box(Vector3(0.25, R, 0.25)), steel, Transform3D(Basis(Vector3.BACK, a - PI * 0.5), dir * R * 0.5 + Vector3(0, 0, z))))
		# Round cabins (they look the same whichever way the wheel has turned).
		wheel.add_child(_mi("Cabin", _sphere(1.5, 12), _mat(FUN[i % FUN.size()], 0.4), Transform3D(Basis.IDENTITY, dir * (R + 0.2))))
		for k in 3:
			var aa := a + TAU / n * (k + 0.5) / 3.0
			bulbs.append(Transform3D(Basis.from_scale(Vector3.ONE * 0.35), Vector3(cos(aa), sin(aa), 0) * R + Vector3(0, 0, 2.7)))
			bc.append([Color(1.0, 0.9, 0.5), Color(1.0, 0.4, 0.8), Color(0.4, 0.8, 1.0)][k])
	var bm := _vertex_color_mat(0.3)
	bm.emission_enabled = true
	bm.emission_energy_multiplier = 2.5
	bm.emission = Color(1.0, 0.75, 0.6)
	var mm: MultiMeshInstance3D = load("res://scripts/scatter_mesh.gd").make("Bulbs", _sphere(1.0, 6), bulbs, bc)
	mm.material_override = bm
	mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wheel.add_child(mm)
	_own(wheel, g)   # (after its parts, so they're saved with it)
	_taken.append(Rect2(c.x - 12.0, c.z - 6.0, 24.0, 12.0))


# ---- the car dealership: glass showroom, a car on the roof, flags, a lot of shiny cars
func _dealership(g0: Node) -> void:
	var g := _group("Dealership", g0)
	var r := DEALER_RECT
	var bx := r.end.x - 14.0
	var bz := r.get_center().y
	var w := 26.0
	var l := 44.0
	var h := 9.0
	var glass := _mat(Color(0.35, 0.5, 0.62), 0.05, 0.8)
	var white := _mat(Color(0.93, 0.93, 0.92), 0.6)
	_solid_box("Showroom", Vector3(w, h, l), Transform3D(Basis.IDENTITY, Vector3(bx, GY + h * 0.5, bz)), glass, g)
	_own(_mi("ShowroomGlow", _box(Vector3(w - 1.0, h - 2.0, l - 1.0)), _mat(Color(1.0, 0.85, 0.6), 0.5, 0.0, 0.9), Transform3D(Basis.IDENTITY, Vector3(bx + 0.3, GY + h * 0.5 - 0.5, bz))), g)
	_own(_mi("Roof", _box(Vector3(w + 2.0, 1.2, l + 2.0)), white, Transform3D(Basis.IDENTITY, Vector3(bx, GY + h + 0.6, bz))), g)
	_own(_mi("Fascia", _box(Vector3(0.4, 1.4, l + 2.0)), _mat(Color(0.12, 0.3, 0.75), 0.4), Transform3D(Basis.IDENTITY, Vector3(bx - w * 0.5 - 1.2, GY + h + 0.6, bz))), g)
	_label("TURNPIKE MOTORS", Vector3(bx - w * 0.5 - 1.45, GY + h + 0.6, bz), Vector3(-1, 0, 0), 120, Color(1, 1, 1), g)
	# The car on the roof, on a ramp, nose to the road.
	_toy_car(Vector3(bx - 2.0, GY + h + 1.2, bz + 8.0), Basis(Vector3.UP, PI * 0.5).rotated(Vector3.BACK, 0.12), Color(1.0, 0.78, 0.1), 2.2)
	# Feather flags along the front.
	var z := r.position.y + 4.0
	var k := 0
	while z < r.end.y:
		var fx := r.position.x + 1.0
		_own(_mi("FlagPole", _cyl(0.08, 6.0, -1.0, 6), _mat(Color(0.8, 0.8, 0.82), 0.4, 0.6), Transform3D(Basis.IDENTITY, Vector3(fx, GY + 3.0, z))), g)
		var col: Color = [Color(0.9, 0.12, 0.15), Color(0.15, 0.35, 0.9), Color(0.95, 0.95, 0.95)][k % 3]
		_own(_mi("Flag", _box(Vector3(0.08, 4.4, 1.3)), _mat(col, 0.7), Transform3D(Basis(Vector3.RIGHT, 0.06), Vector3(fx, GY + 3.6, z + 0.7))), g)
		z += 9.0
		k += 1
	# Rows of cars for sale, nose to the road.
	for row in 3:
		for i in int((l + 10.0) / 3.6):
			var p := Vector3(r.position.x + 6.0 + row * 6.0, GY, r.position.y + 4.0 + i * 3.6)
			if p.z > r.end.y - 2.0:
				break
			_toy_car(p, Basis(Vector3.UP, PI * 0.5), FUN[(row * 5 + i) % FUN.size()].lightened(0.1) if (row + i) % 4 != 0 else Color(0.95, 0.95, 0.95), 1.0)
	_lot_rects.append(Rect2(r.position.x + 1.0, r.position.y + 1.0, 22.0, r.size.y - 2.0))
	_taken.append(r)


# ---- street lights along the outside of both carriageways
func _street_lights(g0: Node) -> void:
	var g := _group("StreetLights", g0)
	var pole := _mat(Color(0.25, 0.26, 0.28), 0.4, 0.6)
	var lamp := _mat(Color(1.0, 0.88, 0.62), 0.3, 0.0, 3.0)
	var poles: Array = []
	var arms: Array = []
	var heads: Array = []
	for side: float in [-1.0, 1.0]:
		var x := side * (absf(NB) + HW * 0.5 + 4.5)
		var z := -360.0
		while z < 330.0:
			z += 36.0
			if _road_clear(x, z) < 2.0 or not _free(x, z, 0.0) or _reserved_hit(Rect2(x - 1, z - 1, 2, 2)):
				continue
			poles.append(Transform3D(Basis.IDENTITY, Vector3(x, GY + 4.5, z)))
			arms.append(Transform3D(Basis.IDENTITY, Vector3(x - side * 1.0, GY + 8.9, z)))
			heads.append(Transform3D(Basis.IDENTITY, Vector3(x - side * 1.9, GY + 8.7, z)))
	_scatter("LightPoles", _cyl(0.16, 9.0, 0.12, 8), pole, poles, [], g)
	_scatter("LightArms", _box(Vector3(2.2, 0.16, 0.2)), pole, arms, [], g)
	_scatter("LightHeads", _box(Vector3(1.1, 0.3, 0.6)), lamp, heads, [], g, false)


# ---- the city to the north: a skyline in the haze, a dome, the TV tower
func _skyline(g0: Node) -> void:
	var g := _group("Skyline", g0)
	var haze := Color(0.62, 0.58, 0.62)
	var xf: Array = []
	var cols: Array = []
	var lit: Array = []
	for i in 140:
		var x := rng.randf_range(-900.0, 900.0)
		var z := rng.randf_range(980.0, 1350.0) + absf(x) * 0.25
		var w := rng.randf_range(18.0, 46.0)
		var d := rng.randf_range(18.0, 40.0)
		var hh := rng.randf_range(12.0, 40.0) * (1.0 if rng.randf() < 0.85 else 2.6)
		if absf(x - 120.0) < 60.0:
			hh *= 0.6
		xf.append(Transform3D(Basis.from_scale(Vector3(w, hh, d)), Vector3(x, GY + hh * 0.5, z)))
		cols.append(haze.lerp(Color(0.78, 0.66, 0.6), rng.randf()).darkened(rng.randf_range(0.0, 0.25)))
		# Some windows catching the sunset.
		if rng.randf() < 0.45:
			lit.append(Transform3D(Basis.from_scale(Vector3(w * 1.01, hh * 0.6, d * 1.01)), Vector3(x, GY + hh * 0.55, z)))
	var m := _vertex_color_mat(0.9)
	_scatter("Towers", _box(Vector3.ONE), m, xf, cols, g, false)
	var wm := _mat(Color(1.0, 0.78, 0.5), 0.6, 0.0, 0.35)
	wm.albedo_color = Color(0.85, 0.7, 0.55)
	_scatter("TowerWindows", _box(Vector3.ONE), wm, lit, [], g, false)
	# The domed hall.
	var dome := SphereMesh.new()
	dome.radius = 34.0
	dome.height = 34.0
	dome.is_hemisphere = true
	dome.radial_segments = 32
	dome.rings = 12
	var dc := Vector3(-220, GY, 1080)
	for n in ["Towers", "TowerWindows"]:
		var mm := g.get_node_or_null(n)
		if mm:
			mm.set("chunked", false)   # (always far away: one draw each)
	_own(_mi("Hall", _box(Vector3(110, 34, 80)), _mat(Color(0.7, 0.64, 0.6), 0.9), Transform3D(Basis.IDENTITY, dc + Vector3(0, 17, 0))), g)
	_own(_mi("Dome", dome, _mat(Color(0.6, 0.68, 0.62), 0.5, 0.4), Transform3D(Basis.IDENTITY, dc + Vector3(0, 34, 0))), g)
	_own(_mi("Lantern", _cyl(4.0, 12.0, 3.0, 12), _mat(Color(0.75, 0.7, 0.55), 0.5, 0.5), Transform3D(Basis.IDENTITY, dc + Vector3(0, 72, 0))), g)
	# The TV tower: a tall shaft, a ball, an antenna.
	var tc := Vector3(160, GY, 1150)
	var concrete := _mat(Color(0.82, 0.8, 0.78), 0.8)
	_own(_mi("TowerShaft", _cyl(9.0, 200.0, 4.5, 24), concrete, Transform3D(Basis.IDENTITY, tc + Vector3(0, 100, 0))), g)
	_own(_mi("TowerBall", _sphere(17.0, 28), _mat(Color(0.75, 0.76, 0.8), 0.25, 0.8), Transform3D(Basis.IDENTITY, tc + Vector3(0, 205, 0))), g)
	_own(_mi("TowerRing", _cyl(10.0, 5.0, -1.0, 24), concrete, Transform3D(Basis.IDENTITY, tc + Vector3(0, 186, 0))), g)
	_own(_mi("TowerMast", _cyl(2.4, 70.0, 0.6, 12), _mat(Color(0.9, 0.9, 0.9), 0.6), Transform3D(Basis.IDENTITY, tc + Vector3(0, 255, 0))), g)
	_own(_mi("TowerTip", _cyl(1.0, 14.0, 0.4, 8), _mat(Color(0.85, 0.15, 0.12), 0.6, 0.0, 1.0), Transform3D(Basis.IDENTITY, tc + Vector3(0, 296, 0))), g)


# ---- asphalt lots under the frontage parking and the big lot (the rest is lawn)
var _lot_rects: Array = []

func _lots(g0: Node) -> void:
	var g := _group("Lots", g0)
	var asphalt := _mat(Color(0.2, 0.2, 0.21), 0.92)
	var curb := _mat(Color(0.78, 0.77, 0.74), 0.8)
	_lot_rects.append(Rect2(-178, -104, 140, 228))    # the shopping center lot
	for r: Rect2 in _lot_rects:
		var c := Vector3(r.get_center().x, GY + 0.025, r.get_center().y)
		_own(_mi("Lot", _box(Vector3(r.size.x, 0.05, r.size.y)), asphalt, Transform3D(Basis.IDENTITY, c)), g)
		# A pale curb round the edge.
		for e in [[Vector3(r.size.x + 0.6, 0.2, 0.3), Vector3(0, 0.1, -r.size.y * 0.5)], [Vector3(r.size.x + 0.6, 0.2, 0.3), Vector3(0, 0.1, r.size.y * 0.5)],
				[Vector3(0.3, 0.2, r.size.y), Vector3(-r.size.x * 0.5, 0.1, 0)], [Vector3(0.3, 0.2, r.size.y), Vector3(r.size.x * 0.5, 0.1, 0)]]:
			_own(_mi("Curb", _box(e[0]), curb, Transform3D(Basis.IDENTITY, c + e[1])), g)


## One toy car (body, cabin with dark windows, four wheels) for the MultiMeshes.
func _toy_car(pos: Vector3, b: Basis, col: Color, s := 1.0) -> void:
	_car_xf.append(Transform3D(b.scaled(Vector3.ONE * s), pos))
	_car_col.append(col)


func _toy_cars(g0: Node) -> void:
	var g := _group("ParkedCars", g0)
	var body: Array = []
	var cabin: Array = []
	var glass: Array = []
	var wheel: Array = []
	var lights: Array = []
	var cols: Array = []
	var ccols: Array = []
	for i in _car_xf.size():
		var t: Transform3D = _car_xf[i]
		body.append(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.62, 0)))
		cabin.append(t * Transform3D(Basis.IDENTITY, Vector3(0, 1.28, 0.25)))
		glass.append(t * Transform3D(Basis.IDENTITY, Vector3(0, 1.3, 0.25)))
		for wx: float in [-1.0, 1.0]:
			for wz: float in [-1.45, 1.45]:
				wheel.append(t * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(wx * 1.02, 0.38, wz)))
		lights.append(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.75, -2.32)))
		cols.append(_car_col[i])
		ccols.append(_car_col[i])
	var paint := _vertex_color_mat(0.3)
	paint.metallic = 0.3
	paint.clearcoat_enabled = true
	paint.clearcoat = 0.8
	_scatter("CarBodies", _box(Vector3(2.1, 0.75, 4.5)), paint, body, cols, g)
	_scatter("CarCabins", _box(Vector3(1.86, 0.62, 2.3)), paint, cabin, ccols, g)
	_scatter("CarGlass", _box(Vector3(1.9, 0.42, 2.18)), _mat(Color(0.1, 0.13, 0.17), 0.08, 0.5), glass, [], g, false)
	_scatter("CarWheels", _cyl(0.4, 0.34, -1.0, 10), _mat(Color(0.06, 0.06, 0.06), 0.85), wheel, [], g, false)
	_scatter("CarLights", _box(Vector3(1.7, 0.18, 0.06)), _mat(Color(1.0, 0.95, 0.8), 0.3, 0.0, 1.2), lights, [], g, false)


# ---- stone retaining walls with lawns and bushes on top (the concept's terraces)
func _terraces(g0: Node) -> void:
	var g := _group("Terraces", g0)
	var specs := [
		[Rect2(-96, -430, 34, 26), 2.2], [Rect2(-90, -404, 22, 18), 3.6],     # behind the bear
		[Rect2(82, -350, 36, 22), 2.0], [Rect2(90, -342, 20, 12), 3.4],       # across from the start
		[Rect2(-74, -232, 18, 40), 1.6],                                      # by the go-karts
	]
	var bush: Array = []
	var bc: Array = []
	for sp in specs:
		var r: Rect2 = sp[0]
		var h: float = sp[1]
		if _reserved_hit(r) or _road_clear(r.get_center().x, r.get_center().y) < r.size.length() * 0.5 + 4.0:
			continue
		_planter("Terrace", r, h, g)
		_taken.append(r)
		for k in int(r.size.x * r.size.y / 30.0):
			var x := rng.randf_range(r.position.x + 1.5, r.end.x - 1.5)
			var z := rng.randf_range(r.position.y + 1.5, r.end.y - 1.5)
			var sc := rng.randf_range(1.6, 3.2)
			bush.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * 0.9, sc)), Vector3(x, GY + h + 0.05, z)))
			var v := rng.randf_range(0.85, 1.05)
			bc.append(Color(v, v, v * 0.92))
	_kit_scatter("TerraceBushes", KIT_BUSHES, bush, bc, g)
