extends "res://tools/build_battle_rooftop.gd"
## Connecticut Tour, Level 1: Merry Den Mall Rooftop, "Condemned" (Rauel's
## CT Tour doc, Oct 14; design/battlesville-ct-tour-mode.md). The Battlesville
## arena (build_battle_rooftop.gd: everything there is here too) plus:
##   the mall under the roof: its upper level (the concourse), with a
##     plywood hoarding along both sides; behind it, down in the mall, RC
##     car racing on one side and Soc-Car on the other (Rauel: seen when
##     the cars crash down into the mall). The hoarding comes down with the
##     roof, or with the dock shutter.
##   the Rooftop Collapse: three marked structural supports round the middle
##     of the roof; break all three and that part of the roof falls into the
##     concourse: two slabs, now ramps down into the mall and back up
##   Skylight Alley: four skylights over the concourse that break (a drop in)
##   the Ventilation Run: a narrow duct from the concourse up to the roof,
##     the secret ricochet missile half way along
##   the loading dock on the lower roof (boxes, dumpsters, pallets, a
##     vending machine), its security shutter (three explosive hits) onto a
##     service corridor down into the mall, plate 1/8 in it
##   the MERIDEN SQUARE sign on the HVAC lane: shoot it down, a hidden
##     full-health kit behind it
##   three battery packs (the roof, the dock, the concourse) for the locked
##     workshop in the stairwell penthouse: Gunther Northman's Oh-Kei Truck
##   55 breakable things in all (carts, box stacks, cones, barriers,
##     skylights, vending machines, junction boxes, HVAC units, the sign)
## The level's events and secrets run in scripts/battle/tour/meriden_tour.gd.
## Everything's laid out at the arena's first size and scaled by K with it.
## Run: godot --headless --path . --script res://tools/build_tour_rooftop.gd

const HOLE := Rect2(-12, -17, 24, 13)            # the part of the roof that falls
const CON_Y := -9.0                              # the concourse floor
const CON := Rect2(-40, -42, 80, 44)             # the concourse (x -40..40, z -42..2)
const ATRIUM_Y := -10.0                          # the mall's lower level, just below (seen over the rail)
const SKYLIGHTS := [Vector3(-28, 0, -28), Vector3(-28, 0, -8), Vector3(20, 0, -30), Vector3(18, 0, -6)]
const SKY_SIZE := Vector2(4, 6)
const VENT_X := 27.0                             # the duct (3 wide) and its way out
const VENT_HOLE := Rect2(25.5, -20, 3, 8)
## Under the dock house (on the lower roof's flat, west of the trench's
## shaft): the ramp down; the corridor runs on north under the roof.
const DOCK_HOLE := Rect2(-28.5, 42, 5, 8)
const CORRIDOR_X := -26.0
const SUPPORTS := [Vector3(0, 0, -20.5), Vector3(14.5, 0, -10), Vector3(-15, 0, -2)]

var tile: Material
var ply: Material


func _configure() -> void:
	super._configure()
	OUT = "res://scenes/battle/tour/rooftop.tscn"
	TRACK_ID = "tour_rooftop"


func _features() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://scenes/battle/tour"))
	tile = _mat(Color(0.56, 0.54, 0.51), 0.45)
	ply = _tex_mat(Color(0.72, 0.58, 0.38), "planks", 0.3, 0.9)
	super._features()
	# (The mall's down there: the arena's kill height goes below it.)
	var mgr := _root.get_node("BattleManager")
	mgr.set("kill_height", -30.0 * K)
	# The mall below, seen through the glass (unscaled: the cars are their
	# own size). The atria are x 40..75 either side, z -42..2.
	for side: float in [-1.0, 1.0]:
		var show := Node3D.new()
		show.name = "MallRace" if side < 0 else "MallSocCar"
		show.set_script(load("res://scripts/battle/tour/mall_show.gd"))
		show.set("kind", "race" if side < 0 else "soccar")
		show.set("size", Vector2(35.0 * K - 2.0, 44.0 * K - 2.0))
		show.position = Vector3(side * 57.5 * K, ATRIUM_Y * K + 0.05, -20.0 * K)
		_own(show, _root)
	var lv := Node.new()
	lv.name = "MeridenTour"
	lv.set_script(load("res://scripts/battle/tour/meriden_tour.gd"))
	lv.set("k", K)
	lv.add_to_group("tour_level", true)
	_own(lv, _root)
	# (The breakables get their meshes after they're owned: own those too,
	# or they'd not be saved.)
	for n in _root.find_children("*", "", true, false):
		if n.owner == null:
			n.owner = _root


# ---------------------------------------------------------------- the deck
## The arena's deck, with holes: where the roof falls in, the skylights,
## the vent's way out.
func _deck(g0: Node) -> void:
	var g := _group("Deck", g0)
	var t := TRENCH
	var holes: Array = [HOLE, VENT_HOLE]
	for s: Vector3 in SKYLIGHTS:
		holes.append(Rect2(s.x - SKY_SIZE.x * 0.5, s.z - SKY_SIZE.y * 0.5, SKY_SIZE.x, SKY_SIZE.y))
	_floor_holes("DeckN", Rect2(X0, Z0, X1 - X0, t.position.y - Z0), holes, 0.0, deck_mat, g)
	_floor("DeckW", Rect2(X0, t.position.y, t.position.x - X0, t.size.y), 0.0, deck_mat, g, "asphalt")
	_floor("DeckE", Rect2(t.end.x, t.position.y, X1 - t.end.x, t.size.y), 0.0, deck_mat, g, "asphalt")
	# (Nov 9, flashing) The rim stops at the wall face down to the lower
	# roof (RimFace, 0.6 deep) instead of sharing its faces.
	_floor("Rim", Rect2(-45, t.end.y, 90, 3.4), 0.0, deck_mat, g, "asphalt")
	_floor("DeckSW", Rect2(X0, t.end.y, 30, Z1 - t.end.y), 0.0, deck_mat, g, "asphalt")
	_floor("DeckSE", Rect2(45, t.end.y, 30, Z1 - t.end.y), 0.0, deck_mat, g, "asphalt")
	# Stains and patches (not over the holes: they'd float).
	var stains: Array = []
	for i in 40:
		var p := Vector3(rng.randf_range(X0 + 4, X1 - 4), 0.012, rng.randf_range(Z0 + 4, 18))
		if _in_any(p, holes, 3.5):
			continue
		var r := rng.randf_range(1.0, 3.4)
		stains.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(r, 0.01, r * rng.randf_range(0.5, 1.1))), p))
	_scatter("Stains", _cyl(1.0, 1.0, -1.0, 14), _mat(Color(0.12, 0.12, 0.12, 0.45), 0.4, 0.2), stains, [], g, false)
	# The decorative skylights that stay (the old cracked ones, away from the mall).
	var glass := _mat(Color(0.55, 0.68, 0.72, 0.55), 0.1, 0.2)
	var frame := _mat(Color(0.3, 0.32, 0.33), 0.5, 0.7)
	for p: Vector3 in [Vector3(-50, 0, -42), Vector3(50, 0, -42), Vector3(-60, 0, 14)]:
		_own(_mi("Skylight", _box(Vector3(6, 0.08, 4)), glass, Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.05)), g)
		for s: float in [-1.0, 1.0]:
			_own(_mi("SkyFrame", _box(Vector3(6.3, 0.14, 0.2)), frame, Transform3D(Basis.IDENTITY, p + Vector3(0, 0.07, s * 2.0))), g)
	_collapse(g0)
	_skylights(g0)


func _in_any(p: Vector3, rects: Array, pad := 0.0) -> bool:
	for r: Rect2 in rects:
		if r.grow(pad).has_point(Vector2(p.x, p.z)):
			return true
	return false


## A floor over `rect` with rectangular `holes` cut out: strips between
## the holes' edges (merged along x).
func _floor_holes(node_name: String, rect: Rect2, holes: Array, y: float, mat: Material, parent: Node) -> void:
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
				_floor("%s_%d" % [node_name, n], Rect2(xs[run_start], z0, xs[i] - xs[run_start], z1 - z0), y, mat, parent, "asphalt")
				n += 1
				run_start = -1


