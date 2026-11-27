extends "res://tools/build_battle_washington_park.gd"
## Connecticut Tour, Level 3: Washington Park, "Monumental Disaster" (Rauel's
## CT Tour doc, Oct 14, "Level 3: Washington Park, A Monumental Day"). The
## Battlesville arena (build_battle_washington_park.gd: everything there is
## here too) plus:
##   Tokyo Tower-ish Plaza: a red-and-white Tokyo Tower-ish over the memorial
##     pedestal (the pedestal top is its lower observation platform, the
##     obelisk and the facing slab the ramps up), four red-and-white support
##     sections at its feet, flashing red lights. Break all four (explosive
##     hits) and it tilts, a siren, Shen, and it falls north-west: across
##     the plaza, over the ring's corner and down onto Memorial Walk. Its
##     steel shaft is then a new elevated route from the platform down to
##     the north lawn (Mega Health on it); the steel shutters on the arch
##     under the foundation come off (a weapon cache in there).
##   the electrical overload switch on the platform (behind the obelisk
##     stump): drive into it and the tower's lights flash, a surge stuns
##     the enemy cars round the base, and down it comes
##   Tokyo Drift: off the platform's east edge, a jump onto the narrow
##     service beam, along it into the hidden service box: full health and
##     three Power Missiles
##   Memorial Walk: a path from the ring's north-west corner to the
##     soldiers' memorial, monument pedestals along it
##   the Reflection Fountain (the south roundabout's fountain, filled: deep
##     water drowns a car; a shallow drain ramp up out of it): six fixtures
##     on the rim; break four and the drain valve shows, shoot it and it
##     drains: the grate at the bottom opens on a maintenance tunnel, plate
##     3/8, the enormous lost coin and a Remote Bomb cache at its end
##   the Bandstand (the white pavilion): six speakers that blow up, chairs;
##     the Groundskeeper's Yard (its north-east corner): the generator, and
##     the lawn sprinklers that go haywire when it's broken
##   Little Meriden on the west tennis court: model buildings, a model train
##     shuttling up and down its little main street, the model City Hall:
##     break its front entrance, down the ramp inside to an underground RC
##     raceway; a lap inside 45 s opens the display case (the prototype
##     turbo motor)
##   The Tourist Trap: three souvenir tokens (the bandstand, the model
##     train's last carriage, the tower's observation platform) to the
##     souvenir machine by the tower: the Tourist Trap, yours if you win
##   81 breakable things (the doc's list: 12 benches, 8 pedestals, 10
##     planters, 8 festival booths, 10 model buildings, 8 streetlamps, 6
##     fountain fixtures, 6 speakers, 4 tower supports, 6 wooden barricades,
##     the observation deck, the train engine, the generator)
## The level's events and secrets run in
## scripts/battle/tour/washington_park_tour.gd.
## Run: godot --headless --path . --script res://tools/build_tour_washington_park.gd

const FC := Vector3(-14, 0, 57)          # the fountain
const BASIN_R := 7.0                     # its inside
const RIM_T := 0.8
const RIM_TOP := 0.7
const BASIN_Y := -2.2                    # its floor
const WATER_Y := -0.3
const TUN_Z := Vector2(55.2, 58.8)       # the maintenance tunnel (west from the basin)
const TUN_X := -38.0
const CHAMBER := Rect2(-46, 51.5, 8, 11)
const UG_Y := -3.6                       # Little Meriden's underground raceway
const UG := Rect2(-40.5, -69.5, 35, 21)
const RAMP_Z := Vector2(-53.5, -49.5)    # City Hall's ramp down (x -20..-6)
const SUP := 14.5                        # the tower's feet (+-x, +-z)
const DECK_S0 := Vector3(-6, 5, -6)      # the fallen tower's shaft: from here
const DECK_FLAT := 36.0                  # level at 5 m this far,
const DECK_SLOPE := 18.0                 # then down to the lawn over this
const DECK_W := 7.0
const MACHINE := Vector3(-4.4, 0, 10.9)  # the souvenir machine
const SWITCH := Vector3(-2.65, 5.0, 0)   # the overload switch (the stump's west face)

var _bench_n := 0
var _lamp_n := 0
var orange: StandardMaterial3D
var white: StandardMaterial3D


func _configure() -> void:
	super._configure()
	OUT = "res://scenes/battle/tour/washington_park.tscn"
	TRACK_ID = "tour_washington_park"


func _fall_d() -> Vector3:
	return Vector3(-1, 0, -1).normalized()


func _fall_n() -> Vector3:
	return Vector3(1, 0, -1).normalized()


func _features() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://scenes/battle/tour"))
	orange = _mat(Color(0.95, 0.33, 0.08), 0.5, 0.3)
	white = _mat(Color(0.95, 0.95, 0.93), 0.5, 0.2)
	super._features()
	var g := _group("TourWashington")
	_tower(g)
	_fallen(g)
	_booths(g)
	_planters(g)
	_barricades(g)
	_machine(g)
	var lv := Node.new()
	lv.name = "WashingtonTour"
	lv.set_script(load("res://scripts/battle/tour/washington_park_tour.gd"))
	lv.add_to_group("tour_level", true)
	_own(lv, _root)
	# (The breakables get their meshes after they're owned: own those too,
	# or they'd not be saved.)
	for n in _root.find_children("*", "", true, false):
		if n.owner == null:
			n.owner = _root


# ---------------------------------------------------------------- helpers
## A breakable (TourProp): its collision box `size` sits on `at` (raised by
## `col_off`), facing `yaw`. The meshes are added by the caller.
func _tprop(node_name: String, kind: String, at: Vector3, size: Vector3, radius: float, parent: Node, settings := {}, yaw := 0.0, col_off := Vector3.ZERO) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = node_name
	sb.set_script(load("res://scripts/battle/tour/tour_prop.gd"))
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
	cs.position = Vector3(0, size.y * 0.5, 0) + col_off
	sb.add_child(cs)
	_own(sb, parent)
	return sb


## A one-time find for the player (scripts/battle/tour/washington_park_find.gd).
func _find(node_name: String, kind: String, number: int, pos: Vector3, parent: Node, hidden := false) -> Area3D:
	var a := Area3D.new()
	a.name = node_name
	a.set_script(load("res://scripts/battle/tour/washington_park_find.gd"))
	a.set("kind", kind)
	a.set("number", number)
	a.set("hidden_until_shown", hidden)
	a.position = pos
	_own(a, parent)
	return a


func _item(node_name: String, kind: String, number: int, pos: Vector3, parent: Node, hidden := false) -> void:
	var a := Area3D.new()
	a.name = node_name
	a.set_script(load("res://scripts/battle/tour/tour_item.gd"))
	a.set("kind", kind)
	a.set("number", number)
	a.set("hidden_until_shown", hidden)
	a.position = pos
	_own(a, parent)


## A floor over `rect` with rectangular `holes` cut out (strips between the
## holes' edges, merged along x).
func _floor_holes(node_name: String, rect: Rect2, holes: Array, y: float, mat: Material, parent: Node, surface := "grass", thick := 2.0) -> void:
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


## Boxes along a line from a to b (a girder), `r` thick, into `list`.
func _seg(list: Array, a: Vector3, b: Vector3, r: float) -> void:
	var d := b - a
	if d.length() < 0.01:
		return
	var q := Quaternion(Vector3.UP, d.normalized())
	list.append(Transform3D(Basis(q) * Basis.from_scale(Vector3(r, d.length(), r)), (a + b) * 0.5))


## A flat ring of triangles (a disc with a hole), top at y 0.
func _annulus_faces(r0: float, r1: float, segs: int) -> PackedVector3Array:
	var f := PackedVector3Array()
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var p0 := Vector3(cos(a0) * r0, 0, sin(a0) * r0)
		var p1 := Vector3(cos(a0) * r1, 0, sin(a0) * r1)
		var p2 := Vector3(cos(a1) * r1, 0, sin(a1) * r1)
		var p3 := Vector3(cos(a1) * r0, 0, sin(a1) * r0)
		f.append_array([p0, p1, p2, p0, p2, p3])
	return f


func _annulus_mesh(r0: float, r1: float, segs: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var f := _annulus_faces(r0, r1, segs)
	for p in f:
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(p.x, p.z) * 0.1)
		st.add_vertex(p)
	return st.commit()


# ---------------------------------------------------------------- ground
## The lawns with holes where things go underground (the fountain's basin,
## its tunnel and end chamber, Little Meriden's raceway), thin lawn over
## the tunnel and the chamber (their ceilings).
func _ground(g0: Node) -> void:
	var g := _group("Ground", g0)
	var basin := Rect2(FC.x - 8.0, FC.z - 8.0, 16, 16)
	var tun := Rect2(TUN_X - 0.6, TUN_Z.x - 0.6, (FC.x - BASIN_R) - TUN_X + 0.6, TUN_Z.y - TUN_Z.x + 1.2)
	var ch := CHAMBER.grow(0.6)
	var ug := UG.grow(0.6)
	_floor_holes("Lawn", Rect2(X0, Z0, X1 - X0, POOL.position.y - Z0), [ug], -0.04, lawn, g, "grass")
	_floor_holes("LawnS", Rect2(X0, POOL.end.y, X1 - X0, Z1 - POOL.end.y), [basin, tun, ch], -0.04, lawn, g, "grass")
	_floor_holes("LawnW", Rect2(X0, POOL.position.y, POOL.position.x - X0, POOL.size.y), [basin, tun, ch], -0.04, lawn, g, "grass")
	_floor("LawnE", Rect2(POOL.end.x, POOL.position.y, X1 - POOL.end.x, POOL.size.y), -0.04, lawn, g, "grass")
	# The ceilings over the tunnel and the chamber.
	_floor("LawnPatchTunnel", tun, -0.04, lawn, g, "grass", 0.25)
	_floor("LawnPatchChamber", ch, -0.04, lawn, g, "grass", 0.25)


# ---------------------------------------------------------------- benches, lamps, trees
## The first twelve benches break (the plaza's eight, the courts', the
## fountain's); the rest stay as they are.
func _bench(at: Vector3, yaw: float, parent: Node) -> void:
	if _bench_n >= 12:
		super._bench(at, yaw, parent)
		return
	_bench_n += 1
	var sb := _tprop("Bench%d" % _bench_n, "bench", at, Vector3(4.2, 1.5, 1.4), 2.0, parent, {"hp": 25.0, "ram_damage": 2.5, "debris": 8, "debris_color": Color(0.62, 0.42, 0.25), "debris_size": 0.6}, yaw)
	sb.set_meta("surface", "wood")
	for k in 3:
		sb.add_child(_mi("Slat", _box(Vector3(4.0, 0.1, 0.32)), wood, Transform3D(Basis.IDENTITY, Vector3(0, 0.95, -0.35 + k * 0.38))))
	for k in 2:
		sb.add_child(_mi("Back", _box(Vector3(4.0, 0.3, 0.08)), wood, Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(0, 1.35 + k * 0.32, 0.62))))
	for s: float in [-1.7, 1.7]:
		sb.add_child(_mi("Leg", _box(Vector3(0.14, 1.0, 1.2)), iron, Transform3D(Basis.IDENTITY, Vector3(s, 0.5, 0.1))))
		sb.add_child(_mi("Arm", _box(Vector3(0.14, 0.9, 0.1)), iron, Transform3D(Basis.IDENTITY, Vector3(s, 1.4, 0.66))))
	sb.add_to_group("tour_bench", true)


## The plaza's eight lamps (the first eight) are streetlamps that fall and
## electrify the ground round them for a few seconds.
func _lamp(at: Vector3, parent: Node) -> void:
	if _lamp_n >= 8:
		super._lamp(at, parent)
		return
	_lamp_n += 1
	var sb := _tprop("Streetlamp%d" % _lamp_n, "streetlamp", at, Vector3(0.7, 8.0, 0.7), 1.0, parent, {"hp": 30.0, "effect": "sparks", "debris": 6, "debris_color": Color(0.12, 0.2, 0.16), "debris_size": 0.5})
	var green := _mat(Color(0.12, 0.2, 0.16), 0.45, 0.6)
	sb.add_child(_mi("Pole", _cyl(0.18, 8.0, -1.0, 8), green, Transform3D(Basis.IDENTITY, Vector3(0, 4.0, 0))))
	sb.add_child(_mi("Base", _cyl(0.45, 1.4, 0.32, 8), green, Transform3D(Basis.IDENTITY, Vector3(0, 0.7, 0))))
	sb.add_child(_mi("Glass", _box(Vector3(0.75, 1.1, 0.75)), _mat(Color(1.0, 0.9, 0.62), 0.3, 0.0, 1.6), Transform3D(Basis.IDENTITY, Vector3(0, 8.55, 0))))
	sb.add_child(_mi("Cap", _cyl(0.2, 0.5, 1.0, 8), green, Transform3D(Basis.IDENTITY, Vector3(0, 9.3, 0))))
	sb.add_to_group("tour_lamp", true)


## (No trees where the fallen tower lies: the north-west lawn corner.)
func _tree(at: Vector3, h: float) -> void:
	for p: Vector3 in [Vector3(-28.5, 0, -22), Vector3(-22, 0, -28.5)]:
		if Vector2(at.x - p.x, at.z - p.z).length() < 1.0:
			return
	super._tree(at, h)


