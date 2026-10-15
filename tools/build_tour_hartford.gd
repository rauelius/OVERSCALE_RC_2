extends "res://tools/build_battle_hartford.gd"
## Connecticut Tour, Level 5: Hartford, "The Big Leap" (Rauel's CT Tour doc,
## Oct 14, Level 5 "America's Filing Cabinet"). The Battlesville arena
## (build_battle_hartford.gd: everything there is here too: the bridge and
## the Big Leap, the river, the garage, the skybridge, the convention
## centre) plus the doc's rooftops, under made-up names:
##   Tinker's Tower (the downtown block): a maintenance ramp up its east
##     face to a clock room: three gears to wind in order (III, IX, VI)
##     inside 30 s; the clock face swings open: plate 5/8 and three power
##     missiles (Against the Clock)
##   The Filing Department (Paper Trail): a records annex on four marked
##     support brackets on the garage roof, a ramp and a lift up to it;
##     filing cabinets (a maze; a row lettered A-F: break them F to A and a
##     floor compartment opens: Red Tape); brack all four brackets and it
##     comes down (Corporate Downsizing): a pile of cabinets between two
##     fallen deck halves, the Mega Health and a weapon cache on top
##   the Leap of Faith bridges: wooden plank bridges (annex to the helipad,
##     Prime Financial's roof to TownPlace over the convention street, that
##     one barricaded at its north end); the sections break
##   the Executive Helipad (where the old warehouse stood): a ramp up from
##     the garage roof, the transport drone landing with ammo crates (its
##     rotor wash pushes cars about), the control tower (break it: the
##     Drone Incident)
##   Prime Financial Space (the gold building): its podium roof joins the
##     garage roof; the atrium under it; the gold penthouse with one panel
##     marked $: behind it a corridor and a kicker over the gap to the
##     helipad (Golden Parachute for making the jump)
##   the Maintenance Shaft: Lift A, from the convention street to Prime's
##     roof (a badge rides it), Lift B from the garage roof to the annex;
##     each has a support that stops it
##   TownPlace (the convention centre roof): satellite dishes, executive
##     furniture, skylights over the lobby, the executive office display
##     case (three employee badges open it: Paper Pusher)
##   skylights on the garage, lobby and Prime roofs (shots, or a car sitting
##     on one, break them: a drop to the floor below), hanging loads on two
##     gantries, vents, electrical panels, crates, barricades: ~100
##     breakable things in all
## The level's events and secrets run in scripts/battle/tour/hartford_tour.gd
## (the drone in hartford_drone.gd, the level's own finds in
## hartford_item.gd). No real company names anywhere.
## Run: godot --headless --path . --script res://tools/build_tour_hartford.gd

const ANNEX := Rect2(52, -82, 24, 20)        # the records annex deck (x 52..76, z -82..-62)
const ANNEX_Y := 13.0
const DECK_T := 0.6
const PILE_HW := 2.3                         # the cabinet pile it leaves (x 61.7..66.3)
const PILE_Y := 12.4
const AN_RAMP := Rect2(32, -80, 20, 8)       # its ramp up from the garage roof
const LIFT_B := Rect2(62, -62, 6, 6)
const BR_A := Vector2(-78.0, -72.0)          # bridge A's z span (x 76..96)
const HELI := Rect2(96, -92, 28, 34)         # the helipad podium (x 96..124, z -92..-58)
const HELI_Y := 12.0
const PAD := Vector3(110, 12, -76)
const HRAMP := Rect2(84, -91, 12, 7)         # the ramp up to it from the garage roof
const PRIME := Rect2(96, -50, 28, 40)        # Prime Financial's podium (x 96..124, z -50..-10)
const PENT := Rect2(100, -50, 20, 8)         # its gold penthouse
const CORR := Vector2(107.0, 113.0)          # the hidden corridor's x span
const GAP := Rect2(96, -58, 28, 8)           # between the helipad and Prime
const SHAFT := Rect2(116, -18, 8, 8)         # Lift A
const BR_B := Vector2(93.0, 99.0)            # bridge B's x span (z -10..18)
const SKY_GARAGE := [Vector2(30, -60), Vector2(46, -66), Vector2(62, -48), Vector2(78, -28), Vector2(34, -18), Vector2(60, -85.5)]
const SKY_LOBBY := [Vector2(79, 33), Vector2(88, 33), Vector2(95.5, 33)]
const SKY_PRIME := [Vector2(101.5, -24), Vector2(118.5, -28), Vector2(101.5, -36)]
const SKY_SIZE := Vector2(4, 5)
# Tinker's Tower: the downtown block (x -116..-92, z -78..-58).
const TK := Rect2(-116, -78, 24, 20)
const TK_ROOM := Rect2(-101, -70, 9, 8)      # the clock room (x -101..-92, z -70..-62)
const TK_FLOOR := 5.0
const TK_TOP := 9.5
const TK_NICHE := Rect2(-104, -68, 3, 4)     # behind the clock face
const TK_LAND := Rect2(-92, -70, 5, 10)      # the landing outside (x -92..-87, z -70..-60)
const TK_RAMP_Z := Vector2(-84.0, -70.0)
const GEARS := [[3, Vector2(-95, -68)], [6, Vector2(-95, -64)], [9, Vector2(-98.5, -66)]]
const BAY := Vector3(112, 9, 73)             # the display case's delivery bay (TownPlace)

var m_cab: Material
var m_cab2: Material
var m_paper: Material
var m_brass: Material
var m_grate: Material
var m_wood: Material
var m_orange: Material
var m_sky: Material
var m_frame: Material
var m_goldglass: Material
var m_goldpanel: Material
var m_hazard: Material
var m_dark: Material
var lift_a_platform: Node3D
var _n := 0


func _configure() -> void:
	super._configure()
	OUT = "res://scenes/battle/tour/hartford.tscn"
	TRACK_ID = "tour_hartford"


func _features() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://scenes/battle/tour"))
	super._features()
	var lv := Node.new()
	lv.name = "HartfordTour"
	lv.set_script(load("res://scripts/battle/tour/hartford_tour.gd"))
	lv.add_to_group("tour_level", true)
	_own(lv, _root)
	# (The breakables get their meshes after they're owned: own those too,
	# or they'd not be saved.)
	for n in _root.find_children("*", "", true, false):
		if n.owner == null:
			n.owner = _root


func _hmats() -> void:
	if m_cab:
		return
	m_cab = _mat(Color(0.42, 0.45, 0.38), 0.5, 0.6)
	m_cab2 = _mat(Color(0.55, 0.56, 0.58), 0.45, 0.65)
	m_paper = _mat(Color(0.95, 0.94, 0.88), 0.9)
	m_brass = _mat(Color(0.85, 0.65, 0.25), 0.35, 0.85, 0.15)
	m_grate = _tex_mat(Color(0.45, 0.47, 0.5), "asphalt", 0.2, 0.5, 0.6)
	m_wood = _tex_mat(Color(0.62, 0.46, 0.3), "planks", 0.3, 0.85)
	m_orange = _mat(Color(1.0, 0.45, 0.08), 0.6)
	m_sky = _mat(Color(0.6, 0.8, 0.9, 0.45), 0.05, 0.3)
	m_frame = _mat(Color(0.25, 0.27, 0.3), 0.5, 0.7)
	m_goldglass = _mat(Color(0.95, 0.72, 0.3), 0.15, 0.8, 0.25)
	m_goldpanel = _mat(Color(0.98, 0.76, 0.28), 0.3, 0.9, 0.12)
	m_hazard = _mat(Color(0.98, 0.78, 0.1), 0.6, 0.0, 0.3)
	m_dark = _mat(Color(0.06, 0.06, 0.07), 0.9)


# ================================================================ helpers
## Remove `parent`'s children named `nm` (or renamed "@nm@n" as duplicates),
## those `pred` agrees to if given.
func _drop(parent: Node, nm: String, pred := Callable()) -> int:
	var k := 0
	for c in parent.get_children():
		var s := str(c.name)
		# (a duplicate name comes out as "@<its class>@<n>": those count
		# too when a predicate picks them out)
		var dup := pred.is_valid() and s.begins_with("@" + c.get_class() + "@")
		if s != nm and not dup and not s.begins_with("@" + nm + "@") and not (s.begins_with(nm) and s.trim_prefix(nm).is_valid_int()):
			continue
		if pred.is_valid() and not bool(pred.call(c)):
			continue
		parent.remove_child(c)
		c.free()
		k += 1
	if k == 0:
		push_warning("build_tour_hartford: nothing called %s under %s" % [nm, parent.name])
	return k


## A slab over `rect` (top at y) with rectangular holes: strips between
## the holes' edges (merged along x). `solid` false: looks only.
func _holes_floor(node_name: String, rect: Rect2, holes: Array, y: float, mat: Material, parent: Node, surface := "concrete", thick := 0.8, solid := true) -> void:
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
			var ok := false
			if i < xs.size() - 1:
				var c := Vector2((xs[i] + xs[i + 1]) * 0.5, (z0 + z1) * 0.5)
				ok = true
				for h: Rect2 in holes:
					if h.has_point(c):
						ok = false
			if ok and run_start < 0:
				run_start = i
			elif not ok and run_start >= 0:
				var r := Rect2(xs[run_start], z0, xs[i] - xs[run_start], z1 - z0)
				if solid:
					_floor("%s_%d" % [node_name, n], r, y, mat, parent, surface, thick)
				else:
					_vis("%s_%d" % [node_name, n], r.position.x, r.end.x, y - thick, y, r.position.y, r.end.y, mat, parent)
				n += 1
				run_start = -1


func _sky_rect(c: Vector2) -> Rect2:
	return Rect2(c - SKY_SIZE * 0.5, SKY_SIZE)


## A Connecticut Tour breakable (scripts/battle/tour/tour_prop.gd): its
## collision box `size` stands on `at`.
func _tprop(node_name: String, kind: String, at: Vector3, size: Vector3, radius: float, parent: Node, settings := {}, yaw := 0.0) -> StaticBody3D:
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
	return sb


func _add(parent: Node, nm: String, mesh: Mesh, mat: Material, pos: Vector3, basis := Basis.IDENTITY) -> MeshInstance3D:
	var mi := _mi(nm, mesh, mat, Transform3D(basis, pos))
	parent.add_child(mi)
	return mi


## A label as a child of `parent` (local position, facing local `facing`).
func _tag(parent: Node, text: String, pos: Vector3, facing: Vector3, size := 40, color := Color(0.1, 0.1, 0.1)) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.outline_size = 0
	l.pixel_size = 0.01
	l.modulate = color
	l.transform = Transform3D(Basis.looking_at(-facing, Vector3.UP if absf(facing.y) < 0.9 else Vector3.FORWARD), pos)
	parent.add_child(l)
	return l


## A low rail (a solid you can't drive through) from a to b (flat), as a
## child of `parent` (local) or owned under it.
func _low_rail(parent: Node, a: Vector3, b: Vector3, h := 1.0, owned := false) -> void:
	var d := Vector3(b.x - a.x, 0, b.z - a.z)
	var l := d.length()
	if l < 0.2:
		return
	var bs := Basis.looking_at(d / l, Vector3.UP)
	var mid := (a + b) * 0.5
	if owned:
		var sb := _col("Rail", Vector3(0.2, h, l), Transform3D(bs, mid + Vector3.UP * h * 0.5), parent, "metal")
		sb.add_child(_mi("Bar", _box(Vector3(0.12, 0.12, l)), steel, Transform3D(Basis.IDENTITY, Vector3(0, h * 0.5, 0))))
		sb.add_child(_mi("Mid", _box(Vector3(0.08, 0.08, l)), steel, Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0))))
		var n := maxi(1, int(l / 2.0))
		for i in n + 1:
			sb.add_child(_mi("Post", _box(Vector3(0.1, h, 0.1)), steel, Transform3D(Basis.IDENTITY, Vector3(0, 0, -l * 0.5 + l * i / n))))
		return
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.2, h, l)
	cs.shape = bx
	cs.transform = Transform3D(bs, mid + Vector3.UP * h * 0.5)
	parent.add_child(cs)
	parent.add_child(_mi("RailBar", _box(Vector3(0.12, 0.12, l)), steel, Transform3D(bs, mid + Vector3.UP * h)))
	var n := maxi(1, int(l / 2.0))
	for i in n + 1:
		parent.add_child(_mi("RailPost", _box(Vector3(0.1, h, 0.1)), steel, Transform3D(Basis.IDENTITY, a.lerp(b, float(i) / n) + Vector3.UP * h * 0.5)))