# ---------------------------------------------------------------- the collapse
## The part of the roof that falls: two slabs over the hole (bodies that
## move: cars ride them down), which end up as ramps from the roof into
## the concourse, either way; a fallen beam between them; rubble. The three
## supports round it; cracks across the roof to them.
func _collapse(g0: Node) -> void:
	var g := _group("Collapse", g0)
	var h := HOLE
	var half := h.size.y * 0.5
	var drop := -CON_Y
	var run := h.size.x
	var a := atan2(drop, run)
	var length := sqrt(run * run + drop * drop)
	for i in 2:
		var zc := h.position.y + half * (i + 0.5)
		var flat := Transform3D(Basis.IDENTITY, Vector3(h.get_center().x, -1.0, zc))
		# Ramp 1 (north) high in the east, ramp 2 (south) high in the west
		# (the HVAC kicker runs along the hole's west side up north).
		var b := Basis(Vector3.BACK, a if i == 0 else -a)
		var top := Vector3(0, CON_Y * 0.5, zc)
		var ramp := Transform3D(b, top - b.y * 1.0)
		var body := AnimatableBody3D.new()
		body.name = "CollapseSlab%d" % (i + 1)
		body.sync_to_physics = true
		body.transform = flat
		body.set_meta("surface", "asphalt")
		body.set_meta("ramp_xf", ramp)
		body.set_meta("length", length)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(run, 2.0, half)
		cs.shape = bs
		body.add_child(cs)
		body.add_child(_mi("Mesh", _box(Vector3(run, 2.0, half)), deck_mat))
		# Cracked paint on top (it moves with it).
		body.add_child(_mi("Crack", _box(Vector3(run * 0.8, 0.03, 0.12)), _mat(Color(0.06, 0.06, 0.06), 0.9), Transform3D(Basis(Vector3.UP, 0.15 * (i * 2 - 1)), Vector3(0, 1.02, 0))))
		body.add_to_group("tour_collapse_slab", true)
		_own(body, g)
		# The ramp it ends up as (the full length: swapped in once it's down).
		var rb := StaticBody3D.new()
		rb.name = "CollapseRamp%d" % (i + 1)
		rb.transform = ramp
		rb.set_meta("surface", "asphalt")
		var rcs := CollisionShape3D.new()
		var rbs := BoxShape3D.new()
		rbs.size = Vector3(length, 2.0, half)
		rcs.shape = rbs
		rb.add_child(rcs)
		rb.add_child(_mi("Mesh", _box(Vector3(length, 2.0, half)), deck_mat))
		rb.add_child(_mi("Crack", _box(Vector3(run * 0.8, 0.03, 0.12)), _mat(Color(0.06, 0.06, 0.06), 0.9), Transform3D(Basis(Vector3.UP, 0.15 * (i * 2 - 1)), Vector3(0, 1.02, 0))))
		rb.collision_layer = 0
		rb.visible = false
		rb.add_to_group("tour_collapse_after", true)
		_own(rb, g)
	# Once it's down: a bent guard rail along each ramp's inner edge (no
	# driving off one onto the other) and rubble at their feet.
	for i in 2:
		var zc := h.position.y + half * (i + 0.5)
		var b := Basis(Vector3.BACK, a if i == 0 else -a)
		var inner := h.get_center().y - zc
		var on_top := Vector3(0, CON_Y * 0.5, zc) + b.y * 0.6 + Vector3(0, 0, signf(inner) * (half * 0.5 - 0.25))
		var rail := StaticBody3D.new()
		rail.name = "CollapseRail%d" % (i + 1)
		rail.transform = Transform3D(b, on_top)
		var rcs := CollisionShape3D.new()
		var rbx := BoxShape3D.new()
		rbx.size = Vector3(length - 1.0, 1.2, 0.4)
		rcs.shape = rbx
		rail.add_child(rcs)
		rail.add_child(_mi("Mesh", _box(Vector3(length - 1.0, 1.2, 0.4)), rust))
		rail.collision_layer = 0
		rail.visible = false
		rail.add_to_group("tour_collapse_after", true)
		_own(rail, g)
	var rubble := _group("CollapseRubble", g)
	rubble.visible = false
	rubble.add_to_group("tour_collapse_after", true)
	var broken := _tex_mat(Color(0.55, 0.54, 0.5), "stone", 0.2)
	for i in 14:
		var p := Vector3(rng.randf_range(h.position.x - 4, h.end.x + 4), CON_Y + rng.randf_range(0.2, 0.8), rng.randf_range(h.position.y - 3, h.end.y + 3))
		if absf(p.x) < h.size.x * 0.5 - 3.0:
			continue
		_own(_mi("Chunk", _box(Vector3.ONE * rng.randf_range(0.8, 1.8)), broken, Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf())), p)), rubble)
	# The supports: red-and-white shoring posts with braces and a sign.
	var red := _mat(Color(0.85, 0.12, 0.08), 0.5, 0.4)
	var white := _mat(Color(0.92, 0.92, 0.9), 0.5, 0.3)
	var steel := _mat(Color(0.4, 0.42, 0.45), 0.5, 0.7)
	var k := 0
	for p: Vector3 in SUPPORTS:
		k += 1
		var sp := _tprop("Support%d" % k, "support", p, Vector3(1.4, 5.0, 1.4), 1.3, g, {"hp": 110.0, "effect": "", "debris": 10, "debris_color": Color(0.8, 0.2, 0.15), "debris_size": 0.6})
		sp.add_to_group("tour_support", true)
		sp.add_child(_mi("Core", _box(Vector3(1.1, 5.0, 1.1)), steel, Transform3D(Basis.IDENTITY, Vector3(0, 2.5, 0))))
		for band in 5:
			sp.add_child(_mi("Band", _box(Vector3(1.42, 0.5, 1.42)), red if band % 2 == 0 else white, Transform3D(Basis.IDENTITY, Vector3(0, 0.5 + band * 1.0, 0))))
		sp.add_child(_mi("Cap", _box(Vector3(2.4, 0.4, 2.4)), steel, Transform3D(Basis.IDENTITY, Vector3(0, 5.2, 0))))
		for s: float in [-1.0, 1.0]:
			sp.add_child(_mi("Brace", _box(Vector3(0.25, 4.0, 0.25)), steel, Transform3D(Basis(Vector3.BACK, s * 0.5), Vector3(s * 1.0, 1.8, 0))))
		sp.add_child(_mi("Sign", _box(Vector3(1.6, 1.0, 0.06)), _mat(Color(1.0, 0.82, 0.1), 0.6), Transform3D(Basis.IDENTITY, Vector3(0, 3.0, 0.75))))
		_label("STRUCTURAL\nSUPPORT", Vector3(0, 3.0, 0.8), Vector3(0, 0, 1), 22, Color(0.1, 0.1, 0.1), sp)
		# Cracks from the post towards the hole.
		var to := Vector3(clampf(p.x, h.position.x, h.end.x), 0, clampf(p.z, h.position.y, h.end.y)) - p
		to.y = 0.0
		if to.length() > 0.5:
			for c in 3:
				var dir := to.normalized().rotated(Vector3.UP, rng.randf_range(-0.4, 0.4))
				var ln := to.length() * rng.randf_range(0.6, 1.0)
				_own(_mi("RoofCrack", _box(Vector3(0.12, 0.02, ln)), _mat(Color(0.05, 0.05, 0.05), 0.9), Transform3D(Basis.looking_at(dir, Vector3.UP), p + dir * ln * 0.5 + Vector3.UP * 0.02)), g)


func _tprop(node_name: String, kind: String, at: Vector3, size: Vector3, radius: float, parent: Node, settings := {}, yaw := 0.0) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = node_name
	sb.set_script(load("res://scripts/battle/tour/tour_prop.gd"))
	sb.set("kind", kind)
	sb.set("radius", radius * K)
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


