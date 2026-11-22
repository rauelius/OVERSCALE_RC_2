extends "res://tools/build_battle_missile_site.gd"
## Connecticut Tour, Level 2: Meshomasic Missile Site, "Riverside Slide"
## (Rauel's CT Tour doc, Oct 14). The Battlesville arena
## (build_battle_missile_site.gd: everything there is here too) plus:
##   Launch Pad / Ground Zero: more black ice, the missile loading tracks
##     and the loading crane (shoot it down: it collapses onto the pad),
##     fuel barrel clusters (chain explosions), supply crates, steam vents
##     that shove light cars sideways, the three highlighted power
##     couplings, and the cordoned-off section where the missile comes down
##   the big decommissioned missile standing in the launch shaft beside the
##     catch catwalk
##   Missile Malfunction: the couplings, then the emergency panel in the
##     bunker; the missile goes up and comes down on the cordon: the crater
##     is a ramp from the pad down into the junction hall (the new
##     underground shortcut)
##   the Control Bunker: terminals, rolling chairs, cameras, the card
##     reader (Authorization Denied), the emergency panel behind a cover,
##     and the Mouse Hole: a broken grille in the pier by the ramp well, a
##     narrow duct up inside it to an overlook on the bunker's south face
##     (the Nuclear Option)
##   the Equipment Depot (north east): a locked building (shoot the lock,
##     or blast the doors): enormous crates, charging stations, a forklift,
##     a stamping press, the ammunition rack with Project B16 behind it
##   the lower silo (west silo): a door off the shelf (the silo blast door,
##     or the maintenance elevator the access cards switch on) and a ramp
##     down to the lower level: plate 2/8 and the Power Missile cache
##   the flooded maintenance chamber (east silo): three cooling units, a
##     flooded channel (deadly) that freezes when they're all broken, the
##     refrigerator vault beyond (Cold Storage)
##   Frozen Drainage Tunnels: ice in the tunnels, live puddles in the dip
##   70 breakable things in all (the doc's inventory): 12 fuel barrels, 14
##     supply crates, 8 terminals, 10 fence panels, 6 steam pipes, 8
##     warning lights, 2 depot doors, 3 cooling units, 5 cameras, the
##     loading crane, the silo blast door
## The level's events and secrets run in scripts/battle/tour/missile_site_tour.gd.
## Run: godot --headless --path . --script res://tools/build_tour_missile_site.gd

const CRATER := Rect2(16, -30, 12, 26)          # the cordon on the pad / the crater (over the hall's east side)
const IMPACT := Vector3(22, 0, -17)
const MISSILE_AT := Vector3(6.2, -40.0, 49.0)   # the big missile's foot, in the launch shaft
const DEPOT := Rect2(78, -42, 18, 22)
const ANNEX_DEG := 127.5                        # the annex doors off the silo shelves (W silo frame)
const ANNEX_GAP := 11.0
const W_FLOOR := -14.0                          # the lower silo's floor
const CRANE := Vector3(-20, 0, -30)

var _gap := Vector3.INF                         # (silo x, silo z, door angle) while a silo's built
var _ice_mat: Material
var _metal: Material
var _wood: Material
var _bw: Material
var _cone_n := 0
var _n := {}


func _configure() -> void:
	super._configure()
	OUT = "res://scenes/battle/tour/missile_site.tscn"
	TRACK_ID = "tour_missile_site"


func _features() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://scenes/battle/tour"))
	super._features()
	_ice_mat = _mat(Color(0.62, 0.68, 0.74, 0.4), 0.03, 0.55)
	_metal = _mat(Color(0.42, 0.46, 0.38), 0.7, 0.3)
	_wood = _mat(Color(0.55, 0.42, 0.25), 0.9)
	_bw = _tex_mat(Color(0.8, 0.79, 0.74), "asphalt", 0.06, 0.95)
	rng.seed = 2602
	var g0 := _root.get_node("MissileSite")
	_tag_arena(g0)
	_crater(g0)
	_mouse_hole(g0)
	_bunker_tour(g0)
	_depot(g0)
	_lower_silo(g0)
	_maintenance(g0)
	_launch_pad(g0)
	_drainage(g0)
	_lights(g0)
	_finds(g0)
	_tour_navs(g0)
	var lv := Node.new()
	lv.name = "MeshomasicTour"
	lv.set_script(load("res://scripts/battle/tour/missile_site_tour.gd"))
	lv.add_to_group("tour_level", true)
	_own(lv, _root)
	# (The breakables get their meshes after they're owned: own those too,
	# or they'd not be saved.)
	for n in _root.find_children("*", "", true, false):
		if n.owner == null:
			n.owner = _root


# ================================================================ arena hooks
## The pad: the crater's cordon is its own slab (it goes when the missile
## comes down).
func _floor_minus(node_name: String, outer: Rect2, holes: Array, y: float, mat: Material, parent: Node, surface := "concrete", thick := 2.0) -> Array:
	if node_name == "Pad":
		holes = holes.duplicate()
		holes.append(CRATER)
	return super._floor_minus(node_name, outer, holes, y, mat, parent, surface, thick)


## Keeps the pad's paint and leaves off the cordon (they'd float over the
## crater), and the rust streaks out of the annex doors in the silo walls.
func _scatter(node_name: String, mesh: Mesh, mat: Material, xforms: Array, colors: Array, parent: Node, shadows := true) -> void:
	var margin := -1.0
	if node_name in ["Stains", "Lichen", "Leaves", "Stencil"]:
		margin = 1.5
	elif node_name == "Patches":
		margin = 5.0
	if margin >= 0.0 or (node_name == "RustStreaks" and _gap != Vector3.INF):
		var xs: Array = []
		var cs: Array = []
		for i in xforms.size():
			var o: Vector3 = (xforms[i] as Transform3D).origin
			var drop := false
			if margin >= 0.0:
				drop = CRATER.grow(margin).has_point(Vector2(o.x, o.z)) and absf(o.y) < 0.5
			else:
				var a := rad_to_deg(atan2(o.z - _gap.y, o.x - _gap.x))
				drop = absf(wrapf(a - _gap.z, -180.0, 180.0)) < ANNEX_GAP + 3.0
			if not drop:
				xs.append(xforms[i])
				if i < colors.size():
					cs.append(colors[i])
		xforms = xs
		colors = cs
		if xforms.is_empty():
			return
	super._scatter(node_name, mesh, mat, xforms, colors, parent, shadows)


## A door in each silo's pit wall at shelf level (the lower silo off the
## west one, the maintenance chamber off the east one).
func _silo(node_name: String, c: Vector2, m: float, g0: Node) -> void:
	_gap = Vector3(c.x, c.y, _fa(m, ANNEX_DEG))
	super._silo(node_name, c, m, g0)
	_gap = Vector3.INF
	var g := g0.get_node(node_name)
	var wall := g.get_node("PitWall")
	g.remove_child(wall)
	wall.free()
	var tt := TUN_ANGLE
	_band("PitWall", c, R_PIT, R_PIT + 1.5, _fa(m, tt + 13.5), _fa(m, ANNEX_DEG - ANNEX_GAP), TUN - 1.0, TUN - 1.0, -2.0, -2.0, wallc, g, "concrete", 5.0)
	_band("PitWall", c, R_PIT, R_PIT + 1.5, _fa(m, ANNEX_DEG + ANNEX_GAP), _fa(m, tt + 346.5), TUN - 1.0, TUN - 1.0, -2.0, -2.0, wallc, g, "concrete", 5.0)


# ================================================================ helpers
func _tprop(node_name: String, kind: String, at: Vector3, size: Vector3, radius: float, parent: Node, settings := {}, yaw := 0.0, group := "") -> StaticBody3D:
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
	cs.position.y = size.y * 0.5
	sb.add_child(cs)
	_own(sb, parent)
	if group != "":
		sb.add_to_group(group, true)
	return sb


func _named(prefix: String) -> String:
	_n[prefix] = int(_n.get(prefix, 0)) + 1
	return "%s%d" % [prefix, int(_n[prefix])]


## A black-ice patch (the arena's shape): thin, bevelled, "ice" underfoot.
func _ice_patch(p: Vector3, sz: Vector2, yaw: float, parent: Node) -> StaticBody3D:
	var pts := PackedVector3Array()
	for k in 10:
		var a := TAU * k / 10.0
		var r := rng.randf_range(0.85, 1.0)
		pts.append(Vector3(cos(a) * sz.x * r, 0, sin(a) * sz.y * r))
		pts.append(Vector3(cos(a) * (sz.x * r - 0.4), 0.035, sin(a) * (sz.y * r - 0.4)))
	var b := _hull_body(_named("TourIce"), pts, Transform3D(Basis(Vector3.UP, yaw), p), _ice_mat, parent, "ice")
	b.add_to_group("ms_ice", true)
	return b


func _box_center(n: Node) -> Vector3:
	if n is MultiMeshInstance3D:
		var mm := (n as MultiMeshInstance3D).multimesh
		return (n as Node3D).transform * mm.get_aabb().get_center() if mm else Vector3.INF
	if n is Node3D:
		return (n as Node3D).position
	return Vector3.INF


func _hull_has(n: Node, p: Vector3) -> bool:
	for c in n.get_children():
		if c is CollisionShape3D and (c as CollisionShape3D).shape is ConvexPolygonShape3D:
			for q in ((c as CollisionShape3D).shape as ConvexPolygonShape3D).points:
				if (q as Vector3).is_equal_approx(p):
					return true
	return false


func _hull_points(n: Node) -> int:
	for c in n.get_children():
		if c is CollisionShape3D and (c as CollisionShape3D).shape is ConvexPolygonShape3D:
			return ((c as CollisionShape3D).shape as ConvexPolygonShape3D).points.size()
	return 0


func _kill(n: Node) -> void:
	n.get_parent().remove_child(n)
	n.free()