# ---------------------------------------------------------------- the tower
func _tower(g0: Node) -> void:
	var g := _group("TokyoTowerIshPlaza", g0)
	var pivot := Node3D.new()
	pivot.name = "TokyoTowerIsh"
	pivot.add_to_group("tour_tower", true)
	_own(pivot, g)
	var orange_l: Array = []
	var white_l: Array = []
	var leg := func(sx: float, sz: float, y: float) -> Vector3:
		if y <= 28.0:
			return Vector3(sx * (SUP - 10.9 * y / 28.0), y, sz * (SUP - 10.9 * y / 28.0))
		return Vector3(sx * lerpf(3.6, 1.6, (y - 32.0) / 20.0), y, sz * lerpf(3.6, 1.6, (y - 32.0) / 20.0))
	var corners: Array = [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]
	# The legs (above the support sections), banded orange and white.
	var lower: Array[float] = [6.0, 11.5, 17.0, 22.5, 28.0]
	var upper: Array[float] = [32.0, 37.0, 42.0, 47.0, 52.0]
	for c: Array in corners:
		for i in lower.size() - 1:
			_seg(orange_l if i % 2 == 0 else white_l, leg.call(c[0], c[1], lower[i]), leg.call(c[0], c[1], lower[i + 1]), 0.75)
		for i in upper.size() - 1:
			_seg(orange_l if i % 2 == 0 else white_l, leg.call(c[0], c[1], upper[i]), leg.call(c[0], c[1], upper[i + 1]), 0.5)
	# Rings and X-bracing on every face.
	for ys: Array in [[11.5, 17.0, 22.5, 28.0], [32.0, 37.0, 42.0, 47.0, 52.0]]:
		for j in ys.size():
			var y: float = ys[j]
			for k in 4:
				var a: Array = corners[k]
				var b: Array = corners[(k + 1) % 4]
				_seg(white_l, leg.call(a[0], a[1], y), leg.call(b[0], b[1], y), 0.3)
				if j > 0:
					var y0: float = ys[j - 1]
					_seg(orange_l, leg.call(a[0], a[1], y0), leg.call(b[0], b[1], y), 0.18)
					_seg(orange_l, leg.call(b[0], b[1], y0), leg.call(a[0], a[1], y), 0.18)
	# Arches between the legs at the base (high over the pedestal).
	for k in 4:
		var a: Array = corners[k]
		var b: Array = corners[(k + 1) % 4]
		var p0: Vector3 = leg.call(a[0], a[1], 9.0)
		var p1: Vector3 = leg.call(b[0], b[1], 9.0)
		var mid := (p0 + p1) * 0.5 + Vector3.UP * 3.0
		_seg(orange_l, p0, p0.lerp(mid, 0.5) + Vector3.UP * 1.2, 0.35)
		_seg(orange_l, p0.lerp(mid, 0.5) + Vector3.UP * 1.2, mid, 0.35)
		_seg(orange_l, mid, p1.lerp(mid, 0.5) + Vector3.UP * 1.2, 0.35)
		_seg(orange_l, p1.lerp(mid, 0.5) + Vector3.UP * 1.2, p1, 0.35)
	_scatter("TowerOrange", _cyl(1.0, 1.0, -1.0, 8), orange, orange_l, [], pivot)
	_scatter("TowerWhite", _cyl(1.0, 1.0, -1.0, 8), white, white_l, [], pivot)
	# The main observation deck (28-32 m) and the top deck (52-54 m).
	var glass := _mat(Color(0.25, 0.35, 0.45), 0.15, 0.4)
	pivot.add_child(_mi("MainDeck", _box(Vector3(11.0, 1.6, 11.0)), white, Transform3D(Basis.IDENTITY, Vector3(0, 28.8, 0))))
	pivot.add_child(_mi("MainDeckGlass", _box(Vector3(11.2, 1.6, 11.2)), glass, Transform3D(Basis.IDENTITY, Vector3(0, 30.4, 0))))
	pivot.add_child(_mi("MainDeckRoof", _box(Vector3(12.0, 0.6, 12.0)), orange, Transform3D(Basis.IDENTITY, Vector3(0, 31.5, 0))))
	pivot.add_child(_mi("TopDeck", _box(Vector3(5.0, 1.2, 5.0)), white, Transform3D(Basis.IDENTITY, Vector3(0, 52.6, 0))))
	pivot.add_child(_mi("TopDeckGlass", _box(Vector3(5.2, 1.0, 5.2)), glass, Transform3D(Basis.IDENTITY, Vector3(0, 53.7, 0))))
	pivot.add_child(_mi("AntennaBase", _cyl(1.2, 6.0, 0.6, 10), orange, Transform3D(Basis.IDENTITY, Vector3(0, 57.2, 0))))
	for k in 4:
		pivot.add_child(_mi("Antenna", _cyl(0.5 - k * 0.09, 3.0, 0.41 - k * 0.09, 8), white if k % 2 == 0 else orange, Transform3D(Basis.IDENTITY, Vector3(0, 61.7 + k * 3.0, 0))))
	# The red lights (they flash: the level's script).
	var red := _mat(Color(1.0, 0.1, 0.06), 0.3, 0.0, 3.0)
	var lights := Node3D.new()
	lights.name = "TowerLights"
	lights.add_to_group("tour_tower_lights", true)
	pivot.add_child(lights)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			lights.add_child(_mi("Beacon", _sphere(0.45, 8), red, Transform3D(Basis.IDENTITY, Vector3(sx * 5.8, 32.1, sz * 5.8))))
			lights.add_child(_mi("Beacon", _sphere(0.35, 8), red, Transform3D(Basis.IDENTITY, Vector3(sx * 2.6, 54.4, sz * 2.6))))
	lights.add_child(_mi("TopBeacon", _sphere(0.6, 8), red, Transform3D(Basis.IDENTITY, Vector3(0, 73.6, 0))))
	var ol := OmniLight3D.new()
	ol.name = "TopLight"
	ol.light_color = Color(1.0, 0.2, 0.1)
	ol.light_energy = 2.5
	ol.omni_range = 26.0
	ol.position = Vector3(0, 70.0, 0)
	lights.add_child(ol)
	var ol2 := ol.duplicate() as OmniLight3D
	ol2.name = "DeckLight"
	ol2.position = Vector3(0, 33.5, 0)
	lights.add_child(ol2)
	# The four support sections: the bottom of each leg, red and white,
	# bolted to a concrete footing (explosive hits break them).
	var steel := _mat(Color(0.4, 0.42, 0.45), 0.5, 0.7)
	var k := 0
	for c: Array in corners:
		k += 1
		var foot := Vector3(c[0] * SUP, 0, c[1] * SUP)
		var top: Vector3 = leg.call(c[0], c[1], 6.0)
		var rel := top - foot
		var sp := _tprop("TowerSupport%d" % k, "tower_support", foot, Vector3(2.8, 6.0, 2.8), 2.4, g, {"hits_needed": 3, "explosive_only": true, "debris": 12, "debris_color": Color(0.9, 0.3, 0.1), "debris_size": 0.7}, 0.0, Vector3(rel.x * 0.5, 0, rel.z * 0.5))
		sp.add_to_group("tour_tower_support", true)
		var q := Quaternion(Vector3.UP, rel.normalized())
		for b in 3:
			var a0 := rel * (b / 3.0)
			var a1 := rel * ((b + 1) / 3.0)
			sp.add_child(_mi("Band", _box(Vector3(1.8, rel.length() / 3.0, 1.8)), orange if b % 2 == 0 else white, Transform3D(Basis(q), (a0 + a1) * 0.5)))
		sp.add_child(_mi("Footing", _box(Vector3(3.6, 0.6, 3.6)), concrete, Transform3D(Basis.IDENTITY, Vector3(0, 0.3, 0))))
		for bx: float in [-1.4, 1.4]:
			for bz: float in [-1.4, 1.4]:
				sp.add_child(_mi("Bolt", _cyl(0.16, 0.3, -1.0, 6), steel, Transform3D(Basis.IDENTITY, Vector3(bx, 0.75, bz))))
		var face := Vector3(c[0], 0, c[1]).normalized()
		var sign_at := face * 1.25 + Vector3.UP * 1.6
		sp.add_child(_mi("Sign", _box(Vector3(1.4, 0.8, 0.06)), _mat(Color(1.0, 0.82, 0.1), 0.6), Transform3D(Basis.looking_at(-face, Vector3.UP), sign_at)))
		var l := Label3D.new()
		l.text = "SUPPORT\n%d OF 4" % k
		l.font_size = 22
		l.outline_size = 0
		l.modulate = Color(0.1, 0.1, 0.1)
		l.transform = Transform3D(Basis.looking_at(-face, Vector3.UP), sign_at + face * 0.05)
		sp.add_child(l)
	# Signs on the platform.
	_label("TOKYO TOWER-ISH", Vector3(0, PED_H + 11.0, 10.6), Vector3(0, 0, 1), 90, Color(1.0, 0.45, 0.2), g)
	_own(_mi("RampSign", _box(Vector3(3.6, 1.0, 0.1)), _mat(Color(1.0, 0.8, 0.15), 0.6), Transform3D(Basis.IDENTITY, Vector3(5.6, 2.4, -31.0))), g)
	_label("MAINTENANCE RAMP", Vector3(5.6, 2.4, -31.07), Vector3(0, 0, -1), 30, Color(0.1, 0.1, 0.1), g)
	_tube("RampSignPost", [Vector3(5.6, 0, -30.95), Vector3(5.6, 1.9, -30.95)], 0.08, iron, g)


## The tower as it lies once it's down (hidden till then): the shaft from
## the platform's north-west corner, level over the plaza at 5 m, then down
## over the ring's corner onto Memorial Walk; the observation deck's wreck
## beside it; the antenna on the lawn beyond; twisted stubs at the feet.
func _fallen(g0: Node) -> void:
	var g := _group("TowerFallen", g0)
	g.visible = false
	g.add_to_group("tour_tower_fallen", true)
	var d := _fall_d()
	var n := _fall_n()
	var b := Basis.looking_at(d, Vector3.UP)
	var deck_m := _mat(Color(0.75, 0.3, 0.12), 0.55, 0.5)
	var grate := _mat(Color(0.35, 0.36, 0.38), 0.5, 0.7)
	# The level part.
	var c1 := DECK_S0 + d * (DECK_FLAT * 0.5) + Vector3.DOWN * 0.4
	var a := StaticBody3D.new()
	a.name = "FallenShaft"
	a.transform = Transform3D(b, c1)
	a.set_meta("surface", "metal")
	var acs := CollisionShape3D.new()
	var abs_ := BoxShape3D.new()
	abs_.size = Vector3(DECK_W, 0.8, DECK_FLAT)
	acs.shape = abs_
	a.add_child(acs)
	a.add_child(_mi("Mesh", _box(Vector3(DECK_W, 0.8, DECK_FLAT)), deck_m))
	a.add_child(_mi("Grating", _box(Vector3(DECK_W - 1.0, 0.04, DECK_FLAT - 0.4)), grate, Transform3D(Basis.IDENTITY, Vector3(0, 0.42, 0))))
	a.collision_layer = 0
	_own(a, g)
	# The slope down.
	var ang := atan2(5.0, DECK_SLOPE)
	var slope_len := sqrt(DECK_SLOPE * DECK_SLOPE + 25.0)
	var top0 := DECK_S0 + d * DECK_FLAT
	var mid := top0 + d * (DECK_SLOPE * 0.5) + Vector3.DOWN * 2.5
	var bs := b * Basis(Vector3.RIGHT, -ang)
	var s := StaticBody3D.new()
	s.name = "FallenSlope"
	s.transform = Transform3D(bs, mid - bs.y * 0.4)
	s.set_meta("surface", "metal")
	var scs := CollisionShape3D.new()
	var sbs := BoxShape3D.new()
	sbs.size = Vector3(DECK_W, 0.8, slope_len + 0.4)
	scs.shape = sbs
	s.add_child(scs)
	s.add_child(_mi("Mesh", _box(Vector3(DECK_W, 0.8, slope_len + 0.4)), deck_m))
	s.add_child(_mi("Grating", _box(Vector3(DECK_W - 1.0, 0.04, slope_len)), grate, Transform3D(Basis.IDENTITY, Vector3(0, 0.42, 0))))
	s.collision_layer = 0
	_own(s, g)
	# Low guard girders along both edges (the lattice of the fallen legs).
	var rails_o: Array = []
	var rails_w: Array = []
	for side: float in [-1.0, 1.0]:
		var off := n * side * (DECK_W * 0.5 - 0.3)
		for i in 6:
			var p0 := DECK_S0 + d * (3.0 + i * 5.5) + off + Vector3.UP * 0.35
			var p1 := DECK_S0 + d * (3.0 + (i + 1) * 5.5) + off + Vector3.UP * 0.35
			_seg(rails_o if i % 2 == 0 else rails_w, p0, p1, 0.28)
		var r0 := top0 + off + Vector3.UP * 0.35
		var r1 := top0 + d * (DECK_SLOPE - 1.5) + Vector3.DOWN * (5.0 * (DECK_SLOPE - 1.5) / DECK_SLOPE) + off + Vector3.UP * 0.35
		_seg(rails_w, r0, r1, 0.28)
		# (collision for the girders: a low curb either side of the level part)
		var rail := StaticBody3D.new()
		rail.name = "FallenGirder"
		rail.transform = Transform3D(b, DECK_S0 + d * (3.0 + 16.5) + off + Vector3.UP * 0.3)
		var rcs := CollisionShape3D.new()
		var rbs := BoxShape3D.new()
		rbs.size = Vector3(0.5, 0.6, 33.0)
		rcs.shape = rbs
		rail.add_child(rcs)
		rail.collision_layer = 0
		_own(rail, g)
	# Cross members across the shaft underneath (looks).
	for i in 9:
		var p := DECK_S0 + d * (4.0 + i * 4.0) + Vector3.DOWN * 1.1
		_seg(rails_o, p - n * DECK_W * 0.5, p + n * DECK_W * 0.5, 0.3)
		_seg(rails_w, p - n * DECK_W * 0.5 + Vector3.UP * 0.6, p + n * DECK_W * 0.5 + Vector3.DOWN * 0.6, 0.15)
	_scatter("FallenOrange", _cyl(1.0, 1.0, -1.0, 8), orange, rails_o, [], g)
	_scatter("FallenWhite", _cyl(1.0, 1.0, -1.0, 8), white, rails_w, [], g)
	# The observation deck's wreck: crumpled either side of the shaft.
	var glass := _mat(Color(0.25, 0.35, 0.45), 0.15, 0.4)
	for side: float in [-1.0, 1.0]:
		var at := DECK_S0 + d * 22.0 + n * side * 7.0
		at.y = 0.0
		var wb := Basis(Vector3.UP, 0.35 * side) * b
		var w := StaticBody3D.new()
		w.name = "DeckWreck"
		w.transform = Transform3D(wb, at + Vector3.UP * 1.3)
		w.set_meta("surface", "metal")
		var wcs := CollisionShape3D.new()
		var wbs := BoxShape3D.new()
		wbs.size = Vector3(4.5, 2.6, 5.5)
		wcs.shape = wbs
		w.add_child(wcs)
		w.add_child(_mi("Mesh", _box(Vector3(4.5, 2.6, 5.5)), white, Transform3D(Basis(Vector3.FORWARD, 0.15 * side), Vector3.ZERO)))
		w.add_child(_mi("Glass", _box(Vector3(4.6, 0.9, 5.6)), glass, Transform3D(Basis(Vector3.FORWARD, 0.15 * side), Vector3(0, 0.6, 0))))
		w.add_child(_mi("Roof", _box(Vector3(5.0, 0.4, 6.0)), orange, Transform3D(Basis(Vector3.FORWARD, 0.15 * side) * Basis(Vector3.RIGHT, 0.2), Vector3(0, 1.4, 0))))
		w.collision_layer = 0
		_own(w, g)
	# The antenna on the lawn beyond (looks; just a bump).
	var tip := DECK_S0 + d * (DECK_FLAT + DECK_SLOPE)
	tip.y = 0.4
	var ant: Array = []
	_seg(ant, tip + d * 1.0, tip + d * 9.0, 0.7)
	_seg(ant, tip + d * 9.0, tip + d * 17.0 + Vector3.DOWN * 0.1, 0.4)
	_scatter("FallenAntenna", _cyl(1.0, 1.0, -1.0, 8), white, ant, [], g)
	_own(_mi("FallenTopDeck", _box(Vector3(5.0, 2.0, 5.0)), white, Transform3D(Basis(Vector3.UP, 0.6) * Basis(Vector3.RIGHT, 0.3), tip + Vector3.UP * 0.6 + n * 4.5)), g)
	# Twisted stubs at the feet.
	for c: Array in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]:
		var foot := Vector3(c[0] * SUP, 0, c[1] * SUP)
		_own(_mi("Footing", _box(Vector3(3.6, 0.6, 3.6)), concrete, Transform3D(Basis.IDENTITY, foot + Vector3.UP * 0.3)), g)
		var stub: Array = []
		_seg(stub, foot + Vector3.UP * 0.6, foot + Vector3(-c[0] * 0.8, 2.6, -c[1] * 0.3), 0.6)
		_seg(stub, foot + Vector3(-c[0] * 0.8, 2.6, -c[1] * 0.3), foot + Vector3(c[0] * 0.6 + d.x * 1.5, 3.6, c[1] * 0.2 + d.z * 1.5), 0.45)
		_scatter("Stub", _cyl(1.0, 1.0, -1.0, 8), orange, stub, [], g)
	# Rubble and dust patches where it came down (looks).
	_shards("FallShards", Vector3(-38, 0, -38), 6.0, 30, g, rubble_m)
	_shards("FallShards2", DECK_S0 + d * 22.0 + Vector3.DOWN * 5.0, 9.0, 30, g, rubble_m)