func _skylights(g0: Node) -> void:
	var g := _group("SkylightAlley", g0)
	var glass := _mat(Color(0.6, 0.78, 0.85, 0.5), 0.05, 0.3)
	var frame := _mat(Color(0.3, 0.32, 0.33), 0.5, 0.7)
	var i := 0
	for p: Vector3 in SKYLIGHTS:
		i += 1
		var sk := _tprop("Skylight%d" % i, "skylight", p + Vector3.DOWN * 0.15, Vector3(SKY_SIZE.x, 0.15, SKY_SIZE.y), 2.0, g, {"hp": 30.0, "debris": 12, "debris_color": Color(0.7, 0.85, 0.92), "debris_size": 0.35})
		sk.set_meta("surface", "glass")
		sk.add_child(_mi("Glass", _box(Vector3(SKY_SIZE.x, 0.15, SKY_SIZE.y)), glass, Transform3D(Basis.IDENTITY, Vector3(0, 0.075, 0))))
		for k in 3:
			sk.add_child(_mi("Crack", _box(Vector3(rng.randf_range(1.0, 2.6), 0.02, 0.05)), _mat(Color(0.95, 0.97, 1.0, 0.8), 0.1), Transform3D(Basis(Vector3.UP, rng.randf() * PI), Vector3(rng.randf_range(-1, 1), 0.17, rng.randf_range(-2, 2)))))
		sk.add_to_group("tour_skylight", true)
		# The frame round it stays.
		for s: float in [-1.0, 1.0]:
			_own(_mi("SkyFrame", _box(Vector3(SKY_SIZE.x + 0.4, 0.16, 0.2)), frame, Transform3D(Basis.IDENTITY, p + Vector3(0, 0.08, s * SKY_SIZE.y * 0.5))), g)
			_own(_mi("SkyFrame", _box(Vector3(0.2, 0.16, SKY_SIZE.y + 0.4)), frame, Transform3D(Basis.IDENTITY, p + Vector3(s * SKY_SIZE.x * 0.5, 0.08, 0))), g)


# ---------------------------------------------------------------- the lower roof
## The arena's lower roof with the hole under the dock house; the loading
## dock on it.
func _terrace(g0: Node) -> void:
	var g := _group("SouthRamp", g0)
	var z0 := TRENCH.end.y + 4.0
	var w := Z1 - z0
	# (Nov 9, Rauel: a speckled wall) The hole takes in the dock house's side
	# walls too, so the roof's edge no longer shares their inner faces.
	_floor_holes("LowerRoof", Rect2(-45, z0, 90, w), [DOCK_HOLE.grow_individual(1.5, 0.0, 1.5, 0.0)], TERRACE_Y, deck_mat, g)
	_kicker("RampW", Vector3(-30, TERRACE_Y, z0 + w * 0.5), PI * 0.5, 15.0, w, -TERRACE_Y, deck_mat, g, 0.0, "asphalt")
	_kicker("RampE", Vector3(30, TERRACE_Y, z0 + w * 0.5), -PI * 0.5, 15.0, w, -TERRACE_Y, deck_mat, g, 0.0, "asphalt")
	_solid_box("RimFace", Vector3(90, -TERRACE_Y, 0.6), Transform3D(Basis.IDENTITY, Vector3(0, TERRACE_Y * 0.5, z0 - 0.3)), concrete, g, "concrete")
	_dock(g0)


func _dock(g0: Node) -> void:
	var g := _group("LoadingDock", g0)
	var y := TERRACE_Y
	var wall := _tex_mat(Color(0.55, 0.53, 0.5), "stone", 0.15)
	var steel := _mat(Color(0.32, 0.34, 0.37), 0.5, 0.7)
	var hx0 := DOCK_HOLE.position.x - 1.5
	var hx1 := DOCK_HOLE.end.x + 1.5
	var hz1 := DOCK_HOLE.end.y
	var top := 2.0
	# The dock house: side walls, a roof, the lintel over the shutter.
	for x: float in [hx0 + 0.75, hx1 - 0.75]:
		_solid_box("DockWall", Vector3(1.5, top - y + 3.0, 8.0), Transform3D(Basis.IDENTITY, Vector3(x, (top + y - 3.0) * 0.5, 46.0)), wall, g, "concrete")
	_solid_box("DockRoof", Vector3(hx1 - hx0 + 0.1, 0.6, 8.6), Transform3D(Basis.IDENTITY, Vector3((hx0 + hx1) * 0.5, top, 46.0)), wall, g, "concrete")
	# (Nov 7, Rauel got stuck: the house's back was open under its roof, so a
	# car off the upper roof's edge dropped into the hole behind the shutter
	# and the mall gate kept it there.) Its back wall, the roof edge up.
	_solid_box("DockBack", Vector3(hx1 - hx0, top, 0.6), Transform3D(Basis.IDENTITY, Vector3((hx0 + hx1) * 0.5, top * 0.5, DOCK_HOLE.position.y - 0.3)), wall, g, "concrete")
	_solid_box("DockLintel", Vector3(DOCK_HOLE.size.x, top - y - 4.0, 0.6), Transform3D(Basis.IDENTITY, Vector3(CORRIDOR_X, y + 4.0 + (top - y - 4.0) * 0.5, hz1 + 0.2)), wall, g, "concrete")
	_own(_mi("DockSign", _box(Vector3(6.0, 0.8, 0.1)), _mat(Color(0.95, 0.75, 0.1), 0.6), Transform3D(Basis.IDENTITY, Vector3(CORRIDOR_X, y + 4.5, hz1 + 0.55))), g)
	_label("LOADING DOCK 3", Vector3(CORRIDOR_X, y + 4.5, hz1 + 0.62), Vector3(0, 0, 1), 30, Color(0.1, 0.1, 0.1), g)
	# The security shutter: three explosive hits (the level's script rolls it up).
	var sh := _tprop("DockShutter", "shutter", Vector3(CORRIDOR_X, y, hz1), Vector3(DOCK_HOLE.size.x, 4.0, 0.4), 4.0, g, {"hits_needed": 3, "explosive_only": true, "effect": "keep", "debris": 8, "debris_color": Color(0.55, 0.57, 0.6)})
	for k in 10:
		sh.add_child(_mi("Slat", _box(Vector3(DOCK_HOLE.size.x, 0.36, 0.3)), _mat(Color(0.58, 0.6, 0.63) if k % 2 == 0 else Color(0.5, 0.52, 0.55), 0.5, 0.7), Transform3D(Basis.IDENTITY, Vector3(0, 0.2 + k * 0.4, 0))))
	sh.add_child(_mi("Stripe", _box(Vector3(DOCK_HOLE.size.x, 0.3, 0.32)), _mat(Color(0.95, 0.75, 0.1), 0.6), Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 0))))
	sh.add_to_group("tour_shutter", true)
	# Inside: the ramp down under the roof, the corridor on to the mall.
	_kicker("DockRampDown", Vector3(CORRIDOR_X, y - 3.0, DOCK_HOLE.position.y), PI, DOCK_HOLE.size.y, DOCK_HOLE.size.x, 3.0, tile, g, 0.0, "concrete")
	var cz0 := CON.end.y
	var cz1 := DOCK_HOLE.position.y
	_kicker("ServiceCorridor", Vector3(CORRIDOR_X, CON_Y, cz0), PI, cz1 - cz0, DOCK_HOLE.size.x, (y - 3.0) - CON_Y, tile, g, 0.0, "concrete")
	for x: float in [CORRIDOR_X - DOCK_HOLE.size.x * 0.5 - 0.2, CORRIDOR_X + DOCK_HOLE.size.x * 0.5 + 0.2]:
		_solid_box("CorridorWall", Vector3(0.4, 7.0, cz1 - cz0 - 0.02), Transform3D(Basis.IDENTITY, Vector3(x, CON_Y + 3.5, (cz0 + cz1 - 0.02) * 0.5)), wall, g, "concrete")
	for z in [10.0, 22.0, 34.0]:
		_light("CorridorLight", Vector3(CORRIDOR_X, -3.0, z), Color(1.0, 0.85, 0.6), 1.6, 14.0, g)
	_light("DockLight", Vector3(CORRIDOR_X, 0.5, 46.0), Color(1.0, 0.85, 0.6), 1.4, 10.0, g)
	# The gate into the mall: up when the shutter goes.
	var gate := _solid_box("DockGate", Vector3(DOCK_HOLE.size.x - 0.04, 7.0, 0.4), Transform3D(Basis.IDENTITY, Vector3(CORRIDOR_X, CON_Y + 3.5, cz0 + 0.3)), steel, g, "metal")
	gate.add_to_group("tour_dock_gate", true)
	# The dock yard: dumpsters, pallets, box stacks, a vending machine, a
	# junction box, barriers, cones.
	# (The lower roof's flat is x -30..30; its ends are the ramps up.)
	var green := _mat(Color(0.18, 0.36, 0.22), 0.7, 0.3)
	for p: Vector3 in [Vector3(-12, y, 45), Vector3(18, y, 58.5)]:
		_solid_box("Dumpster", Vector3(5.0, 3.0, 3.0), Transform3D(Basis.IDENTITY, p + Vector3.UP * 1.5), green, g, "metal")
	var wood := _mat(Color(0.6, 0.45, 0.28), 0.9)
	for p: Vector3 in [Vector3(-2, y, 46), Vector3(4, y, 58), Vector3(26, y, 55)]:
		_solid_box("Pallets", Vector3(3.0, 1.0, 3.0), Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.5), wood, g, "wood")
	var stacks := [Vector3(-16, y, 58), Vector3(-6, y, 52), Vector3(8, y, 48), Vector3(14, y, 56), Vector3(22, y, 47), Vector3(2, y, 52)]
	var i := 0
	for p: Vector3 in stacks:
		i += 1
		_box_stack("DockBoxes%d" % i, p, g)
	_vending("DockVending", Vector3(-10, y, 59), 0.0, g)
	_junction("DockJunction", Vector3(28, y, 44), 0.0, g)
	_barrier("DockBarrier1", Vector3(12, y, 44), 0.0, g)
	_barrier("DockBarrier2", Vector3(-2, y, 57), 0.3, g)
	_barrier("DockBarrier3", Vector3(24, y, 52), 1.2, g)
	for p: Vector3 in [Vector3(-20, y, 53), Vector3(-18, y, 56), Vector3(0, y, 50), Vector3(4, y, 50)]:
		_cone(p, g)


