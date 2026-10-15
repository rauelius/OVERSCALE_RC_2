extends "res://tools/build_battle_trailer_park.gd"
## Connecticut Tour, Level 4: Groton Trailer Park, "Fire Walk" (Rauel's CT
## Tour doc, Oct 14; design/battlesville-ct-tour-mode.md: "It's Grilling
## Time"). The Battlesville arena (build_battle_trailer_park.gd: everything
## there is here too, its fires now scripts/battle/tour/trailer_park_tour_fire.gd)
## plus:
##   94 breakable things, the doc's list: 14 grills (five marked with a
##     golden C), 10 propane cylinders, 12 wooden fence sections, 8 picnic
##     tables, 12 lawn chairs, 12 skirting panels (round the double-wide),
##     4 garden sheds, 5 electrical boxes, 8 coolers, 4 porch supports, 3
##     pool wall sections, the industrial smoker, the double-wide's support
##     system. (The arena's grills, picnic tables, coolers and lawn chairs
##     are breakables now; the rest is new.)
##   Eliza's double-wide, Lot 13 (north-east, behind the clubhouse): up on
##     blocks, skirting all round, a crawlspace under it (piers, pipes, the
##     discarded toolbox with Inferno-Tsunami), its porch on four supports,
##     the trailer support system (a jack) at its east end
##   Barbecue Row (the north-east yard round it): grills, picnic tables,
##     coolers, propane, grease puddles, two of the four ventilation units,
##     the giant industrial smoker (its pressure gauge, its lid)
##   the Maintenance Yard (north-west): fenced, tools, the other two
##     ventilation units, the maintenance shed over the mouth of the
##     RC-sized service tunnel (it runs under the north yards and comes up
##     beside the smoker, under a hatch), the hobbyist's locked shed behind
##     it with its workbench bay (the three RC components)
##   the community pool full of water (deadly) behind an above-ground wall:
##     three wall sections break and it drains; the drainage cover in the
##     basin (plate 4/8, the Fireproof Shield)
##   lot numbers on the trailers (Trailer 7: the burned shell, west)
## The level's events and secrets run in scripts/battle/tour/trailer_park_tour.gd.
## Run: godot --headless --path . --script res://tools/build_tour_trailer_park.gd

const PROP := "res://scripts/battle/tour/tour_prop.gd"
const ITEM := "res://scripts/battle/tour/trailer_park_item.gd"
const DW := Rect2(31, -81, 22, 9)                # the double-wide (x 31..53, z -81..-72)
const DW_Y := 2.0                                # its underside (the crawlspace's 2 m)
const DW_TOP := 6.2
const PORCH := Rect2(36, -72, 12, 3)             # its porch (south)
const PORCH_Y := 1.85                            # the porch deck's top
const SMOKER := Vector3(62, 0, -76.5)
const TY := -5.2                                 # the service tunnel's floor
const T_Z := -70.0                               # its centre line
const W_HOLE := Rect2(-60, -72, 14, 4)           # its ramp down (under the maintenance shed)
const E_HOLE := Rect2(56, -72, 14, 4)            # its ramp up (under the hatch by the smoker)
const MY := Rect2(-79, -76, 18, 12)              # the Maintenance Yard
const HOBBY := Vector3(-69, 0, -79.75)           # the hobbyist's shed
const BAY := Rect2(-72, -77.5, 6, 3.6)           # its workbench bay
## The five grills with the golden C (the first is the arena's own).
const GOLDEN := [Vector3(-9, 0, 18.5), Vector3(40, 0, -63.8), Vector3(54, 0, 33.5), Vector3(43, 0, 45), Vector3(-41.5, 0, 66)]
const GOLD := Color(1.0, 0.78, 0.2)

var _n := {}
var black_m: StandardMaterial3D
var coal_m: StandardMaterial3D
var white_m: StandardMaterial3D
var red_m: StandardMaterial3D
var gold_m: StandardMaterial3D
var picket_m: StandardMaterial3D
var tour: Node3D


func _configure() -> void:
	super._configure()
	OUT = "res://scenes/battle/tour/trailer_park.tscn"
	TRACK_ID = "tour_trailer_park"


func _id(kind: String) -> int:
	_n[kind] = int(_n.get(kind, 0)) + 1
	return int(_n[kind])


func _features() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://scenes/battle/tour"))
	black_m = _mat(Color(0.08, 0.08, 0.09), 0.35, 0.6)
	coal_m = _mat(Color(1.0, 0.35, 0.08), 0.6, 0.0, 3.0)
	white_m = _mat(Color(0.93, 0.93, 0.9), 0.4, 0.3)
	red_m = _mat(Color(0.85, 0.15, 0.1), 0.5)
	gold_m = _mat(GOLD, 0.3, 0.8, 2.2)
	picket_m = _mat(Color(0.86, 0.82, 0.72), 0.85)
	super._features()
	tour = _group("GrotonTour", _root)
	_double_wide(tour)
	_smoker(tour)
	_barbecue_row(tour)
	_maintenance_yard(tour)
	_tunnel(tour)
	_pool_tour(tour)
	_yards_tour(tour)
	_lots(tour)
	parts.flush(_group("TourParts", tour), _root)
	var lv := Node.new()
	lv.name = "GrotonTour"
	lv.set_script(load("res://scripts/battle/tour/trailer_park_tour.gd"))
	lv.add_to_group("tour_level", true)
	_own(lv, _root)
	# (The breakables get their meshes after they're owned: own those too,
	# or they'd not be saved.)
	for n in _root.find_children("*", "", true, false):
		if n.owner == null:
			n.owner = _root


# ---------------------------------------------------------------- helpers
func _tprop(node_name: String, kind: String, at: Vector3, size: Vector3, radius: float, parent: Node, settings := {}, yaw := 0.0, script_path := PROP) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = node_name
	sb.set_script(load(script_path))
	sb.set("kind", kind)
	sb.set("radius", radius)
	for key in settings:
		sb.set(key, settings[key])
	sb.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	sb.set_meta("surface", "metal")
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position.y = size.y * 0.5
	sb.add_child(cs)
	_own(sb, parent)
	return sb


## A mesh on a breakable (local transform).
func _add(sb: Node, mesh: Mesh, mat: Material, xf := Transform3D.IDENTITY, nm := "Mesh") -> MeshInstance3D:
	var mi := _mi(nm, mesh, mat, xf)
	sb.add_child(mi)
	return mi


## A rod a -> b on a breakable (local).
func _rod(sb: Node, a: Vector3, b: Vector3, r: float, mat: Material) -> void:
	var d := b - a
	if d.length() < 0.01:
		return
	_add(sb, _cyl(r, d.length(), -1.0, 6), mat, Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), (a + b) * 0.5), "Rod")


func _item(node_name: String, kind: String, pos: Vector3, parent: Node, hidden := false, number := 4) -> Area3D:
	var a := Area3D.new()
	a.name = node_name
	if kind in ["plate", "full_health"]:
		a.set_script(load("res://scripts/battle/tour/tour_item.gd"))
		a.set("number", number)
	else:
		a.set_script(load(ITEM))
	a.set("kind", kind)
	a.set("hidden_until_shown", hidden)
	a.position = pos
	_own(a, parent)
	return a


func _nav_later(id: String, pos: Vector3, links: Array, set_name: String, parent: Node) -> void:
	var m := Marker3D.new()
	m.name = "Nav_" + id
	m.position = pos
	m.set_meta("id", id)
	m.set_meta("links", PackedStringArray(links))
	m.set_meta("tour_set", set_name)
	m.set_meta("no_spawn", true)
	m.add_to_group("tour_nav_later", true)
	_own(m, parent)


## A floor over `rect` with rectangular `holes` cut out: strips between
## the holes' edges (merged along x).
func _floor_holes(node_name: String, rect: Rect2, holes: Array, y: float, mat: Material, parent: Node, surface := "sand", thick := 2.0) -> void:
	var hit := false
	for h: Rect2 in holes:
		if rect.intersects(h):
			hit = true
	if not hit:
		_floor(node_name, rect, y, mat, parent, surface, thick)
		return
	var xs: Array[float] = [rect.position.x, rect.end.x]
	var zs: Array[float] = [rect.position.y, rect.end.y]
	for h: Rect2 in holes:
		for x: float in [h.position.x, h.end.x]:
			if x > rect.position.x and x < rect.end.x and not x in xs:
				xs.append(x)
		for z: float in [h.position.y, h.end.y]:
			if z > rect.position.y and z < rect.end.y and not z in zs:
				zs.append(z)
	xs.sort()
	zs.sort()
	var n := 0
	for j in zs.size() - 1:
		var z0 := zs[j]
		var z1 := zs[j + 1]
		var run_start := -1
		for i in xs.size():
			var solid := false
			if i < xs.size() - 1:
				var c := Vector2((xs[i] + xs[i + 1]) * 0.5, (z0 + z1) * 0.5)
				solid = true
				for h: Rect2 in holes:
					if h.has_point(c):
						solid = false
			if solid and run_start < 0:
				run_start = i
			elif not solid and run_start >= 0:
				_floor("%s_%d" % [node_name, n], Rect2(xs[run_start], z0, xs[i] - xs[run_start], z1 - z0), y, mat, parent, surface, thick)
				n += 1
				run_start = -1