# ================================================================ breakables
## A filing cabinet (front at local +z): four drawers, handles, a letter.
func _cabinet(node_name: String, at: Vector3, yaw: float, parent: Node, letter := "") -> StaticBody3D:
	_hmats()
	var sb := _tprop(node_name, "cabinet", at, Vector3(2.0, 3.4, 1.4), 1.3, parent, {"hp": 45.0, "ram_damage": 1.0, "debris": 12, "debris_color": Color(0.95, 0.94, 0.88), "debris_size": 0.45}, yaw)
	_add(sb, "Body", _box(Vector3(2.0, 3.4, 1.4)), m_cab if letter == "" else m_cab2, Vector3(0, 1.7, 0))
	for k in 4:
		_add(sb, "Drawer", _box(Vector3(1.8, 0.72, 0.06)), m_cab2 if letter == "" else m_cab, Vector3(0, 0.5 + k * 0.82, 0.71))
		_add(sb, "Handle", _box(Vector3(0.5, 0.08, 0.08)), m_brass, Vector3(0, 0.62 + k * 0.82, 0.76))
	if letter != "":
		sb.add_to_group("tour_classified", true)
		sb.set_meta("letter", letter)
		_add(sb, "LetterPlate", _box(Vector3(0.9, 0.9, 0.04)), m_paper, Vector3(0, 2.75, 0.75))
		_tag(sb, letter, Vector3(0, 2.75, 0.78), Vector3.BACK, 110, Color(0.7, 0.05, 0.05))
	else:
		# A drawer hanging open, papers sticking out.
		_add(sb, "Papers", _box(Vector3(1.4, 0.3, 0.5)), m_paper, Vector3(0, 1.45, 0.9), Basis(Vector3.RIGHT, -0.2))
	return sb


## A support bracket under the annex: a steel post wrapped in yellow and
## black, a red X and a sign. Explosives only.
func _bracket(node_name: String, at: Vector3, parent: Node) -> StaticBody3D:
	_hmats()
	var h := ANNEX_Y - DECK_T - ROOF
	var sb := _tprop(node_name, "bracket", at, Vector3(1.4, h, 1.4), 1.0, parent, {"hp": 60.0, "explosive_only": true, "debris": 12, "debris_color": Color(0.95, 0.75, 0.1), "debris_size": 0.6})
	sb.add_to_group("tour_bracket", true)
	_add(sb, "Core", _box(Vector3(1.1, h, 1.1)), steel, Vector3(0, h * 0.5, 0))
	for band in 4:
		_add(sb, "Band", _box(Vector3(1.42, h / 8.0, 1.42)), m_hazard if band % 2 == 0 else black, Vector3(0, h * (0.0625 + band * 0.25), 0))
	_add(sb, "Cap", _box(Vector3(2.2, 0.35, 2.2)), steel, Vector3(0, h - 0.18, 0))
	_add(sb, "Foot", _box(Vector3(2.2, 0.3, 2.2)), steel, Vector3(0, 0.15, 0))
	for s: Vector3 in [Vector3.BACK, Vector3.FORWARD, Vector3.LEFT, Vector3.RIGHT]:
		var b := Basis.looking_at(-s, Vector3.UP)
		_add(sb, "X", _box(Vector3(1.0, 0.14, 0.03)), red, Vector3(0, h * 0.62, 0) + s * 0.72, b * Basis(Vector3.BACK, 0.8))
		_add(sb, "X", _box(Vector3(1.0, 0.14, 0.03)), red, Vector3(0, h * 0.62, 0) + s * 0.72, b * Basis(Vector3.BACK, -0.8))
		_tag(sb, "SUPPORT\nBRACKET", Vector3(0, h * 0.32, 0) + s * 0.73, s, 26)
	return sb


## A glass skylight panel over a hole (its frame stays): breaks under fire
## or a car sitting on it (the level's script).
func _skylight(node_name: String, c: Vector2, top: float, parent: Node) -> StaticBody3D:
	_hmats()
	var sb := _tprop(node_name, "skylight", Vector3(c.x, top - 0.15, c.y), Vector3(SKY_SIZE.x, 0.15, SKY_SIZE.y), 2.0, parent, {"hp": 30.0, "debris": 12, "debris_color": Color(0.7, 0.85, 0.92), "debris_size": 0.35})
	sb.set_meta("surface", "glass")
	sb.set_meta("rect", _sky_rect(c))
	sb.set_meta("top", top)
	sb.add_to_group("tour_skylight", true)
	_add(sb, "Glass", _box(Vector3(SKY_SIZE.x, 0.15, SKY_SIZE.y)), m_sky, Vector3(0, 0.075, 0))
	for k in 3:
		_add(sb, "Mullion", _box(Vector3(0.08, 0.03, SKY_SIZE.y)), m_frame, Vector3(-SKY_SIZE.x * 0.5 + (k + 1) * SKY_SIZE.x / 4.0, 0.16, 0))
	for s: float in [-1.0, 1.0]:
		_vis("SkyFrame", c.x - SKY_SIZE.x * 0.5 - 0.2, c.x + SKY_SIZE.x * 0.5 + 0.2, top, top + 0.16, c.y + s * SKY_SIZE.y * 0.5 - 0.1, c.y + s * SKY_SIZE.y * 0.5 + 0.1, m_frame, parent)
		_vis("SkyFrame", c.x + s * SKY_SIZE.x * 0.5 - 0.1, c.x + s * SKY_SIZE.x * 0.5 + 0.1, top, top + 0.16, c.y - SKY_SIZE.y * 0.5, c.y + SKY_SIZE.y * 0.5, m_frame, parent)
	return sb


## A rooftop ventilation unit: breaks into a blast of air (the level's
## script) and a cloud of steam; the body stays, dented.
func _vent(node_name: String, at: Vector3, size: Vector3, parent: Node) -> void:
	var sb := _tprop(node_name, "vent", at, size, maxf(size.x, size.z) * 0.5, parent, {"hp": 80.0, "effect": "steam", "debris": 8, "debris_color": Color(0.72, 0.74, 0.76), "debris_size": 0.6})
	var unit := _mat(Color(0.76, 0.77, 0.78), 0.4, 0.65)
	_add(sb, "Unit", _box(size), unit, Vector3(0, size.y * 0.5, 0))
	_add(sb, "Fan", _cyl(minf(size.x, size.z) * 0.32, 0.1, -1.0, 18), black, Vector3(0, size.y + 0.05, 0))
	for k in int(size.y / 0.45):
		_add(sb, "Louvre", _box(Vector3(size.x * 0.8, 0.07, 0.07)), black, Vector3(0, 0.35 + k * 0.45, size.z * 0.5 + 0.04))


## A satellite dish on a post.
func _dish(node_name: String, at: Vector3, yaw: float, parent: Node) -> void:
	var sb := _tprop(node_name, "dish", at, Vector3(1.8, 2.8, 1.8), 1.3, parent, {"hp": 35.0, "debris": 9, "debris_color": Color(0.85, 0.86, 0.88), "debris_size": 0.45}, yaw)
	var wh := _mat(Color(0.88, 0.89, 0.9), 0.4, 0.5)
	_add(sb, "Base", _box(Vector3(1.4, 0.4, 1.4)), steel, Vector3(0, 0.2, 0))
	_add(sb, "Post", _cyl(0.14, 1.6, -1.0, 8), steel, Vector3(0, 1.2, 0))
	var b := Basis(Vector3.RIGHT, -0.9)
	_add(sb, "Dish", _cyl(1.5, 0.5, 0.25, 20), wh, Vector3(0, 2.1, -0.15), b)
	_add(sb, "Arm", _box(Vector3(0.08, 0.08, 1.4)), steel, Vector3(0, 2.4, -0.6), Basis(Vector3.RIGHT, 0.5))
	_add(sb, "Feed", _box(Vector3(0.25, 0.25, 0.25)), black, Vector3(0, 2.75, -1.1))


## An electrical panel (its front at local -z): sparks and a short EMP
## (scrambled steering) when it breaks.
func _panel(node_name: String, at: Vector3, yaw: float, parent: Node) -> void:
	var sb := _tprop(node_name, "electrical", at, Vector3(1.4, 2.0, 0.9), 1.0, parent, {"hp": 35.0, "effect": "sparks", "debris": 6, "debris_color": Color(0.5, 0.52, 0.55)}, yaw)
	_add(sb, "Box", _box(Vector3(1.4, 2.0, 0.9)), _mat(Color(0.5, 0.55, 0.6), 0.5, 0.6), Vector3(0, 1.0, 0))
	_add(sb, "Bolt", _box(Vector3(0.6, 0.6, 0.04)), _mat(Color(1.0, 0.85, 0.1), 0.5, 0.0, 0.6), Vector3(0, 1.35, -0.47))
	_add(sb, "Lamp", _sphere(0.12, 8), _mat(Color(0.2, 1.0, 0.3), 0.4, 0.0, 2.0), Vector3(0.45, 1.8, -0.47))
	_add(sb, "Conduit", _cyl(0.08, 2.0, -1.0, 6), black, Vector3(-0.55, 2.0, 0.2))


## A crate of office supplies: sometimes ammo or health inside.
func _crate(node_name: String, at: Vector3, yaw: float, parent: Node) -> void:
	_hmats()
	var sb := _tprop(node_name, "crate", at, Vector3(2.2, 1.8, 2.2), 1.3, parent, {"hp": 18.0, "ram_damage": 2.0, "drop": "random", "drop_chance": 0.75, "debris": 8, "debris_color": Color(0.62, 0.48, 0.3), "debris_size": 0.55}, yaw)
	sb.set_meta("surface", "wood")
	_add(sb, "Crate", _box(Vector3(2.2, 1.8, 2.2)), m_wood, Vector3(0, 0.9, 0))
	for s: float in [-1.0, 1.0]:
		_add(sb, "Slat", _box(Vector3(2.24, 0.2, 0.12)), _mat(Color(0.45, 0.32, 0.2), 0.9), Vector3(0, 0.9 + s * 0.55, 1.1))
	_tag(sb, "OFFICE\nSUPPLIES", Vector3(0, 0.9, 1.13), Vector3.BACK, 32, Color(0.15, 0.1, 0.05))


## A construction barricade (a striped board on two A-legs, a lamp):
## rams and shots break it.
func _barricade(node_name: String, at: Vector3, yaw: float, parent: Node, shortcut := "") -> void:
	_hmats()
	var sb := _tprop(node_name, "barricade", at, Vector3(2.6, 1.4, 0.6), 1.3, parent, {"hp": 25.0, "ram_damage": 3.0, "debris": 8, "debris_color": Color(1.0, 0.5, 0.1), "debris_size": 0.5}, yaw)
	sb.set_meta("surface", "wood")
	if shortcut != "":
		sb.set_meta("shortcut", shortcut)
	for x: float in [-1.1, 1.1]:
		for s: float in [-1.0, 1.0]:
			_add(sb, "Leg", _box(Vector3(0.1, 1.3, 0.1)), white, Vector3(x, 0.62, s * 0.18), Basis(Vector3.RIGHT, s * 0.28))
	for k in 5:
		_add(sb, "Stripe", _box(Vector3(0.52, 0.32, 0.08)), m_orange if k % 2 == 0 else white, Vector3(-1.04 + k * 0.52, 1.05, 0))
	_add(sb, "Lamp", _sphere(0.14, 8), amber, Vector3(1.1, 1.35, 0))