# ---------------------------------------------------------------- the monument
## The arena's memorial pedestal, plus: steel shutters over the arch under
## it ("the foundation": they come off when the tower falls), the overload
## switch on the stump, the service beam and the hidden service box east
## of the platform (Tokyo Drift).
func _monument(g0: Node) -> void:
	super._monument(g0)
	var g := _group("TowerFoundation", g0)
	var steel := _mat(Color(0.38, 0.4, 0.43), 0.5, 0.7)
	var yellow := _mat(Color(1.0, 0.8, 0.1), 0.6)
	for s: float in [-1.0, 1.0]:
		var sh := _solid_box("ArchShutter", Vector3(0.4, 4.2, ARCH * 2.0 + 0.4), Transform3D(Basis.IDENTITY, Vector3(s * (PED + 0.45), 2.1, 0)), steel, g, "metal")
		sh.add_to_group("tour_arch_shutter", true)
		for k in 4:
			sh.add_child(_mi("Stripe", _box(Vector3(0.42, 0.35, ARCH * 2.0 + 0.4)), yellow if k % 2 == 0 else _mat(Color(0.08, 0.08, 0.08), 0.6), Transform3D(Basis.IDENTITY, Vector3(0, -1.6 + k * 0.35, 0))))
		var l := Label3D.new()
		l.text = "TOWER FOUNDATION\nNO ENTRY"
		l.font_size = 64
		l.outline_size = 10
		l.modulate = Color(1.0, 0.85, 0.2)
		l.transform = Transform3D(Basis.looking_at(Vector3(-s, 0, 0), Vector3.UP), Vector3(s * 0.22, 0.6, 0))
		sh.add_child(l)
	# The overload switch: a panel on the stump's west face, a red lever.
	var panel := _solid_box("OverloadPanel", Vector3(0.3, 1.6, 1.4), Transform3D(Basis.IDENTITY, SWITCH + Vector3(0.12, 1.2, 0)), _mat(Color(0.3, 0.32, 0.34), 0.5, 0.6), g, "metal")
	panel.add_child(_mi("Lever", _box(Vector3(0.5, 0.12, 0.12)), _mat(Color(0.9, 0.1, 0.05), 0.4, 0.0, 1.2), Transform3D(Basis(Vector3.BACK, 0.5), Vector3(-0.3, 0.2, 0))))
	panel.add_child(_mi("Bolt", _box(Vector3(0.04, 0.5, 0.5)), yellow, Transform3D(Basis.IDENTITY, Vector3(-0.16, 0.5, 0))))
	var pl := Label3D.new()
	pl.text = "DANGER\nHIGH VOLTAGE"
	pl.font_size = 22
	pl.outline_size = 0
	pl.modulate = Color(1.0, 0.85, 0.15)
	pl.transform = Transform3D(Basis.looking_at(Vector3(1, 0, 0), Vector3.UP), Vector3(-0.17, -0.4, 0))
	panel.add_child(pl)
	panel.add_to_group("tour_overload_panel", true)
	# Tokyo Drift: the service beam (2.4 m wide, its top a little under the
	# platform's), 3 m out from the platform's east edge, east to the
	# service box on its stilts.
	var bx0 := PED + 3.0
	var bx1 := 24.0
	var beam := _solid_box("ServiceBeam", Vector3(bx1 - bx0, 0.5, 2.4), Transform3D(Basis.IDENTITY, Vector3((bx0 + bx1) * 0.5, PED_H - 0.4 - 0.25, 0)), orange, g, "metal")
	beam.add_child(_mi("Stripe", _box(Vector3(bx1 - bx0, 0.04, 0.2)), white, Transform3D(Basis.IDENTITY, Vector3(0, 0.27, 0))))
	beam.add_to_group("tour_service_beam", true)
	# (hung from the tower: cables up into the lattice)
	for x: float in [bx0 + 1.0, (bx0 + bx1) * 0.5, bx1 - 1.0]:
		_tube("BeamCable", [Vector3(x, PED_H - 0.4, 0), Vector3(x * 0.55, 16.0, 0)], 0.05, iron, g)
	var top := PED_H - 0.4
	var bx := Rect2(bx1, -2.6, 5.0, 5.2)
	_solid_box("ServiceBoxFloor", Vector3(bx.size.x, 0.5, bx.size.y), Transform3D(Basis.IDENTITY, Vector3(bx.get_center().x, top - 0.25, 0)), steel, g, "metal")
	_solid_box("ServiceBoxRoof", Vector3(bx.size.x + 0.4, 0.3, bx.size.y + 0.4), Transform3D(Basis.IDENTITY, Vector3(bx.get_center().x, top + 2.4, 0)), orange, g, "metal")
	_solid_box("ServiceBoxBack", Vector3(0.3, 2.4, bx.size.y), Transform3D(Basis.IDENTITY, Vector3(bx.end.x - 0.15, top + 1.2, 0)), white, g, "metal")
	for s: float in [-1.0, 1.0]:
		_solid_box("ServiceBoxSide", Vector3(bx.size.x, 2.4, 0.3), Transform3D(Basis.IDENTITY, Vector3(bx.get_center().x, top + 1.2, s * (bx.size.y * 0.5 - 0.15))), white, g, "metal")
		_solid_box("ServiceBoxFront", Vector3(0.3, 2.4, 1.0), Transform3D(Basis.IDENTITY, Vector3(bx.position.x + 0.15, top + 1.2, s * (bx.size.y * 0.5 - 0.5))), white, g, "metal")
	for sx: float in [bx.position.x + 0.3, bx.end.x - 0.3]:
		for sz: float in [-2.3, 2.3]:
			_solid_box("ServiceBoxStilt", Vector3(0.4, top - 0.5, 0.4), Transform3D(Basis.IDENTITY, Vector3(sx, (top - 0.5) * 0.5, sz)), steel, g, "metal")
	_light("ServiceBoxLight", Vector3(bx.get_center().x, top + 1.8, 0), Color(1.0, 0.8, 0.5), 1.2, 6.0, g)