# ---------------------------------------------------------------- the arena's, changed
## The ground with the service tunnel's two mouths cut out (else the
## arena's own).
func _ground(g0: Node) -> void:
	var g := _group("Ground", g0)
	var p := POOL
	var holes := [W_HOLE, E_HOLE]
	_floor_holes("Dirt", Rect2(X0, Z0, X1 - X0, p.position.y - Z0), holes, -0.06, dirt, g, "sand")
	_floor("DirtPW", Rect2(X0, p.position.y, p.position.x - X0, p.size.y), -0.06, dirt, g, "sand")
	_floor("DirtPE", Rect2(p.end.x, p.position.y, X1 - p.end.x, p.size.y), -0.06, dirt, g, "sand")
	_floor("DirtS", Rect2(X0, p.end.y, X1 - X0, Z1 - p.end.y), -0.06, dirt, g, "sand")
	var gr := [Rect2(-RX - RH, -RZ - RH, (RX + RH) * 2.0, RH * 2.0), Rect2(-RX - RH, RZ - RH, (RX + RH) * 2.0, RH * 2.0),
		Rect2(-RX - RH, -RZ + RH, RH * 2.0, (RZ - RH) * 2.0), Rect2(RX - RH, -RZ + RH, RH * 2.0, (RZ - RH) * 2.0),
		Rect2(-24, -46, 48, 9), Rect2(-24, Z0, 48, -66.0 - Z0), Rect2(-32, 37, 16, 21), Rect2(16, 37, 36, 21),
		Rect2(-32, 58, 114, 10), Rect2(X0, 20, X0 * -1.0 - 45.0, 17)]
	var i := 0
	for r: Rect2 in gr:
		_floor_holes("Gravel%d" % i, r, holes, 0.0, gravel, g, "sand", 0.3)
		i += 1
	_floor("Common", Rect2(-RX + RH, -RZ + RH, (RX - RH) * 2.0, (RZ - RH) * 2.0), -0.03, lawn, g, "grass", 0.3)
	var lw := [Rect2(-71, -38, 20, 8), Rect2(-71, -18, 20, 8), Rect2(-71, 2, 20, 8), Rect2(51, -38, 20, 8), Rect2(51, -18, 20, 8),
		Rect2(-70, -74, 14, 9), Rect2(30, -76, 18, 8), Rect2(46, 2, 9, 30), Rect2(-46, -54.5, 12, 5)]
	i = 0
	for r: Rect2 in lw:
		_floor_holes("Lawn%d" % i, r, holes, -0.03, lawn, g, "grass", 0.3)
		i += 1
	var mud := _mat(Color(0.14, 0.11, 0.09, 0.85), 0.25, 0.1)
	for k in 26:
		var side := rng.randi() % 4
		var q: Vector3
		match side:
			0:
				q = Vector3(rng.randf_range(-40, 40), 0.012, -RZ + rng.randf_range(-5, 5))
			1:
				q = Vector3(rng.randf_range(-40, 40), 0.012, RZ + rng.randf_range(-5, 5))
			2:
				q = Vector3(-RX + rng.randf_range(-5, 5), 0.012, rng.randf_range(-25, 25))
			_:
				q = Vector3(RX + rng.randf_range(-5, 5), 0.012, rng.randf_range(-25, 25))
		var r := rng.randf_range(0.8, 2.2)
		parts.part(_cyl(1.0, 0.01, -1.0, 12), mud, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(r, 1.0, r * rng.randf_range(0.6, 1.0))), q))
	var peb := _mat(Color(0.6, 0.57, 0.52), 0.9)
	for k in 260:
		var q2 := Vector3(rng.randf_range(-46, 46), 0.04, rng.randf_range(-38, 38))
		if absf(q2.x) < RX - RH - 0.5 and absf(q2.z) < RZ - RH - 0.5:
			continue
		var s := rng.randf_range(0.1, 0.28)
		parts.part(_sphere(1.0, 5), peb, Transform3D(Basis.from_scale(Vector3(s, s * 0.5, s * 1.2)).rotated(Vector3.UP, rng.randf() * TAU), q2))


## The arena's fires, with the tour's fire script (fireproof cars, water).
func _fire(node_name: String, xf: Transform3D, settings: Dictionary, parent: Node) -> Node3D:
	var f := Node3D.new()
	f.name = node_name
	f.set_script(load("res://scripts/battle/tour/trailer_park_tour_fire.gd"))
	for k in settings:
		f.set(k, settings[k])
	f.transform = xf
	_own(f, parent)
	return f


## (The burned car in the north-east yard: the smoker's there now.)
func _wreck(node_name: String, at: Vector3, yaw: float, col: Color, parent: Node) -> void:
	if node_name == "WreckYard":
		return
	super._wreck(node_name, at, yaw, col, parent)


## (The string of lights from the clubhouse to the north-east corner would
## run through the double-wide.)
func _string(a: Vector3, b: Vector3, sag: float, spacing := 1.5) -> void:
	if a.is_equal_approx(Vector3(22, 6.8, -66.2)):
		return
	super._string(a, b, sag, spacing)


## The picnic tables break (the north-east yard's: where the double-wide is).
func _picnic(at: Vector3, yaw: float, parent: Node) -> void:
	if at.is_equal_approx(Vector3(38, 0, -74.5)):
		return
	var sb := _tprop("PicnicTable%d" % _id("picnic"), "picnic", at, Vector3(4.6, 1.9, 4.0), 2.2, parent, {"hp": 40.0, "ram_damage": 1.5, "debris": 10, "debris_color": Color(0.58, 0.42, 0.28), "debris_size": 0.7}, yaw)
	sb.set_meta("surface", "wood")
	_add(sb, _box(Vector3(4.6, 0.18, 1.8)), wood, Transform3D(Basis.IDENTITY, Vector3(0, 1.85, 0)))
	for s: float in [-1.0, 1.0]:
		_add(sb, _box(Vector3(4.6, 0.16, 0.7)), wood, Transform3D(Basis.IDENTITY, Vector3(0, 1.05, s * 1.6)))
		for e: float in [-1.6, 1.6]:
			_rod(sb, Vector3(e, 0, s * 1.7), Vector3(e, 1.8, s * 0.2), 0.09, wood)
	_add(sb, _box(Vector3(2.0, 0.02, 1.2)), charred, Transform3D(Basis.IDENTITY, Vector3(0.8, 1.95, -0.1)))
	sb.add_to_group("tp_picnic", true)


## The grills break (fire and coals); five carry the golden C.
func _grill(at: Vector3, parent: Node) -> void:
	var gi := GOLDEN.find(at)
	var sb := _tprop("Grill%d" % _id("grill"), "grill", at, Vector3(2.1, 2.7, 2.1), 1.2, parent, {"hp": 30.0, "ram_damage": 1.5, "debris": 8, "debris_color": Color(0.1, 0.1, 0.11), "debris_size": 0.45})
	_add(sb, _sphere(1.15, 12), black_m, Transform3D(Basis.from_scale(Vector3(1, 0.62, 1)), Vector3(0, 1.9, 0)))
	_add(sb, _cyl(1.05, 0.08), coal_m, Transform3D(Basis.IDENTITY, Vector3(0, 2.25, 0)))
	_add(sb, _sphere(1.12, 12), black_m, Transform3D(Basis(Vector3.RIGHT, -0.9) * Basis.from_scale(Vector3(1, 0.5, 1)), Vector3(0, 2.6, 0.9)))
	for k in 3:
		var a := TAU * k / 3.0
		_rod(sb, Vector3(cos(a) * 0.95, 0, sin(a) * 0.95), Vector3(cos(a) * 0.6, 1.6, sin(a) * 0.6), 0.06, black_m)
	if gi >= 0:
		_golden(sb, gi, Vector3(0, 1.85, -1.17), 1.25)
	sb.add_to_group("tp_grills", true)


## The golden C: a gold flame emblem on the front, a gold ring round it.
func _golden(sb: Node, i: int, emblem_at: Vector3, ring_r: float) -> void:
	sb.set_meta("golden", i)
	_add(sb, _cyl(0.42, 0.06), gold_m, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), emblem_at), "Emblem")
	var l := Label3D.new()
	l.name = "GoldenC"
	l.text = "C"
	l.font_size = 96
	l.pixel_size = 0.008
	l.outline_size = 12
	l.modulate = Color(0.55, 0.12, 0.02)
	l.transform = Transform3D(Basis(Vector3.UP, PI), emblem_at + Vector3(0, 0, -0.05))
	sb.add_child(l)
	var tm := TorusMesh.new()
	tm.inner_radius = ring_r
	tm.outer_radius = ring_r + 0.1
	_add(sb, tm, gold_m, Transform3D(Basis.IDENTITY, Vector3(0, 0.08, 0)), "GoldRing")


## The industrial-size grills by the double-wide (a box grill on a cart).
func _big_grill(at: Vector3, yaw: float, parent: Node) -> void:
	var sb := _tprop("Grill%d" % _id("grill"), "grill", at, Vector3(3.2, 2.4, 1.8), 1.8, parent, {"hp": 45.0, "ram_damage": 1.0, "debris": 10, "debris_color": Color(0.12, 0.12, 0.13), "debris_size": 0.55}, yaw)
	_add(sb, _box(Vector3(3.0, 1.0, 1.6)), black_m, Transform3D(Basis.IDENTITY, Vector3(0, 1.5, 0)))
	_add(sb, _box(Vector3(2.8, 0.06, 1.4)), coal_m, Transform3D(Basis.IDENTITY, Vector3(0, 2.02, 0)))
	_add(sb, _box(Vector3(3.0, 0.15, 1.6)), steel, Transform3D(Basis(Vector3.RIGHT, -0.6), Vector3(0, 2.4, 0.95)))
	_add(sb, _box(Vector3(0.6, 0.06, 1.4)), steel, Transform3D(Basis.IDENTITY, Vector3(1.8, 1.7, 0)))
	for sx: float in [-1.3, 1.3]:
		for sz: float in [-0.6, 0.6]:
			_rod(sb, Vector3(sx, 0.3, sz), Vector3(sx, 1.0, sz), 0.07, steel)
			_add(sb, _cyl(0.22, 0.12), black_m, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(sx, 0.22, sz)))
	_add(sb, _cyl(0.18, 1.6), black_m, Transform3D(Basis.IDENTITY, Vector3(-1.2, 2.6, -0.5)))
	sb.add_to_group("tp_grills", true)