# ================================================================ the arena, tagged
func _tag_arena(g0: Node) -> void:
	# The arena's black ice (it thaws when the missile comes down); the one
	# that ran into the cordon moves over.
	for n in g0.get_node("Surface").get_children():
		if n is StaticBody3D and str(n.get_meta("surface", "")) == "ice":
			n.add_to_group("ms_ice", true)
			if (n as Node3D).position.distance_to(Vector3(10, 0, -18)) < 0.5:
				(n as Node3D).position.x = 7.0
	# What's in the hall under the cordon goes when the crater opens (the
	# crates, a lamp, the mine pickup); the hall's cross beams end at the
	# x = 12 beam (they'd cross the crater).
	var wedge := Rect2(16, -30, 11.9, 26)
	for grp in ["Tunnels", "Pickups"]:
		for n in g0.get_node(grp).get_children():
			if n is MeshInstance3D and (n as MeshInstance3D).mesh is BoxMesh and absf(((n as MeshInstance3D).mesh as BoxMesh).size.x - 56.0) < 0.01:
				(n as MeshInstance3D).mesh = _box(Vector3(40.5, 0.7, 1.0))
				(n as Node3D).position.x = -7.75
				continue
			var p := _box_center(n)
			if p != Vector3.INF and wedge.has_point(Vector2(p.x, p.z)) and p.y > -8.6 and p.y < -1.0:
				n.add_to_group("ms_crater_clear", true)
	# The red-and-white barriers near the impact (blown away).
	for n in g0.get_node("Compound").get_children():
		if n is StaticBody3D and _hull_points(n) == 12:
			var p := (n as Node3D).position
			if Vector2(p.x - IMPACT.x, p.z - IMPACT.z).length() < 26.0:
				n.add_to_group("ms_blast_barriers", true)


# ================================================================ the crater
## The cordoned-off section of the pad (a slab over the hall's east side,
## there until the missile comes down) and what's left after: a ramp from
## the pad down into the junction hall, a rail on its open side, rubble
## lips round the hole on the pad.
func _crater(g0: Node) -> void:
	var g := _group("Crater", g0)
	var h := CRATER
	var lid := _solid_box("CraterLid", Vector3(h.size.x, 2.0, h.size.y), Transform3D(Basis.IDENTITY, Vector3(h.get_center().x, -1.0, h.get_center().y)), pad, g, "concrete")
	lid.add_to_group("ms_lid", true)
	# Hazard paint on it (it goes with it).
	var hz := _mat(Color(0.95, 0.75, 0.1, 0.85), 0.7)
	var k2 := _mat(Color(0.08, 0.08, 0.08, 0.85), 0.7)
	for s: float in [-1.0, 1.0]:
		for i in 13:
			lid.add_child(_mi("Stripe", _box(Vector3(1.0, 0.03, 0.6)), hz if i % 2 == 0 else k2, Transform3D(Basis.IDENTITY, Vector3(-h.size.x * 0.5 + 0.5 + i * 0.92, 1.01, s * (h.size.y * 0.5 - 0.4)))))
		for i in 26:
			lid.add_child(_mi("Stripe", _box(Vector3(0.6, 0.03, 1.0)), hz if i % 2 == 0 else k2, Transform3D(Basis.IDENTITY, Vector3(s * (h.size.x * 0.5 - 0.4), 1.01, -h.size.y * 0.5 + 0.5 + i * 0.98))))
	lid.add_child(_mi("Target", _cyl(4.0, 0.03, -1.0, 32), _mat(Color(0.85, 0.15, 0.1, 0.6), 0.7), Transform3D(Basis.IDENTITY, Vector3(0, 1.012, 0))))
	lid.add_child(_mi("TargetIn", _cyl(2.6, 0.03, -1.0, 32), _mat(Color(0.86, 0.85, 0.8), 0.9), Transform3D(Basis.IDENTITY, Vector3(0, 1.014, 0))))
	# The cordon: tape on posts (no collision: you can drive through it).
	var cordon := _group("Cordon", g)
	cordon.add_to_group("ms_cordon", true)
	var post_m := _mat(Color(0.9, 0.9, 0.88), 0.6)
	var corners := [Vector3(h.position.x, 0, h.position.y), Vector3(h.end.x, 0, h.position.y), Vector3(h.end.x, 0, h.end.y), Vector3(h.position.x, 0, h.end.y)]
	for i in 4:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i + 1) % 4]
		var n := int(a.distance_to(b) / 4.0)
		for k in n + 1:
			var p := a.lerp(b, float(k) / n)
			_own(_mi("CordonPost", _cyl(0.1, 1.1, -1.0, 6), post_m, Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.55)), cordon)
		var mid := (a + b) * 0.5
		var along := (b - a).normalized()
		var bas := Basis.looking_at(along, Vector3.UP)
		_own(_mi("Tape", _box(Vector3(0.04, 0.12, a.distance_to(b))), hz, Transform3D(bas, mid + Vector3.UP * 0.95)), cordon)
		_own(_mi("Tape", _box(Vector3(0.04, 0.12, a.distance_to(b))), _mat(Color(0.85, 0.12, 0.1), 0.6), Transform3D(bas, mid + Vector3.UP * 0.7)), cordon)
	for p: Vector3 in [Vector3(h.position.x - 0.2, 0, h.get_center().y), Vector3(h.end.x + 0.2, 0, h.get_center().y)]:
		var f := Vector3(signf(p.x - h.get_center().x), 0, 0)
		_own(_mi("CordonSign", _box(Vector3(0.06, 1.4, 3.6)), _mat(Color(0.95, 0.95, 0.92), 0.6), Transform3D(Basis.IDENTITY, p + Vector3.UP * 1.6)), cordon)
		_label("RESTRICTED\nLAUNCH AREA", p + Vector3.UP * 1.6 + f * 0.05, f, 34, Color(0.75, 0.1, 0.08), cordon)
	# After: the ramp (the hall's floor to the pad), its rail, the lips.
	var rubble_m := _tex_mat(Color(0.62, 0.6, 0.55), "asphalt", 0.07, 0.95)
	var ramp := _kicker("CraterRamp", Vector3(h.get_center().x, TUN, h.end.y), 0.0, h.size.y, h.size.x, -TUN, rubble_m, g, 0.0, "concrete")
	ramp.collision_layer = 0
	ramp.visible = false
	ramp.add_to_group("ms_crater_after", true)
	var rail := _hull_body("CraterRail", PackedVector3Array([Vector3(16, TUN, -4.5), Vector3(16, 0, -30), Vector3(16, TUN + 1.0, -4.5), Vector3(16, 1.0, -30),
		Vector3(16.4, TUN, -4.5), Vector3(16.4, 0, -30), Vector3(16.4, TUN + 1.0, -4.5), Vector3(16.4, 1.0, -30)]), Transform3D.IDENTITY, rust, g, "metal")
	rail.collision_layer = 0
	rail.visible = false
	rail.add_to_group("ms_crater_after", true)
	for lip: Array in [[15.0, 16.0, -30.0, -3.0], [15.0, 29.0, -4.0, -3.0], [28.0, 29.0, -30.0, -3.0]]:
		var w := _wall("CraterLip", lip[0], lip[1], lip[2], lip[3], 0.0, 1.0, rubble_m, g)
		w.collision_layer = 0
		w.visible = false
		w.add_to_group("ms_crater_after", true)
	var rubble := _group("CraterRubble", g)
	rubble.visible = false
	rubble.add_to_group("ms_crater_after", true)
	for i in 26:
		var side := i % 3
		var p := Vector3.ZERO
		match side:
			0:
				p = Vector3(rng.randf_range(14.5, 16.0), 0.4, rng.randf_range(-30, -3))
			1:
				p = Vector3(rng.randf_range(15, 29), 0.4, rng.randf_range(-4.2, -2.6))
			_:
				p = Vector3(rng.randf_range(28.0, 29.5), 0.4, rng.randf_range(-30, -3))
		_own(_mi("Chunk", _box(Vector3.ONE * rng.randf_range(0.6, 1.5)), rubble_m, Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf())), p)), rubble)
	# Scorch marks round the hole.
	for i in 10:
		var a := TAU * i / 10.0
		var p := IMPACT + Vector3(cos(a) * rng.randf_range(9, 15), 0.02, sin(a) * rng.randf_range(15, 18))
		if CRATER.grow(0.5).has_point(Vector2(p.x, p.z)):
			continue
		_own(_mi("Scorch", _cyl(rng.randf_range(1.5, 3.0), 0.02, -1.0, 12), _mat(Color(0.16, 0.14, 0.12, 0.35), 0.9), Transform3D(Basis.IDENTITY, p)), rubble)