# ---------------------------------------------------------------- tennis + Little Meriden
## The arena's courts with the west court given over to Little Meriden (no
## net there; the model district, the train, City Hall and the raceway
## under it). The east court as it was.
func _courts(g0: Node) -> void:
	var g := _group("Courts", g0)
	var surround := _mat(Color(0.2, 0.38, 0.3), 0.45)
	var court := _mat(Color(0.2, 0.37, 0.55), 0.4)
	var line := _mat(Color(0.95, 0.95, 0.92), 0.5)
	var ramp_hole := Rect2(-20, RAMP_Z.x, 14, RAMP_Z.y - RAMP_Z.x)
	_floor_holes("CourtFloor", Rect2(-42, Z0, 84, 28), [ramp_hole], 0.0, surround, g, "asphalt", 0.3)
	var lines: Array = []
	for cx: float in [-22.0, 22.0]:
		var c := Vector3(cx, 0, -57.5)
		_own(_mi("Court", _box(Vector3(36, 0.02, 16.6)), court, Transform3D(Basis.IDENTITY, c + Vector3.UP * 0.008)), g)
		for s: float in [-1.0, 1.0]:
			lines.append(Transform3D(Basis.from_scale(Vector3(36, 0.01, 0.2)), c + Vector3(0, 0.02, s * 8.2)))
			lines.append(Transform3D(Basis.from_scale(Vector3(36, 0.01, 0.16)), c + Vector3(0, 0.02, s * 6.2)))
			lines.append(Transform3D(Basis.from_scale(Vector3(0.24, 0.01, 16.6)), c + Vector3(s * 17.9, 0.02, 0)))
			lines.append(Transform3D(Basis.from_scale(Vector3(0.16, 0.01, 12.4)), c + Vector3(s * 9.7, 0.02, 0)))
		lines.append(Transform3D(Basis.from_scale(Vector3(19.4, 0.01, 0.16)), c + Vector3(0, 0.02, 0)))
	_scatter("Lines", _box(Vector3.ONE), line, lines, [], g, false)
	var mesh := ShaderMaterial.new()
	mesh.shader = load("res://shaders/net.gdshader")
	mesh.set_shader_parameter("color", Color(0.12, 0.16, 0.14))
	mesh.set_shader_parameter("cell", 0.45)
	mesh.set_shader_parameter("cord", 0.09)
	var fh := 3.8
	var runs := [[Vector2(-32, -44), Vector2(-6, -44)], [Vector2(6, -44), Vector2(42, -44)],
		[Vector2(-42, -72), Vector2(-42, -52)], [Vector2(42, -53), Vector2(42, -44)]]
	var posts: Array = []
	var rails: Array = []
	for r in runs:
		var a: Vector2 = r[0]
		var b: Vector2 = r[1]
		var along_x := absf(b.x - a.x) > absf(b.y - a.y)
		var length := a.distance_to(b)
		var c := (a + b) * 0.5
		var size := Vector3(length, fh, 0.08) if along_x else Vector3(0.08, fh, length)
		_solid_box("Fence", size, Transform3D(Basis.IDENTITY, Vector3(c.x, fh * 0.5, c.y)), mesh, g, "metal")
		var nn := int(length / 3.5)
		for i in nn + 1:
			var q := a.lerp(b, float(i) / maxf(nn, 1))
			posts.append(Transform3D(Basis.from_scale(Vector3(0.12, fh + 0.1, 0.12)), Vector3(q.x, (fh + 0.1) * 0.5, q.y)))
		rails.append(Transform3D(Basis.from_scale(Vector3(length, 0.1, 0.1) if along_x else Vector3(0.1, 0.1, length)), Vector3(c.x, fh, c.y)))
	_scatter("FencePosts", _cyl(1.0, 1.0, -1.0, 6), _mat(Color(0.5, 0.52, 0.5), 0.4, 0.7), posts, [], g)
	_scatter("FenceRails", _box(Vector3.ONE), _mat(Color(0.5, 0.52, 0.5), 0.4, 0.7), rails, [], g)
	_own(_mi("BackFence", _box(Vector3(84, 2.2, 0.06)), mesh, Transform3D(Basis.IDENTITY, Vector3(0, 3.4 + 1.1, Z0 - 0.5))), g)
	var peel := [[Vector3(-37, 0.05, -44.6), 0.3], [Vector3(-42.6, 0.05, -48), 1.6], [Vector3(0, 0.05, -43.3), -0.2], [Vector3(44, 0.05, -66), 1.2]]
	for pl in peel:
		var p: Vector3 = pl[0]
		var yaw: float = pl[1]
		_own(_mi("TornPanel", _box(Vector3(4.5, 0.05, 2.8)), mesh, Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, 0.12), p + Vector3.UP * 0.12)), g)
	for p: Vector3 in [Vector3(-32, 0, -44), Vector3(-42, 0, -52), Vector3(-6, 0, -44), Vector3(6, 0, -44), Vector3(42, 0, -53)]:
		_tube("BentPost", [p, p + Vector3(rng.randf_range(-1.2, 1.2), 2.6, rng.randf_range(-1.2, 1.2))], 0.09, _mat(Color(0.5, 0.52, 0.5), 0.4, 0.7), g)
	# The east court's net, as it was.
	var net := ShaderMaterial.new()
	net.shader = load("res://shaders/net.gdshader")
	net.set_shader_parameter("color", Color(0.06, 0.06, 0.06))
	net.set_shader_parameter("cell", 0.3)
	net.set_shader_parameter("cord", 0.14)
	var tape := _mat(Color(0.95, 0.95, 0.92), 0.5)
	var cx := 22.0
	for sz: float in [-1.0, 1.0]:
		var post := Vector3(cx, 0, -57.5 + sz * 9.2)
		_solid_cyl("NetPost", 0.22, 2.2, post + Vector3.UP * 1.1, _mat(Color(0.15, 0.3, 0.2), 0.4, 0.6), g)
		var z0 := -57.5 + sz * 9.2
		var z1 := -57.5 + sz * 5.0
		_solid_box("NetEnd", Vector3(0.08, 1.6, absf(z1 - z0)), Transform3D(Basis.IDENTITY, Vector3(cx, 0.8, (z0 + z1) * 0.5)), net, g, "metal")
		_own(_mi("NetTape", _box(Vector3(0.12, 0.14, absf(z1 - z0))), tape, Transform3D(Basis.IDENTITY, Vector3(cx, 1.6, (z0 + z1) * 0.5))), g)
		var sa := Vector3(cx, 1.6, z1)
		var sb := Vector3(cx, 0.15, -57.5 + sz * 1.5)
		var mid := (sa + sb) * 0.5
		var l := sa.distance_to(sb)
		var tilt := atan2(sa.y - sb.y, absf(sa.z - sb.z))
		_own(_mi("NetSag", _box(Vector3(0.06, 1.0, l)), net, Transform3D(Basis(Vector3.RIGHT, -tilt * sz), mid + Vector3.DOWN * 0.4)), g)
		_tube("SagTape", [sa, sb], 0.07, tape, g)
	_floor("NetTangle", Rect2(cx - 2.5, -62.5, 5, 10), 0.03, _mat(Color(0.09, 0.1, 0.09), 0.9), g, "mud", 0.1)
	var knots: Array = []
	for k in 40:
		knots.append(Transform3D(Basis(Vector3.UP, rng.randf() * PI) * Basis.from_scale(Vector3(rng.randf_range(1.0, 3.0), 0.06, 0.06)), Vector3(cx + rng.randf_range(-2.3, 2.3), 0.07, rng.randf_range(-62.3, -52.7))))
	_scatter("NetCords", _box(Vector3.ONE), tape, knots, [], g, false)
	for p: Vector3 in [Vector3(12, 0, -53), Vector3(32, 0, -63)]:
		var sb2 := _floor("CourtPuddle", Rect2(p.x - 3.5, p.z - 2.2, 7, 4.4), 0.025, water_m, g, "water", 0.06)
		sb2.rotation.y = rng.randf_range(-0.3, 0.3)
	_col_box("CourtRoller", Vector3(4.0, 1.6, 1.9), Transform3D(Basis.IDENTITY, Vector3(40, 0.8, -53.05)), g, "metal")
	_own(_mi("Roller", _cyl(0.8, 3.4, -1.0, 16), _mat(Color(0.25, 0.3, 0.28), 0.5, 0.6), Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(40.2, 0.8, -53.05))), g)
	_own(_mi("RollerFrame", _box(Vector3(4.0, 0.25, 1.9)), _mat(Color(0.75, 0.2, 0.15), 0.5, 0.4), Transform3D(Basis.IDENTITY, Vector3(40, 1.5, -53.05))), g)
	_tube("RollerHandle", [Vector3(38.2, 1.5, -53.05), Vector3(36.6, 0.9, -53.05)], 0.07, iron, g)
	_bench(Vector3(30, 0, -71.0), PI, g)
	_bench(Vector3(-12, 0, -71.0), PI, g)
	for p: Vector3 in [Vector3(-40.6, 0, -70.6), Vector3(40.6, 0, -70.6)]:
		_solid_cyl("DrinkFountain", 0.5, 2.0, p + Vector3.UP * 1.0, _mat(Color(0.35, 0.4, 0.42), 0.4, 0.7), g)
		_own(_mi("Bowl", _cyl(0.75, 0.3, 0.6, 12), _mat(Color(0.6, 0.62, 0.64), 0.3, 0.8), Transform3D(Basis.IDENTITY, p + Vector3.UP * 2.1)), g)
	var balls: Array = []
	for i in 30:
		balls.append(Transform3D(Basis.from_scale(Vector3.ONE * 0.28), Vector3(rng.randf_range(4, 40), 0.28, rng.randf_range(-71, -45))))
	_scatter("Balls", _sphere(1.0, 8), _mat(Color(0.85, 0.95, 0.2), 0.7), balls, [], g)
	_little_meriden(g0)


## Little Meriden: the model district on the west court.
func _little_meriden(g0: Node) -> void:
	var g := _group("LittleMeriden", g0)
	_own(_mi("ExhibitSign", _box(Vector3(10.0, 1.4, 0.2)), _mat(Color(0.15, 0.3, 0.55), 0.5), Transform3D(Basis.IDENTITY, Vector3(-22, 5.0, -44.3))), g)
	_label("LITTLE MERIDEN  ·  THE MODEL DISTRICT", Vector3(-22, 5.0, -44.18), Vector3(0, 0, 1), 44, Color(1.0, 0.92, 0.6), g)
	for x: float in [-26.0, -18.0]:
		_tube("SignPost", [Vector3(x, 0, -44.3), Vector3(x, 4.3, -44.3)], 0.12, iron, g)
	# The models (each breaks: "apart, exposing the routes inside"):
	# [name, centre, size, wall colour, roof colour, extra]
	var models := [
		["The Mill", Vector3(-29.25, 0, -63.0), Vector3(7.5, 4.0, 5.0), Color(0.62, 0.28, 0.2), Color(0.25, 0.25, 0.27), "chimney"],
		["Model Church", Vector3(-21.5, 0, -63.0), Vector3(4.0, 3.4, 5.0), Color(0.95, 0.94, 0.9), Color(0.3, 0.3, 0.33), "steeple"],
		["Clock Tower", Vector3(-16.25, 0, -62.8), Vector3(2.5, 6.0, 2.5), Color(0.75, 0.68, 0.55), Color(0.3, 0.45, 0.38), "clock"],
		["Firehouse", Vector3(-11.0, 0, -63.0), Vector3(4.0, 3.2, 5.0), Color(0.8, 0.15, 0.12), Color(0.25, 0.25, 0.27), ""],
		["Depot", Vector3(-5.75, 0, -63.0), Vector3(3.5, 2.8, 5.0), Color(0.85, 0.75, 0.5), Color(0.4, 0.22, 0.15), ""],
		["Corner Store", Vector3(-31.3, 0, -53.0), Vector3(3.4, 2.8, 3.6), Color(0.45, 0.6, 0.75), Color(0.28, 0.28, 0.3), ""],
		["Row House", Vector3(-25.8, 0, -53.0), Vector3(3.6, 3.4, 3.6), Color(0.92, 0.84, 0.55), Color(0.35, 0.2, 0.15), ""],
		["Library", Vector3(-40.6, 0, -56.0), Vector3(2.4, 2.6, 3.0), Color(0.82, 0.8, 0.75), Color(0.3, 0.3, 0.33), ""],
		["Water Tower", Vector3(-40.6, 0, -61.5), Vector3(1.8, 5.0, 1.8), Color(0.55, 0.57, 0.6), Color(0.55, 0.57, 0.6), "tank"],
		["Bandstand Model", Vector3(-40.6, 0, -66.3), Vector3(2.4, 2.4, 2.4), Color(0.95, 0.95, 0.92), Color(0.2, 0.45, 0.3), ""],
	]
	var i := 0
	for m in models:
		i += 1
		var c: Vector3 = m[1]
		var s: Vector3 = m[2]
		var wc: Color = m[3]
		var rc: Color = m[4]
		var sb := _tprop("Model%d" % i, "model", c, s, maxf(s.x, s.z) * 0.5, g, {"hp": 45.0, "ram_damage": 1.0, "debris": 10, "debris_color": wc, "debris_size": 0.6})
		sb.set_meta("surface", "concrete")
		sb.set_meta("model_name", m[0])
		var wall := _mat(wc, 0.8)
		var roof := _mat(rc, 0.7)
		sb.add_child(_mi("Walls", _box(s), wall, Transform3D(Basis.IDENTITY, Vector3(0, s.y * 0.5, 0))))
		var win := _mat(Color(0.15, 0.2, 0.28), 0.2, 0.3)
		var rows := int(s.y / 1.3)
		for r in rows:
			for side: float in [-1.0, 1.0]:
				sb.add_child(_mi("Windows", _box(Vector3(s.x * 0.8, 0.45, 0.04)), win, Transform3D(Basis.IDENTITY, Vector3(0, 0.9 + r * 1.3, side * (s.z * 0.5 + 0.02)))))
		match str(m[5]):
			"chimney":
				sb.add_child(_mi("Chimney", _cyl(0.5, 4.0, 0.4, 10), _mat(Color(0.5, 0.22, 0.16), 0.8), Transform3D(Basis.IDENTITY, Vector3(s.x * 0.3, s.y + 2.0, 0))))
				sb.add_child(_mi("Roof", _box(Vector3(s.x + 0.3, 0.3, s.z + 0.3)), roof, Transform3D(Basis.IDENTITY, Vector3(0, s.y + 0.15, 0))))
			"steeple":
				var pr := PrismMesh.new()
				pr.size = Vector3(s.x + 0.3, 1.4, s.z + 0.3)
				sb.add_child(_mi("Roof", pr, roof, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, s.y + 0.7, 0))))
				sb.add_child(_mi("Tower", _box(Vector3(1.2, 2.0, 1.2)), wall, Transform3D(Basis.IDENTITY, Vector3(0, s.y + 1.6, s.z * 0.3))))
				sb.add_child(_mi("Spire", _cyl(0.7, 2.4, 0.02, 8), roof, Transform3D(Basis.IDENTITY, Vector3(0, s.y + 3.8, s.z * 0.3))))
			"clock":
				sb.add_child(_mi("Face", _cyl(0.8, 0.1, -1.0, 16), _mat(Color(0.95, 0.95, 0.88), 0.5, 0.0, 0.3), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, s.y - 1.0, s.z * 0.5 + 0.06))))
				sb.add_child(_mi("Cap", _cyl(1.6, 1.2, 0.1, 4), roof, Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(0, s.y + 0.6, 0))))
			"tank":
				sb.add_child(_mi("Tank", _cyl(1.4, 1.8, -1.0, 14), _mat(Color(0.55, 0.57, 0.6), 0.5, 0.6), Transform3D(Basis.IDENTITY, Vector3(0, s.y + 0.6, 0))))
			_:
				var pr2 := PrismMesh.new()
				pr2.size = Vector3(s.x + 0.3, 1.0, s.z + 0.3)
				sb.add_child(_mi("Roof", pr2, roof, Transform3D(Basis.IDENTITY, Vector3(0, s.y + 0.5, 0))))
		var lb := Label3D.new()
		lb.text = str(m[0]).to_upper()
		lb.font_size = 26
		lb.outline_size = 6
		lb.pixel_size = 0.012
		lb.modulate = Color(1, 1, 1, 0.9)
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.position = Vector3(0, s.y + 1.4, 0)
		sb.add_child(lb)
		sb.add_to_group("tour_model", true)
	_city_hall(g)
	_train(g)
	_raceway(g0)