## The coolers break (ice on the ground: slippery for a while).
func _cooler(at: Vector3, yaw: float, col: Color, parent: Node) -> void:
	var sb := _tprop("Cooler%d" % _id("cooler"), "cooler", at, Vector3(1.5, 1.1, 0.95), 0.9, parent, {"hp": 15.0, "ram_damage": 3.0, "debris": 6, "debris_color": col, "debris_size": 0.35}, yaw)
	_add(sb, _box(Vector3(1.5, 0.9, 0.95)), _mat(col, 0.5), Transform3D(Basis.IDENTITY, Vector3(0, 0.45, 0)))
	_add(sb, _box(Vector3(1.56, 0.22, 1.0)), _mat(Color(0.95, 0.95, 0.93), 0.6), Transform3D(Basis.IDENTITY, Vector3(0, 1.0, 0)))
	_add(sb, _box(Vector3(0.9, 0.08, 0.12)), _mat(Color(0.2, 0.2, 0.2), 0.6), Transform3D(Basis.IDENTITY, Vector3(0, 1.17, 0)))


## The lawn chairs: light, they go flying when you hit them.
func _chair(at: Vector3, yaw: float, col: Color, parent: Node, melted := true) -> void:
	var sb := _tprop("LawnChair%d" % _id("chair"), "chair", at, Vector3(1.4, 1.0, 1.4), 0.8, parent, {"hp": 1.0, "effect": "fly"}, yaw)
	var m := _mat(col, 0.45)
	var droop := 0.35 if melted else 0.0
	_add(sb, _box(Vector3(1.3, 0.12, 1.3)), m, Transform3D(Basis(Vector3.RIGHT, droop * 0.4), Vector3(0, 0.75 - droop * 0.3, 0)))
	_add(sb, _box(Vector3(1.3, 1.2, 0.12)), m, Transform3D(Basis(Vector3.RIGHT, -0.25 - droop), Vector3(0, 1.25 - droop, 0.65)))
	for sx: float in [-0.55, 0.55]:
		for sz: float in [-0.55, 0.55]:
			_rod(sb, Vector3(sx, 0, sz), Vector3(sx, 0.72 - droop * (0.6 if sz > 0.0 else 0.1), sz), 0.05, m)


## Where the weapon crate that sat in the maintenance shed's spot goes.
func _pickups(g0: Node) -> void:
	super._pickups(g0)
	var shed := Rect2(-61.5, -73.5, 17, 7)
	for p in g0.get_node("Pickups").get_children():
		var q := (p as Node3D).position
		if shed.has_point(Vector2(q.x, q.z)):
			(p as Node3D).position = Vector3(-41, 0, -75.5)


## The arena's routes, with: the double-wide's corner and the north-west
## yard's spur moved (the double-wide and the maintenance shed sit there),
## the pool's way through the basin closed till it's drained, the
## Maintenance Yard, the tunnel (opened by the shed or the Great Barbecue).
func _navs(g0: Node) -> void:
	super._navs(g0)
	var g := g0.get_node("Nav")
	(g.get_node("Nav_ryE") as Node3D).position = Vector3(27, 0, -68)
	(g.get_node("Nav_nwN") as Node3D).position = Vector3(-41, 0, -75.5)
	(g.get_node("Nav_nwW") as Node).set_meta("links", PackedStringArray(["rw0", "bw-52", "myC"]))
	for id in ["poEm", "poF", "poWm"]:
		var m := g.get_node("Nav_" + id) as Node
		m.remove_from_group("battle_nav")
		m.add_to_group("tour_nav_later", true)
		m.set_meta("tour_set", "pool")
		m.set_meta("no_spawn", true)
	_nav("myC", Vector3(-67, 0, -69.5), ["nwW"], g)
	_nav("tE0", Vector3(76, 0, -70), ["neE", "be-52"], g)
	var wy := func(x: float) -> float: return -(x + 60.0) * 5.2 / 14.0
	var ey := func(x: float) -> float: return TY + (x - 56.0) * 5.2 / 14.0
	var later := {
		"tW1b": [Vector3(-59, wy.call(-59.0), T_Z), ["myC", "tW1a"]],
		"tW1a": [Vector3(-52, wy.call(-52.0), T_Z), ["tF0"]],
		"tF0": [Vector3(-40, TY, T_Z), ["tF1"]],
		"tF1": [Vector3(-12, TY, T_Z), ["tF2"]],
		"tF2": [Vector3(18, TY, T_Z), ["tF3"]],
		"tF3": [Vector3(50, TY, T_Z), ["tE1a"]],
		"tE1a": [Vector3(62, ey.call(62.0), T_Z), ["tE1b"]],
		"tE1b": [Vector3(69, ey.call(69.0), T_Z), ["tE0"]],
	}
	for id in later:
		_nav_later(id, later[id][0], later[id][1], "tunnel", g)