## Office furniture: a desk, an office chair (knocked flying), a printer,
## a boardroom table.
func _furniture(node_name: String, kind: String, at: Vector3, yaw: float, parent: Node) -> void:
	_hmats()
	var wood := _mat(Color(0.36, 0.22, 0.14), 0.5)
	match kind:
		"desk":
			var sb := _tprop(node_name, "furniture", at, Vector3(2.8, 1.1, 1.4), 1.3, parent, {"hp": 30.0, "ram_damage": 2.0, "debris": 8, "debris_color": Color(0.36, 0.22, 0.14), "debris_size": 0.5}, yaw)
			_add(sb, "Top", _box(Vector3(2.8, 0.12, 1.4)), wood, Vector3(0, 1.04, 0))
			for x: float in [-1.25, 1.25]:
				_add(sb, "Side", _box(Vector3(0.12, 1.0, 1.3)), wood, Vector3(x, 0.5, 0))
			_add(sb, "Monitor", _box(Vector3(0.9, 0.6, 0.08)), black, Vector3(0.4, 1.45, -0.3))
			_add(sb, "Papers", _box(Vector3(0.5, 0.15, 0.4)), m_paper, Vector3(-0.7, 1.15, 0.1))
		"chair":
			var sb := _tprop(node_name, "furniture", at, Vector3(0.9, 1.4, 0.9), 0.6, parent, {"hp": 1.0, "effect": "fly"}, yaw)
			_add(sb, "Seat", _box(Vector3(0.8, 0.14, 0.8)), black, Vector3(0, 0.65, 0))
			_add(sb, "Back", _box(Vector3(0.8, 0.8, 0.12)), black, Vector3(0, 1.1, 0.36))
			_add(sb, "Stem", _cyl(0.06, 0.5, -1.0, 6), steel, Vector3(0, 0.35, 0))
			_add(sb, "Star", _box(Vector3(0.8, 0.06, 0.08)), steel, Vector3(0, 0.08, 0))
			_add(sb, "Star", _box(Vector3(0.08, 0.06, 0.8)), steel, Vector3(0, 0.08, 0))
		"printer":
			var sb := _tprop(node_name, "furniture", at, Vector3(1.6, 1.2, 1.2), 1.0, parent, {"hp": 30.0, "ram_damage": 2.0, "debris": 10, "debris_color": Color(0.95, 0.94, 0.88), "debris_size": 0.4}, yaw)
			_add(sb, "Body", _box(Vector3(1.6, 1.2, 1.2)), _mat(Color(0.82, 0.82, 0.8), 0.5), Vector3(0, 0.6, 0))
			_add(sb, "Tray", _box(Vector3(1.0, 0.06, 0.6)), m_paper, Vector3(0, 1.0, 0.75))
			_add(sb, "Panel", _box(Vector3(0.4, 0.2, 0.05)), _mat(Color(0.2, 0.6, 1.0), 0.4, 0.0, 1.0), Vector3(0.5, 1.05, -0.6))
		"table":
			var sb := _tprop(node_name, "furniture", at, Vector3(5.0, 1.0, 2.4), 2.4, parent, {"hp": 45.0, "ram_damage": 1.5, "debris": 12, "debris_color": Color(0.36, 0.22, 0.14), "debris_size": 0.6}, yaw)
			_add(sb, "Top", _box(Vector3(5.0, 0.14, 2.4)), wood, Vector3(0, 0.93, 0))
			for x: float in [-2.0, 2.0]:
				_add(sb, "Leg", _box(Vector3(0.3, 0.9, 1.8)), wood, Vector3(x, 0.45, 0))
			for k in 4:
				_add(sb, "Folder", _box(Vector3(0.4, 0.06, 0.3)), m_paper, Vector3(-1.5 + k, 1.02, 0.5))


## A load hanging off a gantry (`top` the beam's height): shot down, it
## falls on whoever's under it (the level's script), then lies there.
func _load(node_name: String, at: Vector3, top: float, parent: Node) -> void:
	_hmats()
	var sb := _tprop(node_name, "load", at, Vector3(3.0, 1.6, 2.0), 1.6, parent, {"hp": 40.0, "effect": "keep", "debris": 8, "debris_color": Color(0.5, 0.25, 0.12), "debris_size": 0.5})
	sb.set_meta("top", top)
	sb.add_to_group("tour_load", true)
	var swing := Node3D.new()
	swing.name = "Swing"
	swing.position = Vector3(0, top - at.y, 0)
	sb.add_child(swing)
	var drop := top - at.y
	_add(swing, "Cable", _box(Vector3(0.06, drop - 1.6, 0.06)), iron, Vector3(0, -(drop - 1.6) * 0.5, 0))
	_add(swing, "Hook", _box(Vector3(0.4, 0.3, 0.2)), m_hazard, Vector3(0, -(drop - 1.6) - 0.1, 0))
	_add(swing, "Girders", _box(Vector3(3.0, 0.5, 0.5)), rust, Vector3(0, -drop + 0.25, -0.6))
	_add(swing, "Girders", _box(Vector3(3.0, 0.5, 0.5)), rust, Vector3(0, -drop + 0.25, 0.6))
	_add(swing, "Girders", _box(Vector3(3.0, 0.5, 0.5)), rust, Vector3(0, -drop + 0.8, 0))
	_add(swing, "Strap", _box(Vector3(0.1, 1.2, 1.9)), m_hazard, Vector3(-1.0, -drop + 0.8, 0))
	_add(swing, "Strap", _box(Vector3(0.1, 1.2, 1.9)), m_hazard, Vector3(1.0, -drop + 0.8, 0))


## A steel gantry (two legs and a beam) with two loads hanging off it.
func _gantry(node_name: String, a: Vector3, b: Vector3, top: float, loads: Array, parent: Node) -> void:
	for p: Vector3 in [a, b]:
		_solid_cyl(node_name + "Leg", 0.35, top - p.y, p + Vector3.UP * (top - p.y) * 0.5, m_hazard, parent)
	var mid := (a + b) * 0.5
	var l := Vector2(b.x - a.x, b.z - a.z).length()
	var bs := Basis.looking_at(Vector3(b.x - a.x, 0, b.z - a.z).normalized(), Vector3.UP)
	_own(_mi(node_name + "Beam", _box(Vector3(0.7, 0.7, l + 0.8)), m_hazard, Transform3D(bs, Vector3(mid.x, top + 0.35, mid.z))), parent)
	var i := 0
	for p: Vector3 in loads:
		i += 1
		_load("%sLoad%d" % [node_name, i], p, top, parent)


## A wooden plank bridge section (a breakable): `top` the middle of its
## deck, `along` its run (x or z), tilted by `tilt` (rise per metre).
func _plank(node_name: String, top: Vector3, along_x: bool, length: float, width: float, tilt: float, set_name: String, parent: Node) -> void:
	_hmats()
	var b := Basis(Vector3.UP, 0.0 if along_x else -PI * 0.5) * Basis(Vector3.BACK, atan(tilt))
	var sb := StaticBody3D.new()
	sb.name = node_name
	sb.set_script(load("res://scripts/battle/tour/tour_prop.gd"))
	sb.set("kind", "bridge")
	sb.set("hp", 40.0)
	sb.set("radius", length * 0.5)
	sb.set("debris", 10)
	sb.set("debris_color", Color(0.62, 0.46, 0.3))
	sb.set("debris_size", 0.7)
	sb.set_meta("surface", "wood")
	sb.set_meta("bridge", set_name)
	sb.transform = Transform3D(b, top - b.y * 0.4)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(length, 0.4, width)
	cs.shape = bx
	cs.position.y = 0.2
	sb.add_child(cs)
	# Its low curbs (solid), the planks across, the beams under, rope rails.
	for s: float in [-1.0, 1.0]:
		var cc := CollisionShape3D.new()
		var cb := BoxShape3D.new()
		cb.size = Vector3(length, 0.35, 0.2)
		cc.shape = cb
		cc.position = Vector3(0, 0.55, s * (width * 0.5 - 0.1))
		sb.add_child(cc)
		sb.add_child(_mi("Curb", _box(Vector3(length, 0.35, 0.2)), m_wood, Transform3D(Basis.IDENTITY, cc.position)))
		sb.add_child(_mi("Beam", _box(Vector3(length, 0.5, 0.4)), steel, Transform3D(Basis.IDENTITY, Vector3(0, -0.25, s * (width * 0.5 - 0.6)))))
		for x: float in [-length * 0.5 + 0.2, length * 0.5 - 0.2]:
			sb.add_child(_mi("RopePost", _box(Vector3(0.12, 1.2, 0.12)), m_wood, Transform3D(Basis.IDENTITY, Vector3(x, 1.0, s * (width * 0.5 - 0.1)))))
		sb.add_child(_mi("Rope", _box(Vector3(length, 0.05, 0.05)), _mat(Color(0.75, 0.68, 0.5), 0.9), Transform3D(Basis.IDENTITY, Vector3(0, 1.5, s * (width * 0.5 - 0.1)))))
	var n := int(length / 0.55)
	for k in n:
		sb.add_child(_mi("Plank", _box(Vector3(0.48, 0.1, width - 0.4)), m_wood, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.03, 0.03)), Vector3(-length * 0.5 + 0.28 + k * length / n, 0.42, 0))))
	sb.add_to_group("tour_bridge", true)
	_own(sb, parent)


## A lift (scripts/mover.gd): a platform from y0 up to y1 and back, over
## `r`. Returns the platform. Rails on the given sides ("w", "e", "s", "n").
func _lift(nm: String, r: Rect2, y0: float, y1: float, parent: Node, rails: Array) -> AnimatableBody3D:
	_hmats()
	var mv := Node3D.new()
	mv.name = nm
	mv.set_script(load("res://scripts/mover.gd"))
	var c := Vector3(r.get_center().x, y0, r.get_center().y)
	mv.set("from", c)
	mv.set("to", Vector3(c.x, y1, c.z))
	mv.set("speed", 1.8)
	mv.set("pause", 3.0)
	mv.set("radius", -20.0)
	mv.set_meta("lift_name", nm)
	mv.add_to_group("tour_lift", true)
	var body := AnimatableBody3D.new()
	body.name = "Platform"
	body.position = c
	body.sync_to_physics = true
	body.set_meta("surface", "metal")
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(r.size.x - 0.2, 0.4, r.size.y - 0.2)
	cs.shape = bx
	cs.position.y = -0.2
	body.add_child(cs)
	body.add_child(_mi("Deck", _box(Vector3(r.size.x - 0.2, 0.4, r.size.y - 0.2)), m_grate, Transform3D(Basis.IDENTITY, Vector3(0, -0.2, 0))))
	var hx := r.size.x * 0.5 - 0.1
	var hz := r.size.y * 0.5 - 0.1
	for s: float in [-1.0, 1.0]:
		body.add_child(_mi("Edge", _box(Vector3(r.size.x - 0.2, 0.03, 0.3)), m_hazard, Transform3D(Basis.IDENTITY, Vector3(0, 0.015, s * (hz - 0.15)))))
		body.add_child(_mi("Edge", _box(Vector3(0.3, 0.03, r.size.y - 0.2)), m_hazard, Transform3D(Basis.IDENTITY, Vector3(s * (hx - 0.15), 0.015, 0))))
	for side: String in rails:
		match side:
			"w":
				_low_rail(body, Vector3(-hx, 0, -hz), Vector3(-hx, 0, hz))
			"e":
				_low_rail(body, Vector3(hx, 0, -hz), Vector3(hx, 0, hz))
			"s":
				_low_rail(body, Vector3(-hx, 0, hz), Vector3(hx, 0, hz))
			"n":
				_low_rail(body, Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz))
	mv.add_child(body)
	_own(mv, parent)
	# The cage: four corner posts up past the top.
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_solid_cyl(nm + "Post", 0.18, y1 - y0 + 2.6, Vector3(c.x + sx * (r.size.x * 0.5 + 0.2), (y0 + y1 + 2.6) * 0.5, c.z + sz * (r.size.y * 0.5 + 0.2)), m_hazard, parent)
	_own(_mi(nm + "Head", _box(Vector3(r.size.x + 0.8, 0.5, 0.5)), m_hazard, Transform3D(Basis.IDENTITY, Vector3(c.x, y1 + 2.6, c.z - r.size.y * 0.5 - 0.2))), parent)
	_own(_mi(nm + "Head", _box(Vector3(r.size.x + 0.8, 0.5, 0.5)), m_hazard, Transform3D(Basis.IDENTITY, Vector3(c.x, y1 + 2.6, c.z + r.size.y * 0.5 + 0.2))), parent)
	return body


## A lift's support (break it and the lift stops, down at the bottom).
func _lift_support(node_name: String, at: Vector3, lift: String, parent: Node) -> void:
	var sb := _tprop(node_name, "lift_support", at, Vector3(1.2, 3.0, 1.2), 1.0, parent, {"hp": 55.0, "debris": 8, "debris_color": Color(0.95, 0.75, 0.1)})
	sb.set_meta("lift_name", lift)
	_add(sb, "Post", _box(Vector3(1.0, 3.0, 1.0)), steel, Vector3(0, 1.5, 0))
	_add(sb, "Motor", _box(Vector3(1.2, 1.0, 1.2)), m_hazard, Vector3(0, 2.4, 0))
	_add(sb, "Gear", _cyl(0.5, 0.2, -1.0, 12), black, Vector3(0, 2.4, 0.65), Basis(Vector3.RIGHT, PI * 0.5))
	_tag(sb, "LIFT\nDRIVE", Vector3(0, 1.4, 0.52), Vector3.BACK, 26)


# ================================================================ Tinker's Tower
func _downtown(g0: Node) -> void:
	super._downtown(g0)
	_hmats()
	var g := g0.get_node("Downtown")
	_drop(terrain, "Tower")
	_drop(g, "TowerBase")
	_drop(g, "Shop", func(n: Node) -> bool: return absf((n as Node3D).position.x + 91.65) < 0.2 and (n as Node3D).position.z > -78.5 and (n as Node3D).position.z < -57.5)
	_drop(g, "Awning", func(n: Node) -> bool: return absf((n as Node3D).position.x + 90.65) < 0.3 and (n as Node3D).position.z > -78.5 and (n as Node3D).position.z < -57.5)
	_tinker(g0)