func _box_stack(node_name: String, p: Vector3, parent: Node) -> void:
	var sb := _tprop(node_name, "boxes", p, Vector3(2.4, 2.6, 2.4), 1.4, parent, {"hp": 15.0, "ram_damage": 2.0, "drop": "random", "drop_chance": 0.6, "debris": 8, "debris_color": Color(0.62, 0.48, 0.3), "debris_size": 0.6})
	var card := _mat(Color(0.66, 0.52, 0.34), 0.95)
	sb.add_child(_mi("Box", _box(Vector3(2.4, 1.3, 2.4)), card, Transform3D(Basis.IDENTITY, Vector3(0, 0.65, 0))))
	sb.add_child(_mi("Box", _box(Vector3(1.8, 1.2, 1.8)), card, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.4, 0.4)), Vector3(rng.randf_range(-0.2, 0.2), 1.9, rng.randf_range(-0.2, 0.2)))))
	sb.add_child(_mi("Tape", _box(Vector3(2.42, 0.1, 0.3)), _mat(Color(0.85, 0.8, 0.6), 0.6), Transform3D(Basis.IDENTITY, Vector3(0, 1.31, 0))))


func _vending(node_name: String, p: Vector3, yaw: float, parent: Node) -> void:
	var sb := _tprop(node_name, "vending", p, Vector3(1.8, 3.2, 1.3), 1.2, parent, {"hp": 60.0, "effect": "cans", "debris": 8, "debris_color": Color(0.8, 0.12, 0.1)}, yaw)
	sb.add_child(_mi("Body", _box(Vector3(1.8, 3.2, 1.3)), _mat(Color(0.8, 0.1, 0.1), 0.5, 0.2), Transform3D(Basis.IDENTITY, Vector3(0, 1.6, 0))))
	sb.add_child(_mi("Front", _box(Vector3(1.2, 2.0, 0.05)), _mat(Color(0.75, 0.9, 1.0), 0.2, 0.0, 0.8), Transform3D(Basis.IDENTITY, Vector3(-0.15, 1.9, -0.66))))
	sb.add_child(_mi("Panel", _box(Vector3(0.4, 1.4, 0.05)), _mat(Color(0.15, 0.15, 0.16), 0.4), Transform3D(Basis.IDENTITY, Vector3(0.62, 1.9, -0.66))))


func _junction(node_name: String, p: Vector3, yaw: float, parent: Node) -> void:
	var sb := _tprop(node_name, "junction", p, Vector3(1.2, 1.8, 0.9), 1.0, parent, {"hp": 40.0, "effect": "sparks", "debris": 6, "debris_color": Color(0.5, 0.52, 0.55)}, yaw)
	sb.add_child(_mi("Box", _box(Vector3(1.2, 1.8, 0.9)), _mat(Color(0.55, 0.57, 0.6), 0.5, 0.6), Transform3D(Basis.IDENTITY, Vector3(0, 0.9, 0))))
	sb.add_child(_mi("Bolt", _box(Vector3(0.6, 0.6, 0.04)), _mat(Color(1.0, 0.85, 0.1), 0.5, 0.0, 0.6), Transform3D(Basis.IDENTITY, Vector3(0, 1.2, -0.47))))
	sb.add_to_group("tour_junction", true)


func _barrier(node_name: String, p: Vector3, yaw: float, parent: Node) -> void:
	var sb := _tprop(node_name, "barrier", p, Vector3(4.0, 1.3, 0.9), 2.0, parent, {"hp": 90.0, "explosive_only": true, "debris": 10, "debris_color": Color(0.7, 0.69, 0.66), "debris_size": 0.7}, yaw)
	sb.set_meta("surface", "concrete")
	var pts := PackedVector3Array([Vector3(-2, 0, -0.45), Vector3(2, 0, -0.45), Vector3(-2, 0, 0.45), Vector3(2, 0, 0.45),
		Vector3(-2, 1.3, -0.2), Vector3(2, 1.3, -0.2), Vector3(-2, 1.3, 0.2), Vector3(2, 1.3, 0.2)])
	sb.add_child(_mi("Jersey", _hull_mesh(pts), concrete))
	sb.add_child(_mi("Stripe", _box(Vector3(4.02, 0.2, 0.62)), _mat(Color(0.95, 0.75, 0.1), 0.6), Transform3D(Basis.IDENTITY, Vector3(0, 0.9, 0))))


func _cone(p: Vector3, parent: Node) -> void:
	_cone_n += 1
	var sb := _tprop("Cone%d" % _cone_n, "cone", p, Vector3(0.7, 1.1, 0.7), 0.5, parent, {"hp": 1.0, "effect": "fly"})
	sb.add_child(_mi("Cone", _cyl(0.36, 1.0, 0.05, 10), _mat(Color(1.0, 0.42, 0.05), 0.6), Transform3D(Basis.IDENTITY, Vector3(0, 0.55, 0))))
	sb.add_child(_mi("Band", _cyl(0.24, 0.18, 0.2, 10), _mat(Color(0.95, 0.95, 0.95), 0.5), Transform3D(Basis.IDENTITY, Vector3(0, 0.62, 0))))
	sb.add_child(_mi("Base", _box(Vector3(0.8, 0.08, 0.8)), _mat(Color(0.2, 0.2, 0.2), 0.8), Transform3D(Basis.IDENTITY, Vector3(0, 0.04, 0))))

var _cone_n := 0