# ================================================================ the mouse hole
## The pier between the bunker's west wall and the ramp well, hollowed: a
## broken grille at its foot, a narrow duct up inside it, out through the
## south wall on to an overlook above the pad (the Nuclear Option).
func _mouse_hole(g0: Node) -> void:
	var b := g0.get_node("Bunker")
	var gone: Array = []
	for n in b.get_children():
		if n.name == "Pier":
			gone.append(n)
		elif n is StaticBody3D and _hull_has(n, Vector3(-28.5, 0, -52.8)):
			gone.append(n)   # (the corner fillet: the duct's way in now)
		elif n is StaticBody3D and (n as Node3D).position.is_equal_approx(Vector3(-11, 2, -42.75)):
			gone.append(n)   # (the south wall: rebuilt with the vent's mouth)
		elif n is MeshInstance3D and (n as Node3D).position.is_equal_approx(Vector3(-11.35, 4.6, -41.95)):
			gone.append(n)   # (the olive band across it)
	for n in gone:
		_kill(n)
	var g := _group("MouseHole", g0)
	_wall("WallS", -30, -28.5, -43.5, -42, -2, 6, _bw, g)
	_wall("WallS", -26.2, 8, -43.5, -42, -2, 6, _bw, g)
	_wall("WallS", -28.5, -26.2, -43.5, -42, -2, 3.5, _bw, g)
	_wall("WallS", -28.5, -26.2, -43.5, -42, 5.7, 6, _bw, g)
	for xs: Array in [[-30.1, -28.6], [-26.1, 7.4]]:
		_own(_mi("Band", _box(Vector3(xs[1] - xs[0], 1.2, 0.05)), olive, Transform3D(Basis.IDENTITY, Vector3((xs[0] + xs[1]) * 0.5, 4.6, -41.95))), g)
	# The duct: up 3.5 m in 9.3, 2.3 wide (only an RC car fits).
	var duct := _mat(Color(0.6, 0.62, 0.64), 0.4, 0.7)
	_kicker("Duct", Vector3(-27.35, 0, -52.8), PI, 9.3, 2.3, 3.5, duct, g, 0.0, "metal")
	_wall("DuctWall", -26.2, -26.0, -52.8, -43.5, 0, 6, duct, g, "metal")
	_wall("PierFace", -28.5, -26.0, -52.8, -52.5, 2.4, 6, _bw, g)
	_light("DuctLight", Vector3(-27.3, 3.6, -48), Color(0.6, 0.8, 1.0), 1.0, 7.0, g)
	# The grille (broken, loose: it goes with a shot or a nudge).
	var gr := _tprop("VentGrille", "grille", Vector3(-27.35, 0, -52.95), Vector3(2.3, 2.4, 0.3), 1.2, g, {"hp": 10.0, "ram_damage": 4.0, "debris": 6, "debris_color": Color(0.55, 0.57, 0.6), "debris_size": 0.3}, 0.0, "ms_grille")
	for k in 7:
		gr.add_child(_mi("Bar", _box(Vector3(2.3, 0.1, 0.12)), steel, Transform3D(Basis(Vector3.BACK, 0.12 if k == 3 else 0.0), Vector3(0, 0.2 + k * 0.33, 0))))
	gr.add_child(_mi("Frame", _box(Vector3(0.12, 2.4, 0.14)), steel, Transform3D(Basis.IDENTITY, Vector3(-1.1, 1.2, 0))))
	gr.add_child(_mi("Frame", _box(Vector3(0.12, 2.4, 0.14)), steel, Transform3D(Basis.IDENTITY, Vector3(1.1, 1.2, 0))))
	_own(_mi("VentSign", _box(Vector3(2.2, 0.5, 0.06)), yellow, Transform3D(Basis.IDENTITY, Vector3(-27.25, 3.2, -52.84))), g)
	_label("VENT 7", Vector3(-27.25, 3.2, -52.88), Vector3(0, 0, -1), 26, Color(0.1, 0.1, 0.1), g)
	# The overlook: a little balcony on the bunker's south face, railed.
	_wall("Overlook", -28.5, -23.0, -42.0, -37.5, 3.0, 3.5, grate, g, "metal")
	_wall("OverlookRail", -28.5, -23.0, -37.7, -37.5, 3.5, 4.6, steel, g, "metal")
	_wall("OverlookRail", -23.2, -23.0, -42.0, -37.7, 3.5, 4.6, steel, g, "metal")
	_wall("OverlookRail", -28.5, -28.3, -42.0, -37.7, 3.5, 4.6, steel, g, "metal")
	for x: float in [-28.0, -23.5]:
		_solid_cyl("OverlookLeg", 0.22, 3.0, Vector3(x, 1.5, -38.0), steel, g)
	var stripes: Array = []
	for k in 6:
		stripes.append(Transform3D(Basis.from_scale(Vector3(0.6, 0.03, 0.4)), Vector3(-28.0 + k * 1.0, 3.52, -38.2)))
	_scatter("OverlookStripes", _box(Vector3.ONE), yellow, stripes, [], g, false)
	_light("OverlookLight", Vector3(-25.7, 6.2, -40.5), Color(1.0, 0.5, 0.35), 1.2, 8.0, g)


# ================================================================ the bunker
func _bunker_tour(g0: Node) -> void:
	var g := _group("BunkerTour", g0)
	# Terminals (they spark when they go), rolling chairs, a crate.
	for p: Vector3 in [Vector3(-16, 0, -66), Vector3(-9, 0, -66), Vector3(-2, 0, -66), Vector3(12, 0, -65.5), Vector3(-4, 0, -54)]:
		_terminal(p, PI if p.z > -60.0 else 0.0, g)
	for p: Vector3 in [Vector3(-16, 0, -64.2), Vector3(-9, 0, -64.2), Vector3(-2, 0, -64.2), Vector3(12, 0, -63.6)]:
		_chair(p, g)
	_crate(Vector3(-16, 0, -55.8), 0.2, g)
	# Switchboards and cables along the walls.
	var board := _mat(Color(0.35, 0.38, 0.32), 0.6, 0.3)
	for z: float in [-66.0, -60.0]:
		_own(_mi("Switchboard", _box(Vector3(0.3, 3.0, 4.0)), board, Transform3D(Basis.IDENTITY, Vector3(22.3, 2.0, z))), g)
		for k in 12:
			_own(_mi("Switch", _box(Vector3(0.05, 0.18, 0.18)), _mat([Color(1, 0.2, 0.15), Color(0.3, 1, 0.4), Color(1, 0.8, 0.2)][k % 3], 0.4, 0.0, 1.2), Transform3D(Basis.IDENTITY, Vector3(22.13, 1.2 + (k / 4) * 0.6, z - 1.2 + (k % 4) * 0.8))), g)
	_tube("FloorCable", [Vector3(-16, 0.08, -67), Vector3(-12, 0.08, -67.5), Vector3(-9, 0.08, -67), Vector3(-2, 0.08, -67.2), Vector3(6, 0.08, -67.6), Vector3(12, 0.08, -67)], 0.08, black, g)
	_tube("FloorCable", [Vector3(22.2, 0.08, -62), Vector3(18, 0.08, -60.5), Vector3(12, 0.08, -61)], 0.08, black, g)
	# Cameras up in the corners.
	_camera(Vector3(21.6, 4.8, -69.8), PI * 0.75, g)
	_camera(Vector3(-28.0, 4.8, -57.5), -PI * 0.5, g)
	# The card reader (Authorization Denied): three cards here start the
	# silo's maintenance elevator.
	_solid_box("CardReader", Vector3(0.9, 1.6, 1.8), Transform3D(Basis.IDENTITY, Vector3(-28.0, 0.8, -64)), _mat(Color(0.3, 0.33, 0.3), 0.6, 0.4), g, "metal")
	_own(_mi("ReaderScreen", _box(Vector3(0.05, 0.6, 1.0)), _mat(Color(0.3, 0.6, 1.0), 0.3, 0.0, 1.6), Transform3D(Basis.IDENTITY, Vector3(-27.53, 1.25, -64))), g)
	_own(_mi("ReaderSlots", _box(Vector3(0.05, 0.2, 1.2)), yellow, Transform3D(Basis.IDENTITY, Vector3(-27.53, 0.7, -64))), g)
	_label("SILO ELEVATOR\n3 ACCESS CARDS", Vector3(-28.4, 3.0, -64), Vector3(1, 0, 0), 30, Color(1.0, 0.85, 0.3), g)
	_own(_mi("ReaderBay", _box(Vector3(4.0, 0.02, 4.4)), _mat(Color(0.3, 0.6, 1.0, 0.35), 0.6), Transform3D(Basis.IDENTITY, Vector3(-25.5, 0.016, -64))), g)
	var bay := Marker3D.new()
	bay.name = "CardBay"
	bay.position = Vector3(-25.5, 0, -64)
	bay.add_to_group("ms_reader", true)
	_own(bay, g)
	# The emergency control panel, behind its cover (the three couplings
	# open it).
	var pnl := _tprop("EmergencyPanel", "panel", Vector3(10, 0, -70.3), Vector3(2.4, 2.4, 0.4), 1.6, g, {"hp": 30.0, "effect": "sparks", "debris": 8, "debris_color": Color(0.8, 0.15, 0.1)}, 0.0, "ms_panel")
	pnl.collision_layer = 0
	pnl.add_child(_mi("Box", _box(Vector3(2.4, 2.4, 0.4)), _mat(Color(0.75, 0.72, 0.6), 0.6, 0.3), Transform3D(Basis.IDENTITY, Vector3(0, 1.2, 0))))
	pnl.add_child(_mi("Button", _cyl(0.45, 0.25, -1.0, 16), _mat(Color(0.95, 0.1, 0.08), 0.4, 0.0, 1.5), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.3, 0.3))))
	pnl.add_child(_mi("Rim", _box(Vector3(1.3, 1.3, 0.05)), yellow, Transform3D(Basis.IDENTITY, Vector3(0, 1.3, 0.22))))
	_label("EMERGENCY\nLAUNCH CONTROL", Vector3(10, 3.3, -70.4), Vector3(0, 0, 1), 26, Color(1.0, 0.3, 0.2), g)
	var cover := _solid_box("PanelCover", Vector3(2.8, 2.7, 0.3), Transform3D(Basis.IDENTITY, Vector3(10, 1.35, -69.9)), steel, g, "metal")
	cover.add_to_group("ms_panel_cover", true)
	for k in 5:
		cover.add_child(_mi("Stripe", _box(Vector3(0.35, 2.4, 0.04)), yellow if k % 2 == 0 else black, Transform3D(Basis(Vector3.BACK, 0.6), Vector3(-1.0 + k * 0.5, 0, 0.17))))


func _terminal(p: Vector3, yaw: float, parent: Node) -> void:
	var sb := _tprop(_named("Terminal"), "terminal", p, Vector3(1.6, 1.5, 1.0), 1.0, parent, {"hp": 28.0, "effect": "sparks", "debris": 7, "debris_color": Color(0.5, 0.52, 0.48)}, yaw, "ms_terminal")
	sb.add_child(_mi("Case", _box(Vector3(1.6, 1.0, 1.0)), _mat(Color(0.62, 0.62, 0.55), 0.6, 0.2), Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0))))
	sb.add_child(_mi("Monitor", _box(Vector3(1.0, 0.7, 0.6)), _mat(Color(0.58, 0.58, 0.52), 0.6, 0.2), Transform3D(Basis.IDENTITY, Vector3(0, 1.35, 0.1))))
	sb.add_child(_mi("Screen", _box(Vector3(0.8, 0.5, 0.04)), _mat(Color(0.25, 0.95, 0.45), 0.3, 0.0, 1.4), Transform3D(Basis.IDENTITY, Vector3(0, 1.37, -0.21))))
	sb.add_child(_mi("Keys", _box(Vector3(1.2, 0.06, 0.4)), _mat(Color(0.2, 0.2, 0.2), 0.7), Transform3D(Basis(Vector3.RIGHT, 0.15), Vector3(0, 1.03, -0.25))))


func _chair(p: Vector3, parent: Node) -> void:
	var sb := _tprop(_named("Chair"), "chair", p, Vector3(0.8, 1.2, 0.8), 0.5, parent, {"hp": 1.0, "effect": "fly"}, rng.randf() * TAU, "ms_chair")
	sb.add_child(_mi("Seat", _box(Vector3(0.7, 0.12, 0.7)), _mat(Color(0.15, 0.2, 0.3), 0.7), Transform3D(Basis.IDENTITY, Vector3(0, 0.55, 0))))
	sb.add_child(_mi("Back", _box(Vector3(0.7, 0.6, 0.1)), _mat(Color(0.15, 0.2, 0.3), 0.7), Transform3D(Basis.IDENTITY, Vector3(0, 0.9, 0.32))))
	sb.add_child(_mi("Stem", _cyl(0.05, 0.45), steel, Transform3D(Basis.IDENTITY, Vector3(0, 0.27, 0))))
	sb.add_child(_mi("Base", _cyl(0.35, 0.06, -1.0, 5), black, Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0))))