## The model City Hall (x -21..-5, z -54.5..-48.8): solid, a dome; its
## front entrance (east) breaks; inside, the ramp down to the raceway.
func _city_hall(g: Node) -> void:
	var stone := _mat(Color(0.9, 0.88, 0.82), 0.75)
	var x0 := -21.0
	var x1 := -5.0
	var z0 := -54.5
	var z1 := -48.8
	var h := 5.0
	# Walls: north, south, west, and the east facade either side of the door.
	_solid_box("CityHallN", Vector3(x1 - x0, h, RAMP_Z.x - z0), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, h * 0.5, (z0 + RAMP_Z.x) * 0.5)), stone, g, "concrete")
	_solid_box("CityHallS", Vector3(x1 - x0, h, z1 - RAMP_Z.y), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, h * 0.5, (RAMP_Z.y + z1) * 0.5)), stone, g, "concrete")
	_solid_box("CityHallW", Vector3(1.0, h, RAMP_Z.y - RAMP_Z.x), Transform3D(Basis.IDENTITY, Vector3(x0 + 0.5, h * 0.5, (RAMP_Z.x + RAMP_Z.y) * 0.5)), stone, g, "concrete")
	_solid_box("CityHallRoof", Vector3(x1 - x0, 0.6, z1 - z0), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, h + 0.3, (z0 + z1) * 0.5)), _mat(Color(0.35, 0.4, 0.42), 0.6), g, "concrete")
	_own(_mi("CityHallDome", _sphere(2.4, 16), _mat(Color(0.45, 0.62, 0.55), 0.4, 0.6), Transform3D(Basis.from_scale(Vector3(1, 0.8, 1)), Vector3(-13, h + 0.6, (z0 + z1) * 0.5))), g)
	_own(_mi("CityHallDrum", _cyl(2.0, 1.4, -1.0, 16), stone, Transform3D(Basis.IDENTITY, Vector3(-13, h + 0.9, (z0 + z1) * 0.5))), g)
	# Columns along the east facade.
	for z: float in [z0 + 0.4, RAMP_Z.x - 0.4, RAMP_Z.y + 0.4, z1 - 0.4]:
		_own(_mi("Column", _cyl(0.3, h - 0.6, -1.0, 10), stone, Transform3D(Basis.IDENTITY, Vector3(x1 + 0.4, (h - 0.6) * 0.5, z))), g)
	_own(_mi("Pediment", PrismMesh.new(), stone, Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(z1 - z0 + 0.6, 1.2, 1.0)), Vector3(x1 + 0.3, h + 1.2, (z0 + z1) * 0.5))), g)
	_label("CITY HALL", Vector3(x1 + 0.92, h - 0.3, (z0 + z1) * 0.5), Vector3(1, 0, 0), 40, Color(0.2, 0.18, 0.15), g)
	# The front entrance (breaks: the way in).
	var door := _tprop("CityHallDoor", "cityhall_door", Vector3(x1 - 0.25, 0, (RAMP_Z.x + RAMP_Z.y) * 0.5), Vector3(0.5, 3.4, RAMP_Z.y - RAMP_Z.x), 1.8, g, {"hp": 30.0, "debris": 8, "debris_color": Color(0.5, 0.3, 0.18)})
	door.set_meta("surface", "wood")
	door.add_child(_mi("Doors", _box(Vector3(0.4, 3.4, RAMP_Z.y - RAMP_Z.x)), _mat(Color(0.45, 0.26, 0.14), 0.7), Transform3D(Basis.IDENTITY, Vector3(0, 1.7, 0))))
	door.add_child(_mi("Knobs", _box(Vector3(0.5, 0.2, 0.6)), _mat(Color(0.9, 0.75, 0.3), 0.3, 0.8), Transform3D(Basis.IDENTITY, Vector3(0, 1.6, 0))))
	door.add_to_group("tour_cityhall_door", true)
	# Over the door (the facade between it and the roof).
	_solid_box("CityHallLintel", Vector3(0.6, h - 3.4, RAMP_Z.y - RAMP_Z.x), Transform3D(Basis.IDENTITY, Vector3(x1 - 0.3, 3.4 + (h - 3.4) * 0.5, (RAMP_Z.x + RAMP_Z.y) * 0.5)), stone, g, "concrete")
	_light("CityHallLight", Vector3(-8, 3.8, (RAMP_Z.x + RAMP_Z.y) * 0.5), Color(1.0, 0.85, 0.6), 1.0, 8.0, g)


## The model railway: a straight down Little Meriden's main street (z -58),
## the engine and two carriages shuttling along it (the token in the last
## one). scripts/battle/tour/washington_park_train.gd.
func _train(g: Node) -> void:
	var z := -58.0
	var ties: Array = []
	var x := -34.0
	while x < -5.0:
		ties.append(Transform3D(Basis.from_scale(Vector3(0.3, 0.06, 2.2)), Vector3(x, 0.03, z)))
		x += 0.8
	_scatter("Ties", _box(Vector3.ONE), _mat(Color(0.35, 0.25, 0.18), 0.9), ties, [], g, false)
	for s: float in [-0.6, 0.6]:
		_own(_mi("Rail", _box(Vector3(29.0, 0.08, 0.1)), _mat(Color(0.55, 0.55, 0.58), 0.4, 0.8), Transform3D(Basis.IDENTITY, Vector3(-19.5, 0.1, z + s))), g)
	for bx: float in [-34.2, -4.8]:
		_own(_mi("Buffer", _box(Vector3(0.4, 0.8, 2.0)), _mat(Color(0.85, 0.15, 0.1), 0.6), Transform3D(Basis.IDENTITY, Vector3(bx, 0.4, z))), g)
	var tr := Node3D.new()
	tr.name = "ModelTrain"
	tr.set_script(load("res://scripts/battle/tour/washington_park_train.gd"))
	tr.set("x_min", -26.5)
	tr.set("x_max", -8.6)
	tr.position = Vector3(0, 0, z)
	tr.add_to_group("tour_train", true)
	_own(tr, g)
	# The engine (breaks: derails), at the east end of the train.
	var eng := _tprop("Engine", "train_engine", Vector3(-8.6, 0, 0), Vector3(3.4, 1.9, 1.6), 1.8, tr, {"hp": 50.0, "debris": 10, "debris_color": Color(0.15, 0.3, 0.2), "debris_size": 0.5})
	eng.add_to_group("tour_train_engine", true)
	var green := _mat(Color(0.12, 0.35, 0.22), 0.5, 0.4)
	var black := _mat(Color(0.08, 0.08, 0.09), 0.6, 0.5)
	# (its length along x)
	eng.add_child(_mi("Boiler", _cyl(0.6, 2.2, -1.0, 12), green, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.5, 0.95, 0))))
	eng.add_child(_mi("Cab", _box(Vector3(1.2, 1.5, 1.5)), green, Transform3D(Basis.IDENTITY, Vector3(-1.1, 1.05, 0))))
	eng.add_child(_mi("CabRoof", _box(Vector3(1.4, 0.12, 1.7)), black, Transform3D(Basis.IDENTITY, Vector3(-1.1, 1.86, 0))))
	eng.add_child(_mi("Stack", _cyl(0.2, 0.7, 0.28, 8), black, Transform3D(Basis.IDENTITY, Vector3(1.3, 1.75, 0))))
	eng.add_child(_mi("Chassis", _box(Vector3(3.4, 0.35, 1.5)), black, Transform3D(Basis.IDENTITY, Vector3(0, 0.3, 0))))
	eng.add_child(_mi("Lamp", _sphere(0.18, 8), _mat(Color(1.0, 0.9, 0.6), 0.3, 0.0, 2.0), Transform3D(Basis.IDENTITY, Vector3(1.72, 1.0, 0))))
	# Carriages behind it (west): bodies that move (push cars).
	for k in 2:
		var car_b := AnimatableBody3D.new()
		car_b.name = "Carriage%d" % (k + 1)
		car_b.sync_to_physics = false
		car_b.position = Vector3(-8.6 - 3.0 - k * 2.8, 0, 0)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(2.4, 1.0, 1.5)
		cs.shape = bs
		cs.position.y = 0.6
		car_b.add_child(cs)
		car_b.add_child(_mi("Bed", _box(Vector3(2.4, 0.4, 1.5)), black, Transform3D(Basis.IDENTITY, Vector3(0, 0.3, 0))))
		var col := Color(0.75, 0.2, 0.15) if k == 0 else Color(0.85, 0.65, 0.2)
		if k == 0:
			car_b.add_child(_mi("Coach", _box(Vector3(2.3, 1.0, 1.4)), _mat(col, 0.6), Transform3D(Basis.IDENTITY, Vector3(0, 0.95, 0))))
		else:
			# The last one's an open wagon (the token rides in it).
			for s: float in [-0.68, 0.68]:
				car_b.add_child(_mi("Side", _box(Vector3(2.3, 0.5, 0.08)), _mat(col, 0.6), Transform3D(Basis.IDENTITY, Vector3(0, 0.75, s))))
			for s: float in [-1.12, 1.12]:
				car_b.add_child(_mi("End", _box(Vector3(0.08, 0.5, 1.4)), _mat(col, 0.6), Transform3D(Basis.IDENTITY, Vector3(s, 0.75, 0))))
		car_b.add_to_group("tour_train_car", true)
		_own(car_b, tr)
		if k == 1:
			_find("Token2", "token", 2, Vector3(0, 0.2, 0), car_b)
	# The station sign by the depot.
	_label("LITTLE MERIDEN STN", Vector3(-6.0, 3.6, -60.4), Vector3(0, 0, 1), 26, Color(1, 1, 1), g)


## The underground RC raceway under Little Meriden (from City Hall's ramp):
## a loop round a central block, the start line on the west side, the
## locked display case in the south-west corner, a timing board.
func _raceway(g0: Node) -> void:
	var g := _group("Raceway", g0)
	var floor_m := _mat(Color(0.18, 0.18, 0.2), 0.7)
	var wall := _mat(Color(0.32, 0.34, 0.4), 0.7)
	var u := UG
	var y := UG_Y
	var h := -0.3 - y
	_floor("RacewayFloor", u, y, floor_m, g, "asphalt", 0.5)
	_solid_box("RacewayN", Vector3(u.size.x + 1.0, h, 0.5), Transform3D(Basis.IDENTITY, Vector3(u.get_center().x, y + h * 0.5, u.position.y - 0.25)), wall, g, "concrete")
	_solid_box("RacewayS", Vector3(u.size.x + 1.0, h, 0.5), Transform3D(Basis.IDENTITY, Vector3(u.get_center().x, y + h * 0.5, u.end.y + 0.25)), wall, g, "concrete")
	_solid_box("RacewayW", Vector3(0.5, h, u.size.y), Transform3D(Basis.IDENTITY, Vector3(u.position.x - 0.25, y + h * 0.5, u.get_center().y)), wall, g, "concrete")
	_solid_box("RacewayE", Vector3(0.5, h, u.size.y), Transform3D(Basis.IDENTITY, Vector3(u.end.x + 0.25, y + h * 0.5, u.get_center().y)), wall, g, "concrete")
	# The ramp down from City Hall (x -6 at the court, -20 at the bottom).
	_kicker("CityHallRamp", Vector3(-20, y, (RAMP_Z.x + RAMP_Z.y) * 0.5), -PI * 0.5, 14.0, RAMP_Z.y - RAMP_Z.x, -y, _mat(Color(0.5, 0.48, 0.45), 0.8), g, 0.0, "concrete")
	# The block in the middle (the loop goes round it).
	var isl := Rect2(-32, -63.5, 18, 5.5)
	var block := _solid_box("RacewayIsland", Vector3(isl.size.x, h, isl.size.y), Transform3D(Basis.IDENTITY, Vector3(isl.get_center().x, y + h * 0.5, isl.get_center().y)), _mat(Color(0.85, 0.2, 0.15), 0.6), g, "concrete")
	block.add_child(_mi("Stripe", _box(Vector3(isl.size.x + 0.04, 0.4, isl.size.y + 0.04)), _mat(Color(0.95, 0.95, 0.92), 0.6), Transform3D(Basis.IDENTITY, Vector3(0, -h * 0.5 + 0.5, 0))))
	# The start line (checks) on the west side, the lane arrows.
	var checks: Array = []
	var cc: Array = []
	for i in 16:
		for j in 2:
			checks.append(Transform3D(Basis.from_scale(Vector3(0.5, 0.01, 0.5)), Vector3(u.position.x + 0.25 + i * 0.5, y + 0.012, -60.25 + j * 0.5)))
			cc.append(Color.WHITE if (i + j) % 2 == 0 else Color(0.05, 0.05, 0.05))
	_scatter("StartLine", _box(Vector3.ONE), _vertex_color_mat(0.6), checks, cc, g, false)
	_label("START / FINISH", Vector3(-36.2, y + 2.6, -60.0), Vector3(0, 0, 1), 34, Color(1, 1, 1), g)
	_label("RC RACEWAY  ·  ONE LAP UNDER 45 s OPENS THE CASE", Vector3(-22.75, y + 2.4, -58.0 + 0.05), Vector3(0, 0, 1), 26, Color(1.0, 0.85, 0.3), g)
	var board := _label("LAP  --.-", Vector3(-22.75, y + 1.4, -63.5 - 0.05), Vector3(0, 0, -1), 60, Color(0.4, 1.0, 0.5), g)
	board.name = "LapBoard"
	board.add_to_group("tour_lap_board", true)
	for p: Vector3 in [Vector3(-36, -1.0, -66), Vector3(-23, -1.0, -66.5), Vector3(-10, -1.0, -61), Vector3(-30, -1.0, -52), Vector3(-36, -1.0, -55)]:
		_light("RacewayLight", p, Color(0.85, 0.9, 1.0), 1.4, 14.0, g)
	# The display case (opens on a fast lap) and the prize inside.
	var case_at := Vector3(-39.3, y, -49.7)
	var cs := _solid_box("DisplayCase", Vector3(2.4, 2.4, 2.4), Transform3D(Basis.IDENTITY, case_at + Vector3.UP * 1.2), _mat(Color(0.7, 0.85, 0.95, 0.35), 0.05, 0.3), g, "glass")
	cs.add_to_group("tour_display_case", true)
	_own(_mi("CasePlinth", _box(Vector3(2.6, 0.3, 2.6)), _mat(Color(0.2, 0.2, 0.22), 0.6), Transform3D(Basis.IDENTITY, case_at + Vector3.UP * 0.15)), g)
	_find("TurboMotor", "turbo_motor", 1, case_at, g, true)