# ---------------------------------------------------------------- Lot 13
## Eliza's double-wide: up on blocks over the crawlspace, skirting round
## it, the porch on its four supports, the support system (a jack).
func _double_wide(g0: Node) -> void:
	var g := _group("DoubleWide", g0)
	var d := DW
	var c := Vector3(d.get_center().x, 0, d.get_center().y)
	var h := DW_TOP - DW_Y
	var siding := _tex_mat(Color(0.86, 0.8, 0.62), "planks", 0.3, 0.85)
	var green := _mat(Color(0.22, 0.42, 0.3), 0.7)
	# The body (a solid box: its underside is the crawlspace's ceiling).
	_solid_box("DWBody", Vector3(d.size.x, h, d.size.y), _at(c + Vector3.UP * (DW_Y + h * 0.5)), siding, g, "metal")
	_solid_box("DWRoof", Vector3(d.size.x + 0.4, 0.35, d.size.y + 0.4), _at(c + Vector3.UP * (DW_TOP + 0.17)), roof_m, g, "metal")
	_bx(Vector3(d.size.x + 0.05, 0.4, d.size.y + 0.05), green, _at(c + Vector3.UP * (DW_Y + 0.6)))
	_bx(Vector3(d.size.x + 0.05, 0.3, d.size.y + 0.05), trim, _at(c + Vector3.UP * (DW_TOP - 0.2)))
	# Windows (lit), the front door onto the porch, an awning over it.
	for x: float in [33.5, 37.5, 46.5, 50.5]:
		_bx(Vector3(2.4, 1.6, 0.1), trim, _at(Vector3(x, DW_Y + 2.3, d.end.y + 0.02)))
		_bx(Vector3(2.1, 1.3, 0.14), _glow(Color(1.0, 0.7, 0.4), 1.4), _at(Vector3(x, DW_Y + 2.3, d.end.y + 0.03)))
	for z: float in [-78.5, -74.5]:
		_bx(Vector3(0.14, 1.3, 2.1), _glow(Color(1.0, 0.7, 0.4), 1.2), _at(Vector3(d.position.x - 0.03, DW_Y + 2.3, z)))
	_bx(Vector3(1.5, 2.6, 0.14), _mat(Color(0.45, 0.22, 0.12), 0.7), _at(Vector3(42, DW_Y + 1.3, d.end.y + 0.04)))
	_bx(Vector3(0.12, 0.12, 0.2), gold_m, _at(Vector3(42.5, DW_Y + 1.3, d.end.y + 0.14)))
	for k in 7:
		_bx(Vector3(1.0, 0.1, 2.0), _mat([Color(0.45, 0.25, 0.12), Color(0.95, 0.88, 0.75)][k % 2], 0.8), Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(39.0 + k * 1.0, DW_Y + 3.4, d.end.y + 1.0)))
	_light("DWPorchLight", Vector3(42, DW_Y + 3.0, d.end.y + 2.0), Color(1.0, 0.75, 0.45), 1.2, 9.0, g)
	# Lot 13 and Eliza's sign on the roof: a coffee mug (made up).
	_sign("LOT 13", Vector3(36.5, DW_Y + 3.6, d.end.y + 0.1), Vector3(0, 0, 1), 60, Color(0.98, 0.92, 0.75), g)
	_cy(1.2, 1.8, _mat(Color(0.95, 0.94, 0.9), 0.5), _at(Vector3(47, DW_TOP + 1.25, -77)), -1.0, 16)
	_cy(1.22, 0.4, _mat(Color(0.35, 0.18, 0.08), 0.6), _at(Vector3(47, DW_TOP + 1.6, -77)), -1.0, 16)
	var handle := TorusMesh.new()
	handle.inner_radius = 0.4
	handle.outer_radius = 0.6
	parts.part(handle, _mat(Color(0.95, 0.94, 0.9), 0.5), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(48.35, DW_TOP + 1.25, -77)))
	_bx(Vector3(7.0, 1.3, 0.2), _mat(Color(0.35, 0.18, 0.08), 0.6), _at(Vector3(40, DW_TOP + 1.0, -76)))
	_sign("ELIZA'S", Vector3(40, DW_TOP + 1.0, -75.85), Vector3(0, 0, 1), 110, Color(1.0, 0.85, 0.6), g)
	# Patio lights along the front.
	_string(Vector3(d.position.x, DW_TOP - 0.3, d.end.y + 0.2), Vector3(d.end.x, DW_TOP - 0.3, d.end.y + 0.2), 0.5, 1.2)
	# The crawlspace: piers, pipes, junk, a dim work light; the toolbox
	# (the weapon cache) at the far west end.
	for x: float in [34.5, 40.0, 45.5, 50.5]:
		for z: float in [-78.5, -74.6]:
			_solid_box("DWPier", Vector3(0.7, DW_Y, 0.7), _at(Vector3(x, DW_Y * 0.5, z)), _tex_mat(Color(0.55, 0.53, 0.5), "stone", 0.25), g, "concrete")
	var pipe := _mat(Color(0.55, 0.4, 0.28), 0.6, 0.6)
	var pvc := _mat(Color(0.88, 0.88, 0.85), 0.6)
	_beam(Vector3(52.8, 1.55, -76.6), Vector3(33.0, 1.55, -76.6), 0.12, pipe)
	_beam(Vector3(52.8, 1.25, -76.2), Vector3(33.5, 1.25, -76.2), 0.09, pvc)
	_beam(Vector3(33.0, 1.55, -76.6), Vector3(33.0, 1.55, -79.6), 0.12, pipe)
	_beam(Vector3(33.0, 1.55, -79.6), Vector3(33.0, 0.3, -79.6), 0.12, pipe)
	for x: float in [48.0, 42.5, 37.0]:
		_beam(Vector3(x, 1.55, -76.6), Vector3(x, DW_Y, -76.6), 0.08, pipe)
	_light("CrawlLight", Vector3(40, 1.6, -76.5), Color(1.0, 0.7, 0.4), 0.8, 9.0, g)
	_light("CrawlLight2", Vector3(33.5, 1.4, -78.5), Color(1.0, 0.7, 0.4), 0.7, 6.0, g)
	var tb := _tprop("Toolbox", "toolbox", Vector3(32.6, 0, -79.4), Vector3(1.4, 0.8, 0.7), 0.8, g, {"hp": 12.0, "ram_damage": 3.0, "debris": 6, "debris_color": Color(0.8, 0.12, 0.1), "debris_size": 0.3}, 0.3)
	_add(tb, _box(Vector3(1.4, 0.6, 0.7)), red_m, Transform3D(Basis.IDENTITY, Vector3(0, 0.3, 0)))
	_add(tb, _box(Vector3(1.0, 0.15, 0.1)), black_m, Transform3D(Basis.IDENTITY, Vector3(0, 0.72, 0)))
	_add(tb, _box(Vector3(1.42, 0.06, 0.72)), steel, Transform3D(Basis.IDENTITY, Vector3(0, 0.45, 0)))
	_item("InfernoTsunami", "inferno", Vector3(32.6, 0, -79.4), g, true)
	# The skirting: 12 panels (5 front, 3 back, 2 each end).
	var lattice := _mat(Color(0.92, 0.9, 0.84), 0.8)
	var slat := _mat(Color(0.7, 0.66, 0.58), 0.8)
	var panels: Array = []
	for i in 5:
		panels.append([Vector3(d.position.x + 2.2 + i * 4.4, 0, d.end.y - 0.08), 4.35, 0.0])
	for i in 3:
		panels.append([Vector3(d.position.x + d.size.x / 6.0 * (i * 2 + 1), 0, d.position.y + 0.08), d.size.x / 3.0 - 0.05, 0.0])
	for s: float in [-1.0, 1.0]:
		for i in 2:
			var x := d.position.x + 0.08 if s < 0.0 else d.end.x - 0.08
			panels.append([Vector3(x, 0, d.position.y + d.size.y * 0.25 * (i * 2 + 1)), d.size.y * 0.5 - 0.05, PI * 0.5])
	for pn in panels:
		var w: float = pn[1]
		var sk := _tprop("Skirting%d" % _id("skirting"), "skirting", pn[0], Vector3(w, DW_Y, 0.16), w * 0.5, g, {"hp": 18.0, "ram_damage": 3.0, "debris": 6, "debris_color": Color(0.9, 0.88, 0.8), "debris_size": 0.5}, pn[2])
		sk.set_meta("surface", "wood")
		_add(sk, _box(Vector3(w, DW_Y - 0.1, 0.12)), lattice, Transform3D(Basis.IDENTITY, Vector3(0, DW_Y * 0.5, 0)))
		var k := -w * 0.5 + 0.5
		while k < w * 0.5 - 0.3:
			_add(sk, _box(Vector3(0.1, 2.4, 0.04)), slat, Transform3D(Basis(Vector3.FORWARD, 0.7), Vector3(k, DW_Y * 0.5, 0.08)))
			_add(sk, _box(Vector3(0.1, 2.4, 0.04)), slat, Transform3D(Basis(Vector3.FORWARD, -0.7), Vector3(k, DW_Y * 0.5, -0.08)))
			k += 0.9
		sk.add_to_group("tp_skirting", true)
	# The porch: a deck on four supports (break two and it comes down).
	var deck := StaticBody3D.new()
	deck.name = "DWPorch"
	deck.position = Vector3(PORCH.get_center().x, PORCH_Y - 0.15, PORCH.get_center().y)
	deck.set_meta("surface", "wood")
	var dcs := CollisionShape3D.new()
	var dbs := BoxShape3D.new()
	dbs.size = Vector3(PORCH.size.x, 0.3, PORCH.size.y)
	dcs.shape = dbs
	deck.add_child(dcs)
	deck.add_child(_mi("Deck", _box(Vector3(PORCH.size.x, 0.3, PORCH.size.y)), plank))
	for x: float in [-5.9, 5.9]:
		deck.add_child(_mi("RailPost", _box(Vector3(0.15, 1.0, 0.15)), trim, _at(Vector3(x, 0.65, 1.35))))
	deck.add_child(_mi("Rail", _box(Vector3(PORCH.size.x, 0.12, 0.12)), trim, _at(Vector3(0, 1.1, 1.35))))
	deck.add_child(_mi("RailLow", _box(Vector3(PORCH.size.x, 0.1, 0.1)), trim, _at(Vector3(0, 0.6, 1.35))))
	deck.add_to_group("tp_porch", true)
	_own(deck, g)
	_chair(Vector3(46.0, PORCH_Y, -70.5), PI + 0.3, Color(0.3, 0.6, 0.35), g, false)
	for x: float in [36.6, 40.2, 43.8, 47.4]:
		var sp := _tprop("PorchSupport%d" % _id("porch_support"), "porch_support", Vector3(x, 0, PORCH.end.y - 0.4), Vector3(0.4, PORCH_Y - 0.3, 0.4), 0.4, g, {"hp": 30.0, "ram_damage": 2.0, "debris": 4, "debris_color": Color(0.6, 0.45, 0.3), "debris_size": 0.3})
		sp.set_meta("surface", "wood")
		_add(sp, _box(Vector3(0.36, PORCH_Y - 0.3, 0.36)), wood, _at(Vector3(0, (PORCH_Y - 0.3) * 0.5, 0)))
		_add(sp, _box(Vector3(0.6, 0.2, 0.6)), _tex_mat(Color(0.55, 0.53, 0.5), "stone", 0.25), _at(Vector3(0, 0.1, 0)))
		sp.add_to_group("tp_porch_support", true)
	# Industrial-size grills either side of the porch.
	_big_grill(Vector3(33.2, 0, -69.8), 0.0, g)
	_big_grill(Vector3(50.6, 0, -69.8), 0.0, g)
	_cylinder(Vector3(54.4, 0, -73.6), g)
	# The trailer support system: a big hydraulic jack under the east end.
	var js := _tprop("SupportSystem", "dw_support", Vector3(55.4, 0, -80.0), Vector3(1.8, 2.6, 1.8), 1.2, g, {"hp": 90.0, "explosive_only": true, "effect": "keep", "debris": 10, "debris_color": Color(0.95, 0.75, 0.1), "debris_size": 0.45})
	_add(js, _box(Vector3(1.8, 0.5, 1.8)), safety, _at(Vector3(0, 0.25, 0)))
	_add(js, _cyl(0.45, 1.6), safety, _at(Vector3(0, 1.2, 0)))
	_add(js, _cyl(0.3, 1.0), _mat(Color(0.8, 0.82, 0.85), 0.25, 0.9), _at(Vector3(0, 2.2, 0)))
	_add(js, _box(Vector3(1.2, 0.2, 1.2)), steel, _at(Vector3(0, 2.6, 0)))
	_rod(js, Vector3(0.8, 0.5, 0), Vector3(1.6, 1.4, 0), 0.06, steel)
	_beam(Vector3(55.4, 2.7, -80.0), Vector3(53.0, 2.1, -80.0), 0.15, steel)
	_sign("TRAILER SUPPORT SYSTEM", Vector3(55.4, 3.2, -78.9), Vector3(0, 0, 1), 36, Color(1.0, 0.85, 0.3), g)