func _camera(p: Vector3, yaw: float, parent: Node) -> void:
	var sb := _tprop(_named("Camera"), "camera", p, Vector3(0.6, 0.5, 0.8), 0.6, parent, {"hp": 6.0, "debris": 5, "debris_color": Color(0.85, 0.85, 0.82), "debris_size": 0.25}, yaw, "ms_camera")
	sb.add_child(_mi("Body", _box(Vector3(0.4, 0.35, 0.8)), _mat(Color(0.88, 0.88, 0.85), 0.5), Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0, 0.25, 0))))
	sb.add_child(_mi("Lens", _cyl(0.12, 0.06, -1.0, 10), black, Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.3), Vector3(0, 0.15, -0.42))))
	sb.add_child(_mi("Led", _box(Vector3(0.06, 0.06, 0.06)), _mat(Color(1, 0.1, 0.1), 0.4, 0.0, 2.0), Transform3D(Basis.IDENTITY, Vector3(0.12, 0.42, -0.2))))


func _crate(p: Vector3, yaw: float, parent: Node) -> void:
	var sb := _tprop(_named("SupplyCrate"), "crate", p, Vector3(2.0, 1.8, 2.0), 1.2, parent, {"hp": 18.0, "ram_damage": 2.5, "drop": "random", "drop_chance": 0.7, "debris": 8, "debris_color": Color(0.55, 0.42, 0.25), "debris_size": 0.5}, yaw, "ms_crate")
	sb.set_meta("surface", "wood")
	sb.add_child(_mi("Box", _box(Vector3(2.0, 1.8, 2.0)), _wood, Transform3D(Basis.IDENTITY, Vector3(0, 0.9, 0))))
	for s: float in [-1.0, 1.0]:
		sb.add_child(_mi("Slat", _box(Vector3(2.04, 0.2, 0.2)), _mat(Color(0.4, 0.3, 0.17), 0.9), Transform3D(Basis.IDENTITY, Vector3(0, 0.9 + s * 0.6, 1.0))))
		sb.add_child(_mi("Slat", _box(Vector3(2.04, 0.2, 0.2)), _mat(Color(0.4, 0.3, 0.17), 0.9), Transform3D(Basis.IDENTITY, Vector3(0, 0.9 + s * 0.6, -1.0))))
	sb.add_child(_mi("Stencil", _box(Vector3(1.0, 0.3, 0.03)), _mat(Color(0.15, 0.15, 0.12, 0.8), 0.8), Transform3D(Basis.IDENTITY, Vector3(0, 1.1, 1.02))))


## A cluster of three fuel barrels (chain reaction: one goes, they all go).
func _barrels(p: Vector3, parent: Node) -> void:
	for off: Vector3 in [Vector3(-0.66, 0, 0), Vector3(0.66, 0, 0), Vector3(0, 0, 1.15)]:
		var sb := _tprop(_named("FuelBarrel"), "barrel", p + off, Vector3(1.1, 1.6, 1.1), 0.8, parent, {"hp": 12.0, "ram_damage": 1.5, "debris": 6, "debris_color": Color(0.5, 0.22, 0.1), "debris_size": 0.4}, rng.randf() * TAU, "ms_barrel")
		var col := [Color(0.62, 0.25, 0.1), Color(0.75, 0.15, 0.1), Color(0.5, 0.28, 0.12)][rng.randi() % 3] as Color
		sb.add_child(_mi("Drum", _cyl(0.55, 1.6, -1.0, 14), _mat(col, 0.8, 0.3), Transform3D(Basis.IDENTITY, Vector3(0, 0.8, 0))))
		for y: float in [0.45, 1.15]:
			sb.add_child(_mi("Hoop", _cyl(0.57, 0.06, -1.0, 14), _mat(Color(0.25, 0.2, 0.18), 0.7, 0.5), Transform3D(Basis.IDENTITY, Vector3(0, y, 0))))
		sb.add_child(_mi("Flame", _box(Vector3(0.5, 0.4, 0.02)), _mat(Color(1.0, 0.8, 0.1), 0.6), Transform3D(Basis(Vector3.UP, 0.0), Vector3(0, 0.85, 0.56))))


## A chain-link fence panel (anything that touches it knocks it down).
func _fence(p: Vector3, yaw: float, parent: Node) -> void:
	var sb := _tprop(_named("FencePanel"), "fence", p, Vector3(4.0, 3.0, 0.25), 2.0, parent, {"hp": 15.0, "ram_damage": 6.0, "debris": 5, "debris_color": Color(0.6, 0.62, 0.64), "debris_size": 0.5}, yaw, "ms_fence")
	var mesh := _mat(Color(0.6, 0.65, 0.68, 0.35), 0.5, 0.6)
	mesh.cull_mode = BaseMaterial3D.CULL_DISABLED
	sb.add_child(_mi("Mesh", _box(Vector3(3.9, 2.8, 0.04)), mesh, Transform3D(Basis.IDENTITY, Vector3(0, 1.5, 0))))
	for x: float in [-1.95, 1.95]:
		sb.add_child(_mi("Post", _cyl(0.07, 3.1, -1.0, 6), steel, Transform3D(Basis.IDENTITY, Vector3(x, 1.55, 0))))
	sb.add_child(_mi("Top", _cyl(0.05, 3.9, -1.0, 6), steel, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 2.95, 0))))


## A steam pipe on a wall (it bursts: steam, and a slick on the floor
## where it lands, `slick` = the patch's middle).
func _pipe(p: Vector3, yaw: float, slick: Vector3, parent: Node, length := 4.0) -> void:
	var sb := _tprop(_named("SteamPipe"), "pipe", p, Vector3(length, 0.8, 0.6), 1.5, parent, {"hp": 30.0, "effect": "steam", "debris": 5, "debris_color": Color(0.55, 0.38, 0.25), "debris_size": 0.35}, yaw, "ms_pipe")
	sb.set_meta("slick", slick)
	var pm := _mat(Color(0.58, 0.38, 0.24), 0.6, 0.6)
	sb.add_child(_mi("Pipe", _cyl(0.28, length, -1.0, 12), pm, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 0.45, 0))))
	for x: float in [-length * 0.5 + 0.3, 0.0, length * 0.5 - 0.3]:
		sb.add_child(_mi("Flange", _cyl(0.36, 0.12, -1.0, 12), steel, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x, 0.45, 0))))
	sb.add_child(_mi("Valve", _cyl(0.22, 0.05, -1.0, 8), _mat(Color(0.8, 0.12, 0.1), 0.5), Transform3D(Basis.IDENTITY, Vector3(0.6, 0.8, 0))))


## A warning light (a rotating-beacon housing on a bracket).
func _beacon(p: Vector3, parent: Node) -> void:
	var sb := _tprop(_named("WarningLight"), "beacon", p, Vector3(0.7, 0.7, 0.7), 0.6, parent, {"hp": 6.0, "debris": 7, "debris_color": Color(1.0, 0.65, 0.2), "debris_size": 0.2}, 0.0, "ms_beacon")
	sb.add_child(_mi("Base", _cyl(0.3, 0.15, -1.0, 10), black, Transform3D(Basis.IDENTITY, Vector3(0, 0.08, 0))))
	sb.add_child(_mi("Dome", _cyl(0.24, 0.45, 0.18, 12), _mat(Color(1.0, 0.55, 0.1, 0.85), 0.2, 0.0, 2.2), Transform3D(Basis.IDENTITY, Vector3(0, 0.38, 0))))
	var l := OmniLight3D.new()
	l.name = "Glow"
	l.light_color = Color(1.0, 0.55, 0.15)
	l.light_energy = 1.2
	l.omni_range = 5.0
	l.shadow_enabled = false
	l.position = Vector3(0, 0.5, 0)
	sb.add_child(l)