# ---------------------------------------------------------------- HVAC (breakable)
func _hvac(g0: Node) -> void:
	var g := _group("HVAC", g0)
	var unit := _mat(Color(0.76, 0.77, 0.78), 0.4, 0.65)
	var grille := _mat(Color(0.2, 0.21, 0.22), 0.6, 0.6)
	var units := [[Vector3(0, 0, -30), Vector3(12, 5, 7)], [Vector3(-16, 0, -20), Vector3(6, 4, 5)], [Vector3(18, 0, -18), Vector3(8, 4.5, 6)]]
	var i := 0
	for u in units:
		i += 1
		var c: Vector3 = u[0]
		var s: Vector3 = u[1]
		var sb := _tprop("HVACUnit%d" % i, "hvac", c, s, maxf(s.x, s.z) * 0.5, g, {"hp": 160.0, "effect": "steam", "debris": 10, "debris_color": Color(0.7, 0.72, 0.74), "debris_size": 0.8})
		sb.add_child(_mi("Mesh", _box(s), unit, Transform3D(Basis.IDENTITY, Vector3(0, s.y * 0.5, 0))))
		sb.add_child(_mi("Fan", _cyl(minf(s.x, s.z) * 0.3, 0.1, -1.0, 20), grille, Transform3D(Basis.IDENTITY, Vector3(0, s.y + 0.06, 0))))
		for k in int(s.y / 0.5):
			sb.add_child(_mi("Louvre", _box(Vector3(s.x * 0.8, 0.08, 0.08)), grille, Transform3D(Basis.IDENTITY, Vector3(0, 0.4 + k * 0.5, s.z * 0.5 + 0.05))))
	_kicker("HVACKicker", Vector3(-16, 0, -10.5), 0.0, 8.0, 5.96, 4.0, _tex_mat(Color(0.55, 0.55, 0.52), "stone", 0.2), g, 0.0, "metal")
	var pipe := _mat(Color(0.55, 0.38, 0.25), 0.6, 0.6)
	_tube("SteamPipe", [Vector3(-6, 0.5, -26.2), Vector3(6, 0.5, -26.2), Vector3(8, 0.5, -24)], 0.35, pipe, g)
	_hazard("Steam", "damage", Vector3(0, 1.5, -25.0), Vector3(5.5, 1.5, 1.2), g, {"dps": 14.0, "pulse_on": 1.4, "pulse_off": 3.2, "fx": "steam"})
	_tube("LiveCable", [Vector3(22, 4.3, -18), Vector3(23.2, 2.0, -17), Vector3(23.6, 0.2, -15.5), Vector3(24.5, 0.1, -13)], 0.1, _mat(Color(0.05, 0.05, 0.05), 0.5), g)
	_hazard("LiveWire", "damage", Vector3(24, 0.8, -14.5), Vector3(1.4, 0.9, 2.0), g, {"dps": 18.0, "pulse_on": 0.7, "pulse_off": 1.6, "fx": "sparks"})
	# The roof's own construction zone round the hole: barriers, cones, a
	# junction box.
	_barrier("RoofBarrier1", Vector3(-8, 0, -20.5), 0.0, g)
	_barrier("RoofBarrier2", Vector3(8, 0, -20.5), 0.0, g)
	_barrier("RoofBarrier3", Vector3(6, 0, -1.5), 0.0, g)
	for p: Vector3 in [Vector3(-13.5, 0, -15), Vector3(-13.5, 0, -10), Vector3(-13.5, 0, -6), Vector3(13.5, 0, -15), Vector3(13.5, 0, -5),
			Vector3(-4, 0, -18.4), Vector3(4, 0, -18.4), Vector3(-10, 0, -2.6), Vector3(-2, 0, -2.6), Vector3(10, 0, -2.6),
			Vector3(-20, 0, 14), Vector3(20, 0, 16)]:
		_cone(p, g)
	_junction("RoofJunction", Vector3(-60, 0, -14), PI * 0.5, g)


# ---------------------------------------------------------------- carts (breakable)
func _carts(g0: Node) -> void:
	var g := _group("CartReturns", g0)
	var rail := _mat(Color(0.7, 0.72, 0.74), 0.35, 0.85)
	var red := _mat(Color(0.75, 0.12, 0.1), 0.5, 0.3)
	for z: float in [24.0, 31.0]:
		for s: float in [-1.0, 1.0]:
			_solid_box("CorralRail", Vector3(16, 0.12, 0.12), Transform3D(Basis.IDENTITY, Vector3(-56, 1.05, z + s * 1.7)), rail, g, "metal")
			_solid_box("CorralLow", Vector3(16, 0.12, 0.12), Transform3D(Basis.IDENTITY, Vector3(-56, 0.35, z + s * 1.7)), rail, g, "metal")
			for k in 5:
				_solid_cyl("CorralPost", 0.07, 1.1, Vector3(-63.5 + k * 3.75, 0.55, z + s * 1.7), rail, g)
		for cx: float in [-64.2, -47.8]:
			_solid_box("CorralCap", Vector3(0.4, 1.4, 3.8), Transform3D(Basis.IDENTITY, Vector3(cx, 0.7, z)), red, g, "metal")
		_own(_mi("CorralSign", _box(Vector3(0.1, 1.0, 2.4)), _mat(Color(0.95, 0.95, 0.92), 0.6), Transform3D(Basis.IDENTITY, Vector3(-64.45, 1.8, z))), g)
		for k in 4:
			_cart(Vector3(-62.0 + k * 2.6, 0, z), 0.0, g)
	# Loose carts out on the deck: these break (and sometimes drop a pickup).
	var i := 0
	for c in [[Vector3(-44, 0, 36), 0.7], [Vector3(-70, 0, 10), 2.1], [Vector3(-36, 0, 22), -0.4], [Vector3(46, 0, -28), 1.2],
			[Vector3(62, 0, -20), 0.3], [Vector3(-62, 0, -2), -1.0], [Vector3(48, 0, 24), 2.6], [Vector3(-48, 0, -34), 0.9]]:
		i += 1
		var sb := _tprop("LooseCart%d" % i, "cart", c[0], Vector3(1.3, 1.3, 2.0), 1.1, g, {"hp": 25.0, "ram_damage": 3.0, "drop": "random", "drop_chance": 0.35, "debris": 8, "debris_color": Color(0.75, 0.77, 0.8), "debris_size": 0.4}, c[1])
		var wire := _mat(Color(0.75, 0.77, 0.8, 0.85), 0.35, 0.9)
		sb.add_child(_mi("Basket", _box(Vector3(1.3, 0.8, 1.9)), wire, Transform3D(Basis.IDENTITY, Vector3(0, 1.0, 0))))
		sb.add_child(_mi("Handle", _box(Vector3(1.3, 0.08, 0.08)), _mat(Color(0.75, 0.12, 0.1), 0.5), Transform3D(Basis.IDENTITY, Vector3(0, 1.5, 1.05))))
		for s: float in [-1.0, 1.0]:
			for z: float in [-0.75, 0.75]:
				sb.add_child(_mi("Wheel", _cyl(0.12, 0.08), _mat(Color(0.1, 0.1, 0.1), 0.8), Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(s * 0.55, 0.13, z))))