# ---------------------------------------------------------------- the fountain
## The south roundabout with the Reflection Fountain filled: the paving
## round it (wet, slippery) a ring; the basin deep, the rim low; a drain
## ramp up out of it; six fixtures on the rim; the drain valve under a
## stone cover; the grate in the west wall, the maintenance tunnel behind
## it and its end chamber (the plate, the coin, the remote bombs). The
## rest of the south paths as in the arena.
func _south_paths(g0: Node) -> void:
	var g := _group("SouthPaths", g0)
	var fc := FC
	var ring := StaticBody3D.new()
	ring.name = "Roundabout"
	ring.position = fc
	ring.set_meta("surface", "tile")
	var rcs := CollisionShape3D.new()
	var rsh := ConcavePolygonShape3D.new()
	rsh.set_faces(_annulus_faces(BASIN_R + RIM_T, 15.5, 64))
	rsh.backface_collision = true
	rcs.shape = rsh
	ring.add_child(rcs)
	ring.add_child(_mi("Mesh", _annulus_mesh(BASIN_R + RIM_T, 15.5, 64), paving))
	_own(ring, g)
	# (an edge under the ring's outer lip so it doesn't look paper thin)
	var edge := _cyl(15.5, 0.4, -1.0, 64)
	edge.cap_top = false
	edge.cap_bottom = false
	_own(_mi("RoundaboutEdge", edge, paving, Transform3D(Basis.IDENTITY, fc + Vector3.DOWN * 0.21)), g)
	# The basin: its floor, the rim (24 pieces; two of them, in the west,
	# the drain grate).
	_floor("BasinFloor", Rect2(fc.x - BASIN_R - 0.5, fc.z - BASIN_R - 0.5, (BASIN_R + 0.5) * 2.0, (BASIN_R + 0.5) * 2.0), BASIN_Y, _mat(Color(0.32, 0.4, 0.42), 0.8), g, "concrete", 0.5)
	var rim_m := white_stone
	var n := 24
	var seg_w := TAU * (BASIN_R + RIM_T * 0.5) / n + 0.25
	var hgt := RIM_TOP - BASIN_Y
	for i in n:
		var a := TAU * (i + 0.5) / n
		var dir := Vector3(cos(a), 0, sin(a))
		var at := fc + dir * (BASIN_R + RIM_T * 0.5) + Vector3.UP * (BASIN_Y + hgt * 0.5)
		var b := Basis.looking_at(dir, Vector3.UP)
		var is_grate := absf(wrapf(a - PI, -PI, PI)) < TAU / n
		if is_grate:
			# The grate: iron bars in front of the tunnel (goes when drained).
			var gh := WATER_Y - BASIN_Y
			var gr := _solid_box("DrainGrate%d" % i, Vector3(seg_w, gh, RIM_T), Transform3D(b, fc + dir * (BASIN_R + RIM_T * 0.5) + Vector3.UP * (BASIN_Y + gh * 0.5)), _mat(Color(0.25, 0.26, 0.27), 0.6, 0.7), g, "metal")
			gr.add_to_group("tour_drain_grate", true)
			# (stone above the tunnel's mouth: the rim's top)
			_solid_box("RimOverTunnel", Vector3(seg_w, RIM_TOP + 0.3, RIM_T), Transform3D(b, fc + dir * (BASIN_R + RIM_T * 0.5) + Vector3.UP * (RIM_TOP - (RIM_TOP + 0.3) * 0.5)), rim_m, g, "concrete")
		else:
			_solid_box("Rim%d" % i, Vector3(seg_w, hgt, RIM_T), Transform3D(b, at), rim_m, g, "concrete")
	# The water (the level's script drains it) and the deep part (the AI
	# keeps out of it: a lethal zone it knows about; the script drowns you).
	var water := MeshInstance3D.new()
	water.name = "FountainWater"
	water.mesh = _cyl(BASIN_R, 0.1, -1.0, 40)
	var wm := water_m.duplicate() as ShaderMaterial
	water.material_override = wm
	water.position = fc + Vector3.UP * WATER_Y
	water.add_to_group("tour_fountain_water", true)
	_own(water, g)
	var depth := MeshInstance3D.new()
	depth.name = "FountainDepth"
	depth.mesh = _cyl(BASIN_R - 0.05, -BASIN_Y + WATER_Y - 0.05, -1.0, 40)
	depth.material_override = _mat(Color(0.06, 0.22, 0.32, 0.55), 0.1, 0.2)
	depth.position = fc + Vector3.UP * ((BASIN_Y + WATER_Y) * 0.5 - 0.03)
	depth.add_to_group("tour_fountain_water", true)
	_own(depth, g)
	var deep := Marker3D.new()
	deep.name = "FountainDeep"
	deep.position = fc + Vector3.UP * (BASIN_Y + 0.9)
	deep.set_meta("extent", Vector3(4.6, 1.2, 4.6))
	deep.add_to_group("battle_lethal", true)
	deep.add_to_group("tour_fountain_deep", true)
	_own(deep, g)
	# The shallow drain ramp: along the basin's south side, from the deep
	# floor up to the rim's top (then over the rim, out).
	var rz := 3.2
	var rx0 := -4.6
	var rx1 := sqrt(BASIN_R * BASIN_R - rz * rz) + 0.3
	_kicker("DrainRamp", fc + Vector3(rx0, BASIN_Y, rz), -PI * 0.5, rx1 - rx0, 3.0, RIM_TOP - BASIN_Y, _mat(Color(0.55, 0.58, 0.58), 0.85), g, 0.0, "concrete")
	# The column, the bowl and the figure (from the basin's floor).
	_solid_cyl("FountainColumn", 1.0, 5.0 - BASIN_Y, fc + Vector3.UP * ((5.0 + BASIN_Y) * 0.5), white_stone, g, 0.8)
	_own(_mi("Bowl", _cyl(1.0, 0.8, 3.0, 24), white_stone, Transform3D(Basis.IDENTITY, fc + Vector3.UP * 5.3)), g)
	_own(_mi("Figure", _cyl(0.5, 2.0, 0.3, 10), bronze, Transform3D(Basis.IDENTITY, fc + Vector3.UP * 6.7)), g)
	_own(_mi("FigureHead", _sphere(0.45, 10), bronze, Transform3D(Basis.IDENTITY, fc + Vector3.UP * 8.0)), g)
	_own(_mi("Urn", _sphere(0.6, 10), bronze, Transform3D(Basis.from_scale(Vector3(1, 0.8, 1)), fc + Vector3(0.4, 8.6, 0.3))), g)
	_label("REFLECTION FOUNTAIN  ·  DEEP WATER", fc + Vector3(0, 3.0, 7.9), Vector3(0, 0, 1), 30, Color(0.85, 0.95, 1.0), g)
	# Six fixtures on the rim (spouts: break and they gush).
	var fixtures := [0.0, 70.0, 120.0, 215.0, 290.0, 330.0]
	var k := 0
	for deg: float in fixtures:
		k += 1
		var a := deg_to_rad(deg)
		var dir := Vector3(cos(a), 0, sin(a))
		var at := fc + dir * (BASIN_R + RIM_T * 0.5) + Vector3.UP * RIM_TOP
		var fx := _tprop("FountainFixture%d" % k, "fountain_fixture", at, Vector3(0.9, 1.3, 0.9), 0.8, g, {"hp": 20.0, "debris": 6, "debris_color": Color(0.85, 0.8, 0.6), "debris_size": 0.35}, atan2(dir.x, dir.z))
		fx.set_meta("surface", "concrete")
		fx.add_child(_mi("Plinth", _box(Vector3(0.9, 0.6, 0.9)), white_stone, Transform3D(Basis.IDENTITY, Vector3(0, 0.3, 0))))
		fx.add_child(_mi("Head", _sphere(0.42, 10), bronze, Transform3D(Basis.IDENTITY, Vector3(0, 0.9, 0))))
		fx.add_child(_mi("Spout", _cyl(0.1, 0.6, -1.0, 8), bronze, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.85, -0.45))))
		fx.add_to_group("tour_fountain_fixture", true)
	# The drain valve: a red wheel on a pipe on the rim's north side, under
	# a stone cover (the cover goes when four fixtures are broken).
	var va := deg_to_rad(250.0)
	var vdir := Vector3(cos(va), 0, sin(va))
	var vat := fc + vdir * (BASIN_R + RIM_T * 0.5) + Vector3.UP * RIM_TOP
	var valve := _tprop("DrainValve", "drain_valve", vat, Vector3(1.0, 1.1, 1.0), 0.8, g, {"hp": 15.0, "effect": "keep", "debris": 6, "debris_color": Color(0.8, 0.12, 0.08), "debris_size": 0.3}, atan2(vdir.x, vdir.z))
	valve.add_child(_mi("Pipe", _cyl(0.18, 1.0, -1.0, 8), iron, Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0))))
	var wheel := TorusMesh.new()
	wheel.inner_radius = 0.3
	wheel.outer_radius = 0.42
	valve.add_child(_mi("Wheel", wheel, _mat(Color(0.85, 0.1, 0.06), 0.5, 0.3), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.95, 0))))
	valve.add_to_group("tour_drain_valve", true)
	var cover := _solid_box("ValveCover", Vector3(1.5, 1.4, 1.5), Transform3D(Basis(Vector3.UP, atan2(vdir.x, vdir.z)), vat + Vector3.UP * 0.7), white_stone, g, "concrete")
	cover.add_to_group("tour_valve_cover", true)
	# The maintenance tunnel west from the grate, and its end chamber.
	var tw := _mat(Color(0.4, 0.42, 0.4), 0.8)
	var tfloor := _mat(Color(0.3, 0.32, 0.3), 0.8)
	var tx1 := fc.x - BASIN_R - RIM_T + 0.2
	var th := -0.3 - BASIN_Y
	_floor("TunnelFloor", Rect2(TUN_X, TUN_Z.x, tx1 - TUN_X, TUN_Z.y - TUN_Z.x), BASIN_Y, tfloor, g, "concrete", 0.4)
	for zz: float in [TUN_Z.x - 0.25, TUN_Z.y + 0.25]:
		_solid_box("TunnelWall", Vector3(tx1 - TUN_X, th, 0.5), Transform3D(Basis.IDENTITY, Vector3((TUN_X + tx1) * 0.5, BASIN_Y + th * 0.5, zz)), tw, g, "concrete")
	var ch := CHAMBER
	_floor("ChamberFloor", ch, BASIN_Y, tfloor, g, "concrete", 0.4)
	_solid_box("ChamberW", Vector3(0.5, th, ch.size.y + 1.0), Transform3D(Basis.IDENTITY, Vector3(ch.position.x - 0.25, BASIN_Y + th * 0.5, ch.get_center().y)), tw, g, "concrete")
	for zz: float in [ch.position.y - 0.25, ch.end.y + 0.25]:
		_solid_box("ChamberNS", Vector3(ch.size.x + 0.5, th, 0.5), Transform3D(Basis.IDENTITY, Vector3(ch.get_center().x, BASIN_Y + th * 0.5, zz)), tw, g, "concrete")
	# (its east wall, either side of the tunnel's end)
	_solid_box("ChamberE1", Vector3(0.5, th, TUN_Z.x - ch.position.y), Transform3D(Basis.IDENTITY, Vector3(ch.end.x + 0.25, BASIN_Y + th * 0.5, (ch.position.y + TUN_Z.x) * 0.5)), tw, g, "concrete")
	_solid_box("ChamberE2", Vector3(0.5, th, ch.end.y - TUN_Z.y), Transform3D(Basis.IDENTITY, Vector3(ch.end.x + 0.25, BASIN_Y + th * 0.5, (TUN_Z.y + ch.end.y) * 0.5)), tw, g, "concrete")
	for p: Vector3 in [Vector3(-26, -1.0, 57), Vector3(-34, -1.0, 57), Vector3(-42, -1.0, 57)]:
		_light("TunnelLight", p, Color(0.7, 0.9, 1.0), 1.2, 9.0, g)
	# The enormous lost coin, standing on its edge.
	var gold := _mat(Color(0.95, 0.76, 0.3), 0.3, 0.9)
	_own(_mi("LostCoin", _cyl(1.3, 0.25, -1.0, 28), gold, Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.FORWARD, 0.0), Vector3(-44.6, BASIN_Y + 1.3, 60.8))), g)
	_label("1¢", Vector3(-44.6, BASIN_Y + 1.3, 60.66), Vector3(0, 0, -1), 60, Color(0.6, 0.4, 0.1), g)
	# The rest as in the arena.
	for kk: int in [2, 3]:
		var a := PI * 0.25 + kk * PI * 0.5
		_bench(fc + Vector3(cos(a) * 14.0, 0, sin(a) * 14.0), -a - PI * 0.5, g)
	for kk in 4:
		var a := kk * PI * 0.5 + PI * 0.25
		_lamp(fc + Vector3(cos(a) * 12.0, 0, sin(a) * 12.0), g)
	var up := Transform3D(Basis(Vector3.UP, 0.25), Vector3(2.0, 1.9, 47.5))
	_solid_box("ObeliskTop", Vector3(5.0, 4.4, 9.0), up, obelisk_m, g, "concrete")
	_shards("TopShards", Vector3(2, 0, 53), 3.0, 12, g, obelisk_m)
	var pyr := PackedVector3Array([Vector3(-2.6, 0, -2.6), Vector3(2.6, 0, -2.6), Vector3(-2.6, 5.2, -2.6), Vector3(2.6, 5.2, -2.6),
		Vector3(0, 2.6, 3.6)])
	_hull_body("Pyramidion", pyr, Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.RIGHT, 0.0), Vector3(-1, -0.4, 64.5)), obelisk_m, g, "concrete")
	_own(_mi("TipGold", _sphere(0.5, 8), gold, Transform3D(Basis.IDENTITY, Basis(Vector3.UP, 0.4) * Vector3(0, 2.2, 3.5) + Vector3(-1, -0.4, 64.5))), g)
	for p: Vector3 in [Vector3(-26, 0, 44), Vector3(-3, 0, 44.5)]:
		_tree(p, rng.randf_range(13, 17))