# ================================================================ the depot
## The Equipment Depot (north east): locked (shoot the lock by the west
## door, or blast a door), enormous crates, charging stations, a forklift,
## a stamping press, the ammunition rack with Project B16 behind it.
func _depot(g0: Node) -> void:
	var g := _group("EquipmentDepot", g0)
	var wm := _mat(Color(0.44, 0.48, 0.4), 0.7, 0.3)
	var y1 := 8.0
	# Walls (the doors' openings: west z -34..-28, south x 84..90; the
	# alcove behind the rack: north x 90.5..95.5).
	_wall("DepotW", 78, 79, -42, -34, 0, y1, wm, g, "metal")
	_wall("DepotW", 78, 79, -28, -20, 0, y1, wm, g, "metal")
	_wall("DepotLintel", 78, 79, -34, -28, 6, y1, wm, g, "metal")
	_wall("DepotS", 79, 84, -21, -20, 0, y1, wm, g, "metal")
	_wall("DepotS", 90, 96, -21, -20, 0, y1, wm, g, "metal")
	_wall("DepotLintel", 84, 90, -21, -20, 6, y1, wm, g, "metal")
	_wall("DepotN", 78, 90.5, -42, -41, 0, y1, wm, g, "metal")
	_wall("DepotN", 95.5, 96, -42, -41, 0, y1, wm, g, "metal")
	_wall("DepotLintel", 90.5, 95.5, -42, -41, 4.4, y1, wm, g, "metal")
	_wall("DepotE", 95, 96, -41, -21, 0, y1, wm, g, "metal")
	_wall("Alcove", 90.1, 90.5, -45, -42, 0, 4.4, wm, g, "metal")
	_wall("Alcove", 95.5, 95.9, -45, -42, 0, 4.4, wm, g, "metal")
	_wall("Alcove", 90.1, 95.9, -45, -44.6, 0, 4.4, wm, g, "metal")
	_floor("AlcoveRoof", Rect2(90.1, -45, 5.8, 3.0), 4.8, wm, g, "metal", 0.4)
	_floor("DepotRoof", Rect2(77.8, -42.2, 18.4, 22.4), y1 + 0.5, _mat(Color(0.36, 0.4, 0.33), 0.8, 0.3), g, "metal", 0.5)
	# Corrugation ribs outside, the sign, the floor.
	var ribs: Array = []
	for k in 22:
		ribs.append(Transform3D(Basis.from_scale(Vector3(0.12, y1, 0.12)), Vector3(77.94, y1 * 0.5, -41.5 + k * 1.0)))
		ribs.append(Transform3D(Basis.from_scale(Vector3(0.12, y1, 0.12)), Vector3(96.06, y1 * 0.5, -41.5 + k * 1.0)))
	for k in 18:
		ribs.append(Transform3D(Basis.from_scale(Vector3(0.12, y1, 0.12)), Vector3(78.5 + k * 1.0, y1 * 0.5, -19.94)))
	_scatter("DepotRibs", _box(Vector3.ONE), _mat(Color(0.38, 0.42, 0.34), 0.7, 0.3), ribs, [], g, false)
	_own(_mi("DepotSign", _box(Vector3(0.1, 1.2, 8.0)), _mat(Color(0.95, 0.75, 0.1), 0.6), Transform3D(Basis.IDENTITY, Vector3(77.85, 7.0, -31))), g)
	_label("EQUIPMENT DEPOT", Vector3(77.78, 7.0, -31), Vector3(-1, 0, 0), 44, Color(0.1, 0.1, 0.1), g)
	_own(_mi("DepotFloor", _box(Vector3(16, 0.02, 20)), _mat(Color(0.4, 0.43, 0.38), 0.85), Transform3D(Basis.IDENTITY, Vector3(87, 0.012, -31))), g)
	var lanes: Array = []
	for k in 8:
		lanes.append(Transform3D(Basis.from_scale(Vector3(0.3, 0.02, 1.6)), Vector3(87, 0.02, -39 + k * 2.6)))
	_scatter("DepotLanes", _box(Vector3.ONE), _mat(Color(0.95, 0.8, 0.2, 0.7), 0.7), lanes, [], g, false)
	for p: Vector3 in [Vector3(83, 7.0, -36), Vector3(91, 7.0, -36), Vector3(87, 7.0, -26)]:
		_own(_mi("DepotLamp", _box(Vector3(3.0, 0.15, 0.6)), lamp_m, Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.6)), g)
		var l := _light("DepotLight", p, Color(1.0, 0.88, 0.65), 1.8, 16.0, g)
		l.shadow_enabled = false
	# The doors (explosive hits) and the lock by the west one.
	var wd := _tprop("DepotDoorW", "depot_door", Vector3(78.5, 0, -31), Vector3(6.0, 6.0, 0.5), 3.0, g, {"hits_needed": 2, "explosive_only": true, "effect": "keep", "debris": 8, "debris_color": Color(0.5, 0.52, 0.45)}, PI * 0.5, "ms_depot_door")
	wd.set_meta("side", "w")
	var sd := _tprop("DepotDoorS", "depot_door", Vector3(87, 0, -20.5), Vector3(6.0, 6.0, 0.5), 3.0, g, {"hits_needed": 3, "explosive_only": true, "effect": "keep", "debris": 8, "debris_color": Color(0.5, 0.52, 0.45)}, 0.0, "ms_depot_door")
	sd.set_meta("side", "s")
	for d: StaticBody3D in [wd, sd]:
		for k in 10:
			d.add_child(_mi("Slat", _box(Vector3(6.0, 0.55, 0.4)), _mat(Color(0.5, 0.53, 0.46) if k % 2 == 0 else Color(0.44, 0.47, 0.4), 0.6, 0.4), Transform3D(Basis.IDENTITY, Vector3(0, 0.3 + k * 0.6, 0))))
		d.add_child(_mi("Stripe", _box(Vector3(6.0, 0.35, 0.44)), yellow, Transform3D(Basis.IDENTITY, Vector3(0, 0.18, 0))))
	var lock := _tprop("DepotLock", "lock", Vector3(77.7, 1.6, -35.4), Vector3(0.5, 0.8, 0.8), 0.6, g, {"hp": 10.0, "effect": "", "debris": 5, "debris_color": Color(0.9, 0.2, 0.1), "debris_size": 0.25}, 0.0, "ms_lock")
	lock.add_child(_mi("Box", _box(Vector3(0.4, 0.8, 0.8)), _mat(Color(0.3, 0.32, 0.3), 0.5, 0.6), Transform3D(Basis.IDENTITY, Vector3(0, 0.4, 0))))
	lock.add_child(_mi("Led", _box(Vector3(0.05, 0.2, 0.4)), _mat(Color(1.0, 0.15, 0.1), 0.4, 0.0, 2.0), Transform3D(Basis.IDENTITY, Vector3(-0.22, 0.55, 0))))
	# Inside: enormous crates, the supply crates, barrels, terminals.
	var ol := _mat(Color(0.32, 0.35, 0.19), 0.85)
	for p: Vector3 in [Vector3(81.5, 0, -38), Vector3(81.5, 0, -24)]:
		_solid_box("GiantCrate", Vector3(4, 4, 4), Transform3D(Basis.IDENTITY, p + Vector3.UP * 2.0), ol, g, "metal")
		_own(_mi("GiantStencil", _box(Vector3(2.4, 0.6, 0.04)), _mat(Color(0.85, 0.85, 0.75, 0.7), 0.8), Transform3D(Basis.IDENTITY, p + Vector3(0, 2.6, 2.03))), g)
	_solid_box("GiantCrate", Vector3(3, 3, 3), Transform3D(Basis(Vector3.UP, 0.2), Vector3(81.5, 5.5, -38)), ol, g, "metal")
	_crate(Vector3(84.5, 0, -35.2), 0.1, g)
	_crate(Vector3(80.5, 0, -27.4), -0.15, g)
	_crate(Vector3(93.0, 0, -38.6), 0.0, g)
	_barrels(Vector3(90.6, 0, -38.9), g)
	_terminal(Vector3(85.5, 0, -40.3), 0.0, g)
	_terminal(Vector3(84.2, 0, -26.5), -PI * 0.5, g)
	# Charging stations (RC batteries in their racks, glowing green).
	for z: float in [-27.5, -30.0]:
		_solid_box("Charger", Vector3(1.0, 2.2, 2.0), Transform3D(Basis.IDENTITY, Vector3(94.4, 1.1, z)), _mat(Color(0.25, 0.27, 0.25), 0.6, 0.4), g, "metal")
		for k in 3:
			_own(_mi("Cell", _box(Vector3(0.1, 0.3, 0.5)), _mat(Color(0.35, 1.0, 0.4), 0.4, 0.0, 1.6), Transform3D(Basis.IDENTITY, Vector3(93.88, 0.6 + k * 0.6, z))), g)
	# The forklift.
	var fk := _group("Forklift", g)
	_solid_box("ForkBody", Vector3(2.4, 1.6, 3.4), Transform3D(Basis.IDENTITY, Vector3(92, 0.95, -22.8)), yellow, fk, "metal")
	_own(_mi("Cab", _box(Vector3(2.2, 1.4, 1.6)), _mat(Color(0.2, 0.2, 0.22), 0.5, 0.5), Transform3D(Basis.IDENTITY, Vector3(92, 2.4, -22.2))), fk)
	for x: float in [91.2, 92.8]:
		_own(_mi("Mast", _box(Vector3(0.2, 4.0, 0.2)), steel, Transform3D(Basis.IDENTITY, Vector3(x, 2.0, -24.6))), fk)
		_own(_mi("Fork", _box(Vector3(0.2, 0.1, 1.6)), steel, Transform3D(Basis.IDENTITY, Vector3(x, 0.3, -25.4))), fk)
	# The stamping press (it comes down every few seconds: stay out).
	_own(_mi("PressBed", _box(Vector3(4.0, 0.3, 4.0)), _mat(Color(0.3, 0.3, 0.32), 0.6, 0.6), Transform3D(Basis.IDENTITY, Vector3(92, 0.15, -34))), g)
	for x: float in [89.8, 94.2]:
		_solid_box("PressPost", Vector3(0.5, 6.4, 0.5), Transform3D(Basis.IDENTITY, Vector3(x, 3.2, -34)), yellow, g, "metal")
	_own(_mi("PressTop", _box(Vector3(5.0, 0.8, 1.2)), yellow, Transform3D(Basis.IDENTITY, Vector3(92, 6.6, -34))), g)
	var head := _mi("PressHead", _box(Vector3(3.4, 0.9, 3.4)), _mat(Color(0.35, 0.36, 0.38), 0.4, 0.8), Transform3D(Basis.IDENTITY, Vector3(92, 4.6, -34)))
	head.add_to_group("ms_press_head", true)
	_own(head, g)
	var ps: Array = []
	for k in 8:
		ps.append(Transform3D(Basis(Vector3.UP, PI * 0.25) * Basis.from_scale(Vector3(0.3, 0.03, 1.0)), Vector3(90.2 + k * 0.5, 0.32, -34)))
	_scatter("PressStripes", _box(Vector3.ONE), yellow, ps, [], g, false)
	_hazard("Press", "damage", Vector3(92, 0.9, -34), Vector3(1.7, 0.9, 1.7), g, {"dps": 45.0, "pulse_on": 1.0, "pulse_off": 2.6})
	g.get_child(g.get_child_count() - 1).add_to_group("ms_press_hazard", true)
	# Two steam pipes, a camera, the full-health cache's shelf.
	_pipe(Vector3(94.7, 0, -38.0), PI * 0.5, Vector3(92.5, 0, -38.0), g, 3.0)
	_pipe(Vector3(81, 0, -21.3), 0.0, Vector3(81, 0, -20.5 - 3.0), g)
	_camera(Vector3(86.0, 6.0, -40.6), PI, g)
	# The ammunition rack in front of the alcove, Project B16 behind it.
	var rack := _tprop("AmmoRack", "rack", Vector3(93, 0, -40.5), Vector3(4.8, 3.8, 0.8), 2.4, g, {"hp": 70.0, "debris": 12, "debris_color": Color(0.35, 0.37, 0.25), "debris_size": 0.5}, 0.0, "ms_rack")
	var shelf := _mat(Color(0.3, 0.33, 0.22), 0.8, 0.3)
	for k in 4:
		rack.add_child(_mi("Shelf", _box(Vector3(4.8, 0.12, 0.8)), shelf, Transform3D(Basis.IDENTITY, Vector3(0, 0.3 + k * 1.15, 0))))
		for j in 7:
			rack.add_child(_mi("Shell", _cyl(0.14, 0.7, 0.05, 8), _mat(Color(0.75, 0.6, 0.25), 0.4, 0.7), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-2.0 + j * 0.66, 0.6 + k * 1.15, 0))))
	for x: float in [-2.35, 2.35]:
		rack.add_child(_mi("Upright", _box(Vector3(0.1, 3.8, 0.8)), shelf, Transform3D(Basis.IDENTITY, Vector3(x, 1.9, 0))))
	var proto := _group("B16Prototype", g)
	var dc := _mat(Color(0.36, 0.4, 0.3), 0.35, 0.85)
	_own(_mi("Chassis", _box(Vector3(2.6, 0.5, 1.5)), dc, Transform3D(Basis.IDENTITY, Vector3(93, 0.55, -43.2))), proto)
	_own(_mi("Shell", _box(Vector3(1.8, 0.5, 1.2)), dc, Transform3D(Basis.IDENTITY, Vector3(92.8, 1.05, -43.2))), proto)
	_own(_mi("Turret", _cyl(0.35, 0.3, -1.0, 10), dc, Transform3D(Basis.IDENTITY, Vector3(92.6, 1.45, -43.2))), proto)
	_own(_mi("Barrel", _cyl(0.08, 1.2, -1.0, 8), steel, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(93.3, 1.5, -43.2))), proto)
	for x: float in [92.1, 93.9]:
		for z: float in [-43.95, -42.45]:
			_own(_mi("Wheel", _cyl(0.32, 0.3, -1.0, 12), black, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.32, z))), proto)
	_own(_mi("Slot", _box(Vector3(0.4, 0.04, 0.3)), _mat(Color(1.0, 0.2, 0.15), 0.4, 0.0, 1.5), Transform3D(Basis.IDENTITY, Vector3(93.4, 1.31, -43.2))), proto)
	_label("PROJECT B16", Vector3(93, 3.2, -44.55), Vector3(0, 0, 1), 34, Color(0.9, 0.95, 0.85), proto)
	_light("AlcoveLight", Vector3(93, 3.6, -43.4), Color(0.7, 1.0, 0.75), 1.0, 6.0, proto)