# ---------------------------------------------------------------- the smoker
## The giant industrial smoker (a TourProp that the level's script arms):
## the firebox, the barrel, the stack, the lid (Secret 3 opens it), the
## pressure gauge (the ventilation units), the hatch beside it.
func _smoker(g0: Node) -> void:
	var g := _group("Smoker", g0)
	var sb := _tprop("IndustrialSmoker", "smoker", SMOKER, Vector3(8, 3.6, 4), 4.5, g, {"hits_needed": 1, "explosive_only": true, "effect": "keep", "debris": 14, "debris_color": Color(0.12, 0.12, 0.13), "debris_size": 0.7}, 0.0, "res://scripts/battle/tour/trailer_park_smoker.gd")
	sb.add_to_group("tp_smoker", true)
	var dark := _mat(Color(0.1, 0.1, 0.11), 0.4, 0.7)
	_add(sb, _box(Vector3(8.2, 0.4, 3.0)), steel, _at(Vector3(0, 0.75, 0)))
	for sx: float in [-2.5, 2.5]:
		for sz: float in [-1.6, 1.6]:
			_add(sb, _cyl(0.55, 0.4), black_m, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(sx, 0.55, sz)))
	_add(sb, _cyl(1.3, 5.5, -1.0, 20), dark, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.75, 2.2, 0)))
	_add(sb, _box(Vector3(2.0, 2.4, 2.4)), dark, _at(Vector3(-3.0, 2.0, 0)))
	_add(sb, _box(Vector3(1.2, 1.1, 0.1)), _mat(Color(0.2, 0.2, 0.22), 0.5, 0.7), _at(Vector3(-3.0, 1.8, 1.24)), "FireboxDoor")
	_add(sb, _box(Vector3(0.9, 0.3, 0.05)), coal_m, _at(Vector3(-3.0, 1.35, 1.27)))
	_add(sb, _cyl(0.32, 3.4), dark, _at(Vector3(3.0, 4.6, 0)))
	_add(sb, _cyl(0.5, 0.3), dark, _at(Vector3(3.0, 6.35, 0)))
	_add(sb, _cyl(0.25, 2.4), dark, _at(Vector3(-3.0, 4.2, -0.6)))
	# The lid (hinged at the back): Secret 3 lifts it.
	var lid := Node3D.new()
	lid.name = "LidPivot"
	lid.position = Vector3(0.75, 3.35, -1.0)
	lid.add_to_group("tp_smoker_lid", true)
	sb.add_child(lid)
	lid.add_child(_mi("Lid", _box(Vector3(5.2, 0.25, 2.1)), _mat(Color(0.16, 0.16, 0.17), 0.4, 0.7), _at(Vector3(0, 0.1, 1.0))))
	lid.add_child(_mi("Handle", _box(Vector3(2.0, 0.12, 0.12)), steel, _at(Vector3(0, 0.15, 2.15))))
	# The pressure gauge: dial, green/amber/red, the needle (the script
	# turns it as the ventilation units go).
	var gauge := Node3D.new()
	gauge.name = "Gauge"
	gauge.position = Vector3(1.6, 2.9, 1.42)
	sb.add_child(gauge)
	gauge.add_child(_mi("Dial", _cyl(0.55, 0.1, -1.0, 20), _mat(Color(0.95, 0.95, 0.9), 0.5), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)))
	gauge.add_child(_mi("Rim", _cyl(0.6, 0.08, -1.0, 20), steel, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, -0.03))))
	for k in 3:
		var a := 1.0 - k * 0.8
		gauge.add_child(_mi("Zone", _box(Vector3(0.28, 0.12, 0.02)), _mat([Color(0.2, 0.8, 0.3), Color(1.0, 0.75, 0.1), Color(0.95, 0.12, 0.08)][k], 0.5, 0.0, 0.8), Transform3D(Basis(Vector3.BACK, a), Vector3(-sin(a), cos(a), 0) * 0.38 + Vector3(0, 0, 0.06))))
	var needle := Node3D.new()
	needle.name = "Needle"
	needle.position = Vector3(0, 0, 0.08)
	needle.rotation.z = 1.2
	needle.add_to_group("tp_smoker_needle", true)
	gauge.add_child(needle)
	needle.add_child(_mi("Hand", _box(Vector3(0.05, 0.45, 0.02)), _mat(Color(0.1, 0.1, 0.1), 0.5), _at(Vector3(0, 0.2, 0))))
	var l := _label("INDUSTRIAL SMOKER", Vector3(0.75, 2.2, 1.33), Vector3(0, 0, 1), 40, Color(0.95, 0.85, 0.6), sb)
	l.double_sided = false
	var l2 := _label("DANGER: HIGH PRESSURE", Vector3(-3.0, 2.85, 1.22), Vector3(0, 0, 1), 22, Color(1.0, 0.3, 0.15), sb)
	l2.double_sided = false
	var smoke := Weapons.puffs(Color(0.2, 0.19, 0.19, 0.6), 24, 3.5, 1.0)
	smoke.name = "StackSmoke"
	smoke.direction = Vector3.UP
	smoke.spread = 12.0
	smoke.initial_velocity_min = 2.0
	smoke.initial_velocity_max = 3.5
	smoke.gravity = Vector3(0.6, 0.5, 0.2)
	smoke.position = Vector3(3.0, 6.6, 0)
	smoke.emitting = true
	sb.add_child(smoke)
	_light("SmokerGlow", SMOKER + Vector3(-3.0, 1.5, 2.6), Color(1.0, 0.45, 0.15), 1.4, 8.0, g)
	# Water Logged (Secret 3), by the firebox once the lid's up.
	_item("WaterLogged", "water", Vector3(SMOKER.x - 5.8, 0, SMOKER.z + 0.3), g, true)
	# The crater it leaves (shown by the Great Barbecue).
	var crater := _group("Crater", g)
	crater.visible = false
	crater.add_to_group("tp_crater", true)
	_own(_mi("Scorch", _cyl(13.0, 0.02, -1.0, 40), _mat(Color(0.05, 0.04, 0.04, 0.92), 0.95), _at(SMOKER + Vector3(-2, 0.03, 4))), crater)
	_own(_mi("Embers", _cyl(5.0, 0.02, -1.0, 32), _mat(Color(0.9, 0.3, 0.05), 0.6, 0.0, 1.6), _at(SMOKER + Vector3(0, 0.05, 3.2))), crater)
	for k in 10:
		var a := TAU * k / 10.0 + rng.randf_range(-0.2, 0.2)
		var r := rng.randf_range(6.0, 11.0)
		var q := SMOKER + Vector3(cos(a) * r, 0.1, sin(a) * r + 2.0)
		if E_HOLE.grow(1.0).has_point(Vector2(q.x, q.z)) or DW.grow(0.5).has_point(Vector2(q.x, q.z)):
			continue
		_own(_mi("Grate", _box(Vector3(rng.randf_range(0.8, 1.6), 0.06, rng.randf_range(0.6, 1.2))), steel, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3)), q)), crater)


# ---------------------------------------------------------------- Barbecue Row
## The north-east yard under the gantry's bridge and round the smoker:
## grills in two rows, the picnic table with the motor under it, propane,
## coolers, a chair, grease, two ventilation units, a sign.
func _barbecue_row(g0: Node) -> void:
	var g := _group("BarbecueRow", g0)
	for p: Vector3 in [Vector3(34, 0, -63.8), Vector3(40, 0, -63.8), Vector3(46, 0, -63.8), Vector3(40.5, 0, -55.0), Vector3(44.5, 0, -55.2), Vector3(68.5, 0, -80.0)]:
		_grill(p, g)
	_picnic(Vector3(42, 0, -59.0), 0.0, g)
	(g.get_child(g.get_child_count() - 1) as Node).set_meta("hides", "motor")
	_item("Motor", "motor", Vector3(42, 0, -59.0), g, true)
	for p: Vector3 in [Vector3(38.0, 0, -60.5), Vector3(46.2, 0, -58.0), Vector3(69.5, 0, -75.5), Vector3(74.5, 0, -74.8)]:
		_cylinder(p, g)
	_cooler(Vector3(34.6, 0, -59.8), 0.4, Color(0.2, 0.55, 0.3), g)
	_chair(Vector3(36.8, 0, -58.0), 2.4, Color(0.95, 0.3, 0.25), g)
	_vent("VentA", Vector3(33.5, 0, -55.5), 0.0, g)
	_vent("VentB", Vector3(72.5, 0, -78.0), PI * 0.5, g)
	_ebox(Vector3(68.0, 0, -74.6), 0.0, g)
	for p: Vector3 in [Vector3(37.4, 0, -62.0), Vector3(43.0, 0, -56.6), Vector3(70.8, 0, -77.2)]:
		_grease(p, g)
	var post := Vector3(30.0, 0, -59.0)
	_beam(post, post + Vector3.UP * 4.0, 0.1, steel)
	_bx(Vector3(4.2, 1.1, 0.12), _mat(Color(0.55, 0.12, 0.06), 0.6), _at(post + Vector3(0, 4.2, 0), PI * 0.5))
	_sign("BARBECUE ROW", post + Vector3(0.08, 4.2, 0), Vector3(1, 0, 0), 64, Color(1.0, 0.85, 0.5), g)
	_string(Vector3(36, ROOF_Y - 0.9, -54.6), Vector3(36, ROOF_Y - 0.9, -61.4), 0.5, 1.1)
	_string(Vector3(48, ROOF_Y - 0.9, -54.6), Vector3(48, ROOF_Y - 0.9, -61.4), 0.5, 1.1)