# ---------------------------------------------------------------- north lawn: Memorial Walk
func _north_lawn(g0: Node) -> void:
	super._north_lawn(g0)
	var g := _group("MemorialWalk", g0)
	var walk := _tex_mat(Color(0.62, 0.58, 0.52), "stone", 0.15, 0.8)
	_floor("MemorialWalkFloor", Rect2(-66, -44, 25, 6), -0.012, walk, g, "concrete", 0.3)
	_own(_mi("WalkSign", _box(Vector3(5.0, 1.0, 0.15)), bronze, Transform3D(Basis.IDENTITY, Vector3(-66.5, 2.4, -37.2))), g)
	_label("MEMORIAL WALK  ·  HEROES' PASSAGE", Vector3(-66.5, 2.4, -37.1), Vector3(0, 0, 1), 30, Color(1.0, 0.92, 0.7), g)
	_tube("SignPost", [Vector3(-66.5, 0, -37.3), Vector3(-66.5, 1.9, -37.3)], 0.1, iron, g)
	# The monument pedestals: granite plinths with busts, urns and little
	# statues of made-up Meriden worthies (they topple onto whoever's near).
	var spots := [Vector3(-60.5, 0, -45.0), Vector3(-48.8, 0, -46.8), Vector3(-43.0, 0, -48.5), Vector3(-63.0, 0, -38.9),
		Vector3(-74.0, 0, -40.0), Vector3(-49.0, 0, -38.9), Vector3(-43.5, 0, -38.9), Vector3(-43.5, 0, -33.0)]
	var tops := ["bust", "urn", "statue", "bust", "urn", "statue", "bust", "eagle"]
	var names := ["E. CLOCKWORTH", "THE TINSMITHS", "M. SILVERTON", "J. HUBBARD-ISH", "THE BRITANNIA BAND", "A. PEWTERMAN", "THE TROLLEY MEN", "THE CRESCENT"]
	var i := 0
	for p: Vector3 in spots:
		var sb := _tprop("Pedestal%d" % (i + 1), "pedestal", p, Vector3(1.8, 2.6, 1.8), 1.2, g, {"hp": 55.0, "debris": 10, "debris_color": Color(0.6, 0.6, 0.58), "debris_size": 0.6})
		sb.set_meta("surface", "concrete")
		sb.add_child(_mi("Plinth", _box(Vector3(1.6, 2.0, 1.6)), granite, Transform3D(Basis.IDENTITY, Vector3(0, 1.0, 0))))
		sb.add_child(_mi("Cap", _box(Vector3(1.9, 0.25, 1.9)), _mat(Color(0.5, 0.5, 0.5), 0.7), Transform3D(Basis.IDENTITY, Vector3(0, 2.1, 0))))
		sb.add_child(_mi("Plaque", _box(Vector3(1.0, 0.5, 0.05)), bronze, Transform3D(Basis.IDENTITY, Vector3(0, 1.3, 0.82))))
		match str(tops[i]):
			"bust":
				sb.add_child(_mi("Bust", _cyl(0.45, 0.6, 0.3, 10), bronze, Transform3D(Basis.IDENTITY, Vector3(0, 2.5, 0))))
				sb.add_child(_mi("Head", _sphere(0.32, 10), bronze, Transform3D(Basis.IDENTITY, Vector3(0, 3.05, 0))))
			"urn":
				sb.add_child(_mi("Urn", _sphere(0.5, 10), bronze, Transform3D(Basis.from_scale(Vector3(1, 1.2, 1)), Vector3(0, 2.75, 0))))
			"statue":
				sb.add_child(_mi("Figure", _cyl(0.3, 1.3, 0.22, 8), bronze, Transform3D(Basis.IDENTITY, Vector3(0, 2.9, 0))))
				sb.add_child(_mi("Head", _sphere(0.24, 8), bronze, Transform3D(Basis.IDENTITY, Vector3(0, 3.7, 0))))
			_:
				sb.add_child(_mi("Eagle", _box(Vector3(1.4, 0.2, 0.5)), bronze, Transform3D(Basis(Vector3.BACK, 0.2), Vector3(0, 2.6, 0))))
		var lb := Label3D.new()
		lb.text = str(names[i])
		lb.font_size = 18
		lb.outline_size = 0
		lb.pixel_size = 0.01
		lb.modulate = Color(0.25, 0.18, 0.1)
		lb.position = Vector3(0, 1.3, 0.86)
		sb.add_child(lb)
		sb.add_to_group("tour_pedestal", true)
		i += 1


var _planter_n := 0


## A stone planter full of flowers (breaks: dirt and petals everywhere).
func _planter(p: Vector3, parent: Node) -> void:
	_planter_n += 1
	var sb := _tprop("Planter%d" % _planter_n, "planter", p, Vector3(2.2, 1.0, 2.2), 1.2, parent, {"hp": 20.0, "ram_damage": 1.5, "debris": 10, "debris_color": Color(0.36, 0.25, 0.15), "debris_size": 0.4})
	sb.set_meta("surface", "concrete")
	sb.add_child(_mi("Box", _box(Vector3(2.2, 0.9, 2.2)), _tex_mat(Color(0.66, 0.62, 0.56), "stone", 0.2), Transform3D(Basis.IDENTITY, Vector3(0, 0.45, 0))))
	sb.add_child(_mi("Soil", _box(Vector3(1.9, 0.1, 1.9)), _mat(Color(0.3, 0.2, 0.12), 0.95), Transform3D(Basis.IDENTITY, Vector3(0, 0.92, 0))))
	for k in 7:
		var col: Color = [Color(0.95, 0.3, 0.4), Color(1.0, 0.85, 0.2), Color(0.95, 0.95, 0.95), Color(0.75, 0.45, 0.95), Color(1.0, 0.55, 0.75)][k % 5]
		sb.add_child(_mi("Flower", _sphere(0.28, 6), _mat(col, 0.8), Transform3D(Basis.IDENTITY, Vector3(rng.randf_range(-0.7, 0.7), 1.15, rng.randf_range(-0.7, 0.7)))))
	sb.add_to_group("tour_planter", true)


# ---------------------------------------------------------------- the bandstand
## The arena's pavilion as the Bandstand (speakers, folding chairs, a
## banner) and, in the forecourt's north-east corner, the Groundskeeper's
## Yard (the generator, the giant mower, wheelbarrows, fertilizer).
func _pavilion(g0: Node) -> void:
	super._pavilion(g0)
	var g := _group("Bandstand", g0)
	var spk := [Vector3(60.0, ROOF_Y, -60.8), Vector3(65.0, ROOF_Y, -60.8), Vector3(74.6, ROOF_Y, -54.5), Vector3(74.6, ROOF_Y, -49.6),
		Vector3(58.6, 0, -63.4), Vector3(71.5, 0, -63.4)]
	var i := 0
	for p: Vector3 in spk:
		i += 1
		var yaw := PI * 0.5 if p.y > 1.0 and p.x > 70.0 else PI
		var sb := _tprop("Speaker%d" % i, "speaker", p, Vector3(1.4, 2.4, 1.2), 1.2, g, {"hp": 30.0, "debris": 8, "debris_color": Color(0.1, 0.1, 0.11), "debris_size": 0.4}, yaw)
		sb.add_child(_mi("Cab", _box(Vector3(1.4, 2.4, 1.2)), _mat(Color(0.08, 0.08, 0.09), 0.6), Transform3D(Basis.IDENTITY, Vector3(0, 1.2, 0))))
		for k in 2:
			sb.add_child(_mi("Cone", _cyl(0.42 - k * 0.18, 0.06, -1.0, 16), _mat(Color(0.25, 0.25, 0.27), 0.4, 0.5), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.75 + k * 1.0, -0.62))))
		sb.add_child(_mi("Led", _box(Vector3(0.2, 0.08, 0.04)), _mat(Color(0.3, 1.0, 0.4), 0.3, 0.0, 2.0), Transform3D(Basis.IDENTITY, Vector3(0.45, 2.15, -0.62))))
		sb.add_to_group("tour_speaker", true)
	# Folding chairs in rows in front (looks: light enough to drive through).
	var chairs: Array = []
	var backs: Array = []
	for r in 2:
		for c in 7:
			var p := Vector3(54.0 + c * 1.1, 0, -43.6 + r * 1.3)
			chairs.append(Transform3D(Basis.from_scale(Vector3(0.7, 0.08, 0.7)), p + Vector3.UP * 0.7))
			backs.append(Transform3D(Basis.from_scale(Vector3(0.7, 0.6, 0.08)), p + Vector3(0, 1.0, 0.33)))
	_scatter("Chairs", _box(Vector3.ONE), _mat(Color(0.6, 0.62, 0.65), 0.4, 0.7), chairs, [], g)
	_scatter("ChairBacks", _box(Vector3.ONE), _mat(Color(0.6, 0.62, 0.65), 0.4, 0.7), backs, [], g)
	_own(_mi("Banner", _box(Vector3(10.0, 1.4, 0.1)), _mat(Color(0.75, 0.12, 0.2), 0.6), Transform3D(Basis.IDENTITY, Vector3(66, ROOF_Y - 1.6, -45.7))), g)
	_label("THE BANDSTAND  ·  SHOWTIME", Vector3(66, ROOF_Y - 1.6, -45.63), Vector3(0, 0, 1), 44, Color(1.0, 0.92, 0.6), g)
	_planter(Vector3(52.5, 0, -46.0), g)
	_planter(Vector3(77.0, 0, -42.5), g)
	_yard(g0)


func _yard(g0: Node) -> void:
	var g := _group("GroundskeepersYard", g0)
	var y_floor := _tex_mat(Color(0.5, 0.46, 0.38), "sand", 0.2)
	_own(_mi("YardGravel", _box(Vector3(9.0, 0.02, 10.0)), y_floor, Transform3D(Basis.IDENTITY, Vector3(81.5, 0.012, -67.0))), g)
	_own(_mi("YardSign", _box(Vector3(4.6, 1.0, 0.1)), _mat(Color(0.95, 0.95, 0.9), 0.6), Transform3D(Basis.IDENTITY, Vector3(81.5, 2.6, -61.7))), g)
	_label("GROUNDSKEEPER  ·  EMPLOYEES ONLY", Vector3(81.5, 2.6, -61.63), Vector3(0, 0, 1), 26, Color(0.7, 0.1, 0.08), g)
	for x: float in [79.4, 83.6]:
		_tube("YardSignPost", [Vector3(x, 0, -61.7), Vector3(x, 2.1, -61.7)], 0.08, iron, g)
	# The generator (breaks: sparks, and the sprinklers go haywire).
	# (everything flush with the walls: no pockets for a car to get stuck in)
	var gen := _tprop("Generator", "generator", Vector3(84.9, 0, -70.5), Vector3(2.0, 1.8, 3.0), 1.6, g, {"hp": 50.0, "effect": "sparks", "debris": 10, "debris_color": Color(0.85, 0.65, 0.1), "debris_size": 0.5})
	gen.add_child(_mi("Body", _box(Vector3(2.0, 1.5, 3.0)), _mat(Color(0.9, 0.7, 0.1), 0.5, 0.3), Transform3D(Basis.IDENTITY, Vector3(0, 0.95, 0))))
	gen.add_child(_mi("Frame", _box(Vector3(2.1, 0.2, 3.1)), _mat(Color(0.1, 0.1, 0.1), 0.6), Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0))))
	gen.add_child(_mi("Exhaust", _cyl(0.12, 0.8, -1.0, 8), iron, Transform3D(Basis.IDENTITY, Vector3(0.6, 2.0, 1.0))))
	gen.add_to_group("tour_generator", true)
	# The giant lawn mower, wheelbarrows, fertilizer sacks, a hose reel.
	var red := _mat(Color(0.8, 0.12, 0.1), 0.5, 0.3)
	var mower := _solid_box("Mower", Vector3(2.4, 1.6, 3.6), Transform3D(Basis.IDENTITY, Vector3(84.8, 0.8, -64.4)), red, g, "metal")
	mower.add_child(_mi("Handle", _box(Vector3(2.0, 0.12, 0.12)), iron, Transform3D(Basis.IDENTITY, Vector3(0, 1.6, 2.4))))
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.4, 1.4]:
			mower.add_child(_mi("Wheel", _cyl(0.45, 0.3, -1.0, 12), _mat(Color(0.08, 0.08, 0.08), 0.8), Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(s * 1.25, -0.35, z))))
	for p: Vector3 in [Vector3(79.0, 0, -71.0), Vector3(80.2, 0, -71.0)]:
		var wb := _solid_box("Wheelbarrow", Vector3(1.2, 0.9, 2.0), Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.45), _mat(Color(0.2, 0.45, 0.25), 0.5, 0.4), g, "metal")
		wb.add_child(_mi("Wheel", _cyl(0.3, 0.15, -1.0, 10), _mat(Color(0.08, 0.08, 0.08), 0.8), Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, -0.2, -1.0))))
	var sacks: Array = []
	for k in 6:
		sacks.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.2, 0.2)) * Basis.from_scale(Vector3(1.0, 0.35, 0.6)), Vector3(81.3 + (k % 3) * 1.0, 0.2 + int(k / 3) * 0.36, -71.4)))
	_scatter("FertilizerSacks", _box(Vector3.ONE), _mat(Color(0.85, 0.8, 0.65), 0.95), sacks, [], g)
	_own(_mi("HoseReel", TorusMesh.new(), _mat(Color(0.2, 0.6, 0.25), 0.6), Transform3D(Basis(Vector3.BACK, PI * 0.5) * Basis.from_scale(Vector3(0.8, 0.8, 0.8)), Vector3(85.5, 0.9, -66.5))), g)
	# The sprinklers round the forecourt and the east lawn (still till the
	# generator's broken).
	for p: Vector3 in [Vector3(81.0, 0, -44.0), Vector3(81.0, 0, -31.0), Vector3(47.5, 0, -42.0), Vector3(52.0, 0, -66.0)]:
		var m := Marker3D.new()
		m.name = "Sprinkler"
		m.position = p
		m.add_to_group("tour_sprinkler", true)
		m.add_child(_mi("Head", _cyl(0.18, 0.3, 0.1, 8), _mat(Color(0.2, 0.2, 0.22), 0.5, 0.6), Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 0))))
		_own(m, g)