# ================================================================ the silo annexes
## The way out of a silo shelf through the door in the pit wall (m = 1 the
## west silo, -1 the east one): along the door's angle, then south.
func _annex_start(c: Vector2, m: float) -> Array:
	return [_ang(c, _fa(m, ANNEX_DEG), 19.5, TUN), _ang(c, _fa(m, ANNEX_DEG), 24.0, TUN)]


## The lower silo (off the west silo's shelf): the silo blast door, a ramp
## down to the lower level (plate 2/8 and the Power Missile cache once the
## maintenance elevator's on).
func _lower_silo(g0: Node) -> void:
	var g := _group("LowerSilo", g0)
	var st := _annex_start(WS, 1.0)
	var p1: Vector3 = st[1]
	var x := p1.x
	_corridor_path("LowerRamp", [st[0], p1, Vector3(x, TUN, 32), Vector3(x, W_FLOOR, 50)], 6.0, -2.0, floor_t, dark, g)
	# The chamber.
	_floor("LowerFloor", Rect2(x - 8, 50, 16, 14), W_FLOOR, floor_t, g, "concrete", 1.0)
	_wall("LowerN", x - 8.8, x - 3.8, 49.2, 50, W_FLOOR - 1, -2, dark, g)
	_wall("LowerN", x + 3.8, x + 8.8, 49.2, 50, W_FLOOR - 1, -2, dark, g)
	_wall("LowerW", x - 8.8, x - 8, 49.2, 64.8, W_FLOOR - 1, -2, dark, g)
	_wall("LowerE", x + 8, x + 8.8, 49.2, 64.8, W_FLOOR - 1, -2, dark, g)
	_wall("LowerS", x - 8.8, x + 8.8, 64, 64.8, W_FLOOR - 1, -2, dark, g)
	_own(_mi("LowerPaint", _box(Vector3(15.6, 0.02, 13.6)), _mat(Color(0.36, 0.4, 0.33), 0.85), Transform3D(Basis.IDENTITY, Vector3(x, W_FLOOR + 0.012, 57))), g)
	# The maintenance elevator's car (parked at the bottom), its sign.
	_solid_box("ElevatorCar", Vector3(6.0, 5.0, 3.0), Transform3D(Basis.IDENTITY, Vector3(x, W_FLOOR + 2.5, 62.4)), _mat(Color(0.55, 0.57, 0.5), 0.5, 0.6), g, "metal")
	_own(_mi("ElevatorGate", _box(Vector3(5.0, 4.2, 0.1)), _mat(Color(0.2, 0.22, 0.2), 0.5, 0.6), Transform3D(Basis.IDENTITY, Vector3(x, W_FLOOR + 2.3, 60.88))), g)
	_label("SILO MAINTENANCE\nLOWER LEVEL", Vector3(x, W_FLOOR + 6.5, 63.9), Vector3(0, 0, -1), 44, Color(1.0, 0.85, 0.3), g)
	for p: Vector3 in [Vector3(x - 4, -4.0, 54), Vector3(x + 4, -4.0, 60)]:
		var l := _light("LowerLight", p, Color(1.0, 0.82, 0.58), 2.0, 18.0, g)
		l.shadow_enabled = false
	_crate(Vector3(x - 5.5, W_FLOOR, 52.5), 0.3, g)
	# The silo blast door: three explosive hits (or the elevator opens it).
	var bd := _tprop("SiloBlastDoor", "blast_door", Vector3(x, TUN, 30.0), Vector3(6.0, 6.0, 0.8), 3.0, g, {"hits_needed": 3, "explosive_only": true, "effect": "keep", "debris": 10, "debris_color": Color(0.5, 0.25, 0.12)}, 0.0, "ms_blast_door")
	bd.add_child(_mi("Leaf", _box(Vector3(6.0, 6.0, 0.8)), rust, Transform3D(Basis.IDENTITY, Vector3(0, 3.0, 0))))
	for k in 6:
		bd.add_child(_mi("Stripe", _box(Vector3(0.4, 1.4, 0.84)), yellow, Transform3D(Basis(Vector3.BACK, 0.7), Vector3(-2.5 + k * 1.0, 5.2, 0))))
	_label("LOWER SILO", Vector3(0, 3.5, -0.45), Vector3(0, 0, -1), 50, Color(0.95, 0.9, 0.8), bd)


## The flooded maintenance chamber (off the east silo's shelf): three
## cooling units, a flooded channel across the room (deadly) that freezes
## over when they're all broken, the refrigerator vault beyond it (shut
## till it's freezing: Cold Storage).
func _maintenance(g0: Node) -> void:
	var g := _group("Maintenance", g0)
	var st := _annex_start(ES, -1.0)
	var p1: Vector3 = st[1]
	var x := p1.x
	_corridor_path("MaintCorridor", [st[0], p1, Vector3(x, TUN, 40)], 6.0, -2.0, floor_t, dark, g)
	var r := Rect2(x - 9, 40, 18, 24)
	_floor("MaintFloor", Rect2(r.position.x, 40, r.size.x, 8), TUN, floor_t, g, "concrete", 3.0)
	_floor("MaintFloor", Rect2(r.position.x, 55, r.size.x, 9), TUN, floor_t, g, "concrete", 3.0)
	_floor("ChannelBed", Rect2(r.position.x, 48, r.size.x, 7), TUN - 3.0, shaft_m, g, "concrete", 1.0)
	_wall("MaintN", r.position.x - 0.8, x - 3.8, 39.2, 40, TUN - 4.0, -2, dark, g)
	_wall("MaintN", x + 3.8, r.end.x + 0.8, 39.2, 40, TUN - 4.0, -2, dark, g)
	_wall("MaintW", r.position.x - 0.8, r.position.x, 39.2, 64.8, TUN - 4.0, -2, dark, g)
	_wall("MaintE", r.end.x, r.end.x + 0.8, 39.2, 64.8, TUN - 4.0, -2, dark, g)
	_wall("MaintS", r.position.x - 0.8, r.end.x + 0.8, 64, 64.8, TUN - 4.0, -2, dark, g)
	# The water (deadly) and the ice it turns into.
	var water := ShaderMaterial.new()
	water.shader = load("res://shaders/water.gdshader")
	water.set_shader_parameter("shallow", Color(0.2, 0.32, 0.3))
	water.set_shader_parameter("deep", Color(0.05, 0.12, 0.13))
	var wmesh := _mi("FloodWater", _box(Vector3(r.size.x, 0.05, 7.0)), water, Transform3D(Basis.IDENTITY, Vector3(x, TUN - 0.7, 51.5)))
	wmesh.add_to_group("ms_flood_water", true)
	_own(wmesh, g)
	_hazard("FloodedChannel", "lethal", Vector3(x, TUN - 2.0, 51.5), Vector3(r.size.x * 0.5, 1.15, 3.4), g)
	g.get_child(g.get_child_count() - 1).add_to_group("ms_flood_hazard", true)
	var ice := _solid_box("FrozenChannel", Vector3(r.size.x, 0.6, 7.0), Transform3D(Basis.IDENTITY, Vector3(x, TUN - 0.3, 51.5)), ice_m, g, "ice")
	ice.collision_layer = 0
	ice.visible = false
	ice.add_to_group("ms_flood_ice", true)
	for z: float in [47.8, 55.2]:
		_own(_mi("Edge", _box(Vector3(r.size.x, 0.04, 0.4)), yellow, Transform3D(Basis.IDENTITY, Vector3(x, TUN + 0.02, z))), g)
	_sign("MaintSign", Vector3(x - 3.0, TUN, 47.0), Vector3(0, 0, -1), g)
	# The cooling units (three: they spill coolant when they go).
	for p: Vector3 in [Vector3(x - 7.4, TUN, 43.0), Vector3(x + 7.4, TUN, 43.0), Vector3(x - 7.4, TUN, 46.4)]:
		var cu := _tprop(_named("CoolingUnit"), "coolant", p, Vector3(2.4, 2.8, 2.4), 1.6, g, {"hp": 50.0, "effect": "steam", "debris": 8, "debris_color": Color(0.75, 0.85, 0.9)}, 0.0, "ms_coolant")
		cu.add_child(_mi("Body", _box(Vector3(2.4, 2.8, 2.4)), _mat(Color(0.82, 0.86, 0.88), 0.4, 0.5), Transform3D(Basis.IDENTITY, Vector3(0, 1.4, 0))))
		cu.add_child(_mi("Fan", _cyl(0.9, 0.1, -1.0, 16), _mat(Color(0.2, 0.22, 0.24), 0.6, 0.6), Transform3D(Basis.IDENTITY, Vector3(0, 2.85, 0))))
		cu.add_child(_mi("Panel", _box(Vector3(1.2, 0.8, 0.05)), _mat(Color(0.3, 0.75, 1.0), 0.3, 0.0, 1.4), Transform3D(Basis.IDENTITY, Vector3(0, 1.8, 1.23))))
		cu.add_child(_mi("Snow", _box(Vector3(2.5, 0.2, 2.5)), _mat(Color(0.92, 0.96, 1.0), 0.8), Transform3D(Basis.IDENTITY, Vector3(0, 2.9, 0))))
	# The vault (its door opens when the channel's frozen).
	var vw := _mat(Color(0.88, 0.92, 0.95), 0.4, 0.3)
	_wall("VaultFront", x - 5, x - 2, 57, 57.6, TUN, -2, vw, g)
	_wall("VaultFront", x + 2, x + 5, 57, 57.6, TUN, -2, vw, g)
	_wall("VaultFront", x - 2, x + 2, 57, 57.6, TUN + 4.5, -2, vw, g)
	_wall("VaultSide", x - 5.6, x - 5, 57, 64, TUN, -2, vw, g)
	_wall("VaultSide", x + 5, x + 5.6, 57, 64, TUN, -2, vw, g)
	var door := _solid_box("VaultDoor", Vector3(4.0, 4.5, 0.4), Transform3D(Basis.IDENTITY, Vector3(x, TUN + 2.25, 57.3)), steel, g, "metal")
	door.add_to_group("ms_vault_door", true)
	door.add_child(_mi("Wheel", _cyl(0.7, 0.15, -1.0, 16), _mat(Color(0.7, 0.72, 0.75), 0.3, 0.8), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.2, -0.25))))
	_label("COLD STORAGE", Vector3(x, TUN + 5.3, 56.95), Vector3(0, 0, -1), 40, Color(0.4, 0.75, 1.0), g)
	for i in 8:
		_own(_mi("Frost", _box(Vector3(rng.randf_range(0.8, 2.0), 0.05, rng.randf_range(0.8, 2.0))), _mat(Color(0.92, 0.97, 1.0), 0.6), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(x + rng.randf_range(-4, 4), TUN + 0.03, rng.randf_range(58.5, 63.5)))), g)
	_light("VaultLight", Vector3(x, -4.0, 61), Color(0.6, 0.85, 1.0), 2.0, 12.0, g)
	for p: Vector3 in [Vector3(x - 5, -4.0, 44), Vector3(x + 5, -4.0, 44), Vector3(x, -4.5, 51.5)]:
		var l := _light("MaintLight", p, Color(0.8, 0.9, 1.0), 1.8, 16.0, g)
		l.shadow_enabled = false
	_terminal(Vector3(x + 7.4, TUN, 47.0), -PI * 0.5, g)
	_crate(Vector3(x + 7.0, TUN, 61.0), 0.2, g)
	_camera(Vector3(r.end.x - 0.4, -3.6, 41.0), -PI * 0.25, g)