# ---------------------------------------------------------------- parking
## The arena's flanks, with the abandoned car that sat where the roof falls
## moved to the west flank.
func _flanks(g0: Node) -> void:
	var g := _group("Parking", g0)
	var curb := _tex_mat(Color(0.7, 0.69, 0.65), "stone", 0.25)
	var pole := _mat(Color(0.4, 0.42, 0.44), 0.5, 0.7)
	var lamp := _mat(Color(0.95, 0.95, 0.85), 0.4, 0.0, 0.4)
	var islands := [Vector3(-55, 0, 2), Vector3(55, 0, 16), Vector3(0, 0, 4), Vector3(-58, 0, -40), Vector3(58, 0, -40)]
	for c: Vector3 in islands:
		_curb("Island", c, 0.0, Vector3(4, 0.3, 16), curb, g, 0.9)
		_own(_mi("IslandGrass", _box(Vector3(2.0, 0.05, 13.8)), _mat(Color(0.32, 0.36, 0.22), 0.95), Transform3D(Basis.IDENTITY, c + Vector3.UP * 0.31)), g)
		for s: float in [-1.0, 1.0]:
			var p := c + Vector3(0, 0, s * 5.0)
			_solid_cyl("LightPole", 0.22, 11.0, p + Vector3.UP * 5.5, pole, g)
			_own(_mi("LampArm", _box(Vector3(3.0, 0.25, 0.4)), pole, Transform3D(Basis.IDENTITY, p + Vector3(0, 10.9, 0))), g)
			for k: float in [-1.4, 1.4]:
				_own(_mi("Lamp", _box(Vector3(0.8, 0.3, 0.6)), lamp, Transform3D(Basis.IDENTITY, p + Vector3(k, 10.65, 0))), g)
	var bump := _mat(Color(0.85, 0.7, 0.12), 0.7)
	for c: Vector3 in [Vector3(-64, 0, -12), Vector3(-64, 0, 22), Vector3(64, 0, -22), Vector3(64, 0, 4), Vector3(-37, 0, 14), Vector3(30, 0, -2)]:
		_curb("SpeedBump", c, PI * 0.5 if absf(c.x) < 40.0 else 0.0, Vector3(10, 0.22, 1.4), bump, g, 0.6)
	var wrecks := [[Vector3(-57, 0, -25), 0.0], [Vector3(57, 0, -11), PI], [Vector3(-26, 0, 8), 1.45], [Vector3(24, 0, 12), -1.3], [Vector3(58, 0, 38), 1.1], [Vector3(-46, 0, -12), 0.4]]
	var i := 0
	for w in wrecks:
		_wreck("RustedCar%d" % i, w[0], w[1], g)
		i += 1


# ---------------------------------------------------------------- the mall
func _below(g0: Node) -> void:
	super._below(g0)
	_mall(g0)
	_sign(g0)
	_workshop(g0)


func _mall(g0: Node) -> void:
	var g := _group("Mall", g0)
	var c := CON
	var wall := _mat(Color(0.74, 0.7, 0.65), 0.75)
	var dark := _mat(Color(0.12, 0.12, 0.14), 0.8)
	_floor("ConcourseFloor", c, CON_Y, tile, g, "concrete")
	# Its walls: north (shop fronts), south (with the corridor's way in),
	# the edges' faces down to the atria.
	_solid_box("ConcourseN", Vector3(c.size.x, -2.0 - CON_Y, 0.8), Transform3D(Basis.IDENTITY, Vector3(c.get_center().x, (CON_Y - 2.0) * 0.5, c.position.y - 0.4)), wall, g, "concrete")
	var sx0 := DOCK_HOLE.end.x + 0.4
	var sx1 := DOCK_HOLE.position.x - 0.4
	_solid_box("ConcourseS", Vector3(c.end.x - sx0, -2.0 - CON_Y, 0.8), Transform3D(Basis.IDENTITY, Vector3((sx0 + c.end.x) * 0.5, (CON_Y - 2.0) * 0.5, c.end.y + 0.4)), wall, g, "concrete")
	_solid_box("ConcourseSW", Vector3(sx1 - c.position.x, -2.0 - CON_Y, 0.8), Transform3D(Basis.IDENTITY, Vector3((sx1 + c.position.x) * 0.5, (CON_Y - 2.0) * 0.5, c.end.y + 0.4)), wall, g, "concrete")
	for s: float in [-1.0, 1.0]:
		var x := s * c.end.x
		# The atrium down below: its floor and its end walls.
		var ax0 := minf(x, s * 75.0)
		var ax1 := maxf(x, s * 75.0)
		_floor("AtriumFloor", Rect2(ax0, c.position.y, ax1 - ax0, c.size.y), ATRIUM_Y, tile, g, "concrete")
		for z: float in [c.position.y - 0.4, c.end.y + 0.4]:
			_solid_box("AtriumEnd", Vector3(ax1 - ax0, -2.0 - ATRIUM_Y, 0.8), Transform3D(Basis.IDENTITY, Vector3((ax0 + ax1) * 0.5, (ATRIUM_Y - 2.0) * 0.5, z)), wall, g, "concrete")
		# The glass barrier and its rail (solid: nobody goes over).
		var glass := _mat(Color(0.7, 0.85, 0.95, 0.22), 0.05, 0.2)
		_solid_box("GlassBarrier", Vector3(0.3, 2.6, c.size.y), Transform3D(Basis.IDENTITY, Vector3(x, CON_Y + 1.3, c.get_center().y)), glass, g, "glass")
		_own(_mi("Rail", _box(Vector3(0.4, 0.2, c.size.y)), _mat(Color(0.75, 0.75, 0.78), 0.3, 0.8), Transform3D(Basis.IDENTITY, Vector3(x, CON_Y + 2.7, c.get_center().y))), g)
		# Anyone who does get over: back up top.
		_hazard("AtriumDrop", "lethal", Vector3((ax0 + ax1) * 0.5, ATRIUM_Y + 2.0, c.get_center().y), Vector3((ax1 - ax0) * 0.5, 2.0, c.size.y * 0.5), g)
		# The hoarding along it: plywood panels (down with the roof).
		var n := 10
		var pw := c.size.y / n
		for k in n:
			var z := c.position.y + pw * (k + 0.5)
			var hp := _tprop("Hoarding%s%d" % ["W" if s < 0 else "E", k + 1], "hoarding", Vector3(x - s * 0.5, CON_Y, z), Vector3(0.3, 7.0, pw - 0.1), 1.5, g, {"hp": 25.0, "debris": 6, "debris_color": Color(0.72, 0.58, 0.38), "debris_size": 0.8}, PI * 0.5 * (1.0 + s))
			hp.set_meta("surface", "wood")
			hp.add_child(_mi("Ply", _box(Vector3(0.3, 7.0, pw - 0.1)), ply, Transform3D(Basis.IDENTITY, Vector3(0, 3.5, 0))))
			if k % 3 == 1:
				hp.add_child(_mi("Poster", _box(Vector3(0.05, 2.2, pw * 0.6)), _mat(Color.from_hsv(rng.randf(), 0.6, 0.85), 0.7), Transform3D(Basis.IDENTITY, Vector3(0.18, 3.6, 0))))
			hp.add_to_group("tour_hoarding_" + ("w" if s < 0 else "e"), true)
		var lbl := _label("COMING SOON", Vector3(x - s * 0.7, CON_Y + 5.2, c.get_center().y), Vector3(-s, 0, 0), 160, Color(0.15, 0.12, 0.1), g)
		lbl.add_to_group("tour_hoarding_" + ("w" if s < 0 else "e"), true)
	# Shop fronts along the north wall (closed), a food court, benches.
	# (Made-up shops: no real names.)
	var signs := [["SNEAKER STATION", Color(0.85, 0.15, 0.12)], ["NOVELTY NOOK", Color(0.2, 0.2, 0.25)], ["PRETZEL PALACE", Color(0.95, 0.6, 0.1)],
		["MALL RATS PETS", Color(0.4, 0.1, 0.5)], ["CINNAMON CORNER", Color(0.3, 0.55, 0.85)], ["LEVEL UP GAMES", Color(0.15, 0.3, 0.15)]]
	for i in signs.size():
		var x := c.position.x + 8.0 + i * 12.8
		_own(_mi("ShopGlass", _box(Vector3(10.0, 5.0, 0.1)), _mat(Color(0.08, 0.1, 0.12), 0.1, 0.4), Transform3D(Basis.IDENTITY, Vector3(x, CON_Y + 2.5, c.position.y + 0.05))), g)
		_own(_mi("ShopSign", _box(Vector3(9.0, 1.2, 0.2)), _mat(signs[i][1], 0.5, 0.0, 0.5), Transform3D(Basis.IDENTITY, Vector3(x, CON_Y + 5.9, c.position.y + 0.1))), g)
		_label(str(signs[i][0]), Vector3(x, CON_Y + 5.9, c.position.y + 0.22), Vector3(0, 0, 1), 44, Color(1, 1, 1), g)
		_own(_mi("ShopGrate", _box(Vector3(10.0, 0.1, 0.12)), dark, Transform3D(Basis.IDENTITY, Vector3(x, CON_Y + 5.05, c.position.y + 0.12))), g)
	var table := _mat(Color(0.7, 0.68, 0.62), 0.6, 0.3)
	for p: Vector3 in [Vector3(-26, CON_Y, -20), Vector3(-20, CON_Y, -26), Vector3(30, CON_Y, -4), Vector3(36, CON_Y, -8)]:
		_solid_cyl("FoodTable", 1.4, 1.1, p + Vector3.UP * 0.55, table, g)
	_solid_box("Planter", Vector3(6, 1.2, 2), Transform3D(Basis.IDENTITY, Vector3(-18, CON_Y + 0.6, -2)), _tex_mat(Color(0.5, 0.48, 0.44), "stone", 0.2), g, "concrete")
	_own(_mi("PlanterGreen", _box(Vector3(5.6, 0.8, 1.6)), _mat(Color(0.25, 0.4, 0.2), 0.9), Transform3D(Basis.IDENTITY, Vector3(-18, CON_Y + 1.5, -2))), g)
	# Lights all along it (it's a dark place under the roof).
	for x in [-32.0, -16.0, 0.0, 16.0, 32.0]:
		for z in [-34.0, -14.0]:
			_light("ConcourseLight", Vector3(x, -3.0, z), Color(1.0, 0.92, 0.78), 1.2, 18.0, g)
		_own(_mi("CeilingLamp", _box(Vector3(4.0, 0.2, 0.8)), _mat(Color(1.0, 0.95, 0.85), 0.3, 0.0, 2.0), Transform3D(Basis.IDENTITY, Vector3(x, -2.15, -24.0))), g)
	for s: float in [-1.0, 1.0]:
		for z in [-32.0, -10.0]:
			_light("AtriumLight", Vector3(s * 57.5, -6.0, z), Color(1.0, 0.95, 0.85), 2.4, 30.0, g)
	# The rest of this level's breakables down here: box stacks, a vending
	# machine, a junction box.
	var i2 := 0
	for p: Vector3 in [Vector3(-34, CON_Y, -30), Vector3(-20, CON_Y, -38), Vector3(18, CON_Y, -38), Vector3(34, CON_Y, -14),
			Vector3(CORRIDOR_X + 1.2, CON_Y + 2.1, 30.0), Vector3(CORRIDOR_X - 1.2, CON_Y + 0.9, 14.0)]:
		i2 += 1
		_box_stack("MallBoxes%d" % i2, p, g)
	_vending("MallVending", Vector3(-10, CON_Y, -40.8), 0.0, g)
	_junction("MallJunction", Vector3(0, CON_Y, -41.2), 0.0, g)
	# The ventilation duct: from the concourse's north end up to the roof.
	var duct := _mat(Color(0.62, 0.64, 0.67), 0.4, 0.7)
	_kicker("VentDuctLow", Vector3(VENT_X, CON_Y, -34.0), PI, 14.0, 3.0, 5.0, duct, g, 0.0, "metal")
	_kicker("VentDuctHigh", Vector3(VENT_X, CON_Y + 5.0, VENT_HOLE.position.y), PI, VENT_HOLE.size.y, 3.0, 4.0, duct, g, 0.0, "metal")
	for x: float in [VENT_X - 1.75, VENT_X + 1.75]:
		_solid_box("VentWall", Vector3(0.5, 7.0, 22.0), Transform3D(Basis.IDENTITY, Vector3(x, CON_Y + 3.5, -23.0)), duct, g, "metal")
	_own(_mi("VentSign", _box(Vector3(3.6, 0.8, 0.1)), _mat(Color(0.95, 0.75, 0.1), 0.6), Transform3D(Basis.IDENTITY, Vector3(VENT_X, CON_Y + 6.0, -34.3))), g)
	_label("AUTHORIZED RC ONLY", Vector3(VENT_X, CON_Y + 6.0, -34.36), Vector3(0, 0, -1), 24, Color(0.1, 0.1, 0.1), g)
	_light("VentLight", Vector3(VENT_X, -3.0, -24.0), Color(0.6, 0.8, 1.0), 1.2, 10.0, g)