## The block rebuilt round a clock room at the first floor, a niche behind
## the clock face; the ramp up its east face to a landing.
func _tinker(g0: Node) -> void:
	var g := _group("TinkersTower", g0)
	var t := TK
	var rx0 := TK_ROOM.position.x
	var rz0 := TK_ROOM.position.y
	var rz1 := TK_ROOM.end.y
	var nx0 := TK_NICHE.position.x
	var nz0 := TK_NICHE.position.y
	var nz1 := TK_NICHE.end.y
	var fy := TK_FLOOR
	var ty := TK_TOP
	_blk("Tower", t.position.x, nx0, 0.0, 64.0, t.position.y, t.end.y, lime, terrain)
	_blk("TowerLow", nx0, t.end.x, 0.0, fy, t.position.y, t.end.y, lime, terrain)
	_blk("TowerHigh", nx0, t.end.x, ty, 64.0, t.position.y, t.end.y, lime, terrain)
	_blk("TowerN", nx0, t.end.x, fy, ty, t.position.y, rz0, lime, terrain)
	_blk("TowerS", nx0, t.end.x, fy, ty, rz1, t.end.y, lime, terrain)
	_blk("NicheN", nx0, rx0, fy, ty, rz0, nz0, lime, terrain)
	_blk("NicheS", nx0, rx0, fy, ty, nz1, rz1, lime, terrain)
	_blk("NicheTop", nx0, rx0, fy + 3.0, ty, nz0, nz1, lime, terrain)
	_vis("TowerBase", t.position.x - 0.3, t.end.x + 0.3, 0.0, fy, t.position.y - 0.3, t.end.y + 0.3, _mat(Color(0.3, 0.26, 0.24), 0.6), g)
	# The room: dark panelling, a brass-trimmed floor, a lamp.
	_vis("RoomFloor", rx0, t.end.x, fy, fy + 0.02, rz0, rz1, _mat(Color(0.3, 0.22, 0.16), 0.6), g)
	_vis("RoomBack", rx0 - 0.02, rx0, fy, ty, rz0, nz0, _mat(Color(0.22, 0.16, 0.12), 0.7), g)
	_vis("RoomBack", rx0 - 0.02, rx0, fy, ty, nz1, rz1, _mat(Color(0.22, 0.16, 0.12), 0.7), g)
	_vis("NicheBack", nx0, nx0 + 0.05, fy, fy + 3.0, nz0, nz1, _mat(Color(0.1, 0.12, 0.2), 0.6, 0.0, 0.4), g)
	_light("ClockRoomLight", Vector3(-96.5, ty - 0.8, (rz0 + rz1) * 0.5), Color(1.0, 0.85, 0.6), 1.8, 11.0, g)
	_light("NicheLight", Vector3(-102.5, fy + 2.4, (nz0 + nz1) * 0.5), Color(0.6, 0.75, 1.0), 1.2, 5.0, g)
	_vis("Lintel", t.end.x, t.end.x + 0.15, ty - 0.4, ty + 0.4, rz0 - 0.3, rz1 + 0.3, m_brass, g)
	_label("CLOCK MAINTENANCE", Vector3(t.end.x + 0.2, ty + 1.0, (rz0 + rz1) * 0.5), Vector3.RIGHT, 50, Color(1.0, 0.85, 0.45), g)
	# The three gears on the floor (the level's script winds them).
	var names := {3: "III", 6: "VI", 9: "IX"}
	for gr: Array in GEARS:
		var num: int = gr[0]
		var p: Vector2 = gr[1]
		var gear := Node3D.new()
		gear.name = "Gear%d" % num
		gear.position = Vector3(p.x, fy, p.y)
		gear.set_meta("number", num)
		gear.add_to_group("tour_gear", true)
		var wheel := Node3D.new()
		wheel.name = "Wheel"
		gear.add_child(wheel)
		_add(wheel, "Disc", _cyl(1.25, 0.14, -1.0, 24), m_brass, Vector3(0, 0.07, 0))
		_add(wheel, "Hub", _cyl(0.35, 0.22, -1.0, 12), steel, Vector3(0, 0.11, 0))
		for k in 10:
			var a := TAU * k / 10.0
			_add(wheel, "Tooth", _box(Vector3(0.36, 0.14, 0.3)), m_brass, Vector3(cos(a) * 1.38, 0.07, sin(a) * 1.38), Basis(Vector3.UP, -a))
		var lamp := _mi("Lamp", _cyl(0.5, 0.05, -1.0, 16), _mat(Color(0.3, 0.3, 0.32), 0.5), Transform3D(Basis.IDENTITY, Vector3(0, 0.2, 0)))
		gear.add_child(lamp)
		var l := Label3D.new()
		l.name = "Numeral"
		l.text = str(names[num])
		l.font_size = 120
		l.pixel_size = 0.008
		l.outline_size = 12
		l.modulate = Color(0.12, 0.08, 0.04)
		l.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.25, 0))
		gear.add_child(l)
		_own(gear, g)
	# The order, on the wall.
	_vis("OrderBoard", -99.0, -94.0, fy + 1.6, fy + 3.4, rz0, rz0 + 0.06, _mat(Color(0.12, 0.2, 0.15), 0.8), g)
	_label("WIND THE CLOCK\nIII  ·  IX  ·  VI\n30 SECONDS", Vector3(-96.5, fy + 2.5, rz0 + 0.1), Vector3.BACK, 34, Color(0.95, 0.92, 0.8), g)
	# The clock face over the niche: swings open on its hinge (south edge).
	var door := StaticBody3D.new()
	door.name = "ClockDoor"
	door.position = Vector3(rx0, fy, nz1)
	door.set_meta("surface", "metal")
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.3, 3.0, nz1 - nz0)
	cs.shape = bx
	cs.position = Vector3(-0.15, 1.5, -(nz1 - nz0) * 0.5)
	door.add_child(cs)
	door.add_child(_mi("Panel", _box(Vector3(0.25, 3.0, nz1 - nz0)), _mat(Color(0.22, 0.16, 0.12), 0.7), Transform3D(Basis.IDENTITY, cs.position)))
	var face_c := Vector3(0.06, 1.5, -(nz1 - nz0) * 0.5)
	door.add_child(_mi("Face", _cyl(1.35, 0.06, -1.0, 32), _mat(Color(0.95, 0.92, 0.8), 0.5, 0.0, 0.5), Transform3D(Basis(Vector3.BACK, PI * 0.5), face_c)))
	door.add_child(_mi("Rim", _cyl(1.45, 0.04, -1.0, 32), m_brass, Transform3D(Basis(Vector3.BACK, PI * 0.5), face_c - Vector3(0.02, 0, 0))))
	for k in 12:
		var a := TAU * k / 12.0
		door.add_child(_mi("Tick", _box(Vector3(0.04, 0.22, 0.06)), black, Transform3D(Basis(Vector3.RIGHT, a), face_c + Vector3(0.05, cos(a) * 1.15, sin(a) * 1.15))))
	door.add_child(_mi("HandH", _box(Vector3(0.04, 0.7, 0.08)), black, Transform3D(Basis(Vector3.RIGHT, 0.3), face_c + Vector3(0.07, 0.33, 0.1))))
	door.add_child(_mi("HandM", _box(Vector3(0.04, 1.05, 0.06)), black, Transform3D(Basis(Vector3.RIGHT, -0.15), face_c + Vector3(0.08, 0.5, -0.08))))
	door.add_to_group("tour_clock_door", true)
	_own(door, g)
	# The landing outside and the maintenance ramp up to it (steel grating
	# on scaffolding), railed; barricades across its foot.
	var land := TK_LAND
	_blk("ClockLanding", land.position.x, land.end.x, 0.0, fy, land.position.y, land.end.y, m_grate, g, "metal")
	_slope_z("ClockRamp", land.position.x, land.end.x, TK_RAMP_Z.x, TK_RAMP_Z.y, 0.0, fy, -0.3, m_grate, g, "metal")
	_rail(Vector3(land.end.x - 0.1, 0.0, TK_RAMP_Z.x), Vector3(land.end.x - 0.1, fy, TK_RAMP_Z.y))
	_rail(Vector3(land.end.x - 0.1, fy, land.position.y), Vector3(land.end.x - 0.1, fy, land.end.y - 0.1))
	_rail(Vector3(land.position.x, fy, land.end.y - 0.1), Vector3(land.end.x - 0.1, fy, land.end.y - 0.1))
	_rail(Vector3(land.position.x + 0.1, 0.0, TK_RAMP_Z.x), Vector3(land.position.x + 0.1, fy * (t.position.y - TK_RAMP_Z.x) / (TK_RAMP_Z.y - TK_RAMP_Z.x), t.position.y))
	var posts: Array = []
	for z in range(int(TK_RAMP_Z.x) + 3, int(land.end.y), 4):
		var hh := clampf(fy * (float(z) - TK_RAMP_Z.x) / (TK_RAMP_Z.y - TK_RAMP_Z.x), 0.4, fy)
		posts.append(Transform3D(Basis.from_scale(Vector3(0.2, hh, 0.2)), Vector3(land.end.x + 0.25, hh * 0.5, float(z))))
	_scatter("ScaffoldPosts", _cyl(1.0, 1.0, -1.0, 6), m_hazard, posts, [], g)
	_barricade("TinkerBarricade1", Vector3(-90.75, 0, TK_RAMP_Z.x - 1.4), 0.0, g)
	_barricade("TinkerBarricade2", Vector3(-88.25, 0, TK_RAMP_Z.x - 1.4), 0.0, g)
	_panel("TinkerPanel1", Vector3(-87.8, fy, -61.6), PI * 0.5, g)
	_panel("TinkerPanel2", Vector3(-87.8, fy, -68.6), PI * 0.5, g)
	_sign("ClockSign", Vector3(-86.2, 0, TK_RAMP_Z.x - 3.0), Vector3(1, 0, -0.3), g)
	# The big clock high on the east face, and the tower's name.
	var cc := Vector3(t.end.x + 0.12, 40.0, -68.0)
	_own(_mi("BigClock", _cyl(6.0, 0.2, -1.0, 40), _mat(Color(0.96, 0.93, 0.82), 0.5, 0.0, 0.9), Transform3D(Basis(Vector3.BACK, PI * 0.5), cc)), g)
	_own(_mi("BigClockRim", _cyl(6.5, 0.15, -1.0, 40), m_brass, Transform3D(Basis(Vector3.BACK, PI * 0.5), cc - Vector3(0.05, 0, 0))), g)
	for k in 12:
		var a := TAU * k / 12.0
		_own(_mi("BigTick", _box(Vector3(0.1, 1.0 if k % 3 == 0 else 0.6, 0.3)), black, Transform3D(Basis(Vector3.RIGHT, a), cc + Vector3(0.15, cos(a) * 5.0, sin(a) * 5.0))), g)
	_own(_mi("BigHandH", _box(Vector3(0.12, 3.2, 0.45)), black, Transform3D(Basis(Vector3.RIGHT, 0.35), cc + Vector3(0.2, 1.5, 0.55))), g)
	_own(_mi("BigHandM", _box(Vector3(0.12, 4.6, 0.3)), black, Transform3D(Basis(Vector3.RIGHT, -0.08), cc + Vector3(0.22, 2.3, -0.18))), g)
	_label("TINKER'S TOWER", Vector3(t.end.x + 0.3, 52.0, (t.position.y + t.end.y) * 0.5), Vector3.RIGHT, 260, Color(1.0, 0.86, 0.5), g)


# ================================================================ the garage roof
func _garage(g0: Node) -> void:
	super._garage(g0)
	_hmats()
	var g := g0.get_node("Garage")
	# The roof slab with holes for the skylights.
	_drop(g, "RoofSlab")   # (the first of the three: x 22..84)
	var holes: Array = []
	for s: Vector2 in SKY_GARAGE:
		holes.append(_sky_rect(s))
	_holes_floor("RoofSlab", Rect2(GAR.position.x, GAR.position.y, SLOT.position.x - GAR.position.x, GAR.size.y), holes, ROOF, gdeck, g, "asphalt", 0.8)
	# The east wall: up to the roof, a parapet only beside the ramp slot
	# (Prime Financial's roof joins on beyond it).
	_drop(terrain, "EastWall")
	_blk("EastWall", GAR.end.x - 0.6, GAR.end.x, 0.0, ROOF, GAR.position.y, GAR.end.y, gconc, terrain)
	_blk("EastParapet", GAR.end.x - 0.6, GAR.end.x, ROOF, ROOF + 1.2, PRIME.position.y, SLOT.end.y, gconc, terrain)