# ================================================================ the launch pad
func _launch_pad(g0: Node) -> void:
	var g := _group("LaunchPad", g0)
	# Black ice (more of it than the arena: the frozen concrete).
	for p: Array in [[Vector3(-20, 0, -6), Vector2(5.0, 3.5)], [Vector3(6, 0, -34), Vector2(4.5, 3.0)], [Vector3(36, 0, -2), Vector2(4.5, 3.5)],
			[Vector3(0, 0, 73.5), Vector2(6.0, 2.4)], [Vector3(-60, 0, -34), Vector2(5.0, 4.0)]]:
		_ice_patch(p[0], p[1], rng.randf_range(-0.5, 0.5), g)
	# The missile loading tracks (rails in the pad, under the crane).
	var trk: Array = []
	for x: float in [-21.0, -19.0]:
		trk.append(Transform3D(Basis.from_scale(Vector3(0.22, 0.06, 32.0)), Vector3(x, 0.03, -26)))
	for k in 16:
		trk.append(Transform3D(Basis.from_scale(Vector3(3.0, 0.04, 0.35)), Vector3(-20, 0.02, -41.0 + k * 2.0)))
	_scatter("LoadingTracks", _box(Vector3.ONE), _mat(Color(0.35, 0.3, 0.26), 0.6, 0.6), trk, [], g, false)
	_crane(g)
	# The three power couplings (highlighted): the Missile Malfunction.
	var i := 0
	for p: Vector3 in [Vector3(-20, 0, 20), Vector3(20, 0, 20), Vector3(0, 0, -40)]:
		i += 1
		var cp := _tprop("PowerCoupling%d" % i, "coupling", p, Vector3(1.6, 2.4, 1.6), 1.2, g, {"hp": 45.0, "effect": "sparks", "debris": 8, "debris_color": Color(0.95, 0.75, 0.1)}, 0.0, "ms_coupling")
		cp.add_child(_mi("Base", _box(Vector3(1.6, 0.4, 1.6)), _mat(Color(0.3, 0.3, 0.32), 0.6, 0.6), Transform3D(Basis.IDENTITY, Vector3(0, 0.2, 0))))
		cp.add_child(_mi("Core", _cyl(0.55, 1.8, -1.0, 14), _mat(Color(1.0, 0.8, 0.15), 0.4, 0.2, 2.0), Transform3D(Basis.IDENTITY, Vector3(0, 1.3, 0))))
		for y: float in [0.7, 1.3, 1.9]:
			cp.add_child(_mi("Ring", _cyl(0.68, 0.14, -1.0, 14), black, Transform3D(Basis.IDENTITY, Vector3(0, y, 0))))
		cp.add_child(_mi("Cap", _cyl(0.4, 0.3, 0.2, 10), steel, Transform3D(Basis.IDENTITY, Vector3(0, 2.35, 0))))
		var l := OmniLight3D.new()
		l.name = "Glow"
		l.light_color = Color(1.0, 0.8, 0.2)
		l.light_energy = 2.4
		l.omni_range = 9.0
		l.shadow_enabled = false
		l.position = Vector3(0, 2.6, 0)
		cp.add_child(l)
		_own(_mi("CouplingRing", _cyl(2.6, 0.02, -1.0, 24), _mat(Color(1.0, 0.8, 0.15, 0.5), 0.5, 0.0, 0.8), Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.015)), g)
		_tube("CouplingCable", [p + Vector3(0, 0.05, 0.9), p + Vector3(0.6, 0.05, 3.0), p + Vector3(0.2, 0.05, 6.0)] if p.z < 0.0 else [p + Vector3(0, 0.05, -0.9), p + Vector3(-0.5, 0.05, -3.0), p + Vector3(0.2, 0.05, -6.0)], 0.1, black, g)
	# Fuel barrels (chain reactions) and supply crates.
	for p: Vector3 in [Vector3(-5, 0, -30), Vector3(14, 0, 9), Vector3(36, 0, -24)]:
		_barrels(p, g)
	for c: Array in [[Vector3(-36, 0, 52), 0.3], [Vector3(36, 0, 54), -0.2], [Vector3(-10, 0, -40.5), 0.0], [Vector3(40, 0, 35), 0.5], [Vector3(-40, 0, 35), -0.4]]:
		_crate(c[0], c[1], g)
	# Chain-link fence panels: across the gap between the bunker and the
	# radar descent, and the north-east yard.
	for k in 5:
		_fence(Vector3(26.0 + k * 4.0, 0, -42.0), 0.0, g)
		_fence(Vector3(72.0, 0, -60.0 + k * 4.0), PI * 0.5, g)
	# Steam vents in the pad (they shove light cars sideways).
	_vent(Vector3(-6, 0, -18), Vector3(1, 0, 0), g)
	_vent(Vector3(24, 0, 14), Vector3(-1, 0, 0), g)
	_missile(g)


func _vent(p: Vector3, push: Vector3, parent: Node) -> void:
	var gr := _mat(Color(0.25, 0.26, 0.27), 0.6, 0.7)
	_own(_mi("VentGrate", _box(Vector3(3.0, 0.05, 3.0)), gr, Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.025)), parent)
	var bars: Array = []
	for k in 7:
		bars.append(Transform3D(Basis.from_scale(Vector3(3.0, 0.06, 0.12)), p + Vector3(0, 0.05, -1.35 + k * 0.45)))
	_scatter("VentBars", _box(Vector3.ONE), black, bars, [], parent, false)
	_hazard(_named("SteamVent"), "damage", p + Vector3.UP * 1.2, Vector3(1.6, 1.2, 1.6), parent, {"dps": 3.0, "pulse_on": 1.6, "pulse_off": 3.4, "fx": "steam"})
	var hz := parent.get_child(parent.get_child_count() - 1)
	hz.add_to_group("ms_vent", true)
	hz.set_meta("push", push)


## The loading crane over the tracks (shoot it down: it falls on the pad).
func _crane(parent: Node) -> void:
	var sb := StaticBody3D.new()
	sb.name = "LoadingCrane"
	sb.set_script(load("res://scripts/battle/tour/tour_prop.gd"))
	sb.set("kind", "crane")
	sb.set("hp", 160.0)
	sb.set("effect", "keep")
	sb.set("radius", 6.0)
	sb.set("debris", 12)
	sb.set("debris_color", Color(0.95, 0.72, 0.1))
	sb.set("debris_size", 0.6)
	sb.position = CRANE
	sb.set_meta("surface", "metal")
	for x: float in [-6.0, 6.0]:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(1.2, 8.0, 1.2)
		cs.shape = bs
		cs.position = Vector3(x, 4.0, 0)
		sb.add_child(cs)
	var top := CollisionShape3D.new()
	var tb := BoxShape3D.new()
	tb.size = Vector3(14.0, 1.2, 1.6)
	top.shape = tb
	top.position = Vector3(0, 8.6, 0)
	sb.add_child(top)
	_own(sb, parent)
	sb.add_to_group("ms_crane", true)
	var ym := _mat(Color(0.95, 0.72, 0.1), 0.6, 0.3)
	for x: float in [-6.0, 6.0]:
		sb.add_child(_mi("Leg", _box(Vector3(1.0, 8.0, 1.0)), ym, Transform3D(Basis.IDENTITY, Vector3(x, 4.0, 0))))
		sb.add_child(_mi("Foot", _box(Vector3(1.6, 0.4, 2.4)), _mat(Color(0.3, 0.3, 0.3), 0.6, 0.6), Transform3D(Basis.IDENTITY, Vector3(x, 0.2, 0))))
		sb.add_child(_mi("Brace", _box(Vector3(0.25, 5.0, 0.25)), ym, Transform3D(Basis(Vector3.BACK, 0.5 * signf(x)), Vector3(x - signf(x) * 1.2, 6.0, 0))))
	sb.add_child(_mi("Beam", _box(Vector3(14.0, 1.2, 1.4)), ym, Transform3D(Basis.IDENTITY, Vector3(0, 8.6, 0))))
	for k in 7:
		sb.add_child(_mi("BeamStripe", _box(Vector3(0.5, 1.22, 1.42)), black, Transform3D(Basis.IDENTITY, Vector3(-6.0 + k * 2.0, 8.6, 0))))
	sb.add_child(_mi("Trolley", _box(Vector3(1.6, 0.8, 1.8)), _mat(Color(0.3, 0.32, 0.34), 0.5, 0.7), Transform3D(Basis.IDENTITY, Vector3(1.0, 7.6, 0))))
	sb.add_child(_mi("Cable", _cyl(0.05, 3.0, -1.0, 6), black, Transform3D(Basis.IDENTITY, Vector3(1.0, 5.7, 0))))
	sb.add_child(_mi("Hook", _box(Vector3(0.6, 0.7, 0.4)), _mat(Color(0.85, 0.15, 0.1), 0.5, 0.5), Transform3D(Basis.IDENTITY, Vector3(1.0, 4.0, 0))))
	# A missile section hanging off it (inert).
	sb.add_child(_mi("Section", _cyl(0.9, 4.0, -1.0, 16), white, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(1.0, 3.0, 0))))
	sb.add_child(_mi("SectionBand", _cyl(0.92, 0.5, -1.0, 16), red, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(2.2, 3.0, 0))))