## The MERIDEN SQUARE sign on the HVAC lane (shoot it down), the cabinet
## behind it.
func _sign(g0: Node) -> void:
	var g := _group("MallSign", g0)
	var y := PH + 0.15
	var sb := _tprop("MallSign", "sign", Vector3(0, y, -40.6), Vector3(18.0, 5.0, 0.6), 4.0, g, {"hp": 140.0, "effect": "keep", "debris": 10, "debris_color": Color(0.9, 0.2, 0.15)})
	sb.add_to_group("tour_sign", true)
	var steel := _mat(Color(0.35, 0.37, 0.4), 0.5, 0.7)
	for x: float in [-6.0, 6.0]:
		sb.add_child(_mi("Post", _box(Vector3(0.4, 2.0, 0.4)), steel, Transform3D(Basis.IDENTITY, Vector3(x, 1.0, 0))))
	sb.add_child(_mi("Board", _box(Vector3(18.0, 3.0, 0.5)), _mat(Color(0.1, 0.12, 0.2), 0.5), Transform3D(Basis.IDENTITY, Vector3(0, 3.5, 0))))
	sb.add_child(_mi("Trim", _box(Vector3(18.2, 0.25, 0.6)), _mat(Color(0.95, 0.3, 0.15), 0.4, 0.0, 1.5), Transform3D(Basis.IDENTITY, Vector3(0, 2.0, 0))))
	sb.add_child(_mi("Trim", _box(Vector3(18.2, 0.25, 0.6)), _mat(Color(0.95, 0.3, 0.15), 0.4, 0.0, 1.5), Transform3D(Basis.IDENTITY, Vector3(0, 5.0, 0))))
	var l := Label3D.new()
	l.name = "Letters"
	l.text = "MERRY DEN MALL"
	l.font_size = 220
	l.pixel_size = 0.0115
	l.outline_size = 0
	l.modulate = Color(1.0, 0.92, 0.7)
	l.position = Vector3(0, 3.5, 0.28)
	l.shaded = false
	sb.add_child(l)
	var lt := OmniLight3D.new()
	lt.light_color = Color(1.0, 0.85, 0.6)
	lt.light_energy = 1.6
	lt.omni_range = 9.0
	lt.position = Vector3(0, 3.5, 2.0)
	sb.add_child(lt)
	# The maintenance cabinet behind: its door comes off when the sign falls.
	_solid_box("SignCabinet", Vector3(2.4, 2.6, 1.2), Transform3D(Basis.IDENTITY, Vector3(13.5, y + 1.3, -42.5)), steel, g, "metal")
	var door := _mi("SignCabinetDoor", _box(Vector3(2.0, 2.2, 0.1)), _mat(Color(0.5, 0.52, 0.56), 0.5, 0.6), Transform3D(Basis.IDENTITY, Vector3(13.5, y + 1.2, -41.85)))
	door.add_to_group("tour_sign_door", true)
	_own(door, g)