# ---------------------------------------------------------------- the rest
## The festival booths ("the festival of international architecture"):
## along the boundary walks; each hides a weapon.
func _booths(g0: Node) -> void:
	var g := _group("FestivalBooths", g0)
	var spots := [[Vector3(-84.3, 0, -12.0), -PI * 0.5], [Vector3(-84.3, 0, 26.0), -PI * 0.5], [Vector3(-84.3, 0, -62.0), -PI * 0.5],
		[Vector3(84.6, 0, 10.0), PI * 0.5], [Vector3(84.6, 0, 30.0), PI * 0.5], [Vector3(48.0, 0, 70.4), 0.0], [Vector3(72.0, 0, 70.4), 0.0],
		[Vector3(84.6, 0, -18.0), PI * 0.5]]
	var themes := [["PAGODA PAVILION", Color(0.85, 0.15, 0.12)], ["LEANING TOWERS", Color(0.95, 0.85, 0.6)], ["BIG BEN-ISH", Color(0.45, 0.35, 0.25)],
		["EIFFEL-ISH", Color(0.4, 0.42, 0.48)], ["OPERA HOUSE", Color(0.95, 0.95, 0.92)], ["COLOSSEUM-ISH", Color(0.85, 0.72, 0.5)],
		["CANAL HOUSES", Color(0.3, 0.55, 0.85)], ["PYRAMID PLACE", Color(0.95, 0.8, 0.35)]]
	var i := 0
	for s in spots:
		var p: Vector3 = s[0]
		var yaw: float = s[1]
		var col: Color = themes[i][1]
		var sb := _tprop("Booth%d" % (i + 1), "booth", p, Vector3(3.0, 2.8, 2.2), 1.6, g, {"hp": 30.0, "ram_damage": 2.0, "drop": "weapon", "debris": 10, "debris_color": col, "debris_size": 0.5}, yaw)
		sb.set_meta("surface", "wood")
		sb.add_child(_mi("Counter", _box(Vector3(3.0, 1.1, 1.0)), _mat(col, 0.7), Transform3D(Basis.IDENTITY, Vector3(0, 0.55, -0.6))))
		sb.add_child(_mi("Back", _box(Vector3(3.0, 2.6, 0.2)), _mat(col.darkened(0.3), 0.7), Transform3D(Basis.IDENTITY, Vector3(0, 1.3, 1.0))))
		for x: float in [-1.4, 1.4]:
			sb.add_child(_mi("Post", _box(Vector3(0.12, 2.8, 0.12)), wood, Transform3D(Basis.IDENTITY, Vector3(x, 1.4, -1.0))))
		var stripes := _mat(Color(1, 1, 1), 0.7)
		for k in 5:
			sb.add_child(_mi("Awning", _box(Vector3(0.6, 0.08, 2.4)), _mat(col, 0.7) if k % 2 == 0 else stripes, Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(-1.2 + k * 0.6, 2.85, 0))))
		var model := _mi("Model", _box(Vector3(0.6, 0.9, 0.6)), _mat(col.lightened(0.3), 0.6), Transform3D(Basis.IDENTITY, Vector3(0, 1.55, -0.6)))
		sb.add_child(model)
		var lb := Label3D.new()
		lb.text = str(themes[i][0])
		lb.font_size = 26
		lb.outline_size = 6
		lb.pixel_size = 0.012
		lb.position = Vector3(0, 2.3, -1.12)
		lb.rotation.y = PI
		sb.add_child(lb)
		sb.add_to_group("tour_booth", true)
		i += 1


func _planters(g0: Node) -> void:
	var g := _group("Planters", g0)
	# The north-west lawn corner (where its trees were: under the fallen
	# tower later), and by the fountain.
	for p: Vector3 in [Vector3(-28.5, 0, -22), Vector3(-22, 0, -28.5), Vector3(-30.0, 0, 51.0), Vector3(6.5, 0, 63.5),
			Vector3(29.5, 0, -16.5), Vector3(-29.5, 0, 16.5), Vector3(29.5, 0, 16.5), Vector3(-16.5, 0, 29.5)]:
		_planter(p, g)


## Six wooden barricades (rammed or shot open: shortcuts): the courts'
## three gaps (the middle one twice), the end of Memorial Walk, the
## Groundskeeper's Yard.
func _barricades(g0: Node) -> void:
	var g := _group("Barricades", g0)
	var spots := [[Vector3(-3.0, 0, -44.0), 0.0, 5.8], [Vector3(3.0, 0, -44.0), 0.0, 5.8], [Vector3(-37.0, 0, -44.0), 0.0, 9.8],
		[Vector3(42.0, 0, -67.0), PI * 0.5, 9.8], [Vector3(-65.7, 0, -41.0), PI * 0.5, 5.8], [Vector3(81.5, 0, -61.6), 0.0, 8.8]]
	var i := 0
	var plank := _tex_mat(Color(0.7, 0.55, 0.32), "planks", 0.3, 0.9)
	var stripe := _mat(Color(0.95, 0.5, 0.08), 0.6)
	for s in spots:
		i += 1
		var p: Vector3 = s[0]
		var yaw: float = s[1]
		var w: float = s[2]
		var sb := _tprop("Barricade%d" % i, "barricade", p, Vector3(w, 1.4, 0.5), w * 0.5, g, {"hp": 30.0, "ram_damage": 4.0, "debris": 10, "debris_color": Color(0.7, 0.55, 0.32), "debris_size": 0.6}, yaw)
		sb.set_meta("surface", "wood")
		for k in 2:
			sb.add_child(_mi("Board", _box(Vector3(w, 0.32, 0.12)), plank if k == 0 else stripe, Transform3D(Basis.IDENTITY, Vector3(0, 0.55 + k * 0.6, 0))))
		var legs := int(w / 2.0) + 1
		for k in legs:
			var x := -w * 0.5 + 0.2 + (w - 0.4) * float(k) / maxf(legs - 1, 1)
			for sgn: float in [-1.0, 1.0]:
				sb.add_child(_mi("Leg", _box(Vector3(0.1, 1.5, 0.1)), plank, Transform3D(Basis(Vector3.RIGHT, sgn * 0.3), Vector3(x, 0.7, sgn * 0.2))))
		sb.add_to_group("tour_barricade", true)


## The souvenir machine against the pedestal, by the obelisk's foot: three
## tokens and it opens on the Tourist Trap (shown inside, under glass).
func _machine(g0: Node) -> void:
	var g := _group("SouvenirMachine", g0)
	var m := _solid_box("SouvenirMachine", Vector3(1.8, 3.0, 1.2), Transform3D(Basis.IDENTITY, MACHINE + Vector3.UP * 1.5), _mat(Color(0.9, 0.2, 0.45), 0.5, 0.3), g, "metal")
	m.add_child(_mi("Glass", _box(Vector3(1.3, 1.6, 0.05)), _mat(Color(0.75, 0.9, 1.0, 0.4), 0.1), Transform3D(Basis.IDENTITY, Vector3(-0.1, 0.2, 0.62))))
	m.add_child(_mi("Slot", _box(Vector3(0.3, 0.1, 0.05)), _mat(Color(0.95, 0.8, 0.2), 0.3, 0.8, 0.8), Transform3D(Basis.IDENTITY, Vector3(0.65, 0.3, 0.62))))
	m.add_child(_mi("Top", _box(Vector3(1.9, 0.5, 1.3)), _mat(Color(1.0, 0.85, 0.3), 0.4, 0.0, 0.8), Transform3D(Basis.IDENTITY, Vector3(0, 1.55, 0))))
	var l := Label3D.new()
	l.text = "SOUVENIRS\n3 TOKENS"
	l.font_size = 32
	l.outline_size = 8
	l.pixel_size = 0.01
	l.position = Vector3(0, 1.55, 0.67)
	m.add_child(l)
	m.add_to_group("tour_souvenir_machine", true)
	# The prize: a little stunt car in the glass (shown when it opens).
	var prize := Node3D.new()
	prize.name = "TouristTrapPrize"
	prize.visible = false
	prize.position = MACHINE + Vector3(-0.1, 1.5, 0.2)
	prize.add_to_group("tour_souvenir_prize", true)
	var pink := _mat(Color(1.0, 0.45, 0.7), 0.3, 0.5)
	prize.add_child(_mi("Body", _box(Vector3(0.9, 0.25, 0.45)), pink))
	prize.add_child(_mi("Cabin", _box(Vector3(0.4, 0.2, 0.38)), _mat(Color(0.2, 0.25, 0.35), 0.2), Transform3D(Basis.IDENTITY, Vector3(-0.05, 0.2, 0))))
	for sx: float in [-0.3, 0.3]:
		for sz: float in [-0.24, 0.24]:
			prize.add_child(_mi("Wheel", _cyl(0.12, 0.1, -1.0, 10), _mat(Color(0.05, 0.05, 0.05), 0.8), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(sx, -0.12, sz))))
	_own(prize, g)
	_own(_mi("MachineLight", _sphere(0.25, 8), _mat(Color(1.0, 0.3, 0.6), 0.3, 0.0, 2.0), Transform3D(Basis.IDENTITY, MACHINE + Vector3(0.7, 3.3, 0.5))), g)


# ---------------------------------------------------------------- pickups etc
func _pickups(g0: Node) -> void:
	super._pickups(g0)
	var g := _group("TourFinds", g0)
	# The plate and the remote bombs at the far end of the drain tunnel.
	_item("Plate3", "plate", 3, Vector3(-42.0, BASIN_Y, 57.0), g)
	_find("RemoteBombs", "remote_bombs", 1, Vector3(-42.5, BASIN_Y, 53.5), g)
	# Tokyo Drift: in the service box.
	_item("FullHealth", "full_health", 1, Vector3(26.0, PED_H - 0.4, 1.0), g)
	_find("PowerMissiles", "power_missiles", 1, Vector3(27.3, PED_H - 0.4, -1.0), g)
	# The souvenir tokens: the bandstand, (the train's last carriage: built
	# with it), the tower's observation platform.
	_find("Token1", "token", 1, Vector3(61.5, 0, -54.0), g)
	_find("Token3", "token", 3, Vector3(-6.0, PED_H, 6.0), g)
	# In the wreckage once the tower's down: Mega Health on the fallen shaft,
	# the weapon cache in the foundation (the arch).
	_find("MegaHealth", "mega_health", 1, DECK_S0 + _fall_d() * 22.0, g, true)
	_find("WeaponCache", "weapon_cache", 1, Vector3(0, 0, 0), g, true)


func _navs(g0: Node) -> void:
	super._navs(g0)
	var g := g0.get_node("Nav")
	# (The plaza corners clear of the tower's feet.)
	for id: String in ["pNW", "pNE", "pSE", "pSW"]:
		var m := g.get_node("Nav_" + id) as Node3D
		m.position = Vector3(signf(m.position.x) * 19.0, 0, signf(m.position.z) * 19.0)
	# The arch is shut (the foundation) till the tower falls.
	g.get_node("Nav_pW").set_meta("links", PackedStringArray([]))
	# Little Meriden's on the west court: no route through the middle.
	var cmw := g.get_node("Nav_cMW")
	var links: PackedStringArray = cmw.get_meta("links")
	var keep := PackedStringArray()
	for l in links:
		if l != "cM":
			keep.append(l)
	cmw.set_meta("links", keep)
	# Opened when the tower comes down: the arch, the fallen shaft.
	var d := _fall_d()
	var later := {
		"aM": [Vector3(0, 0, 0), ["pW", "pE"]],
		"fT1": [Vector3(DECK_S0.x, 5.0, DECK_S0.z) + d * 14.0, ["tNW"]],
		"fT2": [Vector3(DECK_S0.x, 5.0, DECK_S0.z) + d * 30.0, ["fT1"]],
		"fT3": [Vector3(-46.0, 0, -46.0), ["fT2", "lE2"]],
	}
	for id in later:
		var m := Marker3D.new()
		m.name = "Nav_" + id
		m.position = later[id][0]
		m.set_meta("id", id)
		m.set_meta("links", PackedStringArray(later[id][1]))
		m.set_meta("tour_set", "collapse")
		m.set_meta("no_spawn", true)
		m.add_to_group("tour_nav_later", true)
		_own(m, g)