## The decommissioned missile, standing in the launch shaft beside the
## catch catwalk (it goes up in the Missile Malfunction).
func _missile(parent: Node) -> void:
	var m := Node3D.new()
	m.name = "BigMissile"
	m.position = MISSILE_AT
	_own(m, parent)
	m.add_to_group("ms_missile", true)
	var r := 2.4
	m.add_child(_mi("Body", _cyl(r, 46.0, -1.0, 24), white, Transform3D(Basis.IDENTITY, Vector3(0, 23.0, 0))))
	m.add_child(_mi("Nose", _cyl(r, 7.0, 0.0, 24), red, Transform3D(Basis.IDENTITY, Vector3(0, 49.5, 0))))
	for y: float in [30.0, 38.0, 44.0]:
		m.add_child(_mi("Band", _cyl(r + 0.04, 0.9, -1.0, 24), black if y == 38.0 else red, Transform3D(Basis.IDENTITY, Vector3(0, y, 0))))
	for k in 4:
		var a := k * PI * 0.5 + PI * 0.25
		m.add_child(_mi("Fin", _box(Vector3(0.25, 7.0, 3.4)), red, Transform3D(Basis(Vector3.UP, a), Vector3(cos(a) * (r + 1.2), 4.0, -sin(a) * (r + 1.2)))))
	m.add_child(_mi("Nozzle", _cyl(1.6, 1.6, 2.2, 16), _mat(Color(0.2, 0.2, 0.22), 0.5, 0.8), Transform3D(Basis.IDENTITY, Vector3(0, -0.6, 0))))
	var sb := StaticBody3D.new()
	sb.name = "Collider"
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = r
	shape.height = 53.0
	cs.shape = shape
	cs.position.y = 26.5
	sb.add_child(cs)
	m.add_child(sb)
	var exhaust := Marker3D.new()
	exhaust.name = "Exhaust"
	exhaust.position = Vector3(0, -1.0, 0)
	m.add_child(exhaust)


# ================================================================ underground
## The Frozen Drainage Tunnels: ice in the silo tunnels and the service
## tunnel, live puddles in the flooded dip, steam pipes, a vent in the
## hall, a few crates.
func _drainage(g0: Node) -> void:
	var g := _group("Drainage", g0)
	for p: Array in [[Vector3(-32.5, TUN, 2), Vector2(3.4, 3.2)], [Vector3(32.5, TUN, 2), Vector2(3.4, 3.2)],
			[Vector3(-22, TUN, 15), Vector2(2.8, 5.0)], [Vector3(-22, TUN, 41.5), Vector2(2.8, 1.8)], [Vector3(-12, TUN, 0), Vector2(4.0, 3.0)]]:
		_ice_patch(p[0], p[1], 0.0, g)
	# Live puddles in the dip (when they spark: no steering, a jolt).
	var glow := _mat(Color(0.35, 0.75, 1.0, 0.5), 0.2, 0.0, 1.5)
	for z: float in [28.0, 33.0]:
		_hazard(_named("LivePuddle"), "damage", Vector3(-22, TUN - 0.6, z), Vector3(3.2, 0.7, 2.0), g, {"dps": 4.0, "pulse_on": 1.2, "pulse_off": 2.8 + (z - 28.0) * 0.1, "fx": "sparks"})
		g.get_child(g.get_child_count() - 1).add_to_group("ms_puddle", true)
		_own(_mi("PuddleGlow", _cyl(2.0, 0.02, -1.0, 16), glow, Transform3D(Basis.from_scale(Vector3(1.4, 1, 0.9)), Vector3(-22, TUN - 0.47, z))), g)
	_tube("PuddleCable", [Vector3(-25.3, -4.0, 26.5), Vector3(-24.6, -7.5, 27.5), Vector3(-23.0, TUN - 0.5, 28.2)], 0.08, black, g)
	_own(_mi("CableBox", _box(Vector3(0.3, 1.0, 0.8)), _mat(Color(0.5, 0.52, 0.48), 0.5, 0.6), Transform3D(Basis.IDENTITY, Vector3(-25.3, -3.6, 26.5))), g)
	_label("DRAINAGE  ·  NO WADING", Vector3(-25.45, -4.5, 22.0), Vector3(1, 0, 0), 26, Color(0.95, 0.9, 0.7), g)
	# Steam pipes: two in the hall, two in the service tunnel.
	_pipe(Vector3(0, TUN, -29.6), 0.0, Vector3(0, TUN, -27.0), g)
	_pipe(Vector3(-27.6, TUN, -20), PI * 0.5, Vector3(-25.0, TUN, -20), g)
	_pipe(Vector3(-25.1, TUN, 14.0), PI * 0.5, Vector3(-22.5, TUN, 14.0), g)
	_pipe(Vector3(-25.1, TUN, 41.5), PI * 0.5, Vector3(-22.5, TUN, 41.5), g, 3.0)
	_vent(Vector3(0, TUN, -2), Vector3(-1, 0, 0), g)
	_crate(Vector3(-16, TUN, -27), 0.1, g)
	_crate(Vector3(10, TUN, -22), -0.2, g)
	_crate(Vector3(-34, TUN, -8.2), 0.0, g)
	_camera(Vector3(-27.6, -3.6, -12.0), -PI * 0.5, g)


# ================================================================ warning lights
func _lights(g0: Node) -> void:
	var g := _group("WarningLights", g0)
	var spots: Array = [
		_ang(WS, 60.0, R_PIT + 3.5, 0.0) + Vector3(0.45, 9.0, 0),
		_ang(ES, 120.0, R_PIT + 3.5, 0.0) + Vector3(-0.45, 9.0, 0),
		Vector3(4.45, 7.0, -38.5), Vector3(27.95, 7.0, -45.0), Vector3(-29.55, 10.0, -40.0),
		Vector3(-8.6, 6.0, SLIDE_Z0 - 0.6), Vector3(8.6, 6.0, SLIDE_Z0 - 0.6), Vector3(77.5, 6.4, -31.0)]
	for p: Vector3 in spots:
		_beacon(p, g)


# ================================================================ the finds
func _finds(g0: Node) -> void:
	var g := _group("TourFinds", g0)
	var wx: float = (_annex_start(WS, 1.0)[1] as Vector3).x
	var ex: float = (_annex_start(ES, -1.0)[1] as Vector3).x
	_titem("Plate2", "plate", 2, Vector3(wx - 4.0, W_FLOOR, 58.0), g, true)
	_mitem("PowerCache", "cache", 1, Vector3(wx + 4.0, W_FLOOR, 58.0), g, true)
	_mitem("Card1", "card", 1, Vector3(52, RADAR, -68), g)
	_mitem("Card2", "card", 2, Vector3(-12.5, PIT, 46), g)
	_mitem("Card3", "card", 3, Vector3(-22, TUN, 21), g)
	_mitem("ControlChip", "chip", 1, Vector3(CRANE.x, 0, CRANE.z), g, true)
	_mitem("NuclearOption", "nuke", 1, Vector3(-25.7, 3.5, -39.6), g)
	_mitem("ColdStorage", "cold", 1, Vector3(ex, TUN, 61.0), g)
	_titem("DepotHealth", "full_health", 1, Vector3(92, 0, -29.5), g)


func _titem(node_name: String, kind: String, number: int, pos: Vector3, parent: Node, hidden := false) -> void:
	var a := Area3D.new()
	a.name = node_name
	a.set_script(load("res://scripts/battle/tour/tour_item.gd"))
	a.set("kind", kind)
	a.set("number", number)
	a.set("hidden_until_shown", hidden)
	a.position = pos
	_own(a, parent)


func _mitem(node_name: String, kind: String, number: int, pos: Vector3, parent: Node, hidden := false) -> void:
	var a := Area3D.new()
	a.name = node_name
	a.set_script(load("res://scripts/battle/tour/missile_site_item.gd"))
	a.set("kind", kind)
	a.set("number", number)
	a.set("hidden_until_shown", hidden)
	a.position = pos
	_own(a, parent)


# ================================================================ routes
func _tour_navs(g0: Node) -> void:
	var g := g0.get_node("Nav")
	# Round the depot's south-west corner (east compound <-> its north end),
	# and no more straight line through the depot from the north.
	_nav("dsw", Vector3(76, 0, -16.5), ["en", "ene"], g)
	(g.get_node("Nav_en") as Node).set_meta("links", PackedStringArray(["dsw", "ne", "rd0"]))
	(g.get_node("Nav_ene") as Node).set_meta("links", PackedStringArray(["eled", "dsw"]))
	(g.get_node("Nav_ne") as Node).set_meta("links", PackedStringArray(["en"]))
	# Opened by the level's events (not on the route graph till then).
	var later := {
		"d_w": [Vector3(72, 0, -31), ["en", "d_in"], "depot_w"],
		"d_in": [Vector3(87, 0, -31), ["d_w", "d_s"], "depot_in"],
		"d_s": [Vector3(87, 0, -15), ["d_in", "dsw", "ene"], "depot_s"],
		"cr_bot": [Vector3(22, TUN, -1), ["he", "hs", "hc", "cr_mid"], "crater"],
		"cr_mid": [Vector3(22, TUN * 0.5, -17), ["cr_bot", "cr_top"], "crater"],
		"cr_top": [Vector3(22, 0, -33), ["cr_mid", "cn", "ebs"], "crater"],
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