func _garage_roof(g0: Node) -> void:
	super._garage_roof(g0)
	_hmats()
	var g := g0.get_node("GarageRoof")
	for nm: String in ["StairHouse", "StairRoof", "StairDoor", "RoofCar"]:
		_drop(g, nm)
	# (bridge B leaves from the south parapet's east end)
	_drop(terrain, "ParapetS2")
	_blk("ParapetS2", SKYB.end.x, BR_B.x, ROOF, ROOF + 1.2, GAR.end.y - 0.6, GAR.end.y, gconc, terrain)
	var k := 0
	for s: Vector2 in SKY_GARAGE:
		k += 1
		_skylight("GarageSkylight%d" % k, s, ROOF, g)
	_annex(g0)
	_garage_props(g0)
	_heli_ramp(g0)


## The records annex: the deck (two halves that fall), its ramp, Lift B,
## the four brackets, the cabinets, the furniture, the compartment; what
## it leaves when it comes down; bridge A on to the helipad.
func _annex(g0: Node) -> void:
	var g := _group("FilingDepartment", g0)
	var a := ANNEX
	var y := ANNEX_Y
	var deck := _tex_mat(Color(0.5, 0.48, 0.45), "asphalt", 0.12, 0.6, 0.3)
	var hw := a.size.x * 0.5
	for i in 2:
		var x0 := a.position.x + hw * i
		var body := AnimatableBody3D.new()
		body.name = "AnnexDeck%d" % (i + 1)
		body.sync_to_physics = true
		body.position = Vector3(x0 + hw * 0.5, y - DECK_T * 0.5, a.get_center().y)
		body.set_meta("surface", "metal")
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(hw, DECK_T, a.size.y)
		cs.shape = bx
		body.add_child(cs)
		body.add_child(_mi("Deck", _box(Vector3(hw, DECK_T, a.size.y)), deck))
		for s: float in [-1.0, 1.0]:
			body.add_child(_mi("Beam", _box(Vector3(hw, 0.7, 0.5)), steel, Transform3D(Basis.IDENTITY, Vector3(0, -0.6, s * (a.size.y * 0.5 - 1.2)))))
		body.add_child(_mi("Beam", _box(Vector3(0.5, 0.7, a.size.y)), steel, Transform3D(Basis.IDENTITY, Vector3((1.0 if i == 0 else -1.0) * (hw * 0.5 - 0.3), -0.6, 0))))
		# Its rails (local: the deck's top is at DECK_T / 2), the doorways
		# left open: the ramp (west), Lift B (south), bridge A (east).
		var top := DECK_T * 0.5
		var lx0 := -hw * 0.5
		var lx1 := hw * 0.5
		var z0 := -a.size.y * 0.5
		var z1 := a.size.y * 0.5
		var cz := a.get_center().y
		_low_rail(body, Vector3(lx0, top, z0 + 0.1), Vector3(lx1, top, z0 + 0.1))
		if i == 0:
			_low_rail(body, Vector3(lx0 + 0.1, top, z0), Vector3(lx0 + 0.1, top, AN_RAMP.position.y - cz))
			_low_rail(body, Vector3(lx0 + 0.1, top, AN_RAMP.end.y - cz), Vector3(lx0 + 0.1, top, z1))
			_low_rail(body, Vector3(lx0, top, z1 - 0.1), Vector3(LIFT_B.position.x - x0 - hw * 0.5, top, z1 - 0.1))
		else:
			_low_rail(body, Vector3(lx1 - 0.1, top, z0), Vector3(lx1 - 0.1, top, BR_A.x - cz))
			_low_rail(body, Vector3(lx1 - 0.1, top, BR_A.y - cz), Vector3(lx1 - 0.1, top, z1))
			_low_rail(body, Vector3(LIFT_B.end.x - x0 - hw * 0.5, top, z1 - 0.1), Vector3(lx1, top, z1 - 0.1))
		# The sign over the west doorway, the lights.
		if i == 0:
			for zz: float in [AN_RAMP.position.y - 0.4, AN_RAMP.end.y + 0.4]:
				body.add_child(_mi("SignPost", _box(Vector3(0.3, 4.6, 0.3)), steel, Transform3D(Basis.IDENTITY, Vector3(lx0 + 0.2, top + 2.3, zz - cz))))
			body.add_child(_mi("SignBoard", _box(Vector3(0.2, 1.3, AN_RAMP.size.y + 1.4)), _mat(Color(0.12, 0.2, 0.35), 0.6), Transform3D(Basis.IDENTITY, Vector3(lx0 + 0.2, top + 4.2, AN_RAMP.get_center().y - cz))))
			_tag(body, "THE FILING DEPARTMENT", Vector3(lx0 + 0.05, top + 4.2, AN_RAMP.get_center().y - cz), Vector3.LEFT, 90, Color(1.0, 0.92, 0.7))
		var lt := OmniLight3D.new()
		lt.light_color = Color(1.0, 0.9, 0.75)
		lt.light_energy = 1.6
		lt.omni_range = 16.0
		lt.position = Vector3(0, 5.0, 0)
		body.add_child(lt)
		# Where it ends up: leaning on the pile of cabinets in the middle,
		# its outer edge on the garage roof (the way across: wedges swapped
		# in once it's down).
		var s := 1.0 if i == 0 else -1.0
		var low_x := a.position.x if i == 0 else a.end.x
		var edge_x := a.get_center().x - s * PILE_HW
		var ang := atan2(PILE_Y - ROOF, absf(edge_x - low_x))
		var b := Basis(Vector3.BACK, s * ang)
		var top_c := Vector3((low_x + edge_x) * 0.5, (ROOF + PILE_Y) * 0.5, a.get_center().y)
		body.set_meta("after_xf", Transform3D(b, top_c - b.y * DECK_T * 0.5))
		body.add_to_group("tour_annex_half", true)
		_own(body, g)
		var z0w := a.position.y + 1.0
		var z1w := a.end.y - 1.0
		var pts := PackedVector3Array([
			Vector3(low_x, ROOF - 0.1, z0w), Vector3(edge_x, ROOF - 0.1, z0w), Vector3(low_x, ROOF - 0.1, z1w), Vector3(edge_x, ROOF - 0.1, z1w),
			Vector3(low_x, ROOF, z0w), Vector3(low_x, ROOF, z1w), Vector3(edge_x, PILE_Y, z0w), Vector3(edge_x, PILE_Y, z1w)])
		var rb := _hull_body("AnnexFallen%d" % (i + 1), pts, Transform3D.IDENTITY, deck, g, "metal")
		rb.add_child(_mi("Crack", _box(Vector3(hw * 0.6, 0.03, 0.15)), black, Transform3D(Basis(Vector3.BACK, s * ang) * Basis(Vector3.UP, 0.2 * s), Vector3((low_x + edge_x) * 0.5, (ROOF + PILE_Y) * 0.5 + 0.03, a.get_center().y + 2.0))))
		rb.collision_layer = 0
		rb.visible = false
		rb.add_to_group("tour_collapse_after", true)
	# The pile of fallen cabinets in the middle (the way across), papers.
	var pile := StaticBody3D.new()
	pile.name = "CabinetPile"
	pile.position = Vector3(a.get_center().x, ROOF, a.get_center().y)
	pile.set_meta("surface", "metal")
	var pcs := CollisionShape3D.new()
	var pbx := BoxShape3D.new()
	pbx.size = Vector3(PILE_HW * 2.0, PILE_Y - ROOF, a.size.y - 2.0)
	pcs.shape = pbx
	pcs.position.y = (PILE_Y - ROOF) * 0.5
	pile.add_child(pcs)
	pile.add_child(_mi("Core", _box(pbx.size), m_cab, Transform3D(Basis.IDENTITY, pcs.position)))
	for k in 9:
		var p := Vector3(rng.randf_range(-1.6, 1.6), rng.randf_range(0.8, 2.2), rng.randf_range(-8.0, 8.0))
		pile.add_child(_mi("Cabinet", _box(Vector3(2.0, 1.4, 3.4)), m_cab2 if k % 2 == 0 else m_cab, Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))), p)))
	for k in 20:
		pile.add_child(_mi("Paper", _box(Vector3(0.6, 0.02, 0.45)), m_paper, Transform3D(Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)), Vector3(rng.randf_range(-1.8, 1.8), PILE_Y - ROOF + 0.02, rng.randf_range(-8, 8)))))
	pile.collision_layer = 0
	pile.visible = false
	pile.add_to_group("tour_collapse_after", true)
	_own(pile, g)
	# The ramp up from the garage roof (west), railed.
	_slope_x("AnnexRamp", AN_RAMP.position.x, AN_RAMP.end.x, AN_RAMP.position.y, AN_RAMP.end.y, ROOF, y, ROOF - 0.1, m_grate, g, "metal")
	for zz: float in [AN_RAMP.position.y + 0.1, AN_RAMP.end.y - 0.1]:
		_rail(Vector3(AN_RAMP.position.x + 1.0, ROOF + 0.2, zz), Vector3(AN_RAMP.end.x, y, zz))
	# The four support brackets (corners, under the deck).
	var k := 0
	for p: Vector2 in [Vector2(a.position.x + 1.2, a.position.y + 1.2), Vector2(a.end.x - 1.2, a.position.y + 1.2), Vector2(a.position.x + 1.2, a.end.y - 1.2), Vector2(a.end.x - 1.2, a.end.y - 1.2)]:
		k += 1
		_bracket("SupportBracket%d" % k, Vector3(p.x, ROOF, p.y), g)
	# The cabinets: the lettered row (A to F, west to east, along the north
	# rail), the maze.
	var letters := ["A", "B", "C", "D", "E", "F"]
	for i in 6:
		_cabinet("Cabinet%s" % letters[i], Vector3(56.0 + i * 3.0, y, -80.5), 0.0, g, letters[i])
	var maze := [[Vector3(55, y, -66.5), 0.0], [Vector3(58, y, -66.5), 0.0], [Vector3(70.5, y, -66.5), PI], [Vector3(73.5, y, -66.5), PI],
		[Vector3(57, y, -70.5), PI * 0.5], [Vector3(71, y, -70.5), -PI * 0.5]]
	k = 0
	for m: Array in maze:
		k += 1
		_cabinet("FilingCabinet%d" % k, m[0], m[1], g)
	# The concealed floor compartment in front of the row (Red Tape).
	var lid := _mi("CompartmentLid", _box(Vector3(3.0, 0.06, 2.0)), _mat(Color(0.3, 0.32, 0.34), 0.5, 0.6), Transform3D(Basis.IDENTITY, Vector3(63.5, y + 0.03, -77.6)))
	lid.add_to_group("tour_compartment", true)
	var stamp := Label3D.new()
	stamp.text = "CLASSIFIED"
	stamp.font_size = 60
	stamp.pixel_size = 0.012
	stamp.outline_size = 0
	stamp.modulate = Color(0.75, 0.08, 0.06)
	stamp.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.04, 0))
	lid.add_child(stamp)
	_own(lid, g)
	_vis("CompartmentPit", 62.1, 64.9, y - 0.02, y + 0.01, -78.4, -76.8, m_dark, g)
	# Office furniture and a crate.
	_furniture("AnnexChair1", "chair", Vector3(60.5, y, -73.5), 0.4, g)
	_furniture("AnnexChair2", "chair", Vector3(69, y, -77), 2.2, g)
	_furniture("AnnexPrinter", "printer", Vector3(60, y, -63.6), 0.0, g)
	_furniture("AnnexDesk", "desk", Vector3(73.5, y, -63.8), PI, g)
	_crate("AnnexCrate", Vector3(74.5, y, -80.5), 0.2, g)
	# (all of those go down with the deck)
	for n in g.get_children():
		if n.get_script() == load("res://scripts/battle/tour/tour_prop.gd") and str(n.get("kind")) in ["cabinet", "furniture", "crate"]:
			n.add_to_group("tour_annex_prop", true)
	# Lift B: from the garage roof up to the deck (its south doorway).
	_lift("LiftB", LIFT_B, ROOF, y, g, ["w", "e"])
	_lift_support("LiftBSupport", Vector3(LIFT_B.end.x + 1.6, ROOF, LIFT_B.get_center().y + 0.5), "LiftB", g)
	var top_rail := StaticBody3D.new()
	top_rail.name = "LiftBTopRail"
	_low_rail(top_rail, Vector3(LIFT_B.position.x, y, LIFT_B.end.y + 0.25), Vector3(LIFT_B.end.x, y, LIFT_B.end.y + 0.25), 1.0)
	_own(top_rail, g)
	# Bridge A: wooden planks from the annex down to the helipad.
	var n_sec := 5
	var run := HELI.position.x - a.end.x
	var drop := y - HELI_Y
	for i in n_sec:
		var xc := a.end.x + run * (i + 0.5) / n_sec
		var yc := y - drop * (i + 0.5) / n_sec
		_plank("BridgeA%d" % (i + 1), Vector3(xc, yc, (BR_A.x + BR_A.y) * 0.5), true, run / n_sec, BR_A.y - BR_A.x, -drop / run, "a", g)