func _cylinder(at: Vector3, parent: Node) -> void:
	var sb := _tprop("Propane%d" % _id("propane"), "propane", at, Vector3(1.0, 1.5, 1.0), 0.6, parent, {"hp": 25.0, "ram_damage": 1.5, "debris": 6, "debris_color": Color(0.9, 0.9, 0.88), "debris_size": 0.3})
	_add(sb, _cyl(0.45, 1.1, -1.0, 14), white_m, _at(Vector3(0, 0.65, 0)))
	_add(sb, _sphere(0.45, 10), white_m, Transform3D(Basis.from_scale(Vector3(1, 0.5, 1)), Vector3(0, 1.2, 0)))
	_add(sb, _cyl(0.46, 0.15), red_m, _at(Vector3(0, 0.75, 0)))
	_add(sb, _cyl(0.3, 0.25), steel, _at(Vector3(0, 1.38, 0)))
	_add(sb, _cyl(0.1, 0.2), red_m, _at(Vector3(0, 1.55, 0)))
	_add(sb, _cyl(0.38, 0.12), steel, _at(Vector3(0, 0.06, 0)))
	sb.add_to_group("tp_propane", true)


## A damaged ventilation unit (four of them pressure the smoker).
func _vent(node_name: String, at: Vector3, yaw: float, parent: Node) -> void:
	var sb := _tprop(node_name, "vent", at, Vector3(2.4, 2.0, 2.0), 1.4, parent, {"hp": 60.0, "effect": "steam", "debris": 8, "debris_color": Color(0.7, 0.72, 0.74), "debris_size": 0.5}, yaw)
	var unit := _mat(Color(0.7, 0.72, 0.73), 0.4, 0.65)
	var grille := _mat(Color(0.18, 0.19, 0.2), 0.6, 0.6)
	_add(sb, _box(Vector3(2.4, 1.8, 2.0)), unit, _at(Vector3(0, 0.9, 0)))
	_add(sb, _cyl(0.75, 0.1), grille, _at(Vector3(0, 1.85, 0)))
	for k in 3:
		_add(sb, _box(Vector3(1.6, 0.08, 0.06)), grille, Transform3D(Basis(Vector3.FORWARD, 0.15 * (k - 1)), Vector3(0, 0.5 + k * 0.4, 1.02)))
	_add(sb, _box(Vector3(0.9, 0.7, 0.05)), _mat(Color(0.5, 0.52, 0.55), 0.5, 0.6), Transform3D(Basis(Vector3.FORWARD, 0.4), Vector3(0.6, 0.9, -1.05)))
	_add(sb, _box(Vector3(1.0, 0.3, 0.04)), _mat(Color(0.95, 0.15, 0.1), 0.6, 0.0, 0.6), _at(Vector3(0, 1.55, 1.03)))
	var l := _label("VENT", Vector3(0, 1.55, 1.06), Vector3(0, 0, 1), 30, Color(1, 1, 1), sb)
	l.double_sided = false
	# (smoke leaking out of it)
	var s := Weapons.puffs(Color(0.3, 0.29, 0.28, 0.45), 8, 2.2, 0.5)
	s.name = "Leak"
	s.direction = Vector3.UP
	s.initial_velocity_min = 1.0
	s.initial_velocity_max = 2.0
	s.gravity = Vector3(0.3, 0.4, 0)
	s.position = Vector3(0, 2.0, 0)
	s.emitting = true
	sb.add_child(s)
	sb.add_to_group("tp_vents", true)


func _ebox(at: Vector3, yaw: float, parent: Node) -> void:
	var sb := _tprop("ElectricalBox%d" % _id("electrical"), "electrical", at, Vector3(1.2, 1.8, 0.9), 1.0, parent, {"hp": 40.0, "effect": "sparks", "debris": 6, "debris_color": Color(0.5, 0.52, 0.55)}, yaw)
	_add(sb, _box(Vector3(1.2, 1.8, 0.9)), _mat(Color(0.5, 0.56, 0.52), 0.5, 0.6), _at(Vector3(0, 0.9, 0)))
	_add(sb, _box(Vector3(0.6, 0.6, 0.04)), _mat(Color(1.0, 0.85, 0.1), 0.5, 0.0, 0.6), _at(Vector3(0, 1.2, 0.47)))
	_add(sb, _box(Vector3(0.6, 0.6, 0.04)), _mat(Color(1.0, 0.85, 0.1), 0.5, 0.0, 0.6), _at(Vector3(0, 1.2, -0.47)))


## A grease puddle (you skid; a fire near it lights it).
func _grease(at: Vector3, parent: Node) -> void:
	var m := Marker3D.new()
	m.name = "Grease%d" % _id("grease")
	m.position = at
	m.add_to_group("tp_grease", true)
	_own(m, parent)
	m.add_child(_mi("Puddle", _cyl(1.3, 0.02, -1.0, 16), _mat(Color(0.22, 0.17, 0.06, 0.85), 0.05, 0.3), Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.75)), Vector3.UP * 0.03)))


## A picket fence section (breaks open a shortcut), `length` along its x.
func _fence(at: Vector3, yaw: float, length: float, parent: Node) -> void:
	var sb := _tprop("Fence%d" % _id("fence"), "fence", at, Vector3(length, 1.6, 0.25), length * 0.5, parent, {"hp": 25.0, "ram_damage": 3.0, "debris": 7, "debris_color": Color(0.86, 0.82, 0.72), "debris_size": 0.5}, yaw)
	sb.set_meta("surface", "wood")
	for y: float in [0.45, 1.15]:
		_add(sb, _box(Vector3(length, 0.12, 0.08)), picket_m, _at(Vector3(0, y, -0.06)))
	var x := -length * 0.5 + 0.12
	while x < length * 0.5:
		_add(sb, _box(Vector3(0.16, 1.5, 0.05)), picket_m, _at(Vector3(x, 0.75, 0.02)))
		x += 0.42
	for e: float in [-length * 0.5, length * 0.5]:
		_add(sb, _box(Vector3(0.2, 1.7, 0.2)), _mat(Color(0.7, 0.66, 0.56), 0.85), _at(Vector3(e, 0.85, 0)))
	sb.add_to_group("tp_fences", true)


## A garden shed (it collapses: a pickup inside, or one of the finds).
func _garden_shed(node_name: String, at: Vector3, yaw: float, col: Color, parent: Node, drop := "random") -> StaticBody3D:
	var sb := _tprop(node_name, "shed", at, Vector3(3.6, 3.0, 3.2), 2.0, parent, {"hp": 70.0, "drop": drop, "debris": 12, "debris_color": col, "debris_size": 0.6}, yaw)
	sb.set_meta("surface", "wood")
	_add(sb, _box(Vector3(3.6, 2.6, 3.2)), _tex_mat(col, "planks", 0.3, 0.85), _at(Vector3(0, 1.3, 0)))
	_add(sb, _box(Vector3(4.0, 0.2, 3.7)), _mat(Color(0.35, 0.25, 0.2), 0.8), Transform3D(Basis(Vector3.RIGHT, 0.18), Vector3(0, 2.85, 0)))
	_add(sb, _box(Vector3(1.4, 2.0, 0.06)), _mat(Color(0.95, 0.94, 0.9), 0.7), _at(Vector3(0, 1.0, 1.62)))
	_add(sb, _box(Vector3(0.1, 0.1, 0.1)), steel, _at(Vector3(0.5, 1.0, 1.67)))
	sb.add_to_group("tp_sheds", true)
	return sb