## The locked workshop in the stairwell penthouse (the battery packs open it).
func _workshop(g0: Node) -> void:
	var g := _group("Workshop", g0)
	var door := _mi("WorkshopDoor", _box(Vector3(3.6, 4.4, 0.16)), _mat(Color(0.25, 0.32, 0.35), 0.6, 0.5), Transform3D(Basis.IDENTITY, Vector3(-27, 2.2, -36.85)))
	door.add_to_group("tour_workshop_door", true)
	_own(door, g)
	_own(_mi("WorkshopDark", _box(Vector3(3.4, 4.2, 0.05)), _mat(Color(0.02, 0.02, 0.025), 1.0), Transform3D(Basis.IDENTITY, Vector3(-27, 2.1, -36.93))), g)
	var lock := _mi("WorkshopLock", _box(Vector3(0.9, 0.9, 0.2)), _mat(Color(0.9, 0.2, 0.1), 0.5, 0.0, 1.0), Transform3D(Basis.IDENTITY, Vector3(-27, 2.0, -36.7)))
	lock.add_to_group("tour_workshop_door", true)
	_own(lock, g)
	_own(_mi("WorkshopSign", _box(Vector3(4.0, 0.8, 0.1)), _mat(Color(0.95, 0.75, 0.1), 0.6), Transform3D(Basis.IDENTITY, Vector3(-27, 4.9, -36.8))), g)
	_label("WORKSHOP  ·  3 BATTERIES", Vector3(-27, 4.9, -36.73), Vector3(0, 0, 1), 22, Color(0.1, 0.1, 0.1), g)
	# The bay in front, painted.
	_own(_mi("WorkshopBay", _box(Vector3(6.0, 0.02, 5.0)), _mat(Color(0.3, 0.8, 0.35, 0.4), 0.6), Transform3D(Basis.IDENTITY, Vector3(-27, 0.02, -33.8))), g)
	# The prize under a tarp (shown when the door opens).
	var prize := _group("WorkshopPrize", g)
	prize.visible = false
	prize.add_to_group("tour_workshop_prize", true)
	var tarp := _mat(Color(0.25, 0.32, 0.5), 0.9)
	_own(_mi("Tarp", _box(Vector3(2.4, 1.4, 3.6)), tarp, Transform3D(Basis(Vector3.UP, 0.2), Vector3(-27, 0.7, -34.5))), prize)
	_own(_mi("TarpTop", _box(Vector3(2.0, 0.6, 2.2)), tarp, Transform3D(Basis(Vector3.UP, 0.2), Vector3(-27, 1.6, -34.3))), prize)
	_label("OH-KEI TRUCK", Vector3(-27, 3.2, -34.2), Vector3(0, 0, 1), 64, Color(1.0, 0.8, 0.3), prize)


# ---------------------------------------------------------------- pickups etc
func _pickups(g0: Node) -> void:
	var g := _group("Pickups", g0)
	_battle_pickup("health", Vector3(-55, 0.3, 2), g)
	_battle_pickup("health", Vector3(27, 0, -33), g)
	_battle_pickup("turbo", Vector3(18, TERRACE_Y, 51), g)
	_battle_pickup("weapon", Vector3(0, 0.3, 4), g)
	_battle_pickup("weapon", Vector3(-42, 0, 27.5), g)
	_battle_pickup("special", Vector3(0, PH + 0.15, -44), g)
	_battle_pickup("weapon", Vector3(-32, PH + 0.15, -46), g, "homing")
	_battle_pickup("weapon", Vector3(62, 0, 4), g)
	_battle_pickup("turbo", Vector3(4, SHELF_Y, 23.5), g)
	# (The arena's (0, 0, -12) crate sits where the roof falls: north of it.)
	for p: Vector3 in [Vector3(-60, 0, -48), Vector3(60, 0, -48), Vector3(-58, 0, 51), Vector3(58, 0, 51), Vector3(-35, 0, -6), Vector3(36, 0, 2), Vector3(0, 0, -23)]:
		_battle_pickup("weapon", p, g)
	_battle_pickup("health", Vector3(66, 0, 30), g)
	_battle_pickup("health", Vector3(-66, 0, 38), g)
	_battle_pickup("turbo", Vector3(-63, 0, -30), g)
	_battle_pickup("special", Vector3(4, 0, 14), g)
	# Down in the mall.
	_battle_pickup("health", Vector3(0, CON_Y, -30), g)
	_battle_pickup("weapon", Vector3(-30, CON_Y, -14), g)
	_battle_pickup("weapon", Vector3(33, CON_Y, -30), g)
	_battle_pickup("special", Vector3(20, CON_Y, -2), g)
	# The level's finds.
	_item("Plate1", "plate", 1, Vector3(CORRIDOR_X, CON_Y + 3.0 * (24.0 - CON.end.y) / (DOCK_HOLE.position.y - CON.end.y), 24.0), g)
	_item("Battery1", "battery", 1, Vector3(26, PH + 0.15, -44), g)
	_item("Battery2", "battery", 2, Vector3(-12, TERRACE_Y, 54), g)
	_item("Battery3", "battery", 3, Vector3(36, CON_Y, -38), g)
	_item("Ricochet", "ricochet", 1, Vector3(VENT_X, CON_Y + 5.0 * 7.0 / 14.0, -27.0), g)
	_item("FullHealth", "full_health", 1, Vector3(13.5, PH + 0.15, -40.6), g, true)


func _item(node_name: String, kind: String, number: int, pos: Vector3, parent: Node, hidden := false) -> void:
	var a := Area3D.new()
	a.name = node_name
	a.set_script(load("res://scripts/battle/tour/tour_item.gd"))
	a.set("kind", kind)
	a.set("number", number)
	a.set("hidden_until_shown", hidden)
	a.position = pos
	_own(a, parent)


func _navs(g0: Node) -> void:
	super._navs(g0)
	var g := g0.get_node("Nav")
	# (The middle point sat where the roof falls.)
	(g.get_node("Nav_c") as Node3D).position = Vector3(0, 0, -22)
	var Y := CON_Y
	# The concourse and the duct (always open).
	var pts := {
		"m_nw": [Vector3(-30, Y, -36), ["m_n", "m_w"]],
		"m_n": [Vector3(0, Y, -36), ["m_nw", "m_ne", "v_bot"]],
		"m_ne": [Vector3(35, Y, -38), ["m_n", "m_e", "v_bot"]],
		"m_e": [Vector3(34, Y, -20), ["m_ne", "m_se"]],
		"m_se": [Vector3(30, Y, -2), ["m_e", "m_s"]],
		"m_s": [Vector3(0, Y, -1), ["m_se", "m_sw"]],
		"m_sw": [Vector3(-30, Y, -2), ["m_s", "m_w"]],
		"m_w": [Vector3(-30, Y, -20), ["m_sw", "m_nw"]],
		"v_bot": [Vector3(VENT_X, Y, -37), ["m_n", "m_ne", "v_mid"]],
		"v_mid": [Vector3(VENT_X, Y + 5.0, -20), ["v_bot", "v_top"]],
		"v_top": [Vector3(VENT_X, 0, -8), ["v_mid", "rbe", "ce"]],
	}
	for id in pts:
		_nav(id, pts[id][0], pts[id][1], g)
		(g.get_node("Nav_" + id) as Node).set_meta("no_spawn", true)
	# Opened by the level's events (not on the route graph till then).
	var later := {
		"r1_top": [Vector3(15, 0, -13), ["ce", "rbe", "v_top", "r1_bot"], "collapse"],
		"r1_bot": [Vector3(-16, Y, -13.75), ["r1_top", "m_w", "m_sw", "m_s"], "collapse"],
		"r2_top": [Vector3(-15, 0, -7.25), ["rbw", "c", "cw", "r2_bot"], "collapse"],
		"r2_bot": [Vector3(16, Y, -7.25), ["r2_top", "m_e", "m_se", "m_s"], "collapse"],
		"k_dock": [Vector3(CORRIDOR_X, TERRACE_Y, 54), ["t1", "k_top"], "dock"],
		"k_top": [Vector3(CORRIDOR_X, TERRACE_Y - 2.0, 45), ["k_dock", "k_mid"], "dock"],
		"k_mid": [Vector3(CORRIDOR_X, CON_Y + 1.5, 22), ["k_top", "k_bot"], "dock"],
		"k_bot": [Vector3(CORRIDOR_X, CON_Y, 4), ["k_mid", "m_sw"], "dock"],
	}
	for id in later:
		var m := Marker3D.new()
		m.name = "Nav_" + id
		m.position = later[id][0]
		m.set_meta("id", id)
		m.set_meta("links", PackedStringArray(later[id][1]))
		m.set_meta("tour_set", later[id][2])
		m.set_meta("no_spawn", true)
		m.add_to_group("tour_nav_later", true)
		_own(m, g)