## The garage roof's breakables: vents, electrical panels, crates, the
## gantry with two loads over the run to the skybridge.
func _garage_props(g0: Node) -> void:
	var g := _group("GarageRoofProps", g0)
	var r := ROOF
	_vent("GarageVent1", Vector3(25.5, r, -38), Vector3(2.4, 2.0, 3.0), g)
	_vent("GarageVent2", Vector3(60, r, -12.2), Vector3(3.0, 1.8, 2.0), g)
	_vent("GarageVent3", Vector3(38, r, -45), Vector3(2.6, 2.2, 2.6), g)
	_panel("GaragePanel1", Vector3(23.8, r, -70), -PI * 0.5, g)
	_panel("GaragePanel2", Vector3(82.5, r, -46), PI * 0.5, g)
	_crate("GarageCrate1", Vector3(26.5, r, -85), 0.3, g)
	_crate("GarageCrate2", Vector3(82.4, r, -58), -0.2, g)
	_gantry("GarageGantry", Vector3(66, r, -36), Vector3(82, r, -36), r + 11.5, [Vector3(71, r + 6.0, -36), Vector3(77, r + 6.0, -36)], g)


## The ramp up from the garage roof's north-east corner to the helipad.
func _heli_ramp(g0: Node) -> void:
	var g := _group("HelipadRamp", g0)
	_slope_x("HeliRamp", HRAMP.position.x, HRAMP.end.x, HRAMP.position.y, HRAMP.end.y, ROOF, HELI_Y, ROOF - 0.1, m_grate, g, "metal")
	_rail(Vector3(HRAMP.position.x + 0.6, ROOF + 0.15, HRAMP.end.y - 0.1), Vector3(HRAMP.end.x, HELI_Y, HRAMP.end.y - 0.1))
	_rail(Vector3(HRAMP.position.x + 0.6, ROOF + 0.15, HRAMP.position.y + 0.1), Vector3(HRAMP.end.x, HELI_Y, HRAMP.position.y + 0.1))
	_label("EXECUTIVE HELIPAD", Vector3(HRAMP.position.x - 0.3, ROOF + 2.6, HRAMP.get_center().y), Vector3.LEFT, 70, Color(1.0, 0.85, 0.4), g)


# ================================================================ TownPlace
func _convention(g0: Node) -> void:
	super._convention(g0)
	_hmats()
	var g := g0.get_node("Convention")
	_drop(g, "LobbyRoof")
	_drop(g, "LobbyCeil")
	var holes: Array = []
	for s: Vector2 in SKY_LOBBY:
		holes.append(_sky_rect(s))
	_holes_floor("LobbyRoof", LOBBY, holes, ROOF, lime, g, "concrete", 0.8)
	_holes_floor("LobbyCeil", LOBBY, holes, ROOF - 0.8, _mat(Color(0.95, 0.93, 0.88), 0.6, 0.0, 0.25), g, "concrete", 0.05, false)
	var par := _mat(Color(0.82, 0.78, 0.7), 0.8)
	_drop(terrain, "ParN2")
	_blk("ParN2", SKYB.end.x, BR_B.x, ROOF, ROOF + 1.2, CONV.position.y, CONV.position.y + 0.6, par, terrain)
	_blk("ParN3", BR_B.y, COURT.position.x, ROOF, ROOF + 1.2, CONV.position.y, CONV.position.y + 0.6, par, terrain)
	_townplace(g0)


func _townplace(g0: Node) -> void:
	var g := _group("TownPlace", g0)
	var r := ROOF
	_label("TOWNPLACE", Vector3(86, 9.4, CONV.position.y - 0.3), Vector3(0, 0, -1), 110, Color(1, 1, 1), g)
	var k := 0
	for s: Vector2 in SKY_LOBBY:
		k += 1
		_skylight("LobbySkylight%d" % k, s, r, g)
	k = 0
	for d: Array in [[Vector3(122, r, 52), -PI * 0.5], [Vector3(122, r, 68), -PI * 0.6], [Vector3(74.5, r, 45), PI * 0.5], [Vector3(74.5, r, 58), PI * 0.4], [Vector3(98.5, r, 78), PI]]:
		k += 1
		_dish("TownDish%d" % k, d[0], d[1], g)
	_vent("TownVent1", Vector3(88.5, r, 21.5), Vector3(2.4, 1.6, 2.4), g)
	_vent("TownVent2", Vector3(100, r, 74), Vector3(2.4, 1.8, 2.4), g)
	_furniture("TownDesk1", "desk", Vector3(84, r, 66), 0.1, g)
	_furniture("TownDesk2", "desk", Vector3(90, r, 69), -0.15, g)
	_furniture("TownChair1", "chair", Vector3(84, r, 63.6), 0.3, g)
	_furniture("TownChair2", "chair", Vector3(90, r, 66.6), -0.4, g)
	_furniture("TownChair3", "chair", Vector3(87, r, 71.5), 2.6, g)
	_furniture("TownTable", "table", Vector3(78, r, 72.5), 0.0, g)
	_crate("TownCrate1", Vector3(102, r, 47.5), 0.4, g)
	_crate("TownCrate2", Vector3(118.5, r, 77.2), -0.3, g)
	_crate("TownCrate3", Vector3(76.5, r, 42.2), 0.1, g)
	_gantry("TownGantry", Vector3(93, r, 64), Vector3(113, r, 64), r + 12.0, [Vector3(98, r + 7.0, 64), Vector3(108, r + 7.0, 64)], g)
	# The executive office display case (the badges open it) and its bay.
	var case_c := Vector3(BAY.x, r, 77.4)
	_blk("DisplayPlinth", case_c.x - 1.9, case_c.x + 1.9, r, r + 0.6, case_c.z - 1.0, case_c.z + 1.0, _mat(Color(0.2, 0.18, 0.2), 0.4, 0.3), g, "metal")
	var glass_case := _solid_box("DisplayCase", Vector3(3.6, 2.2, 1.8), Transform3D(Basis.IDENTITY, case_c + Vector3.UP * 1.7), _mat(Color(0.7, 0.85, 0.95, 0.3), 0.05, 0.2), g, "glass")
	glass_case.add_to_group("tour_display_glass", true)
	var lock := _mi("DisplayLock", _box(Vector3(0.7, 0.7, 0.1)), _mat(Color(0.9, 0.2, 0.1), 0.5, 0.0, 1.2), Transform3D(Basis.IDENTITY, case_c + Vector3(0, 1.4, -0.95)))
	lock.add_to_group("tour_display_glass", true)
	_own(lock, g)
	var prize := _group("PaperPusher", g)
	prize.visible = false
	prize.add_to_group("tour_display_prize", true)
	var body := _mat(Color(0.18, 0.2, 0.26), 0.35, 0.6)
	_own(_mi("Sedan", _box(Vector3(1.4, 0.45, 2.4)), body, Transform3D(Basis(Vector3.UP, 0.4), case_c + Vector3(0, 0.95, 0))), prize)
	_own(_mi("Cabin", _box(Vector3(1.1, 0.4, 1.2)), _mat(Color(0.1, 0.12, 0.16), 0.2, 0.5), Transform3D(Basis(Vector3.UP, 0.4), case_c + Vector3(0, 1.35, 0.1))), prize)
	_own(_mi("Briefcase", _box(Vector3(0.5, 0.35, 0.15)), _mat(Color(0.45, 0.28, 0.12), 0.5), Transform3D(Basis(Vector3.UP, 0.4), case_c + Vector3(0, 1.75, 0.1))), prize)
	_label("PAPER PUSHER", case_c + Vector3(0, 3.3, -0.4), Vector3(0, 0, -1), 64, Color(1.0, 0.85, 0.35), prize)
	_label("EXECUTIVE OFFICE  ·  3 EMPLOYEE BADGES", case_c + Vector3(0, 3.2, -0.95), Vector3(0, 0, -1), 30, Color(0.95, 0.95, 0.9), g)
	_own(_mi("Bay", _cyl(2.6, 0.03, -1.0, 28), _mat(Color(0.3, 0.6, 1.0, 0.4), 0.6, 0.0, 0.6), Transform3D(Basis.IDENTITY, BAY + Vector3.UP * 0.03)), g)
	var bay := Marker3D.new()
	bay.name = "BadgeBay"
	bay.position = BAY
	bay.add_to_group("tour_badge_bay", true)
	_own(bay, g)
	_light("DisplayLight", case_c + Vector3(0, 4.0, -2.5), Color(1.0, 0.9, 0.7), 1.4, 9.0, g)


# ================================================================ the east side
func _boundary(g0: Node) -> void:
	super._boundary(g0)
	_hmats()
	var g := g0.get_node("Boundary")
	_drop(terrain, "Warehouse")
	_drop(g, "WarehouseCornice")
	var on_face := func(n: Node, z: float) -> bool:
		var p := (n as Node3D).position
		return absf(p.z - z) < 0.3 and p.x > 95.5 and p.x < 123.5
	_drop(g, "Shop", on_face.bind(-9.95))
	_drop(g, "Awning", on_face.bind(-8.95))
	_east_block(g0)
	_helipad(g0)
	_prime(g0)
	_bridge_b(g0)


## East of x 124: the base the two towers stand on (the walls of the
## helipad and of Prime's roof), the helipad's office tower and Prime
## Financial Space's gold tower.
func _east_block(g0: Node) -> void:
	var g := _group("EastTowers", g0)
	var base := _mat(Color(0.5, 0.47, 0.44), 0.8)
	_blk("EastBase", X1, X1 + 20.0, 0.0, 14.0, Z0, GAR.end.y, base, terrain)
	_windows(Rect2(X1, Z0, 20.0, GAR.end.y - Z0), 9.6, 13.6, 4.0, 3.2, Vector2(2.2, 2.4), 0.3, [0, 1, 3])
	_blk("HeliTower", X1 + 2.0, X1 + 18.0, 14.0, 44.0, Z0 + 2.0, -62.0, _mat(Color(0.42, 0.46, 0.52), 0.6, 0.3), terrain)
	_windows(Rect2(X1 + 2.0, Z0 + 2.0, 16.0, -62.0 - Z0 - 2.0), 16.0, 42.0, 4.0, 3.2, Vector2(2.2, 2.6), 0.35, [0, 3])
	_blk("PrimeTower", X1 + 2.0, X1 + 18.0, 14.0, 60.0, -46.0, -14.0, m_goldglass, terrain)
	var bands: Array = []
	for yy in range(16, 60, 4):
		bands.append(Transform3D(Basis.from_scale(Vector3(0.12, 0.25, 32.2)), Vector3(X1 + 1.94, float(yy), -30.0)))
		bands.append(Transform3D(Basis.from_scale(Vector3(16.2, 0.25, 0.12)), Vector3(X1 + 10.0, float(yy), -14.0 + 0.06)))
	_scatter("PrimeBands", _box(Vector3.ONE), m_frame, bands, [], g, false)
	_label("PRIME FINANCIAL SPACE", Vector3(X1 + 1.8, 52.0, -30.0), Vector3.LEFT, 200, Color(1.0, 0.9, 0.6), g)
	_label("PRIME FINANCIAL SPACE", Vector3(X1 + 10.0, 56.0, -13.8), Vector3.BACK, 140, Color(1.0, 0.9, 0.6), g)
	_own(_mi("HeliBeacon", _sphere(0.8, 10), _mat(Color(1.0, 0.15, 0.1), 0.4, 0.0, 4.0), Transform3D(Basis.IDENTITY, Vector3(X1 + 10.0, 45.0, -76.0))), g)