# ---------------------------------------------------------------- Maintenance Yard
func _maintenance_yard(g0: Node) -> void:
	var g := _group("MaintenanceYard", g0)
	# The fences round it (8 sections; the gap in the south side is the way in).
	for f: Array in [[Vector3(-77.25, 0, -64.0), 0.0, 3.5], [Vector3(-73.75, 0, -64.0), 0.0, 3.5], [Vector3(-66.25, 0, -64.0), 0.0, 3.5], [Vector3(-62.75, 0, -64.0), 0.0, 3.5],
			[Vector3(-61.0, 0, -74.4), PI * 0.5, 3.2], [Vector3(-61.0, 0, -65.6), PI * 0.5, 3.2], [Vector3(-74.5, 0, -76.3), 0.0, 3.0], [Vector3(-63.0, 0, -76.3), 0.0, 4.0]]:
		_fence(f[0], f[1], f[2], g)
	_vent("VentC", Vector3(-77.0, 0, -73.5), PI * 0.5, g)
	_vent("VentD", Vector3(-63.5, 0, -74.5), 0.0, g)
	_ebox(Vector3(-63.5, 0, -66.0), 0.0, g)
	_cylinder(Vector3(-74.5, 0, -71.0), g)
	_cylinder(Vector3(-71.2, 0, -66.4), g)
	var gs := _garden_shed("GardenShed1", Vector3(-77.0, 0, -67.2), PI * 0.5, Color(0.62, 0.72, 0.6), g, "")
	gs.set_meta("hides", "full_health")
	_item("ShedHealth", "full_health", Vector3(-77.0, 0, -67.2), g, true)
	# Tools and machinery (looks only, against the fences).
	var red := _mat(Color(0.8, 0.12, 0.08), 0.5)
	for p: Vector3 in [Vector3(-78.4, 0, -70.5), Vector3(-78.4, 0, -69.6)]:
		_bx(Vector3(0.5, 0.6, 0.35), red, _at(p + Vector3.UP * 0.3))
	_bx(Vector3(1.6, 0.9, 1.0), _mat(Color(0.2, 0.5, 0.2), 0.5, 0.3), _at(Vector3(-64.5, 0.45, -70.0)))
	_bx(Vector3(0.1, 0.9, 0.8), steel, Transform3D(Basis(Vector3.FORWARD, 0.6), Vector3(-63.4, 1.0, -70.0)))
	_bx(Vector3(1.2, 0.5, 0.5), red, _at(Vector3(-62.0, 0.25, -71.8)))
	_bx(Vector3(2.4, 0.1, 0.6), wood, Transform3D(Basis(Vector3.BACK, 1.2), Vector3(-61.6, 1.2, -73.4)))
	_sign("MAINTENANCE YARD", Vector3(-70.0, 2.6, -63.9), Vector3(0, 0, 1), 50, Color(1.0, 0.85, 0.3), g)
	_beam(Vector3(-72.2, 0, -64.0), Vector3(-72.2, 3.1, -64.0), 0.08, steel)
	_beam(Vector3(-67.8, 0, -64.0), Vector3(-67.8, 3.1, -64.0), 0.08, steel)
	_bx(Vector3(4.6, 0.7, 0.08), _mat(Color(0.15, 0.25, 0.4), 0.6), _at(Vector3(-70.0, 2.6, -64.0)))
	# The maintenance shed over the tunnel's mouth.
	var ms := _tprop("MaintenanceShed", "mshed", Vector3(W_HOLE.get_center().x, 0, T_Z), Vector3(16.0, 4.2, 5.6), 7.0, g, {"hp": 120.0, "debris": 18, "debris_color": Color(0.55, 0.6, 0.62), "debris_size": 0.9})
	var wall := _tex_mat(Color(0.6, 0.66, 0.68), "planks", 0.3, 0.8)
	_add(ms, _box(Vector3(16.0, 3.8, 5.6)), wall, _at(Vector3(0, 1.9, 0)))
	_add(ms, _box(Vector3(16.6, 0.3, 6.2)), _mat(Color(0.3, 0.32, 0.34), 0.6, 0.5), _at(Vector3(0, 3.95, 0)))
	for x: float in [-4.0, 4.0]:
		_add(ms, _box(Vector3(3.4, 3.0, 0.08)), _mat(Color(0.75, 0.62, 0.2), 0.6, 0.3), _at(Vector3(x, 1.5, 2.83)))
	_add(ms, _box(Vector3(0.08, 3.0, 3.6)), _mat(Color(0.4, 0.42, 0.44), 0.6, 0.4), _at(Vector3(-8.03, 1.5, 0)))
	var ml := _label("MAINTENANCE", Vector3(0, 3.4, 2.86), Vector3(0, 0, 1), 60, Color(0.12, 0.12, 0.14), ms)
	ml.double_sided = false
	ms.add_to_group("tp_mshed", true)
	# The hobbyist's shed behind the yard: a roll-up door, the workbench
	# bay in front, the prototype (shown when the door opens).
	var hs := _solid_box("HobbyShed", Vector3(8.0, 3.8, 4.5), _at(HOBBY + Vector3.UP * 1.9), _tex_mat(Color(0.5, 0.42, 0.55), "planks", 0.3, 0.85), g, "wood")
	hs.name = "HobbyShed"
	_bx(Vector3(8.6, 0.3, 5.1), _mat(Color(0.25, 0.2, 0.22), 0.7), Transform3D(Basis(Vector3.RIGHT, -0.12), HOBBY + Vector3(0, 4.0, 0)))
	var door := _mi("HobbyDoor", _box(Vector3(4.4, 3.2, 0.14)), _mat(Color(0.62, 0.64, 0.66), 0.5, 0.6), _at(HOBBY + Vector3(0, 1.6, 2.32)))
	door.add_to_group("tp_hobby_door", true)
	_own(door, g)
	var lock := _mi("HobbyLock", _box(Vector3(0.7, 0.7, 0.2)), _mat(Color(0.9, 0.2, 0.1), 0.5, 0.0, 1.0), _at(HOBBY + Vector3(0, 1.1, 2.45)))
	lock.add_to_group("tp_hobby_door", true)
	_own(lock, g)
	_sign("HOBBYIST  ·  KEEP OUT", HOBBY + Vector3(0, 3.5, 2.33), Vector3(0, 0, 1), 40, Color(1.0, 0.9, 0.6), g)
	_sign("BRING: MOTOR · TRANSMITTER · TIRE", HOBBY + Vector3(-2.9, 2.0, 2.33), Vector3(0, 0, 1), 18, Color(0.95, 0.95, 0.85), g)
	_bx(Vector3(1.6, 1.0, 0.8), wood, _at(HOBBY + Vector3(3.3, 0.5, 2.7)))
	_own(_mi("HobbyBay", _box(Vector3(BAY.size.x, 0.02, BAY.size.y)), _mat(Color(0.3, 0.8, 0.35, 0.4), 0.6), _at(Vector3(BAY.get_center().x, 0.03, BAY.get_center().y))), g)
	var prize := _group("HobbyPrize", g)
	prize.visible = false
	prize.add_to_group("tp_hobby_prize", true)
	var tarp := _mat(Color(0.3, 0.4, 0.3), 0.9)
	_own(_mi("Truck", _box(Vector3(2.6, 1.3, 3.4)), tarp, Transform3D(Basis(Vector3.UP, 0.15), HOBBY + Vector3(0, 1.3, 3.8))), prize)
	for s: float in [-1.0, 1.0]:
		for z: float in [2.6, 5.0]:
			_own(_mi("BigTire", _cyl(0.75, 0.6, -1.0, 14), black_m, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), HOBBY + Vector3(s * 1.5, 0.75, z))), prize)
	_label("CHILD SUPPORT", HOBBY + Vector3(0, 3.4, 4.2), Vector3(0, 0, 1), 64, Color(1.0, 0.8, 0.3), prize)


# ---------------------------------------------------------------- the tunnel
## The RC-sized service tunnel: down from under the maintenance shed,
## along under the north yards, up beside the smoker (under a hatch).
func _tunnel(g0: Node) -> void:
	var g := _group("ServiceTunnel", g0)
	var conc := _tex_mat(Color(0.5, 0.49, 0.47), "stone", 0.2)
	var x0 := W_HOLE.end.x
	var x1 := E_HOLE.position.x
	_floor("TunnelFloor", Rect2(x0, T_Z - 2.0, x1 - x0, 4.0), TY, conc, g, "concrete", 1.0)
	_kicker("TunnelRampW", Vector3(x0, TY, T_Z), PI * 0.5, W_HOLE.size.x, 4.0, -TY, conc, g, 0.0, "concrete")
	_kicker("TunnelRampE", Vector3(x1, TY, T_Z), -PI * 0.5, E_HOLE.size.x, 4.0, -TY, conc, g, 0.0, "concrete")
	var wh := -2.06 - TY + 1.0
	for s: float in [-1.0, 1.0]:
		_solid_box("TunnelWall", Vector3(E_HOLE.end.x - W_HOLE.position.x, wh, 0.5), _at(Vector3((W_HOLE.position.x + E_HOLE.end.x) * 0.5, TY - 1.0 + wh * 0.5, T_Z + s * 2.25)), conc, g, "concrete")
	# Pipes along it, lamps, arrows.
	var pipe := _mat(Color(0.3, 0.45, 0.6), 0.6, 0.5)
	for s: float in [-1.0, 1.0]:
		_beam(Vector3(x0, -2.6, T_Z + s * 1.85), Vector3(x1, -2.6, T_Z + s * 1.85), 0.12, pipe)
	var x := x0 + 6.0
	while x < x1:
		_bx(Vector3(0.8, 0.15, 0.1), _glow(Color(1.0, 0.85, 0.5), 2.5), _at(Vector3(x, -2.45, T_Z - 1.95)))
		x += 8.0
	for lx: float in [x0 + 10.0, -10.0, 20.0, x1 - 10.0]:
		_light("TunnelLight", Vector3(lx, -2.8, T_Z), Color(1.0, 0.85, 0.6), 1.2, 16.0, g)
	_item("TunnelHealth", "full_health", Vector3(4.0, TY, T_Z), g)
	# The mouths: curbs along the sides (and across the deep end).
	for h: Rect2 in [W_HOLE, E_HOLE]:
		for s: float in [-1.0, 1.0]:
			_solid_box("MouthCurb", Vector3(h.size.x, 0.5, 0.5), _at(Vector3(h.get_center().x, 0.25, T_Z + s * 2.25)), safety, g, "concrete")
	_solid_box("MouthCurb", Vector3(0.5, 0.5, 5.0), _at(Vector3(W_HOLE.end.x + 0.25, 0.25, T_Z)), safety, g, "concrete")
	_solid_box("MouthCurb", Vector3(0.5, 0.5, 5.0), _at(Vector3(E_HOLE.position.x - 0.25, 0.25, T_Z)), safety, g, "concrete")
	# The hatch over the east mouth (the shed or the Great Barbecue opens it).
	var hatch := _solid_box("TunnelHatch", Vector3(E_HOLE.size.x, 0.12, E_HOLE.size.y), _at(Vector3(E_HOLE.get_center().x, -0.02, T_Z)), _tex_mat(Color(0.42, 0.44, 0.46), "asphalt", 0.5, 0.55, 0.6), g, "metal")
	hatch.add_to_group("tp_hatch", true)
	for k in 6:
		hatch.add_child(_mi("Stripe", _box(Vector3(0.6, 0.02, 3.8)), safety, _at(Vector3(-6.0 + k * 2.4, 0.07, 0))))
	var hl := _label("UTILITY", Vector3(0, 0.1, 0), Vector3(0, 1, 0), 120, Color(0.1, 0.1, 0.1), hatch)
	hl.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.09, 0))