## The helipad podium (where the warehouse stood): the pad, the control
## tower, the drone; parapets with the landing gap opposite Prime's
## corridor; its breakables.
func _helipad(g0: Node) -> void:
	var g := _group("ExecutiveHelipad", g0)
	var h := HELI
	var y := HELI_Y
	var wall := _mat(Color(0.55, 0.53, 0.52), 0.8)
	_blk("HeliPodium", h.position.x, h.end.x, 0.0, y, h.position.y, h.end.y, wall, terrain)
	_vis("HeliDeck", h.position.x, h.end.x, y, y + 0.03, h.position.y, h.end.y, _tex_mat(Color(0.32, 0.34, 0.36), "asphalt", 0.1, 0.6), g)
	_windows(Rect2(h.position.x, h.position.y, h.size.x, h.size.y), 2.0, y - 1.0, 3.6, 3.2, Vector2(2.2, 2.2), 0.3, [0, 2, 3])
	# The pad: a yellow ring, an H, lamps round it.
	_own(_mi("PadRing", _cyl(8.0, 0.02, -1.0, 40), m_hazard, Transform3D(Basis.IDENTITY, PAD + Vector3.UP * 0.05)), g)
	_own(_mi("PadIn", _cyl(7.2, 0.02, -1.0, 40), _mat(Color(0.2, 0.22, 0.25), 0.6), Transform3D(Basis.IDENTITY, PAD + Vector3.UP * 0.06)), g)
	for x: float in [-2.2, 2.2]:
		_own(_mi("PadH", _box(Vector3(0.9, 0.02, 6.0)), white, Transform3D(Basis.IDENTITY, PAD + Vector3(x, 0.08, 0))), g)
	_own(_mi("PadH", _box(Vector3(4.4, 0.02, 0.9)), white, Transform3D(Basis.IDENTITY, PAD + Vector3(0, 0.08, 0))), g)
	var lamps: Array = []
	for k in 12:
		var a := TAU * k / 12.0
		lamps.append(Transform3D(Basis.from_scale(Vector3.ONE * 0.3), PAD + Vector3(cos(a) * 8.6, 0.15, sin(a) * 8.6)))
	_scatter("PadLamps", _sphere(1.0, 6), _mat(Color(0.3, 1.0, 0.4), 0.4, 0.0, 3.0), lamps, [], g, false)
	# Parapets: north, west (but the ramp and bridge A), south over the gap
	# (but the landing opposite the corridor).
	var par := gconc
	_blk("HeliParN", h.position.x, h.end.x, y, y + 1.2, h.position.y, h.position.y + 0.6, par, terrain)
	_blk("HeliParW1", h.position.x, h.position.x + 0.6, y, y + 1.2, HRAMP.end.y, BR_A.x, par, terrain)
	_blk("HeliParW2", h.position.x, h.position.x + 0.6, y, y + 1.2, BR_A.y, h.end.y, par, terrain)
	_blk("HeliParS1", h.position.x, 104.0, y, y + 1.2, h.end.y - 0.6, h.end.y, par, terrain)
	_blk("HeliParS2", 116.0, h.end.x, y, y + 1.2, h.end.y - 0.6, h.end.y, par, terrain)
	# The landing: stripes and arrows on the deck behind the opening.
	var k := 0
	var x := 104.0
	while x < 116.0:
		_vis("LandEdge", x, x + 1.0, y, y + 0.05, h.end.y - 0.8, h.end.y, m_hazard if k % 2 == 0 else black, g)
		x += 1.0
		k += 1
	# The control tower (break it: the Drone Incident).
	var ct := _tprop("ControlTower", "control_tower", Vector3(120.5, y, -88.2), Vector3(3.0, 6.5, 3.0), 2.0, g, {"hp": 110.0, "debris": 14, "debris_color": Color(0.6, 0.62, 0.65), "debris_size": 0.6})
	ct.add_to_group("tour_control_tower", true)
	_add(ct, "Base", _box(Vector3(2.4, 4.6, 2.4)), _mat(Color(0.75, 0.75, 0.73), 0.6), Vector3(0, 2.3, 0))
	_add(ct, "Cab", _box(Vector3(3.0, 1.6, 3.0)), _mat(Color(0.3, 0.6, 0.75, 0.6), 0.1, 0.4), Vector3(0, 5.4, 0))
	_add(ct, "Roof", _box(Vector3(3.3, 0.3, 3.3)), steel, Vector3(0, 6.35, 0))
	_add(ct, "Antenna", _cyl(0.06, 2.4, -1.0, 6), steel, Vector3(0.8, 7.6, 0.8))
	_add(ct, "Beacon", _sphere(0.25, 8), _mat(Color(1.0, 0.2, 0.1), 0.4, 0.0, 4.0), Vector3(0.8, 8.9, 0.8))
	_tag(ct, "AIR TRAFFIC\nCONTROL", Vector3(0, 3.0, 1.22), Vector3.BACK, 28)
	_tag(ct, "AIR TRAFFIC\nCONTROL", Vector3(-1.22, 3.0, 0), Vector3.LEFT, 28)
	# Breakables: delivered crates, dishes, vents, a panel, barricades.
	_crate("HeliCrate1", Vector3(120.5, y, -80), 0.1, g)
	_crate("HeliCrate2", Vector3(120.5, y, -76), -0.2, g)
	_crate("HeliCrate3", Vector3(120.5, y, -72), 0.3, g)
	_crate("HeliCrate4", Vector3(101, y, -66), 0.0, g)
	_dish("HeliDish1", Vector3(114, y, -89.5), PI, g)
	_dish("HeliDish2", Vector3(99.5, y, -63), PI * 0.5, g)
	_vent("HeliVent1", Vector3(106, y, -89.6), Vector3(2.6, 1.8, 2.2), g)
	_vent("HeliVent2", Vector3(118, y, -62.6), Vector3(2.4, 1.6, 2.4), g)
	_panel("HeliPanel", Vector3(123.3, y, -84), PI * 0.5, g)
	_barricade("HeliBarricade1", Vector3(98.4, y, -81), PI * 0.5, g)
	_barricade("HeliBarricade2", Vector3(123.0, y, -66.5), PI * 0.5, g)
	for p: Vector3 in [Vector3(97, y, -90.5), Vector3(123, y, -59.5), Vector3(97, y, -59.5)]:
		_lamp(p, g, 6.0)
	# The transport drone (scripts/battle/tour/hartford_drone.gd).
	var dr := Node3D.new()
	dr.name = "TransportDrone"
	dr.set_script(load("res://scripts/battle/tour/hartford_drone.gd"))
	dr.set("pad", PAD)
	dr.position = PAD + Vector3(70, 40, -40)
	dr.add_to_group("tour_drone", true)
	var body := Node3D.new()
	body.name = "Body"
	dr.add_child(body)
	var shell := _mat(Color(0.18, 0.2, 0.24), 0.4, 0.6)
	_add(body, "Hull", _box(Vector3(4.2, 1.4, 5.6)), shell, Vector3(0, 0.6, 0))
	_add(body, "Nose", _box(Vector3(3.0, 0.9, 1.2)), _mat(Color(0.2, 0.5, 0.7, 0.7), 0.1, 0.4), Vector3(0, 0.75, -3.1))
	_add(body, "Stripe", _box(Vector3(4.25, 0.25, 5.65)), m_hazard, Vector3(0, 0.2, 0))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var arm := Vector3(sx * 3.6, 1.1, sz * 3.6)
			_add(body, "Arm", _box(Vector3(0.35, 0.3, 5.2)), shell, arm * 0.5 + Vector3(0, 0.55, 0), Basis(Vector3.UP, atan2(sx, sz)))
			_add(body, "Motor", _cyl(0.4, 0.6, -1.0, 10), black, arm)
			var rot := _add(body, "Rotor", _box(Vector3(3.6, 0.06, 0.35)), _mat(Color(0.75, 0.76, 0.78), 0.4, 0.6), arm + Vector3(0, 0.35, 0))
			rot.add_to_group("tour_rotor", true)
			_add(body, "RotorGuard", _cyl(1.9, 0.08, -1.0, 20), _mat(Color(0.3, 0.32, 0.35, 0.5), 0.5, 0.5), arm + Vector3(0, 0.3, 0))
		_add(body, "Skid", _box(Vector3(0.18, 0.18, 5.0)), steel, Vector3(sx * 1.6, -0.75, 0))
	for sz: float in [-1.5, 1.5]:
		for sx: float in [-1.6, 1.6]:
			_add(body, "Strut", _box(Vector3(0.12, 0.8, 0.12)), steel, Vector3(sx, -0.35, sz))
	_add(body, "Cargo", _box(Vector3(2.2, 1.0, 2.2)), m_wood, Vector3(0, -0.5, 0))
	_add(body, "Light", _sphere(0.25, 8), _mat(Color(1.0, 0.2, 0.1), 0.4, 0.0, 4.0), Vector3(0, 1.4, 2.6))
	var block := StaticBody3D.new()
	block.name = "Block"
	block.collision_layer = 0
	block.set_meta("surface", "metal")
	var bcs := CollisionShape3D.new()
	var bbx := BoxShape3D.new()
	bbx.size = Vector3(7.5, 2.6, 7.5)
	bcs.shape = bbx
	bcs.position.y = 0.4
	block.add_child(bcs)
	dr.add_child(block)
	_own(dr, g)


## Prime Financial Space's podium: the atrium (open to the convention
## street), its roof (with skylights and Lift A's shaft), the gold
## penthouse with the hidden corridor and its kicker, the gap.
func _prime(g0: Node) -> void:
	var g := _group("PrimeFinancial", g0)
	var p := PRIME
	var r := ROOF
	var gold_wall := m_goldpanel
	_floor("PrimeAtriumFloor", p, 0.0, _mat(Color(0.78, 0.76, 0.72), 0.25, 0.1), g, "concrete", 0.6)
	_blk("PrimeNorthWall", p.position.x, p.end.x, 0.0, r, p.position.y, p.position.y + 0.6, gold_wall, terrain)
	var holes: Array = [SHAFT]
	for s: Vector2 in SKY_PRIME:
		holes.append(_sky_rect(s))
	_holes_floor("PrimeRoof", p, holes, r, _tex_mat(Color(0.6, 0.58, 0.55), "asphalt", 0.08, 0.85), g, "asphalt", 0.8)
	_holes_floor("PrimeCeiling", p, holes, r - 0.8, _mat(Color(0.95, 0.9, 0.78), 0.6, 0.0, 0.3), g, "concrete", 0.05, false)
	var k := 0
	for s: Vector2 in SKY_PRIME:
		k += 1
		_skylight("PrimeSkylight%d" % k, s, r, g)
	# Parapets: the street side (but bridge B and the shaft), the north
	# corners either side of the penthouse.
	var par := _mat(Color(0.9, 0.78, 0.45), 0.4, 0.6)
	_blk("PrimeParS", BR_B.y, SHAFT.position.x, r, r + 1.2, p.end.y - 0.6, p.end.y, par, terrain)
	_blk("PrimeParNW", p.position.x, PENT.position.x, r, r + 1.2, p.position.y, p.position.y + 0.6, par, terrain)
	_blk("PrimeParNE", PENT.end.x, p.end.x, r, r + 1.2, p.position.y, p.position.y + 0.6, par, terrain)
	# The street face: two columns, a gold band with the name, the atrium's
	# columns and lights inside.
	for x: float in [100.5, 111.0]:
		_blk("PrimeColumn", x - 0.6, x + 0.6, 0.0, r - 0.8, p.end.y - 1.2, p.end.y, gold_wall, g)
	_vis("PrimeBand", p.position.x, p.end.x, r - 0.8, r + 1.2, p.end.y, p.end.y + 0.08, m_goldglass, g)
	_label("PRIME FINANCIAL SPACE", Vector3(106, r - 0.1, p.end.y + 0.12), Vector3.BACK, 60, Color(0.25, 0.12, 0.02), g)
	_blk("AtriumColumn", 111.4, 112.6, 0.0, r - 0.8, -30.6, -29.4, gold_wall, g)
	_blk("AtriumDesk", 98.5, 101.5, 0.0, 1.2, -46.0, -40.0, _mat(Color(0.3, 0.2, 0.12), 0.4), g, "wood")
	for zz: float in [-40.0, -22.0]:
		_light("AtriumLight", Vector3(106, r - 2.0, zz), Color(1.0, 0.86, 0.6), 1.6, 18.0, g)
	# Lift A's shaft: walls at street level, rails at the top but the north
	# side (the way out onto the roof); its support by the street.
	var sh := SHAFT
	_blk("ShaftW", sh.position.x - 0.6, sh.position.x, 0.0, r - 0.8, sh.position.y - 0.6, sh.end.y, gconc, terrain)
	_blk("ShaftN", sh.position.x, sh.end.x, 0.0, r - 0.8, sh.position.y - 0.6, sh.position.y, gconc, terrain)
	_rails([Vector3(sh.position.x - 0.3, r, sh.position.y), Vector3(sh.position.x - 0.3, r, sh.end.y - 0.3), Vector3(sh.end.x, r, sh.end.y - 0.3)])
	lift_a_platform = _lift("LiftA", sh, 0.0, r, g, ["w"])
	_lift_support("LiftASupport", Vector3(sh.position.x - 1.6, 0.0, sh.end.y + 1.4), "LiftA", g)
	_barricade("ShaftBarricade1", Vector3(sh.position.x + 2.0, 0.0, sh.end.y - 0.6), 0.0, g, "lift_a")
	_barricade("ShaftBarricade2", Vector3(sh.end.x - 2.0, 0.0, sh.end.y - 0.6), 0.0, g, "lift_a")
	_label("MAINTENANCE SHAFT", Vector3(sh.get_center().x, r - 1.6, sh.end.y + 0.05), Vector3.BACK, 50, Color(1.0, 0.85, 0.3), g)
	# The gold penthouse: two blocks and a roof round the hidden corridor;
	# the $ panel across its south end; the kicker inside.
	var pe := PENT
	var top := r + 7.0
	_blk("PenthouseW", pe.position.x, CORR.x, r, top, pe.position.y, pe.end.y, gold_wall, terrain)
	_blk("PenthouseE", CORR.y, pe.end.x, r, top, pe.position.y, pe.end.y, gold_wall, terrain)
	_blk("PenthouseRoof", CORR.x, CORR.y, r + 6.0, top, pe.position.y, pe.end.y, gold_wall, terrain)
	var panels: Array = []
	for xx: float in [101.0, 103.0, 105.0, 115.0, 117.0, 119.0]:
		panels.append(Transform3D(Basis.from_scale(Vector3(1.8, 6.6, 0.1)), Vector3(xx, r + 3.4, pe.end.y + 0.04)))
	_scatter("GoldPanels", _box(Vector3.ONE), _mat(Color(1.0, 0.8, 0.32), 0.25, 0.95, 0.15), panels, [], g, false)
	var gp := _tprop("GoldPanel", "gold_panel", Vector3((CORR.x + CORR.y) * 0.5, r, pe.end.y + 0.2), Vector3(CORR.y - CORR.x, 6.0, 0.4), 3.0, g, {"hp": 45.0, "effect": "keep", "debris": 14, "debris_color": Color(1.0, 0.78, 0.3), "debris_size": 0.5})
	gp.add_to_group("tour_gold_panel", true)
	for xx: float in [-2.0, 0.0, 2.0]:
		_add(gp, "Panel", _box(Vector3(1.8, 6.0, 0.3)), _mat(Color(1.0, 0.8, 0.32), 0.25, 0.95, 0.15), Vector3(xx, 3.0, 0))
	_tag(gp, "$", Vector3(1.6, 0.5, 0.17), Vector3.BACK, 40, Color(0.35, 0.22, 0.02))
	_kicker("GoldRamp", Vector3((CORR.x + CORR.y) * 0.5, r, pe.end.y - 2.0), 0.0, pe.size.y - 2.0, CORR.y - CORR.x - 0.4, 2.5, m_grate, g, 0.0, "metal")
	_light("CorridorLight", Vector3((CORR.x + CORR.y) * 0.5, r + 5.0, pe.get_center().y), Color(1.0, 0.8, 0.45), 1.4, 9.0, g)
	_label("AUTHORIZED PERSONNEL ONLY", Vector3(CORR.x + 0.05, r + 4.0, pe.get_center().y), Vector3.RIGHT, 30, Color(1.0, 0.85, 0.4), g)
	var lip := Marker3D.new()
	lip.name = "JumpLip"
	lip.position = Vector3((CORR.x + CORR.y) * 0.5, r + 2.5, pe.position.y)
	lip.add_to_group("tour_jump_lip", true)
	_own(lip, g)
	# The gap: the alley floor far below, lethal.
	_vis("GapFloor", GAP.position.x, GAP.end.x, -0.6, -0.5, GAP.position.y, GAP.end.y, m_dark, g)
	_hazard("PrimeGap", "lethal", Vector3(GAP.get_center().x, 3.5, GAP.get_center().y), Vector3(GAP.size.x * 0.5, 5.0, GAP.size.y * 0.5), g)
	_sign("GapSign", Vector3(97.5, r, p.position.y + 2.0), Vector3(0, 0, 1), g, "fall")
	# Prime's roof breakables: vents, cabinets, crates, a dish, a panel.
	_vent("PrimeVent1", Vector3(98.4, r, -46.5), Vector3(2.4, 1.8, 2.4), g)
	_vent("PrimeVent2", Vector3(122.0, r, -46.0), Vector3(2.4, 1.8, 2.6), g)
	_vent("PrimeVent3", Vector3(121.6, r, -37.0), Vector3(2.4, 2.0, 2.4), g)
	_cabinet("PrimeCabinet1", Vector3(122.4, r, -41.0), -PI * 0.5, g)
	_cabinet("PrimeCabinet2", Vector3(114.4, r, -22.0), PI * 0.5, g)
	_crate("PrimeCrate1", Vector3(98.5, r, -30), 0.2, g)
	_crate("PrimeCrate2", Vector3(121.5, r, -21), -0.3, g)
	_dish("PrimeDish", Vector3(98.4, r, -40), PI * 0.5, g)
	_panel("PrimePanel", Vector3(115.6, r, -35), -PI * 0.5, g)