# ---------------------------------------------------------------- the pool
## The pool filled (deadly): the above-ground wall round it (three sections
## break: it drains), the water, toys; the drainage cover in the basin
## (hidden till it's drained), plate 4/8 and the Fireproof Shield under it.
func _pool_tour(g0: Node) -> void:
	var g := _group("PoolTour", g0)
	var p := POOL
	var vinyl := _mat(Color(0.35, 0.62, 0.85), 0.5)
	var cap := _mat(Color(0.92, 0.92, 0.9), 0.6)
	var water := _mat(Color(0.12, 0.42, 0.6, 0.78), 0.05, 0.2)
	var wm := _mi("PoolWater", _box(Vector3(p.size.x, 0.1, p.size.y)), water, _at(Vector3(p.get_center().x, -0.45, p.get_center().y)))
	wm.add_to_group("tp_pool_water", true)
	_own(wm, g)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.6
	ring.outer_radius = 1.1
	var toy := _mi("PoolRing", ring, _mat(Color(1.0, 0.4, 0.5), 0.5), _at(Vector3(-58, -0.35, 47)))
	toy.add_to_group("tp_pool_water", true)
	_own(toy, g)
	var duck := _mi("PoolDuck", _sphere(0.9, 10), _mat(Color(1.0, 0.85, 0.15), 0.5), Transform3D(Basis.from_scale(Vector3(1, 0.7, 1.3)), Vector3(-47, -0.2, 54)))
	duck.add_to_group("tp_pool_water", true)
	_own(duck, g)
	var lethal := Area3D.new()
	lethal.name = "PoolWaterLethal"
	lethal.set_script(load("res://scripts/battle/battle_hazard.gd"))
	lethal.set("kind", "lethal")
	lethal.set("extent", Vector3(p.size.x * 0.5, 2.0, p.size.y * 0.5))
	lethal.position = Vector3(p.get_center().x, -2.7, p.get_center().y)
	lethal.add_to_group("tp_pool_lethal", true)
	_own(lethal, g)
	# The wall: solid where it doesn't break; the gap for the diving board.
	var h := 1.2
	for r: Array in [[Vector3(-64, 0, p.position.y - 0.25), 12.0, 0.0], [Vector3(-45, 0, p.position.y - 0.25), 18.0, 0.0],
			[Vector3(-64, 0, p.end.y + 0.25), 12.0, 0.0], [Vector3(-42, 0, p.end.y + 0.25), 12.0, 0.0]]:
		var sb := _solid_box("PoolRim", Vector3(r[1], h, 0.5), _at(r[0] + Vector3.UP * h * 0.5), vinyl, g, "metal")
		sb.add_child(_mi("Cap", _box(Vector3(float(r[1]) + 0.1, 0.12, 0.7)), cap, _at(Vector3(0, h * 0.5, 0))))
	var walls := [["PoolWallW", Vector3(p.position.x - 0.25, 0, p.get_center().y), p.size.y + 1.0, PI * 0.5],
		["PoolWallE", Vector3(p.end.x + 0.25, 0, p.get_center().y), p.size.y + 1.0, PI * 0.5],
		["PoolWallS", Vector3(-53, 0, p.end.y + 0.25), 10.0, 0.0]]
	for w in walls:
		var ln: float = w[2]
		var sb := _tprop(w[0], "pool_wall", w[1], Vector3(ln, h, 0.5), ln * 0.5, g, {"hp": 70.0, "debris": 14, "debris_color": Color(0.35, 0.62, 0.85), "debris_size": 0.6}, w[3])
		_add(sb, _box(Vector3(ln, h, 0.5)), vinyl, _at(Vector3(0, h * 0.5, 0)))
		_add(sb, _box(Vector3(ln + 0.1, 0.12, 0.7)), cap, _at(Vector3(0, h, 0)))
		for k in int(ln / 2.5):
			_add(sb, _box(Vector3(0.12, h, 0.56)), _mat(Color(0.9, 0.9, 0.92), 0.4, 0.5), _at(Vector3(-ln * 0.5 + 1.25 + k * 2.5, h * 0.5, 0)))
		_add(sb, _box(Vector3(1.8, 0.5, 0.04)), _mat(Color(0.95, 0.15, 0.1), 0.6), _at(Vector3(0, 0.65, 0.28)))
		sb.add_to_group("tp_pool_walls", true)
	# The drainage cover (only there once it's drained).
	var dc := _tprop("DrainCover", "drain_cover", Vector3(p.get_center().x, POOL_Y, p.get_center().y), Vector3(2.2, 0.35, 2.2), 1.2, g, {"hp": 99999.0, "ram_damage": 4.0, "debris": 8, "debris_color": Color(0.3, 0.32, 0.34), "debris_size": 0.4})
	_add(dc, _box(Vector3(2.2, 0.3, 2.2)), steel, _at(Vector3(0, 0.15, 0)))
	for k in 5:
		_add(dc, _box(Vector3(2.0, 0.06, 0.12)), black_m, _at(Vector3(0, 0.31, -0.8 + k * 0.4)))
	dc.collision_layer = 0
	dc.visible = false
	dc.add_to_group("tp_drain", true)
	_item("Plate4", "plate", Vector3(p.get_center().x, POOL_Y, p.get_center().y), g, true, 4)
	_item("FireproofShield", "fireproof", Vector3(p.get_center().x + 4.0, POOL_Y, p.get_center().y), g, true)
	# Round the pool: chairs, a grill (golden), propane, the pump's electrics.
	_chair(Vector3(-66, 0, 65.5), 0.4, Color(0.3, 0.75, 0.75), g)
	_chair(Vector3(-34, 0, 54), -1.4, Color(0.95, 0.55, 0.3), g)
	_grill(Vector3(-41.5, 0, 66), g)
	_cylinder(Vector3(-68, 0, 66), g)
	_ebox(Vector3(-33.5, 0, 66.5), PI, g)


# ---------------------------------------------------------------- the yards
## The common, the east yard (the garden shed with the tire), the yards
## south.
func _yards_tour(g0: Node) -> void:
	var g := _group("YardsTour", g0)
	# The common, south of the Fire Walk: a table, a grill, propane.
	_picnic(Vector3(0, 0, 19.0), 0.0, g)
	_grill(Vector3(-12.5, 0, 19.5), g)
	_cylinder(Vector3(-29.5, 0, 19.5), g)
	# The east yard: the garden shed (the oversized tire), its fence, a
	# golden grill, the electrics.
	var ts := _garden_shed("GardenShed2", Vector3(54, 0, 25.5), PI * 0.5, Color(0.75, 0.6, 0.45), g, "")
	ts.set_meta("hides", "tire")
	_item("Tire", "tire", Vector3(54, 0, 25.5), g, true)
	_fence(Vector3(54, 0, 21.5), 0.0, 4.0, g)
	_fence(Vector3(54, 0, 29.5), 0.0, 4.0, g)
	_grill(Vector3(54, 0, 33.5), g)
	_ebox(Vector3(72.5, 0, 33.0), PI, g)
	# The yards south: a shed, tables, a golden grill, propane, a chair,
	# the fence along the tower ramp.
	_garden_shed("GardenShed3", Vector3(30, 0, 46.5), 0.0, Color(0.6, 0.66, 0.78), g, "health")
	_picnic(Vector3(36, 0, 45.5), 0.1, g)
	_picnic(Vector3(28, 0, 39.5), -0.05, g)
	_grill(Vector3(43, 0, 45), g)
	_cylinder(Vector3(44, 0, 42.4), g)
	_chair(Vector3(39.5, 0, 42.2), 0.9, Color(0.9, 0.85, 0.3), g)
	_ebox(Vector3(46.5, 0, 48.5), 0.0, g)
	_fence(Vector3(28, 0, 49.4), 0.0, 4.0, g)
	_fence(Vector3(32, 0, 49.4), 0.0, 4.0, g)
	_garden_shed("GardenShed4", Vector3(-29, 0, 55), 0.0, Color(0.78, 0.7, 0.55), g, "weapon")
	# The transmitter, under Trailer 7's fallen roof (the burned shell).
	_item("Transmitter", "transmitter", Vector3(-61, 0.05, WROW[3]), g)


## Lot numbers on the trailers' front doors (Trailer 7: the burned shell).
func _lots(g0: Node) -> void:
	var g := _group("Lots", g0)
	var lots := [[-1.0, WROW[0], 1], [1.0, EROW[0], 2], [-1.0, WROW[1], 3], [1.0, EROW[1], 4], [-1.0, WROW[2], 5], [1.0, EROW[2], 6], [-1.0, WROW[3], 7]]
	for l in lots:
		var s: float = l[0]
		var z: float = l[1]
		var at := Vector3(s * 49.8, 5.0, z + 3.4)
		_bx(Vector3(0.08, 0.8, 1.5), _mat(Color(0.95, 0.94, 0.9), 0.6), _at(at - Vector3(s * 0.02, 0, 0)))
		_sign("%d" % int(l[2]), at - Vector3(s * 0.08, 0, 0), Vector3(-s, 0, 0), 70, Color(0.15, 0.15, 0.2), g)