## Bridge B: wooden planks from Prime's roof (and the garage's corner)
## over the convention street to TownPlace; barricaded at its north end.
func _bridge_b(g0: Node) -> void:
	var g := _group("BridgeB", g0)
	var z0 := GAR.end.y
	var z1 := CONV.position.y
	var n := 5
	var len := (z1 - z0) / n
	for i in n:
		_plank("BridgeB%d" % (i + 1), Vector3((BR_B.x + BR_B.y) * 0.5, ROOF, z0 + len * (i + 0.5)), false, len, BR_B.y - BR_B.x, 0.0, "b", g)
	_barricade("BridgeBBarricade1", Vector3(BR_B.x + 1.5, ROOF, z0 - 1.4), 0.0, g, "bridge_b")
	_barricade("BridgeBBarricade2", Vector3(BR_B.y - 1.5, ROOF, z0 - 1.4), 0.0, g, "bridge_b")


# ================================================================ batching
## (The windows that would hang over Tinker's clock room door, and those of
## the old warehouse's street face.)
func _flush(g0: Node) -> void:
	var keep := func(xf: Transform3D) -> bool:
		var q := xf.origin
		if absf(q.x - (TK.end.x + 0.05)) < 0.2 and q.z > TK_ROOM.position.y - 1.6 and q.z < TK_ROOM.end.y + 1.6 and q.y < TK_TOP + 1.2:
			return false
		if absf(q.z - (GAR.end.y + 0.05)) < 0.2 and q.x > GAR.end.x - 0.5 and q.x < X1 + 20.5 and q.y < 15.0:
			return false
		return true
	win_dark = win_dark.filter(keep)
	win_lit = win_lit.filter(keep)
	super._flush(g0)


# ================================================================ finds & pickups
func _pickups(g0: Node) -> void:
	super._pickups(g0)
	var g := g0.get_node("Pickups")
	var nz := TK_NICHE.get_center().y
	_titem("Plate5", "plate", 5, Vector3(-102.6, TK_FLOOR, nz - 1.1), g)
	_hitem("PowerMissiles", "power_missiles", 0, Vector3(-102.6, TK_FLOOR, nz + 1.1), g)
	_hitem("Badge1", "badge", 1, Vector3(54.4, ANNEX_Y, -63.6), g)
	_hitem("Badge2", "badge", 2, Vector3(121.4, HELI_Y, -62.6), g)
	# (the third rides Lift A's platform)
	var b3 := _hitem("Badge3", "badge", 3, Vector3.ZERO, lift_a_platform)
	b3.position = Vector3(1.6, 0.0, 1.4)
	_hitem("RedTape", "red_tape", 0, Vector3(63.5, ANNEX_Y, -77.6), g, true)
	# The cache the collapse exposes: the Mega Health on the pile, weapon
	# crates round it.
	var mh := _titem("MegaHealth", "full_health", 1, Vector3(ANNEX.get_center().x, PILE_Y, ANNEX.get_center().y), g, true)
	mh.set_meta("cache", true)
	for p: Vector3 in [Vector3(64, PILE_Y, -66.5), Vector3(64, PILE_Y, -77.5), Vector3(48, ROOF, -84), Vector3(80, ROOF, -66)]:
		var m := Marker3D.new()
		m.name = "CacheSpot"
		m.position = p
		m.add_to_group("tour_cache_spot", true)
		_own(m, g)
	# Pickups on the new rooftops.
	_battle_pickup("health", Vector3(101, HELI_Y, -88.5), g)
	_battle_pickup("weapon", Vector3(112, HELI_Y, -66), g)
	_battle_pickup("turbo", Vector3(110, ROOF, -13), g)
	_battle_pickup("weapon", Vector3(104, ROOF, -44), g, "homing")
	_battle_pickup("health", Vector3(106, 0, -40), g)
	_battle_pickup("weapon", Vector3(64.5, ANNEX_Y, -73), g)
	_battle_pickup("weapon", Vector3(88, ROOF, 56), g)
	_battle_pickup("turbo", Vector3(-89.5, 0, -88.5), g)


func _titem(node_name: String, kind: String, number: int, pos: Vector3, parent: Node, hidden := false) -> Area3D:
	var a := Area3D.new()
	a.name = node_name
	a.set_script(load("res://scripts/battle/tour/tour_item.gd"))
	a.set("kind", kind)
	a.set("number", number)
	a.set("hidden_until_shown", hidden)
	a.position = pos
	_own(a, parent)
	return a


func _hitem(node_name: String, kind: String, number: int, pos: Vector3, parent: Node, hidden := false) -> Area3D:
	var a := Area3D.new()
	a.name = node_name
	a.set_script(load("res://scripts/battle/tour/hartford_item.gd"))
	a.set("kind", kind)
	a.set("number", number)
	a.set("hidden_until_shown", hidden)
	a.position = pos
	_own(a, parent)
	return a


# ================================================================ the AI's routes
func _navs(g0: Node) -> void:
	super._navs(g0)
	var g := g0.get_node("Nav")
	var r := ROOF
	var y := ANNEX_Y
	var hy := HELI_Y
	# [position, links, set ("" always), spawn ok]
	var pts := {
		# The annex: its ramp and the lane across.
		"an0": [Vector3(29, r, -76), ["grnw", "grw", "an1"], "annex", false],
		"an1": [Vector3(42, r + 2.0, -76), ["an0", "an2"], "annex", false],
		"an2": [Vector3(55, y, -75.5), ["an1", "an3"], "annex", false],
		"an3": [Vector3(64.5, y, -74.5), ["an2", "an4", "an5"], "annex", false],
		"an4": [Vector3(73, y, -75), ["an3", "ba1"], "annex", false],
		"an5": [Vector3(65, y, -66), ["an3"], "annex", false],
		"ba1": [Vector3(86, y - 0.5, -75), ["an4", "hp0"], "bridge_a", false],
		# The helipad and its ramp.
		"hr0": [Vector3(80, r, -87.5), ["grne", "hr1"], "", false],
		"hr1": [Vector3(99, hy, -87.5), ["hr0", "hp1"], "", true],
		"hp0": [Vector3(101, hy, -75), ["ba1", "hp1", "hp2"], "", true],
		"hp1": [Vector3(104, hy, -82), ["hr1", "hp0", "hp2", "hp3"], "", true],
		"hp2": [Vector3(110, hy, -67), ["hp0", "hp1", "hp3"], "", true],
		"hp3": [Vector3(116, hy, -76), ["hp1", "hp2"], "", true],
		# Prime Financial's roof (from the garage roof's south-east corner).
		"pr0": [Vector3(90, r, -16), ["sb0", "pr1"], "", false],
		"pr1": [Vector3(106, r, -16), ["pr0", "pr2"], "", true],
		"pr2": [Vector3(109, r, -30), ["pr1", "pr3"], "", true],
		"pr3": [Vector3(112, r, -39), ["pr2"], "", true],
		# Its atrium (ground level, open to the convention street).
		"pa0": [Vector3(104, 0, -14), ["c2", "c3", "pa1"], "", true],
		"pa1": [Vector3(104, 0, -30), ["pa0", "pa2", "pa3"], "", true],
		"pa2": [Vector3(104, 0, -44), ["pa1", "pa3"], "", true],
		"pa3": [Vector3(116, 0, -40), ["pa1", "pa2"], "", true],
	}
	for id in pts:
		var e: Array = pts[id]
		_nav(id, e[0], e[1], g)
		var m := g.get_node("Nav_" + id) as Node
		if str(e[2]) != "":
			m.set_meta("tour_set", str(e[2]))
		if not bool(e[3]):
			m.set_meta("no_spawn", true)
	# Bridge B: on the routes once its barricades are down.
	var later := {
		"bb0": [Vector3(96, r, -14), ["pr0", "pr1", "bb1"]],
		"bb1": [Vector3(96, r, 4), ["bb0", "bb2"]],
		"bb2": [Vector3(96, r, 23), ["bb1", "crn", "crnw"]],
	}
	for id in later:
		var m := Marker3D.new()
		m.name = "Nav_" + id
		m.position = later[id][0]
		m.set_meta("id", id)
		m.set_meta("links", PackedStringArray(later[id][1]))
		m.set_meta("tour_set", "bridge_b")
		m.set_meta("no_spawn", true)
		m.add_to_group("tour_nav_later", true)
		_own(m, g)
