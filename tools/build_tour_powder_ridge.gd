extends "res://tools/build_battle_powder_ridge.gd"
## Connecticut Tour, Level 6: Flurry Ridge, "The Drop Zone" (Rauel's CT Tour
## doc, Oct 14; design/battlesville-ct-tour-mode.md). The Battlesville arena
## (build_battle_powder_ridge.gd: everything there is here too, except the
## pond's ice sheet and the festival bonfire on it) plus:
##   the Frozen Basin: the pond's ice cut into 66 breakable pieces over
##     dark water (48 tiles, 12 bridges, 6 large platforms; the central
##     platform and the ice round the shore never go): see
##     scripts/battle/tour/powder_ridge_ice.gd. The central valve on the
##     middle platform, three heater stations round the shore (covers,
##     switches), the concealed maintenance walkways under the water and
##     the frozen ramp up to the Lodge Terrace (both for the Big Thaw), a
##     snowboard kicker on the north shore out over the ice
##   the Lodge Terrace (Apres-Ski): a deck on posts east of the lodge, up a
##     ramp, with picnic furniture and heaters, and the maintenance
##     workshop (a frozen door) where Frostbite waits for its parts
##   Tube Town (Slippery Slope): the top of the main slope: the starting
##     platform (its hatch), three black-ice tubing lanes, twelve snow
##     tubes (five with a yellow star), the tubing conveyor back up
##   Snow Cannon Alley (Whiteout): between the pond and the parking lot:
##     eight snow cannons (three with blue lights), the snowmaking
##     generator, the service tunnel at its east end (flooded; frozen by
##     the blue cannons) to the hidden chamber (Absolute Zero)
##   Chairlift Crossing: the lift control room on the east shore (in by a
##     broken vent grille, three switches), the loading pad and the
##     maintenance basket, its cable across the basin to the hidden
##     maintenance platform on the west shore (plate 6/8, the Power
##     Missile cache)
##   the breakables round the resort (109, the doc's list): fences, ski
##     racks, snow tubes, snow cannons, crates, lift control panels,
##     icicles, lodge furniture, snowmobile gear, ice warning signs, lift
##     support fixtures, frozen maintenance doors, the generator, the valve
##   Frostbite's parts: the snow tires (Tube Town's tube pile), the thermal
##     battery (behind the summit's patrol hut), the chassis plate (under
##     the chairlift)
##   the storm's snowdrifts and snowbanks (hidden till the Blizzard)
## The level's events and secrets run in scripts/battle/tour/powder_ridge_tour.gd.
## Run: godot --headless --path . --script res://tools/build_tour_powder_ridge.gd

const CS := 5.0                              # the basin's ice cells (5 m)
const LIM := 0.9                             # cells this far into the pond's ellipse break
const TERR := Rect2(64, -50, 18, 10)         # the Lodge Terrace deck (x 64..82, z -50..-40)
const TERR_Y := 3.2
const SHED := Rect2(75, -50, 6, 5)           # the workshop on it
const HUT := Rect2(143, -27, 6, 6)           # the lift control room
const PAD := Vector2(136, -13)               # the basket's loading pad
const PLAT := Rect2(53, -18, 8, 10)          # the hidden maintenance platform
const PLAT_Y := 9.5
const CABLE_Y := 13.5
const START := Rect2(-162, -57, 6, 14)       # Tube Town's starting platform
const LANES := [-55.0, -51.0, -47.0]         # the tubing lanes (z), x -156..-124
const BELT_Z := -41.5                        # the tubing conveyor
const TUN_X := [116.0, 126.0, 130.0, 134.0, 139.0]   # the service tunnel: ramp foot, mouth, gap, chamber, back
const TUN_Z := 42.5

var _pieces: Array = []          # [name, kind, Rect2, stage, thaw, permanent]
var _tn := {}                    # counters per kind of breakable
var planks: Material
var concrete: Material
var ice_tile: Material
var ice_bridge: Material
var ice_large: Material


func _configure() -> void:
	super._configure()
	OUT = "res://scenes/battle/tour/powder_ridge.tscn"
	TRACK_ID = "tour_powder_ridge"


func _features() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://scenes/battle/tour"))
	planks = _tex_mat(Color(0.6, 0.44, 0.3), "planks", 0.35, 0.85)
	concrete = _tex_mat(Color(0.62, 0.61, 0.58), "stone", 0.18, 0.95)
	super._features()
	_no_bonfire()
	var g := _group("DropZoneTour")
	_terrace(g)
	_tube_town(g)
	_alley(g)
	_tunnel(g)
	_lift_ticket(g)
	_resort_breakables(g)
	_storm_snow(g)
	_finds(g)
	_flush_parts(g)
	var lv := Node.new()
	lv.name = "PowderRidgeTour"
	lv.set_script(load("res://scripts/battle/tour/powder_ridge_tour.gd"))
	lv.add_to_group("tour_level", true)
	_own(lv, _root)
	# (The breakables get their meshes after they're owned: own those too.)
	for n in _root.find_children("*", "", true, false):
		if n.owner == null:
			n.owner = _root
	var count := {}
	for n in _root.find_children("*", "", true, false):
		if n is TourProp:
			count[(n as TourProp).kind] = int(count.get((n as TourProp).kind, 0)) + 1
	print("  tour breakables: %s" % count)
	print("  ice pieces: %d" % _pieces.size())


## The festival bonfire sat on the pond's ice (it's the Frozen Basin now):
## gone, its logs and stones too.
func _no_bonfire() -> void:
	var base := _root.get_node("PowderRidge/Base")
	var bf := base.get_node_or_null("Bonfire")
	if bf:
		bf.free()
	for n in base.get_children():
		if str(n.name).begins_with("FireRing"):
			n.free()
	var at := Vector2(74, -6)
	for n in _root.get_node("PowderRidge").get_children():
		if not (n is ScatterMesh) or not str(n.name).begins_with("Parts"):
			continue
		var sm := n as ScatterMesh
		var stride := 16 if sm.with_colors else 12
		var keep := PackedFloat32Array()
		var cut := 0
		for i in sm.data.size() / stride:
			var o := i * stride
			if Vector2(sm.data[o + 3], sm.data[o + 11]).distance_to(at) < 2.0 and sm.data[o + 7] < 2.5:
				cut += 1
				continue
			keep.append_array(sm.data.slice(o, o + stride))
		if cut > 0:
			sm.data = keep


# ================================================================ helpers
## A breakable (TourProp): a box collider from `at` up, meshes added after.
func _tp(node_name: String, kind: String, at: Vector3, size: Vector3, radius: float, parent: Node, settings := {}, basis := Basis.IDENTITY) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = node_name
	sb.set_script(load("res://scripts/battle/tour/tour_prop.gd"))
	sb.set("kind", kind)
	sb.set("radius", radius)
	for key in settings:
		sb.set(key, settings[key])
	sb.transform = Transform3D(basis, at)
	sb.set_meta("surface", "wood")
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position.y = size.y * 0.5
	sb.add_child(cs)
	_own(sb, parent)
	return sb


func _nth(kind: String) -> int:
	_tn[kind] = int(_tn.get(kind, 0)) + 1
	return int(_tn[kind])


## The ground's slope at (x, z), turned `yaw`: for things standing on it.
func _tilt(x: float, z: float, yaw := 0.0) -> Basis:
	var dx := (_gy(x + 1.0, z) - _gy(x - 1.0, z)) * 0.5
	var dz := (_gy(x, z + 1.0) - _gy(x, z - 1.0)) * 0.5
	var n := Vector3(-dx, 1.0, -dz).normalized()
	var b := Basis(Vector3.UP, yaw)
	var ax := Vector3.UP.cross(n)
	if ax.length() > 0.001:
		b = Basis(ax.normalized(), Vector3.UP.angle_to(n)) * b
	return b


func _ice_mat(deep: Color, light: Color, glow: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ice.gdshader")
	m.set_shader_parameter("deep", deep)
	m.set_shader_parameter("light", light)
	m.set_shader_parameter("glow", glow)
	return m


# ================================================================ the Frozen Basin
## The arena's pond, its ice now the Frozen Basin (the dock, the pump house,
## the guns round the shore as they were).
func _pond(g0: Node) -> void:
	var g := _group("Pond", g0)
	_thin = []
	ice_tile = _ice_mat(Color(0.34, 0.54, 0.72), Color(0.82, 0.93, 1.0), 0.1)
	ice_bridge = _ice_mat(Color(0.12, 0.42, 0.85), Color(0.6, 0.9, 1.0), 0.45)
	ice_large = _ice_mat(Color(0.42, 0.6, 0.76), Color(0.88, 0.95, 1.0), 0.08)
	_basin(g)
	# (as the arena's _pond from here)
	var dz0 := 1.0
	var dz1 := 7.0
	var dpts := PackedVector3Array()
	for z: float in [dz0, dz1]:
		dpts.append_array([Vector3(52, 0.3, z), Vector3(56, 0.65, z), Vector3(70, 0.65, z), Vector3(73, 0.02, z), Vector3(52, -0.6, z), Vector3(73, -0.6, z)])
	_hull_body("Dock", dpts, Transform3D.IDENTITY, planks, g, "wood")
	for k in 5:
		for z: float in [dz0 - 0.2, dz1 + 0.2]:
			_part(_cyl(0.2, 1.8, -1.0, 8), _timber(1), Transform3D(Basis.IDENTITY, Vector3(57.0 + k * 3.2, 0.5, z)))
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
	_snow_gun("PondGun1", Vector2(60, -22), 0.8, g)
	_snow_gun("PondGun2", Vector2(140, 22), -2.2, g)
	_snow_gun("PondGun3", Vector2(120, 38), -1.0, g)
	_rocks_at("ShoreRocks", [[134.0, -18.0, 2.2], [62.0, 26.0, 2.0], [126.0, 34.0, 1.8]], g)
	_run_sign("IceSign", _g(58.0, -26.0), Vector3(-1, 0, 0), "warn", g)
	_run_sign("IceSign2", _g(132.0, 30.0), Vector3(1, 0, 0), "warn", g)
	# The pump house's frozen maintenance door (a full-health kit behind it).
	var door := _tp("PumpDoorFrozen", "door", Vector3(100.5, ph.y, -35.7), Vector3(2.6, 3.5, 0.35), 1.6, g, {"hp": 45.0, "effect": "", "debris": 10, "debris_color": Color(0.7, 0.85, 0.95), "debris_size": 0.4})
	_frozen_door_look(door, Vector3(2.6, 3.5, 0.35))
	door.add_to_group("pr_pump_door", true)


func _cell_ok(i: int, j: int) -> bool:
	for du: float in [-0.5, 0.5]:
		for dv: float in [-0.5, 0.5]:
			if Vector2((i + du) * CS / POND_R.x, (j + dv) * CS / POND_R.y).length() > LIM:
				return false
	return true


## Cells i0..i1, j0..j1 (from the pond's centre): their footprint.
func _crect(i0: int, j0: int, i1: int, j1: int) -> Rect2:
	return Rect2(POND_C.x + (i0 - 0.5) * CS, POND_C.y + (j0 - 0.5) * CS, (i1 - i0 + 1) * CS, (j1 - j0 + 1) * CS)


func _basin(g: Node) -> void:
	# The layout (cells of 5 m, i east, j south of the centre): the centre,
	# six large platforms round it, the bridges between them, tiles the rest.
	var big := [["IceCentre", "center", [-1, -1, 1, 1], 0, false, true],
		["IceL1", "large", [-5, -1, -4, 0], 0, false, false],
		["IceL2", "large", [4, 0, 5, 1], 0, false, false],
		["IceL3", "large", [-2, -4, -1, -3], 4, true, false],
		["IceL4", "large", [1, -4, 2, -3], 4, true, false],
		["IceL5", "large", [-2, 3, -1, 4], 4, true, false],
		["IceL6", "large", [1, 3, 2, 4], 4, true, false],
		["IceB1", "bridge", [-3, 0, -2, 0], 0, true, false],
		["IceB2", "bridge", [2, 0, 3, 0], 0, true, false],
		["IceB3", "bridge", [-1, -2, -1, -2], 4, true, false],
		["IceB4", "bridge", [1, -2, 1, -2], 4, true, false],
		["IceB5", "bridge", [-1, 2, -1, 2], 4, true, false],
		["IceB6", "bridge", [1, 2, 1, 2], 4, true, false],
		["IceB7", "bridge", [-6, 0, -6, 0], 3, true, false],
		["IceB8", "bridge", [6, 1, 6, 1], 3, true, false],
		["IceB9", "bridge", [0, -4, 0, -4], 3, true, false],
		["IceB10", "bridge", [0, 4, 0, 4], 3, true, false],
		["IceB11", "bridge", [-4, -2, -2, -2], 3, true, false],
		["IceB12", "bridge", [2, 2, 4, 2], 3, true, false]]
	var taken := {}
	for b: Array in big:
		var c: Array = b[2]
		for i in range(c[0], c[2] + 1):
			for j in range(c[1], c[3] + 1):
				assert(_cell_ok(i, j), "cell %d,%d" % [i, j])
				taken[Vector2i(i, j)] = true
		_pieces.append([b[0], b[1], _crect(c[0], c[1], c[2], c[3]), b[3], b[4], b[5]])
	# The tiles: every other cell; the six furthest out split in two (48).
	var tiles: Array = []
	for j in range(-6, 7):
		for i in range(-8, 9):
			if _cell_ok(i, j) and not taken.has(Vector2i(i, j)):
				tiles.append(Vector2i(i, j))
	var far := func(c: Vector2i) -> float: return Vector2(c.x * CS / POND_R.x, c.y * CS / POND_R.y).length()
	tiles.sort_custom(func(a, b): return far.call(a) > far.call(b))
	var rects: Array = []
	var split := 48 - tiles.size()
	for k in tiles.size():
		var c: Vector2i = tiles[k]
		var r := _crect(c.x, c.y, c.x, c.y)
		if k < split:
			if absf(c.x * CS / POND_R.x) >= absf(c.y * CS / POND_R.y):
				rects.append(Rect2(r.position, Vector2(r.size.x * 0.5, r.size.y)))
				rects.append(Rect2(r.position + Vector2(r.size.x * 0.5, 0), Vector2(r.size.x * 0.5, r.size.y)))
			else:
				rects.append(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.5)))
				rects.append(Rect2(r.position + Vector2(0, r.size.y * 0.5), Vector2(r.size.x, r.size.y * 0.5)))
		else:
			rects.append(r)
	# (the furthest out go first: stage 2; the rest at stage 3)
	rects.sort_custom(func(a: Rect2, b: Rect2): return _ell(a.get_center()) > _ell(b.get_center()))
	for k in rects.size():
		_pieces.append(["IceT%02d" % (k + 1), "tile", rects[k], 2 if k < 20 else 3, true, false])
	var crack_l := _mat(Color(0.95, 0.98, 1.0, 0.85), 0.3, 0.0, 0.3)
	var crack_d := _mat(Color(0.08, 0.16, 0.26, 0.9), 0.5)
	var warn := _mat(Color(1.0, 0.45, 0.1, 0.45), 0.4, 0.0, 1.0)
	var frost := _mat(Color(0.95, 0.97, 1.0, 0.75), 0.9)
	var edge := _mat(Color(0.75, 0.9, 1.0), 0.4, 0.0, 0.8)
	var gi := _group("BasinIce", g)
	for p: Array in _pieces:
		var r: Rect2 = p[2]
		var kind: String = p[1]
		var sb := StaticBody3D.new()
		sb.name = p[0]
		sb.set_script(load("res://scripts/battle/tour/powder_ridge_ice.gd"))
		sb.set("kind", kind)
		sb.set("stage", p[3])
		sb.set("thaw", p[4])
		sb.set("permanent", p[5])
		sb.set("rect", r)
		sb.set("hp", {"tile": 60.0, "bridge": 90.0, "large": 240.0, "center": 1.0}[kind])
		sb.set_meta("surface", "ice")
		sb.set_meta("radius", maxf(r.size.x, r.size.y) * 0.45)
		sb.position = Vector3(r.get_center().x, 0, r.get_center().y)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(r.size.x, 0.8, r.size.y)
		cs.shape = bs
		cs.position.y = -0.4
		sb.add_child(cs)
		var mat: Material = ice_tile
		if kind == "bridge":
			mat = ice_bridge
		elif kind == "large" or kind == "center":
			mat = ice_large
		sb.add_child(_mi("Slab", _box(Vector3(r.size.x - 0.1, 0.8, r.size.y - 0.1)), mat, Transform3D(Basis.IDENTITY, Vector3(0, -0.4, 0))))
		if kind == "large" or kind == "center":
			# (snow dusting: the solid-looking ones)
			for k in 3:
				var s := Vector3(rng.randf_range(1.5, 3.5), 0.03, rng.randf_range(1.0, 2.6))
				sb.add_child(_mi("Frost", _box(s), frost, Transform3D(Basis(Vector3.UP, rng.randf() * PI), Vector3(rng.randf_range(-r.size.x, r.size.x) * 0.3, 0.012, rng.randf_range(-r.size.y, r.size.y) * 0.3))))
		if kind == "bridge":
			# (glowing edges along its long sides: the bridges read as bridges)
			var along_x := r.size.x >= r.size.y
			for s: float in [-1.0, 1.0]:
				var ln := (r.size.x if along_x else r.size.y) - 0.4
				var off := Vector3(0, 0.02, s * (r.size.y * 0.5 - 0.3)) if along_x else Vector3(s * (r.size.x * 0.5 - 0.3), 0.02, 0)
				sb.add_child(_mi("Edge", _box(Vector3(ln, 0.04, 0.14) if along_x else Vector3(0.14, 0.04, ln)), edge, Transform3D(Basis.IDENTITY, off)))
		if not bool(p[5]):
			for lvl in 2:
				var cr := Node3D.new()
				cr.name = "Cracks%d" % (lvl + 1)
				cr.visible = false
				for k in (4 if lvl == 0 else 6):
					var ln := rng.randf_range(0.35, 0.8) * minf(r.size.x, r.size.y)
					var a := rng.randf() * PI
					var off := Vector3(rng.randf_range(-0.25, 0.25) * r.size.x, 0.015 + lvl * 0.004, rng.randf_range(-0.25, 0.25) * r.size.y)
					cr.add_child(_mi("Crack", _box(Vector3(ln, 0.02, 0.07 + lvl * 0.04)), crack_l if lvl == 0 else crack_d, Transform3D(Basis(Vector3.UP, a), off)))
				sb.add_child(cr)
			sb.add_child(_mi("Warn", _box(Vector3(r.size.x - 0.3, 0.02, r.size.y - 0.3)), warn, Transform3D(Basis.IDENTITY, Vector3(0, 0.03, 0))))
		sb.add_to_group("pr_ice", true)
		_own(sb, gi)
	_rim(g)
	var water := _mat(Color(0.02, 0.07, 0.11), 0.05, 0.3)
	water.emission_enabled = true
	water.emission = Color(0.02, 0.08, 0.14)
	water.emission_energy_multiplier = 0.3
	_own(_mi("BasinWater", _cyl(1.0, 0.1, -1.0, 48), water, Transform3D(Basis.from_scale(Vector3(POND_R.x * 1.06, 1.0, POND_R.y * 1.06)), Vector3(POND_C.x, -0.85, POND_C.y))), g)
	_basin_event(g)


func _ell(p: Vector2) -> float:
	return Vector2((p.x - POND_C.x) / POND_R.x, (p.y - POND_C.y) / POND_R.y).length()


## The ice round the shore (it always holds): every metre-square inside the
## pond's edge the pieces don't cover, with a lip down where it meets them.
func _rim(g: Node) -> void:
	var rects: Array = []
	for p: Array in _pieces:
		rects.append(p[2])
	var inside := func(c: Vector2) -> bool:
		for r: Rect2 in rects:
			if r.has_point(c):
				return true
		return false
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var x := POND_C.x - POND_R.x * 1.1
	while x < POND_C.x + POND_R.x * 1.1:
		var z := POND_C.y - POND_R.y * 1.1
		while z < POND_C.y + POND_R.y * 1.1:
			var c := Vector2(x + 0.5, z + 0.5)
			if _ell(c) <= 1.075 and not inside.call(c):
				var a := Vector3(x, 0, z)
				var b := Vector3(x + 1, 0, z)
				var cc := Vector3(x, 0, z + 1)
				var d := Vector3(x + 1, 0, z + 1)
				for v: Vector3 in [a, b, cc, b, d, cc]:
					st.set_normal(Vector3.UP)
					st.set_uv(Vector2(v.x, v.z) * 0.2)
					st.add_vertex(v)
				faces.append_array([a, b, cc, b, d, cc])
				# (the lip down where a piece starts: seen once it's gone)
				for nb: Array in [[Vector2(1, 0), b, d], [Vector2(-1, 0), cc, a], [Vector2(0, 1), d, cc], [Vector2(0, -1), a, b]]:
					if inside.call(c + (nb[0] as Vector2)):
						var p0: Vector3 = nb[1]
						var p1: Vector3 = nb[2]
						var dn := Vector3.DOWN * 0.9
						var nrm := Vector3((nb[0] as Vector2).x, 0, (nb[0] as Vector2).y)
						for v: Vector3 in [p0, p1, p1 + dn, p0, p1 + dn, p0 + dn]:
							st.set_normal(nrm)
							st.set_uv(Vector2(v.x + v.y, v.z) * 0.2)
							st.add_vertex(v)
			z += 1.0
		x += 1.0
	var rim_m := _ice_mat(Color(0.42, 0.6, 0.76), Color(0.85, 0.94, 1.0), 0.08)
	var sb := StaticBody3D.new()
	sb.name = "ShoreIce"
	sb.set_meta("surface", "ice")
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	cs.shape = shape
	sb.add_child(cs)
	sb.add_child(_mi("Mesh", st.commit(), rim_m))
	_own(sb, g)


## The Big Thaw's pieces: the valve on the central platform, the three
## heater stations round the shore, the walkways under the water, the frozen
## ramp to the Lodge Terrace; the kicker on the north shore.
func _basin_event(g0: Node) -> void:
	var g := _group("BigThaw", g0)
	# The central valve (it can't be hurt till the heaters are on).
	var v := _tp("CentralValve", "valve", Vector3(POND_C.x, 0, POND_C.y), Vector3(1.8, 2.8, 1.8), 1.4, g, {"hp": 1000000.0, "effect": "", "debris": 12, "debris_color": Color(0.35, 0.55, 0.85), "debris_size": 0.5})
	v.set_meta("surface", "metal")
	v.add_to_group("pr_valve", true)
	var pipe := _mat(Color(0.25, 0.42, 0.62), 0.5, 0.5)
	v.add_child(_mi("Base", _box(Vector3(1.8, 0.5, 1.8)), steel, Transform3D(Basis.IDENTITY, Vector3(0, 0.25, 0))))
	v.add_child(_mi("Pipe", _cyl(0.38, 2.0, -1.0, 12), pipe, Transform3D(Basis.IDENTITY, Vector3(0, 1.4, 0))))
	var wheel := TorusMesh.new()
	wheel.inner_radius = 0.75
	wheel.outer_radius = 0.95
	v.add_child(_mi("Wheel", wheel, red, Transform3D(Basis.IDENTITY, Vector3(0, 2.5, 0))))
	for k in 3:
		v.add_child(_mi("Spoke", _box(Vector3(1.7, 0.1, 0.1)), red, Transform3D(Basis(Vector3.UP, PI * k / 3.0), Vector3(0, 2.5, 0))))
	v.add_child(_mi("Glow", _cyl(0.42, 0.3, -1.0, 12), _mat(Color(0.35, 0.75, 1.0), 0.3, 0.0, 2.0), Transform3D(Basis.IDENTITY, Vector3(0, 0.75, 0))))
	_label("CENTRAL VALVE", Vector3(POND_C.x, 3.4, POND_C.y), Vector3(0, 0, 1), 40, Color(0.75, 0.9, 1.0), g)
	# Pipes from the valve out under the ice to the stations (looks).
	# The heater stations: a cabinet, a cover (break it), the switch.
	var stations := [Vector2(113, -27.5), Vector2(72, 30), Vector2(141.5, -6)]
	for k in 3:
		var c: Vector2 = stations[k]
		var to := (POND_C - c).normalized()
		var yaw := atan2(to.x, to.y)
		var b := Basis(Vector3.UP, yaw)
		var p := _g(c.x, c.y)
		_solid_box("HeaterCabinet%d" % (k + 1), Vector3(1.8, 2.4, 0.9), Transform3D(b, p + b * Vector3(0, 1.2, -0.45)), _mat(Color(0.35, 0.37, 0.4), 0.5, 0.6), g, "metal")
		_own(_mi("HeaterStripe", _box(Vector3(1.82, 0.25, 0.92)), yellow, Transform3D(b, p + b * Vector3(0, 2.2, -0.45))), g)
		_label("HEATER %d" % (k + 1), p + b * Vector3(0, 2.75, 0.05), Vector3(to.x, 0, to.y), 26, Color(1.0, 0.85, 0.3), g)
		var sw := _tp("HeaterSwitch%d" % (k + 1), "heater_switch", p + b * Vector3(0, 0.3, 0.3), Vector3(0.9, 1.4, 0.5), 0.6, g, {"hp": 1.0, "ram_damage": 10.0, "effect": "keep", "debris": 3, "debris_color": Color(0.9, 0.2, 0.15), "debris_size": 0.2}, b)
		sw.set_meta("surface", "metal")
		sw.set_meta("station", k)
		sw.add_child(_mi("Plate", _box(Vector3(0.9, 1.0, 0.1)), steel, Transform3D(Basis.IDENTITY, Vector3(0, 0.6, -0.2))))
		var lever := _mi("Lever", _box(Vector3(0.18, 0.9, 0.18)), red, Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 0.9, 0.05)))
		sw.add_child(lever)
		sw.add_child(_mi("Lamp", _box(Vector3(0.3, 0.3, 0.12)), _mat(Color(0.35, 0.75, 1.0), 0.3, 0.0, 2.0), Transform3D(Basis.IDENTITY, Vector3(0.3, 1.25, -0.12))))
		sw.add_to_group("pr_heater_switch", true)
		var cov := _tp("HeaterCover%d" % (k + 1), "cover", p + b * Vector3(0, 0.0, 1.0), Vector3(2.0, 2.2, 0.3), 1.2, g, {"hp": 50.0, "effect": "", "debris": 8, "debris_color": Color(0.95, 0.75, 0.15), "debris_size": 0.35}, b)
		cov.set_meta("surface", "metal")
		cov.set_meta("station", k)
		cov.add_child(_mi("Cover", _box(Vector3(2.0, 2.2, 0.3)), _mat(Color(0.95, 0.72, 0.12), 0.5, 0.4), Transform3D(Basis.IDENTITY, Vector3(0, 1.1, 0))))
		for s in 3:
			cov.add_child(_mi("Stripe", _box(Vector3(2.02, 0.22, 0.32)), black, Transform3D(Basis(Vector3.BACK, 0.6), Vector3(-0.5 + s * 0.5, 1.1, 0))))
		cov.add_to_group("pr_cover", true)
	# The concealed maintenance walkways (under the water till the thaw).
	var grate := _mat(Color(0.3, 0.33, 0.36), 0.45, 0.8)
	var walks := [["WalkN", Rect2(95.5, -18.5, 5, 15)], ["WalkW", _crect(-3, 0, -2, 0)], ["WalkE", _crect(2, 0, 3, 0)]]
	for w: Array in walks:
		var r: Rect2 = w[1]
		var sb := StaticBody3D.new()
		sb.name = w[0]
		sb.set_meta("surface", "metal")
		sb.set_meta("rect", r)
		sb.position = Vector3(r.get_center().x, -3.6, r.get_center().y)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(r.size.x, 0.6, r.size.y)
		cs.shape = bs
		cs.position.y = -0.3
		sb.add_child(cs)
		sb.add_child(_mi("Deck", _box(Vector3(r.size.x - 0.05, 0.6, r.size.y - 0.05)), grate, Transform3D(Basis.IDENTITY, Vector3(0, -0.3, 0))))
		var along_x := r.size.x >= r.size.y
		for s: float in [-1.0, 1.0]:
			var off := Vector3(0, 0.02, s * (r.size.y * 0.5 - 0.2)) if along_x else Vector3(s * (r.size.x * 0.5 - 0.2), 0.02, 0)
			sb.add_child(_mi("Stripe", _box(Vector3(r.size.x - 0.2, 0.05, 0.25) if along_x else Vector3(0.25, 0.05, r.size.y - 0.2)), yellow, Transform3D(Basis.IDENTITY, off)))
		sb.collision_layer = 0
		sb.add_to_group("pr_walkway", true)
		_own(sb, g)
	# The frozen ramp up to the Lodge Terrace (rises in the thaw).
	var ramp := _ramp("FrozenRamp", Vector3(73, 0.02, -21.0), Vector3(73, TERR_Y + 0.05, -40.0), 5.0, ice_bridge, g, "ice", 1.5)
	ramp.collision_layer = 0
	ramp.visible = false
	ramp.add_to_group("pr_thaw_ramp", true)
	# A snowboard kicker on the north shore, out over the ice.
	var kb := Vector3(106, 0.02, -27.5)
	var kt := Vector3(106, 1.7, -21.5)
	_ramp("BasinKicker", kb, kt, 4.0, _mat(Color(0.15, 0.45, 0.9), 0.4), g, "wood", 1.0)
	for s: float in [-1.0, 1.0]:
		_part(_box(Vector3(0.12, 0.08, 6.2)), orange, Transform3D(Basis(Vector3.RIGHT, -atan2(1.7, 6.0)), (kb + kt) * 0.5 + Vector3(s * 1.9, 0.1, 0)))
	_run_sign("KickerSign", _g(110.0, -30.0), Vector3(0, 0, 1), "park", g)


func _frozen_door_look(door: Node3D, size: Vector3) -> void:
	door.set_meta("surface", "metal")
	door.add_child(_mi("Door", _box(size), _mat(Color(0.5, 0.62, 0.72), 0.5, 0.5), Transform3D(Basis.IDENTITY, Vector3(0, size.y * 0.5, 0))))
	door.add_child(_mi("Frost", _box(Vector3(size.x * 0.9, size.y * 0.8, 0.05)), _mat(Color(0.85, 0.95, 1.0, 0.6), 0.3, 0.0, 0.4), Transform3D(Basis.IDENTITY, Vector3(0, size.y * 0.5, size.z * 0.5 + 0.02))))
	for k in 4:
		door.add_child(_mi("Icicle", _cyl(0.1, 0.6, 0.0, 6), _mat(Color(0.8, 0.93, 1.0, 0.85), 0.2), Transform3D(Basis(Vector3.RIGHT, PI), Vector3(-size.x * 0.35 + k * size.x * 0.23, size.y - 0.3, size.z * 0.5 + 0.05))))


# ================================================================ the Lodge Terrace
func _terrace(g0: Node) -> void:
	var g := _group("LodgeTerrace", g0)
	var r := TERR
	_floor("TerraceDeck", r, TERR_Y, planks, g, "wood", 0.5)
	for x: float in [64.5, 69.0, 77.0, 81.5]:
		for z: float in [-49.5, -40.5]:
			var gy := _gy(x, z)
			_solid_cyl("TerracePost", 0.25, TERR_Y - 0.5 - gy + 0.3, Vector3(x, (TERR_Y - 0.5 + gy - 0.3) * 0.5, z), _timber(1), g)
	# The way up: a ramp from the west.
	var foot := Vector3(49, _gy(49.0, -45.0) + 0.02, -45)
	_ramp("TerraceRamp", foot, Vector3(r.position.x + 0.1, TERR_Y + 0.05, -45), 5.0, planks, g, "wood", 1.2)
	# Rails (the east ones break: a way off).
	var rail := _timber(2)
	_solid_box("TerraceRailN", Vector3(SHED.position.x - r.position.x, 1.0, 0.3), Transform3D(Basis.IDENTITY, Vector3((r.position.x + SHED.position.x) * 0.5, TERR_Y + 0.5, r.position.y + 0.15)), rail, g, "wood")
	_solid_box("TerraceRailW", Vector3(0.3, 1.0, 2.5), Transform3D(Basis.IDENTITY, Vector3(r.position.x + 0.15, TERR_Y + 0.5, -48.75)), rail, g, "wood")
	_solid_box("TerraceRailW", Vector3(0.3, 1.0, 2.5), Transform3D(Basis.IDENTITY, Vector3(r.position.x + 0.15, TERR_Y + 0.5, -41.25)), rail, g, "wood")
	for z: float in [-43.75, -41.25]:
		_fence_prop(Vector3(r.end.x - 0.15, TERR_Y, z), PI * 0.5, 2.5, g)
	var l := _label("LODGE TERRACE", Vector3(r.position.x + 0.2, TERR_Y + 1.6, -45), Vector3(-1, 0, 0), 48, Color(1.0, 0.9, 0.7), g)
	l.outline_size = 10
	_light("TerraceLamp", Vector3(70, TERR_Y + 3.5, -45), Color(1.0, 0.78, 0.5), 1.2, 12.0, g)
	# The workshop: walls, a roof, the frozen door; inside, the winterized
	# RC car under frost (and, once you've brought its parts, its name).
	var s := SHED
	var y := TERR_Y
	var wall := _tex_mat(Color(0.5, 0.36, 0.24), "planks", 0.3, 0.85)
	_solid_box("ShedW", Vector3(0.4, 3.4, s.size.y), Transform3D(Basis.IDENTITY, Vector3(s.position.x + 0.2, y + 1.7, s.get_center().y)), wall, g, "wood")
	_solid_box("ShedE", Vector3(0.4, 3.4, s.size.y), Transform3D(Basis.IDENTITY, Vector3(s.end.x - 0.2, y + 1.7, s.get_center().y)), wall, g, "wood")
	_solid_box("ShedN", Vector3(s.size.x, 3.4, 0.4), Transform3D(Basis.IDENTITY, Vector3(s.get_center().x, y + 1.7, s.position.y + 0.2)), wall, g, "wood")
	_solid_box("ShedS", Vector3(1.2, 3.4, 0.4), Transform3D(Basis.IDENTITY, Vector3(s.position.x + 0.6, y + 1.7, s.end.y - 0.2)), wall, g, "wood")
	_solid_box("ShedS", Vector3(1.2, 3.4, 0.4), Transform3D(Basis.IDENTITY, Vector3(s.end.x - 0.6, y + 1.7, s.end.y - 0.2)), wall, g, "wood")
	_solid_box("ShedLintel", Vector3(3.6, 1.4, 0.4), Transform3D(Basis.IDENTITY, Vector3(s.get_center().x, y + 2.7, s.end.y - 0.2)), wall, g, "wood")
	_solid_box("ShedRoof", Vector3(s.size.x + 0.8, 0.3, s.size.y + 0.8), Transform3D(Basis.IDENTITY, Vector3(s.get_center().x, y + 3.55, s.get_center().y)), _timber(0), g, "wood")
	_own(_mi("ShedSnow", _box(Vector3(s.size.x + 0.9, 0.35, s.size.y + 0.9)), snow_m, Transform3D(Basis.IDENTITY, Vector3(s.get_center().x, y + 3.85, s.get_center().y))), g)
	_own(_mi("ShedSign", _box(Vector3(3.6, 0.6, 0.08)), yellow, Transform3D(Basis.IDENTITY, Vector3(s.get_center().x, y + 3.15, s.end.y + 0.02))), g)
	_label("MAINTENANCE WORKSHOP", Vector3(s.get_center().x, y + 3.15, s.end.y + 0.08), Vector3(0, 0, 1), 20, Color(0.1, 0.1, 0.1), g)
	var door := _tp("WorkshopDoor", "door", Vector3(s.get_center().x, y, s.end.y - 0.2), Vector3(3.6, 2.0, 0.3), 1.8, g, {"hp": 45.0, "effect": "", "debris": 10, "debris_color": Color(0.7, 0.85, 0.95), "debris_size": 0.4})
	_frozen_door_look(door, Vector3(3.6, 2.0, 0.3))
	door.add_to_group("pr_workshop_door", true)
	# The winterized RC car (frosted), its missing bits plain to see.
	var rc := _group("FrostbiteShell", g)
	var frosty := _mat(Color(0.78, 0.86, 0.95), 0.6, 0.3)
	_own(_mi("Body", _box(Vector3(1.5, 0.55, 2.4)), frosty, Transform3D(Basis.IDENTITY, Vector3(s.get_center().x, y + 0.6, s.position.y + 1.8))), rc)
	_own(_mi("Cab", _box(Vector3(1.1, 0.4, 1.1)), _mat(Color(0.3, 0.4, 0.5, 0.7), 0.2), Transform3D(Basis.IDENTITY, Vector3(s.get_center().x, y + 1.05, s.position.y + 1.9))), rc)
	for wx: float in [-0.85, 0.85]:
		_own(_mi("Axle", _box(Vector3(0.1, 0.1, 0.1)), black, Transform3D(Basis.IDENTITY, Vector3(s.get_center().x + wx, y + 0.35, s.position.y + 1.0))), rc)
	var prize := _group("FrostbitePrize", g)
	prize.visible = false
	prize.add_to_group("pr_workshop_prize", true)
	for wx: float in [-0.85, 0.85]:
		for wz: float in [1.0, 2.6]:
			_own(_mi("Tire", _cyl(0.38, 0.3, -1.0, 12), _mat(Color(0.08, 0.08, 0.09), 0.8), Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(s.get_center().x + wx, y + 0.38, s.position.y + wz))), prize)
	_label("FROSTBITE", Vector3(s.get_center().x, y + 2.2, s.position.y + 1.8), Vector3(0, 0, 1), 56, Color(0.6, 0.9, 1.0), prize)
	_light("ShedLamp", Vector3(s.get_center().x, y + 2.9, s.get_center().y), Color(0.7, 0.85, 1.0), 0.9, 6.0, g)
	# Apres-ski: picnic tables, benches, heaters, chairs (lodge furniture).
	# (Clear: the way in from the ramp, the frozen ramp's top at x 70.5..75.5
	# along the south edge, the way to the workshop door.)
	var furn := [["table", Vector3(68.5, y, -48.6), Vector3(2.6, 1.0, 1.6)], ["table", Vector3(72.0, y, -48.6), Vector3(2.6, 1.0, 1.6)], ["table", Vector3(67.2, y, -41.2), Vector3(2.6, 1.0, 1.6)],
		["bench", Vector3(68.5, y, -47.2), Vector3(2.4, 0.6, 0.6)], ["bench", Vector3(72.0, y, -47.2), Vector3(2.4, 0.6, 0.6)],
		["heater", Vector3(65.2, y, -49.2), Vector3(0.8, 2.6, 0.8)], ["heater", Vector3(80.9, y, -40.9), Vector3(0.8, 2.6, 0.8)],
		["chair", Vector3(69.6, y, -40.9), Vector3(0.9, 1.2, 0.9)], ["chair", Vector3(79.0, y, -40.9), Vector3(0.9, 1.2, 0.9)], ["chair", Vector3(74.0, y, -46.6), Vector3(0.9, 1.2, 0.9)]]
	var wood := _tex_mat(Color(0.62, 0.45, 0.28), "planks", 0.35, 0.85)
	for f: Array in furn:
		var p: Vector3 = f[1]
		var sz: Vector3 = f[2]
		var tp := _tp("Furniture%d" % _nth("furniture"), "furniture", p, sz, maxf(sz.x, sz.z) * 0.6, g, {"hp": 18.0, "ram_damage": 3.0, "debris": 8, "debris_color": Color(0.62, 0.45, 0.28), "debris_size": 0.55})
		match str(f[0]):
			"table":
				tp.add_child(_mi("Top", _box(Vector3(sz.x, 0.12, sz.z * 0.6)), wood, Transform3D(Basis.IDENTITY, Vector3(0, sz.y - 0.06, 0))))
				for sx: float in [-1.0, 1.0]:
					tp.add_child(_mi("Leg", _box(Vector3(0.12, sz.y, sz.z)), wood, Transform3D(Basis(Vector3.RIGHT, 0.0), Vector3(sx * sz.x * 0.38, sz.y * 0.5, 0))))
				tp.add_child(_mi("Snow", _box(Vector3(sz.x * 0.9, 0.08, sz.z * 0.5)), snow_m, Transform3D(Basis.IDENTITY, Vector3(0, sz.y + 0.04, 0))))
			"bench":
				tp.add_child(_mi("Seat", _box(Vector3(sz.x, 0.1, sz.z)), wood, Transform3D(Basis.IDENTITY, Vector3(0, sz.y - 0.05, 0))))
				for sx: float in [-1.0, 1.0]:
					tp.add_child(_mi("Leg", _box(Vector3(0.1, sz.y, sz.z)), wood, Transform3D(Basis.IDENTITY, Vector3(sx * sz.x * 0.4, sz.y * 0.5, 0))))
			"heater":
				tp.set_meta("surface", "metal")
				tp.add_child(_mi("Pole", _cyl(0.1, sz.y, -1.0, 8), steel, Transform3D(Basis.IDENTITY, Vector3(0, sz.y * 0.5, 0))))
				tp.add_child(_mi("Base", _cyl(0.4, 0.2, -1.0, 10), steel, Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0))))
				tp.add_child(_mi("Hood", _cyl(0.2, 0.3, 0.75, 12), steel, Transform3D(Basis.IDENTITY, Vector3(0, sz.y, 0))))
				tp.add_child(_mi("Flame", _cyl(0.18, 0.4, -1.0, 8), amber, Transform3D(Basis.IDENTITY, Vector3(0, sz.y - 0.35, 0))))
			"chair":
				tp.add_child(_mi("Seat", _box(Vector3(sz.x, 0.1, sz.z)), wood, Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0))))
				tp.add_child(_mi("Back", _box(Vector3(sz.x, 0.7, 0.1)), wood, Transform3D(Basis.IDENTITY, Vector3(0, 0.85, -sz.z * 0.45))))
				for sx: float in [-1.0, 1.0]:
					tp.add_child(_mi("Leg", _box(Vector3(0.08, 0.5, sz.z)), wood, Transform3D(Basis.IDENTITY, Vector3(sx * sz.x * 0.42, 0.25, 0))))
	_crate(Vector3(77.0, y, -41.0), g)


## A breakable wooden fence section `length` long (along local x).
func _fence_prop(at: Vector3, yaw: float, length: float, parent: Node, basis := Basis()) -> StaticBody3D:
	var b := basis if basis != Basis() else Basis(Vector3.UP, yaw)
	var f := _tp("Fence%d" % _nth("fence"), "fence", at, Vector3(length, 1.5, 0.35), length * 0.5, parent, {"hp": 25.0, "ram_damage": 3.0, "debris": 7, "debris_color": Color(0.55, 0.38, 0.22), "debris_size": 0.6}, b)
	var wood := _timber(1)
	for x: float in [-length * 0.5 + 0.15, length * 0.5 - 0.15]:
		f.add_child(_mi("Post", _box(Vector3(0.25, 1.6, 0.25)), wood, Transform3D(Basis.IDENTITY, Vector3(x, 0.8, 0))))
	for hy: float in [0.65, 1.25]:
		f.add_child(_mi("Rail", _box(Vector3(length, 0.18, 0.12)), wood, Transform3D(Basis.IDENTITY, Vector3(0, hy, 0))))
	f.add_child(_mi("Snow", _box(Vector3(length, 0.12, 0.3)), snow_m, Transform3D(Basis.IDENTITY, Vector3(0, 1.4, 0))))
	return f


## A wooden supply crate (breaks into a weapon or health box, mostly).
func _crate(at: Vector3, parent: Node, basis := Basis.IDENTITY) -> void:
	var c := _tp("Crate%d" % _nth("crate"), "crate", at, Vector3(1.8, 1.6, 1.8), 1.1, parent, {"hp": 20.0, "ram_damage": 2.5, "drop": "random", "drop_chance": 0.85, "debris": 8, "debris_color": Color(0.62, 0.46, 0.28), "debris_size": 0.55}, basis)
	var wood := _tex_mat(Color(0.66, 0.5, 0.3), "planks", 0.4, 0.9)
	c.add_child(_mi("Box", _box(Vector3(1.8, 1.6, 1.8)), wood, Transform3D(Basis.IDENTITY, Vector3(0, 0.8, 0))))
	for s: float in [-1.0, 1.0]:
		c.add_child(_mi("Band", _box(Vector3(1.84, 0.16, 0.16)), _timber(1), Transform3D(Basis(Vector3.RIGHT, s * 0.73), Vector3(0, 0.8, 0.9 * s))))
	c.add_child(_mi("Snow", _box(Vector3(1.7, 0.12, 1.7)), snow_m, Transform3D(Basis.IDENTITY, Vector3(0, 1.66, 0))))


# ================================================================ Tube Town
func _tube_town(g0: Node) -> void:
	var g := _group("TubeTown", g0)
	var top := _gy(START.get_center().x, START.get_center().y)
	# The starting platform (low, chamfered: drive over it), the hatch in it.
	var plat := _curb("StartPlatform", Vector3(START.get_center().x, top - 0.05, START.get_center().y), 0.0, Vector3(START.size.x, 0.5, START.size.y), planks, g, 0.6)
	plat.set_meta("surface", "wood")
	var hatch := _mi("Hatch", _box(Vector3(2.6, 0.06, 2.6)), _mat(Color(0.3, 0.32, 0.35), 0.5, 0.6), Transform3D(Basis.IDENTITY, Vector3(-159.0, top + 0.47, -50.0)))
	hatch.add_to_group("pr_hatch", true)
	_own(hatch, g)
	for k in 4:
		_own(_mi("HatchStripe", _box(Vector3(0.3, 0.07, 2.6)), yellow if k % 2 == 0 else black, Transform3D(Basis.IDENTITY, Vector3(-0.9 + k * 0.6, 0.0, 0))), hatch)
	var l := _label("TUBE TOWN", Vector3(-156.5, top + 4.4, -50), Vector3(1, 0, 0), 64, Color(1.0, 0.85, 0.3), g)
	l.outline_size = 12
	for z: float in [-56.5, -43.5]:
		_solid_cyl("TubeArchPost", 0.25, 5.0, Vector3(-156.5, top + 2.0, z), _timber(0), g)
	_own(_mi("TubeArch", _box(Vector3(0.3, 1.0, 13.6)), orange, Transform3D(Basis.IDENTITY, Vector3(-156.5, top + 4.4, -50))), g)
	# The lanes: black ice down the fall line, orange flags between them.
	var black_ice := _ice_mat(Color(0.05, 0.1, 0.16), Color(0.35, 0.5, 0.65), 0.05)
	for z: float in LANES:
		_drape("Lane%d" % _nth("lane"), _strip_rows([Vector3(-156, 0, z), Vector3(-124, 0, z)], 3.4, 1.5, 1.7), 0.09, black_ice, g, "ice")
	for z: float in [-53.0, -49.0]:
		var x := -154.0
		while x < -124.0:
			if not ((x > -145.0 and x < -139.0) or (x > -135.0 and x < -129.0)):
				var p := _g(x, z)
				_part(_cyl(0.07, 1.6, -1.0, 6), orange, Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.8))
			x += 3.0
	# Lane dividers that break (fences).
	for c: Vector2 in [Vector2(-142, -53), Vector2(-142, -49), Vector2(-132, -53), Vector2(-132, -49)]:
		var pitch := atan2(_gy(c.x + 2.0, c.y) - _gy(c.x - 2.0, c.y), 4.0)
		_fence_prop(_g(c.x, c.y, -0.05), 0.0, 4.0, g, Basis(Vector3.BACK, pitch))
	# The tubing conveyor back up (the level's script carries you on it).
	_drape("TubeBelt", _strip_rows([Vector3(-156, 0, BELT_Z), Vector3(-121, 0, BELT_Z)], 2.6, 1.5, 1.3), 0.1, _mat(Color(0.1, 0.1, 0.11), 0.85), g, "metal")
	for s: float in [-1.0, 1.0]:
		var x := -155.0
		while x < -121.0:
			var p := _g(x, BELT_Z + s * 1.45)
			_part(_box(Vector3(1.6, 0.1, 0.12)), yellow, Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.14))
			x += 2.5
	for x: float in [-121.0, -156.0]:
		var p := _g(x, BELT_Z)
		_own(_mi("BeltDrum", _cyl(0.5, 3.0, -1.0, 12), steel, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), p + Vector3(0, 0.15, 0))), g)
	_sfx_loop("BeltHum", "res://assets/sfx/mill_loop.wav", _g(-138.0, BELT_Z, 1.0), -20.0, 8.0, g)
	# The snow tubes (five with a yellow star).
	var tubes := [[Vector2(-160, -55), false], [Vector2(-160, -45.5), false], [Vector2(-146, -55), true], [Vector2(-142, -51), false], [Vector2(-138, -47), true],
		[Vector2(-134, -55), false], [Vector2(-130, -51), true], [Vector2(-127, -47), false], [Vector2(-121, -55.5), true], [Vector2(-118.8, -51.5), false],
		[Vector2(-123.2, -51.5), false], [Vector2(-152, -59.5), true]]
	var cols := [Color(0.95, 0.25, 0.25), Color(0.2, 0.55, 0.95), Color(0.98, 0.6, 0.1), Color(0.3, 0.8, 0.45)]
	for t: Array in tubes:
		var c: Vector2 = t[0]
		var star: bool = t[1]
		var n := _nth("tube")
		var on_plat := START.has_point(c)
		var at := Vector3(c.x, top + 0.45, c.y) if on_plat else _g(c.x, c.y, -0.05)
		var tp := _tp("SnowTube%d" % n, "tube", at, Vector3(2.6, 0.9, 2.6), 1.4, g, {"hp": 14.0, "ram_damage": 2.5, "debris": 8, "debris_color": cols[n % cols.size()], "debris_size": 0.5}, Basis.IDENTITY if on_plat else _tilt(c.x, c.y))
		tp.set_meta("surface", "rubber")
		var tm := TorusMesh.new()
		tm.inner_radius = 0.55
		tm.outer_radius = 1.3
		tm.rings = 20
		tm.ring_segments = 10
		tp.add_child(_mi("Tube", tm, _mat(cols[n % cols.size()], 0.45, 0.1), Transform3D(Basis.from_scale(Vector3(1, 1.2, 1)), Vector3(0, 0.45, 0))))
		tp.add_child(_mi("Bottom", _cyl(0.6, 0.06, -1.0, 12), _mat(Color(0.15, 0.15, 0.16), 0.8), Transform3D(Basis.IDENTITY, Vector3(0, 0.2, 0))))
		if star:
			tp.add_child(_mi("Star", _cyl(0.32, 0.06, -1.0, 5), _mat(Color(1.0, 0.85, 0.1), 0.4, 0.0, 1.4), Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, 0.3), Vector3(0, 0.62, 1.05))))
			tp.add_child(_mi("Star", _cyl(0.32, 0.06, -1.0, 5), _mat(Color(1.0, 0.85, 0.1), 0.4, 0.0, 1.4), Transform3D(Basis.IDENTITY, Vector3(0, 0.98, 0.85))))
			tp.add_to_group("pr_star_tube", true)
		tp.add_to_group("pr_tube", true)
	# Ski racks on the starting platform, warning signs, crates.
	for z: float in [-54.0, -46.0]:
		_ski_rack(Vector3(START.position.x + 0.6, top + 0.45, z), PI * 0.5, g)
	_ice_sign(_g(-157.5, -59.8), Vector3(1, 0, 0), g)
	_ice_sign(_g(-157.5, -39.6), Vector3(1, 0, 0), g)
	for c: Vector2 in [Vector2(-150, -62.5), Vector2(-136, -61.5)]:
		_crate(_g(c.x, c.y, -0.05), g, _tilt(c.x, c.y))
	_drape("TubeDrift", _blob_rows(Vector2(-150, -40.5), 2.0, 61), 0.1, _mat(Color(0.99, 0.995, 1.0), 1.0), g, "powder")


## A ski rack (breakable): a timber frame with skis leaning on it.
func _ski_rack(at: Vector3, yaw: float, parent: Node) -> void:
	var b := Basis(Vector3.UP, yaw)
	var r := _tp("SkiRack%d" % _nth("ski_rack"), "ski_rack", at, Vector3(3.6, 1.7, 1.0), 1.8, parent, {"hp": 22.0, "ram_damage": 3.0, "debris": 5, "debris_color": Color(0.55, 0.38, 0.22), "debris_size": 0.5}, b)
	var wood := _timber(1)
	r.add_child(_mi("Rail", _box(Vector3(3.6, 0.18, 0.2)), wood, Transform3D(Basis.IDENTITY, Vector3(0, 1.4, 0))))
	for x: float in [-1.6, 1.6]:
		r.add_child(_mi("Leg", _box(Vector3(0.18, 1.5, 0.9)), wood, Transform3D(Basis.IDENTITY, Vector3(x, 0.75, 0))))
	for j in 5:
		r.add_child(_mi("Ski", _box(Vector3(0.12, 2.6, 0.08)), cols_ski(j + _tn["ski_rack"]), Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(-1.2 + j * 0.6, 1.25, 0.25))))
	r.add_to_group("pr_rack", true)


## An ice warning sign (breakable: it comes down across the way).
func _ice_sign(at: Vector3, facing: Vector3, parent: Node) -> void:
	var f := Vector3(facing.x, 0, facing.z).normalized()
	var b := Basis(Vector3.UP, atan2(f.x, f.z))
	var s := _tp("IceWarnSign%d" % _nth("sign"), "sign", at, Vector3(0.5, 4.2, 0.5), 1.4, parent, {"hp": 16.0, "ram_damage": 3.0, "effect": "keep", "debris": 4, "debris_color": Color(0.98, 0.78, 0.12), "debris_size": 0.35}, b)
	s.add_child(_mi("Post", _cyl(0.12, 4.0, -1.0, 8), _timber(1), Transform3D(Basis.IDENTITY, Vector3(0, 2.0, 0))))
	s.add_child(_mi("Board", _box(Vector3(2.4, 1.7, 0.1)), yellow, Transform3D(Basis.IDENTITY, Vector3(0, 3.4, 0.1))))
	s.add_child(_mi("Bar", _box(Vector3(0.25, 1.0, 0.12)), black, Transform3D(Basis.IDENTITY, Vector3(0, 3.5, 0.12))))
	var l := Label3D.new()
	l.text = "THIN ICE"
	l.font_size = 40
	l.pixel_size = 0.012
	l.outline_size = 0
	l.modulate = Color(0.1, 0.1, 0.1)
	l.position = Vector3(0, 2.75, 0.17)
	s.add_child(l)
	s.add_to_group("pr_sign", true)


# ================================================================ Snow Cannon Alley
func _alley(g0: Node) -> void:
	var g := _group("SnowCannonAlley", g0)
	# The cannons, both sides, blowing across (three with blue lights).
	var cans := [[Vector2(66, 48.5), -1.0, false], [Vector2(70, 37.5), 1.0, false], [Vector2(76, 48.5), -1.0, false], [Vector2(86, 37.5), 1.0, true],
		[Vector2(92, 48.5), -1.0, true], [Vector2(102, 37.5), 1.0, false], [Vector2(108, 48.5), -1.0, true], [Vector2(114, 37.5), 1.0, false]]
	for c: Array in cans:
		var at: Vector2 = c[0]
		var face := Vector3(0, 0, float(c[1]))
		var p := _g(at.x, at.y)
		var n := _nth("cannon")
		var cn := _tp("SnowCannon%d" % n, "snow_cannon", p, Vector3(1.6, 5.6, 1.6), 1.6, g, {"hp": 45.0, "effect": "", "debris": 10, "debris_color": Color(0.9, 0.9, 0.86), "debris_size": 0.5}, Basis(Vector3.UP, 0.0 if face.z > 0.0 else PI))
		cn.set_meta("surface", "metal")
		cn.set_meta("face", face)
		cn.set_meta("blue", bool(c[2]))
		cn.add_child(_mi("Mast", _cyl(0.2, 4.4, -1.0, 8), steel, Transform3D(Basis.IDENTITY, Vector3(0, 2.2, 0))))
		cn.add_child(_mi("Base", _box(Vector3(1.6, 0.5, 1.6)), steel, Transform3D(Basis.IDENTITY, Vector3(0, 0.25, 0))))
		var fb := Basis(Vector3.RIGHT, 0.35 + PI * 0.5)
		cn.add_child(_mi("Fan", _cyl(0.95, 1.9, 0.75, 14), _mat(Color(0.9, 0.9, 0.86), 0.5, 0.3), Transform3D(fb, Vector3(0, 4.6, 0.3))))
		cn.add_child(_mi("Ring", _cyl(1.0, 0.22, -1.0, 14), red, Transform3D(fb, Vector3(0, 4.25, -0.5))))
		if bool(c[2]):
			cn.add_child(_mi("BlueLight", _box(Vector3(0.45, 0.45, 0.45)), blue_glow, Transform3D(Basis.IDENTITY, Vector3(0, 5.7, 0))))
			var lt := OmniLight3D.new()
			lt.name = "Blue"
			lt.light_color = Color(0.35, 0.7, 1.0)
			lt.light_energy = 1.6
			lt.omni_range = 7.0
			lt.position = Vector3(0, 5.8, 0)
			cn.add_child(lt)
		cn.add_to_group("pr_cannon", true)
	# The snowmaking generator at the west end (the Blizzard).
	var gp := _g(59.0, 44.0)
	var gen := _tp("SnowGenerator", "generator", gp, Vector3(6.0, 3.8, 7.5), 4.0, g, {"hp": 170.0, "effect": "", "debris": 16, "debris_color": Color(0.85, 0.75, 0.2), "debris_size": 0.8})
	gen.set_meta("surface", "metal")
	gen.add_child(_mi("Body", _box(Vector3(6.0, 3.2, 7.5)), _mat(Color(0.86, 0.7, 0.16), 0.5, 0.4), Transform3D(Basis.IDENTITY, Vector3(0, 1.8, 0))))
	gen.add_child(_mi("Skid", _box(Vector3(6.4, 0.4, 7.9)), steel, Transform3D(Basis.IDENTITY, Vector3(0, 0.2, 0))))
	for k in 6:
		gen.add_child(_mi("Grille", _box(Vector3(0.1, 2.0, 0.12)), black, Transform3D(Basis.IDENTITY, Vector3(3.02, 1.8, -2.5 + k * 1.0))))
	for z: float in [-2.0, 2.0]:
		gen.add_child(_mi("Stack", _cyl(0.25, 1.6, -1.0, 8), black, Transform3D(Basis.IDENTITY, Vector3(-1.5, 4.0, z))))
	gen.add_child(_mi("Panel", _box(Vector3(0.1, 1.2, 1.6)), _mat(Color(0.2, 0.22, 0.25), 0.4), Transform3D(Basis.IDENTITY, Vector3(3.05, 2.4, 2.6))))
	gen.add_child(_mi("Warn", _box(Vector3(0.12, 0.5, 0.5)), _mat(Color(1.0, 0.3, 0.15), 0.4, 0.0, 2.0), Transform3D(Basis.IDENTITY, Vector3(3.08, 2.9, 2.0))))
	var gl := Label3D.new()
	gl.text = "SNOWMAKING\nGENERATOR"
	gl.font_size = 44
	gl.pixel_size = 0.016
	gl.outline_size = 0
	gl.modulate = Color(0.1, 0.1, 0.1)
	gl.position = Vector3(3.08, 2.0, -1.0)
	gl.rotation.y = PI * 0.5
	gen.add_child(gl)
	gen.add_to_group("pr_generator", true)
	_sfx_loop("GenHum", "res://assets/sfx/hum_loop.wav", gp + Vector3(0, 2, 0), -12.0, 12.0, g)
	var l := _label("SNOW CANNON ALLEY", Vector3(64, 7.0, 37.6), Vector3(0, 0, 1), 60, Color(0.7, 0.9, 1.0), g)
	l.outline_size = 12
	_solid_cyl("AlleySignPost", 0.2, 7.5, Vector3(58.5, 3.75, 37.6), steel, g)
	_solid_cyl("AlleySignPost", 0.2, 7.5, Vector3(69.5, 3.75, 37.6), steel, g)
	for c: Vector2 in [Vector2(81, 38.6), Vector2(100, 48.2)]:
		_crate(_g(c.x, c.y), g)
	_drape("AlleyDrift", _blob_rows(Vector2(96, 43), 2.4, 62), 0.1, _mat(Color(0.99, 0.995, 1.0), 1.0), g, "powder")


## The service tunnel at the alley's east end: up a ramp into a culvert,
## the flooded gap (the blue cannons freeze it), the hidden chamber.
func _tunnel(g0: Node) -> void:
	var g := _group("ServiceTunnel", g0)
	var gb := _gy(132.0, TUN_Z)
	var fy := gb + 2.0                               # the tunnel's floor
	var ry := fy + 4.0                               # its roof
	var x0: float = TUN_X[1]
	var xg0: float = TUN_X[2]
	var xg1: float = TUN_X[3]
	var x1: float = TUN_X[4]
	var zw0 := TUN_Z - 2.2
	var zw1 := TUN_Z + 2.2
	_ramp("TunnelRamp", Vector3(TUN_X[0], _gy(TUN_X[0], TUN_Z) + 0.02, TUN_Z), Vector3(x0, fy, TUN_Z), 4.4, concrete, g, "concrete", 1.0)
	var b0 := gb - 1.0
	var solid := func(n: String, x_a: float, x_b: float, z_a: float, z_b: float, y_a: float, y_b: float, m: Material) -> void:
		_solid_box(n, Vector3(x_b - x_a, y_b - y_a, z_b - z_a), Transform3D(Basis.IDENTITY, Vector3((x_a + x_b) * 0.5, (y_a + y_b) * 0.5, (z_a + z_b) * 0.5)), m, g, "concrete")
	solid.call("TunnelEntry", x0, xg0, zw0, zw1, b0, fy, concrete)
	solid.call("TunnelChamberFloor", xg1, x1, TUN_Z - 4.5, TUN_Z + 4.5, b0, fy, concrete)
	solid.call("TunnelBlockS", x0, xg1, TUN_Z - 4.5, zw0, b0, ry, concrete)
	solid.call("TunnelBlockN", x0, xg1, zw1, TUN_Z + 4.5, b0, ry, concrete)
	solid.call("ChamberWallS", xg1, x1, TUN_Z - 5.1, TUN_Z - 4.5, b0, ry, concrete)
	solid.call("ChamberWallN", xg1, x1, TUN_Z + 4.5, TUN_Z + 5.1, b0, ry, concrete)
	solid.call("ChamberWallE", x1, x1 + 0.6, TUN_Z - 5.1, TUN_Z + 5.1, b0, ry, concrete)
	solid.call("TunnelRoof", x0, x1 + 0.6, TUN_Z - 5.1, TUN_Z + 5.1, ry, ry + 0.6, concrete)
	_own(_mi("TunnelSnow", _box(Vector3(x1 + 0.9 - x0, 0.5, 10.6)), snow_m, Transform3D(Basis.IDENTITY, Vector3((x0 + x1 + 0.6) * 0.5, ry + 0.85, TUN_Z))), g)
	var drift := PackedVector3Array([Vector3(x0 - 0.2, gb - 0.2, TUN_Z - 5.4), Vector3(x0 - 0.2, gb - 0.2, TUN_Z + 5.4), Vector3(x1 + 1.0, gb - 0.2, TUN_Z - 5.4), Vector3(x1 + 1.0, gb - 0.2, TUN_Z + 5.4),
		Vector3(x0 + 2.0, ry + 1.3, TUN_Z - 3.0), Vector3(x0 + 2.0, ry + 1.3, TUN_Z + 3.0), Vector3(x1 - 1.0, ry + 1.6, TUN_Z), Vector3(x0 + 4.0, ry + 0.6, TUN_Z + 5.4), Vector3(x0 + 4.0, ry + 0.6, TUN_Z - 5.4)])
	_own(_mi("TunnelMound", _hull_mesh(drift), snow_dark), g)
	_own(_mi("TunnelSign", _box(Vector3(0.1, 0.7, 4.2)), yellow, Transform3D(Basis.IDENTITY, Vector3(x0 - 0.05, ry - 0.5, TUN_Z))), g)
	_label("SERVICE TUNNEL", Vector3(x0 - 0.12, ry - 0.5, TUN_Z), Vector3(-1, 0, 0), 30, Color(0.1, 0.1, 0.1), g)
	# The flooded gap: dark water flowing, through it you're back where
	# you were (a hazard like any drop), unless it's frozen.
	var wm := _mat(Color(0.05, 0.16, 0.24, 0.92), 0.05, 0.3)
	_own(_mi("TunnelWater", _box(Vector3(xg1 - xg0, 0.1, zw1 - zw0)), wm, Transform3D(Basis.IDENTITY, Vector3((xg0 + xg1) * 0.5, fy - 0.9, TUN_Z))), g)
	var flow := Weapons.puffs(Color(0.8, 0.9, 1.0, 0.5), 30, 1.0, 0.4)
	flow.name = "TunnelFlow"
	flow.direction = Vector3(-1, 0.3, 0)
	flow.spread = 20.0
	flow.initial_velocity_min = 2.0
	flow.initial_velocity_max = 4.0
	flow.gravity = Vector3(0, -2, 0)
	flow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flow.emission_box_extents = Vector3((xg1 - xg0) * 0.4, 0.1, (zw1 - zw0) * 0.4)
	flow.position = Vector3((xg0 + xg1) * 0.5, fy - 0.8, TUN_Z)
	flow.add_to_group("pr_tunnel_flow", true)
	_own(flow, g)
	flow.emitting = true
	_hazard("TunnelFlood", "lethal", Vector3((xg0 + xg1) * 0.5, gb + 0.7, TUN_Z), Vector3((xg1 - xg0) * 0.5, 0.7, (zw1 - zw0) * 0.5), g)
	_sfx_loop("TunnelWaterLoop", "res://assets/sfx/river_loop.ogg", Vector3((xg0 + xg1) * 0.5, fy, TUN_Z), -12.0, 8.0, g)
	var plug := StaticBody3D.new()
	plug.name = "TunnelIce"
	plug.set_meta("surface", "ice")
	plug.position = Vector3((xg0 + xg1) * 0.5, fy, TUN_Z)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(xg1 - xg0 + 0.1, 1.2, zw1 - zw0)
	cs.shape = bs
	cs.position.y = -0.6
	plug.add_child(cs)
	plug.add_child(_mi("Ice", _box(Vector3(xg1 - xg0 + 0.1, 1.2, zw1 - zw0)), glow_ice, Transform3D(Basis.IDENTITY, Vector3(0, -0.6, 0))))
	plug.collision_layer = 0
	plug.visible = false
	plug.add_to_group("pr_tunnel_ice", true)
	_own(plug, g)
	_light("TunnelLamp", Vector3((x0 + xg0) * 0.5, ry - 0.8, TUN_Z), Color(1.0, 0.8, 0.55), 0.9, 8.0, g)
	_light("ChamberLamp", Vector3((xg1 + x1) * 0.5, ry - 0.8, TUN_Z), Color(0.45, 0.75, 1.0), 1.6, 10.0, g)
	_own(_mi("ChamberFrost", _box(Vector3(0.1, 3.0, 8.0)), _mat(Color(0.8, 0.93, 1.0, 0.7), 0.3, 0.0, 0.6), Transform3D(Basis.IDENTITY, Vector3(x1 - 0.05, fy + 1.8, TUN_Z))), g)


# ================================================================ Lift Ticket to Nowhere
func _lift_ticket(g0: Node) -> void:
	var g := _group("LiftCrossing", g0)
	# The control room (the east shore): walls, a roof, the vent grille, the
	# three switches inside.
	var h := HUT
	var gh := _gy(h.get_center().x, h.get_center().y)
	var wall := _tex_mat(Color(0.55, 0.57, 0.6), "stone", 0.2, 0.8)
	var b0 := gh - 1.0
	var hh := gh + 3.4
	var box := func(n: String, x_a: float, x_b: float, z_a: float, z_b: float, y_a: float, y_b: float) -> void:
		_solid_box(n, Vector3(x_b - x_a, y_b - y_a, z_b - z_a), Transform3D(Basis.IDENTITY, Vector3((x_a + x_b) * 0.5, (y_a + y_b) * 0.5, (z_a + z_b) * 0.5)), wall, g, "concrete")
	var zc := h.get_center().y
	box.call("HutW", h.position.x, h.position.x + 0.4, h.position.y, zc - 1.3, b0, hh)
	box.call("HutW", h.position.x, h.position.x + 0.4, zc + 1.3, h.end.y, b0, hh)
	box.call("HutVentLintel", h.position.x, h.position.x + 0.4, zc - 1.3, zc + 1.3, gh + 1.75, hh)
	box.call("HutE", h.end.x - 0.4, h.end.x, h.position.y, h.end.y, b0, hh)
	box.call("HutN", h.position.x, h.end.x, h.position.y, h.position.y + 0.4, b0, hh)
	box.call("HutS", h.position.x, h.end.x, h.end.y - 0.4, h.end.y, b0, hh)
	_solid_box("HutRoof", Vector3(h.size.x + 0.6, 0.3, h.size.y + 0.6), Transform3D(Basis.IDENTITY, Vector3(h.get_center().x, hh + 0.15, zc)), steel, g, "metal")
	_own(_mi("HutSnow", _box(Vector3(h.size.x + 0.7, 0.35, h.size.y + 0.7)), snow_m, Transform3D(Basis.IDENTITY, Vector3(h.get_center().x, hh + 0.45, zc))), g)
	_own(_mi("HutDoor", _box(Vector3(1.6, 2.6, 0.1)), _mat(Color(0.6, 0.15, 0.12), 0.5, 0.3), Transform3D(Basis.IDENTITY, Vector3(h.get_center().x, gh + 1.3, h.end.y + 0.05))), g)
	_own(_mi("HutLock", _box(Vector3(0.4, 0.4, 0.15)), _mat(Color(0.9, 0.75, 0.1), 0.4, 0.6), Transform3D(Basis.IDENTITY, Vector3(h.get_center().x + 0.5, gh + 1.3, h.end.y + 0.12))), g)
	_own(_mi("HutSign", _box(Vector3(0.08, 0.7, 3.6)), yellow, Transform3D(Basis.IDENTITY, Vector3(h.position.x - 0.05, gh + 2.55, zc))), g)
	_label("LIFT CONTROL", Vector3(h.position.x - 0.1, gh + 2.55, zc), Vector3(-1, 0, 0), 30, Color(0.1, 0.1, 0.1), g)
	_light("HutLamp", Vector3(h.get_center().x, hh - 0.6, zc), Color(1.0, 0.85, 0.6), 1.0, 7.0, g)
	var grille := _tp("VentGrille", "grille", Vector3(h.position.x + 0.2, gh, zc), Vector3(0.3, 1.75, 2.6), 1.4, g, {"hp": 24.0, "ram_damage": 3.0, "effect": "", "debris": 8, "debris_color": Color(0.5, 0.52, 0.55), "debris_size": 0.3})
	grille.set_meta("surface", "metal")
	for k in 7:
		grille.add_child(_mi("Slat", _box(Vector3(0.12, 0.12, 2.5)), _mat(Color(0.45, 0.47, 0.5), 0.5, 0.7), Transform3D(Basis(Vector3.BACK, 0.4), Vector3(0, 0.2 + k * 0.23, 0))))
	grille.add_child(_mi("Frame", _box(Vector3(0.2, 1.75, 0.15)), steel, Transform3D(Basis.IDENTITY, Vector3(0, 0.87, -1.25))))
	grille.add_child(_mi("Frame", _box(Vector3(0.2, 1.75, 0.15)), steel, Transform3D(Basis.IDENTITY, Vector3(0, 0.87, 1.25))))
	grille.add_child(_mi("Bent", _box(Vector3(0.1, 0.5, 0.9)), black, Transform3D(Basis(Vector3.UP, 0.4), Vector3(-0.15, 0.4, 0.6))))
	grille.add_to_group("pr_grille", true)
	for k in 3:
		var sw := _tp("LiftSwitch%d" % (k + 1), "lift_switch", Vector3(h.end.x - 0.75, gh, zc - 2.0 + k * 2.0), Vector3(0.5, 1.4, 0.7), 0.5, g, {"hp": 1.0, "ram_damage": 10.0, "effect": "keep", "debris": 3, "debris_color": Color(0.9, 0.2, 0.15), "debris_size": 0.2})
		sw.set_meta("surface", "metal")
		sw.add_child(_mi("Box", _box(Vector3(0.4, 1.0, 0.7)), _mat(Color(0.3, 0.32, 0.35), 0.5, 0.6), Transform3D(Basis.IDENTITY, Vector3(0.05, 0.5, 0))))
		sw.add_child(_mi("Lever", _box(Vector3(0.14, 0.8, 0.14)), red, Transform3D(Basis(Vector3.BACK, 0.5), Vector3(-0.2, 1.2, 0))))
		sw.add_child(_mi("Lamp", _box(Vector3(0.1, 0.22, 0.22)), _mat(Color(1.0, 0.2, 0.15), 0.3, 0.0, 2.0), Transform3D(Basis.IDENTITY, Vector3(-0.17, 0.85, 0.2))))
		sw.add_to_group("pr_lift_switch", true)
	# The loading pad and the maintenance basket waiting on it.
	var gp := _gy(PAD.x, PAD.y)
	var pad_top := gp + 0.35
	_curb("LoadingPad", Vector3(PAD.x, gp - 0.05, PAD.y), 0.0, Vector3(6.0, 0.4, 6.0), concrete, g, 0.45)
	var basket := AnimatableBody3D.new()
	basket.name = "LiftBasket"
	basket.sync_to_physics = false
	basket.position = Vector3(PAD.x, pad_top + 0.1, PAD.y)
	basket.set_meta("surface", "metal")
	basket.set_meta("dock", basket.position)
	var bcs := CollisionShape3D.new()
	var bbs := BoxShape3D.new()
	bbs.size = Vector3(3.4, 0.2, 3.4)
	bcs.shape = bbs
	bcs.position.y = -0.1
	basket.add_child(bcs)
	var cage := _mat(Color(0.95, 0.72, 0.12), 0.5, 0.4)
	basket.add_child(_mi("Floor", _box(Vector3(3.4, 0.2, 3.4)), _mat(Color(0.3, 0.32, 0.35), 0.5, 0.7), Transform3D(Basis.IDENTITY, Vector3(0, -0.1, 0))))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			basket.add_child(_mi("Post", _box(Vector3(0.12, 2.4, 0.12)), cage, Transform3D(Basis.IDENTITY, Vector3(sx * 1.6, 1.2, sz * 1.6))))
	for sz: float in [-1.0, 1.0]:
		basket.add_child(_mi("Rail", _box(Vector3(3.3, 0.1, 0.1)), cage, Transform3D(Basis.IDENTITY, Vector3(0, 0.8, sz * 1.6))))
		basket.add_child(_mi("Top", _box(Vector3(3.3, 0.12, 0.12)), cage, Transform3D(Basis.IDENTITY, Vector3(0, 2.4, sz * 1.6))))
	basket.add_child(_mi("Hanger", _box(Vector3(0.15, 1.6, 0.15)), steel, Transform3D(Basis.IDENTITY, Vector3(0, 3.2, 0))))
	basket.add_child(_mi("Grip", _box(Vector3(0.8, 0.4, 0.5)), black, Transform3D(Basis.IDENTITY, Vector3(0, 4.0, 0))))
	basket.add_child(_mi("Lamp", _box(Vector3(0.3, 0.3, 0.3)), _mat(Color(1.0, 0.2, 0.15), 0.3, 0.0, 2.2), Transform3D(Basis.IDENTITY, Vector3(1.6, 2.6, 1.6))))
	basket.add_to_group("pr_basket", true)
	_own(basket, g)
	_label("MAINTENANCE BASKET", Vector3(PAD.x + 3.1, pad_top + 2.0, PAD.y), Vector3(1, 0, 0), 24, Color(1.0, 0.85, 0.3), g)
	# The cable: a tower on the shore, one on the hidden platform.
	var t1 := _g(PAD.x + 6.0, PAD.y)
	_solid_cyl("LiftTowerE", 0.4, CABLE_Y + 1.0 - t1.y, Vector3(t1.x, (t1.y + CABLE_Y + 1.0) * 0.5, t1.z), _mat(Color(0.36, 0.38, 0.42), 0.5, 0.6), g)
	_own(_mi("LiftArmE", _box(Vector3(1.0, 0.5, 3.0)), steel, Transform3D(Basis.IDENTITY, Vector3(t1.x, CABLE_Y + 0.8, t1.z))), g)
	_own(_mi("LiftWheelE", _cyl(0.9, 0.3, -1.0, 16), black, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(t1.x - 0.6, CABLE_Y + 0.3, t1.z))), g)
	var tw := Vector3(PLAT.position.x + 1.0, PLAT_Y, PAD.y)
	_solid_cyl("LiftTowerW", 0.35, CABLE_Y + 1.0 - PLAT_Y, Vector3(tw.x, (PLAT_Y + CABLE_Y + 1.0) * 0.5, tw.z), _mat(Color(0.36, 0.38, 0.42), 0.5, 0.6), g)
	_own(_mi("LiftArmW", _box(Vector3(1.0, 0.5, 3.0)), steel, Transform3D(Basis.IDENTITY, Vector3(tw.x, CABLE_Y + 0.8, tw.z))), g)
	var cab := _mat(Color(0.08, 0.08, 0.09), 0.5, 0.6)
	_beam(Vector3(t1.x - 0.6, CABLE_Y + 0.3, t1.z), Vector3(tw.x, CABLE_Y + 0.3, tw.z), 0.07, cab, 6)
	_beam(Vector3(t1.x - 0.6, CABLE_Y - 0.1, t1.z), Vector3(t1.x - 4.0, pad_top + 4.2, t1.z), 0.05, cab, 6)
	# The hidden maintenance platform (west shore, high): no way up but the basket.
	var pr := PLAT
	_floor("MaintPlatform", pr, PLAT_Y, _mat(Color(0.3, 0.33, 0.36), 0.45, 0.8), g, "metal", 0.6)
	for x: float in [pr.position.x + 0.4, pr.end.x - 0.4]:
		for z: float in [pr.position.y + 0.4, pr.end.y - 0.4]:
			var gy := _gy(x, z)
			_solid_cyl("MaintLeg", 0.3, PLAT_Y - 0.6 - gy + 0.5, Vector3(x, (PLAT_Y - 0.6 + gy - 0.5) * 0.5, z), steel, g)
	var rail := _mat(Color(0.95, 0.72, 0.12), 0.5, 0.4)
	_solid_box("MaintRailN", Vector3(pr.size.x, 0.9, 0.25), Transform3D(Basis.IDENTITY, Vector3(pr.get_center().x, PLAT_Y + 0.45, pr.position.y + 0.12)), rail, g, "metal")
	_solid_box("MaintRailS", Vector3(pr.size.x, 0.9, 0.25), Transform3D(Basis.IDENTITY, Vector3(pr.get_center().x, PLAT_Y + 0.45, pr.end.y - 0.12)), rail, g, "metal")
	_solid_box("MaintRailW", Vector3(0.25, 0.9, pr.size.y), Transform3D(Basis.IDENTITY, Vector3(pr.position.x + 0.12, PLAT_Y + 0.45, pr.get_center().y)), rail, g, "metal")
	_light("MaintLamp", Vector3(pr.get_center().x, PLAT_Y + 3.0, pr.get_center().y), Color(1.0, 0.85, 0.6), 1.0, 9.0, g)
	# Lift control panels (two at the pad, the summit and base terminals,
	# the lift ridge's platforms) and the support fixtures on four towers.
	var panels := [_g(132.0, -17.0), _g(140.2, -9.0), _g(-166.5, -9.5), _g(5.5, -12.5),
		Vector3(-108.0, _crest(-112.0) + 4.25, RIDGE_Z - 10.5 - 3.0), Vector3(-56.0, _crest(-60.0) + 4.25, RIDGE_Z + 10.5 + 3.0)]
	for p: Vector3 in panels:
		var pn := _tp("LiftPanel%d" % _nth("panel"), "lift_panel", p, Vector3(0.9, 1.6, 0.6), 0.8, g, {"hp": 30.0, "ram_damage": 3.0, "effect": "sparks", "debris": 6, "debris_color": Color(0.4, 0.42, 0.45), "debris_size": 0.3})
		pn.set_meta("surface", "metal")
		pn.add_child(_mi("Box", _box(Vector3(0.9, 1.3, 0.5)), _mat(Color(0.35, 0.37, 0.4), 0.5, 0.6), Transform3D(Basis.IDENTITY, Vector3(0, 0.95, 0))))
		pn.add_child(_mi("Leg", _box(Vector3(0.2, 0.3, 0.2)), steel, Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 0))))
		for k in 3:
			pn.add_child(_mi("Button", _box(Vector3(0.16, 0.16, 0.06)), [red, yellow, _mat(Color(0.2, 0.8, 0.3), 0.4, 0.0, 1.4)][k], Transform3D(Basis.IDENTITY, Vector3(-0.25 + k * 0.25, 1.2, 0.27))))
		pn.add_to_group("pr_lift_panel", true)
	for x: float in [-122.0, -100.0, -80.0, -58.0]:
		var p := _g(x + 2.1, RIDGE_Z - 3.0)
		var fx := _tp("LiftFixture%d" % _nth("fixture"), "lift_fixture", p, Vector3(1.2, 2.2, 1.6), 1.0, g, {"hp": 40.0, "explosive_only": true, "effect": "sparks", "drop": "weapon", "debris": 8, "debris_color": Color(0.36, 0.38, 0.42), "debris_size": 0.4}, _tilt(p.x, p.z))
		fx.set_meta("surface", "metal")
		fx.add_child(_mi("Brace", _box(Vector3(0.3, 2.2, 0.3)), steel, Transform3D(Basis(Vector3.BACK, -0.4), Vector3(-0.2, 1.0, -0.5))))
		fx.add_child(_mi("Brace", _box(Vector3(0.3, 2.2, 0.3)), steel, Transform3D(Basis(Vector3.BACK, -0.4), Vector3(-0.2, 1.0, 0.5))))
		fx.add_child(_mi("Clamp", _box(Vector3(1.0, 0.5, 1.5)), yellow, Transform3D(Basis.IDENTITY, Vector3(0.1, 0.25, 0))))
		fx.add_to_group("pr_fixture", true)


# ================================================================ around the resort
func _resort_breakables(g0: Node) -> void:
	var g := _group("ResortBreakables", g0)
	# Summit: snow fences, ski racks, crates, snowmobiles (two explode).
	_fence_prop(_g(-178.0, -74.0), 0.0, 4.0, g)
	_fence_prop(_g(-160.0, -72.0), 0.0, 4.0, g)
	_fence_prop(_g(-186.0, -50.0), PI * 0.5, 4.0, g)
	_fence_prop(_g(-186.0, 0.0), PI * 0.5, 4.0, g)
	for p: Vector2 in [Vector2(-168, -21), Vector2(-172.5, -21)]:
		_ski_rack(_g(p.x, p.y), 0.0, g)
	_ski_rack(_g(-165.0, -14.5), PI * 0.5, g)
	for p: Vector2 in [Vector2(-170, -50), Vector2(-165, -6)]:
		_crate(_g(p.x, p.y), g)
	_snowmobile(_g(-186.0, -14.0), 0.2, true, g)
	_snowmobile(_g(-186.0, -22.5), -0.1, true, g)
	# The base: ski racks by the huts, snowmobile trailers by the garage.
	for r: Array in [[Vector2(30, 18), 0.0], [Vector2(44, 40), 0.0], [Vector2(26, 30), PI * 0.5], [Vector2(34, 52), 0.0], [Vector2(56, 18), PI * 0.5]]:
		var c: Vector2 = r[0]
		_ski_rack(_g(c.x, c.y), r[1], g)
	_snowmobile(_g(122.0, -63.0), 0.3, true, g)
	_snowmobile(_g(134.0, -63.0), -0.2, false, g)
	_snowmobile(_g(36.0, 44.0), 1.2, false, g)
	_snowmobile(_g(42.0, 45.5), 1.5, false, g)
	# The basin's shore: fences, warning signs, crates.
	_fence_prop(_g(56.0, -2.0), PI * 0.5, 4.0, g)
	_fence_prop(_g(56.0, 10.0), PI * 0.5, 4.0, g)
	_fence_prop(_g(138.0, 18.0), PI * 0.5, 4.0, g)
	_fence_prop(_g(132.0, -26.0), 0.0, 4.0, g)
	for p: Vector2 in [Vector2(134.4, 20.5), Vector2(98, 37.0), Vector2(61.6, 20.5), Vector2(64, -21), Vector2(98, -28.8), Vector2(132, -20)]:
		var to := Vector3(POND_C.x - p.x, 0, POND_C.y - p.y)
		_ice_sign(_g(p.x, p.y), -to, g)
	for p: Vector2 in [Vector2(62, 30), Vector2(134, 26), Vector2(88, -28)]:
		_crate(_g(p.x, p.y), g)
	# The lift ridge and the terrain park: crates.
	for p: Vector2 in [Vector2(-100, 6.5), Vector2(-48, -10), Vector2(-70, 30), Vector2(-46, 74)]:
		_crate(_g(p.x, p.y, -0.05), g, _tilt(p.x, p.y))
	# Icicles: under the lodge's front eave, the pump house, the control
	# room, the tunnel mouth, the patrol hut's porch.
	var spots := [Vector3(22, 6.9, -59.6), Vector3(36, 6.9, -59.6), Vector3(50, 6.9, -59.6), Vector3(58, 6.9, -59.6),
		Vector3(94, 5.6, -35.1), Vector3(102, 5.6, -35.1),
		Vector3(144.8, _gy(146.0, -24.0) + 3.25, HUT.end.y + 0.25), Vector3(147.4, _gy(146.0, -24.0) + 3.25, HUT.end.y + 0.25),
		Vector3(TUN_X[1] - 0.4, _gy(132.0, TUN_Z) + 5.6, TUN_Z - 1.4), Vector3(TUN_X[1] - 0.4, _gy(132.0, TUN_Z) + 5.6, TUN_Z + 1.4),
		Vector3(-163.0, TOP + 4.0, -33.4), Vector3(-163.0, TOP + 4.0, -26.6)]
	var ice := _mat(Color(0.8, 0.93, 1.0, 0.85), 0.15, 0.0, 0.3)
	for p: Vector3 in spots:
		var ic := _tp("Icicles%d" % _nth("icicle"), "icicle", p + Vector3.DOWN * 1.4, Vector3(1.0, 1.4, 0.6), 0.8, g, {"hp": 6.0, "effect": "", "debris": 6, "debris_color": Color(0.8, 0.93, 1.0), "debris_size": 0.25})
		ic.set_meta("surface", "ice")
		for k in 4:
			var ln := rng.randf_range(0.7, 1.4)
			ic.add_child(_mi("Icicle", _cyl(0.12, ln, 0.0, 6), ice, Transform3D(Basis(Vector3.RIGHT, PI), Vector3(-0.36 + k * 0.24, 1.4 - ln * 0.5, 0))))
		ic.add_to_group("pr_icicle", true)


## A snowmobile (or its trailer): `boom` ones go up when they break, the
## others go flying when hit.
func _snowmobile(at: Vector3, yaw: float, boom: bool, parent: Node) -> void:
	var b := Basis(Vector3.UP, yaw)
	var s := _tp("Snowmobile%d" % _nth("snowmobile"), "snowmobile", at, Vector3(1.4, 1.2, 3.0), 1.4, parent, {"hp": 30.0 if boom else 1.0, "ram_damage": 2.0, "effect": "" if boom else "fly", "debris": 10, "debris_color": Color(0.82, 0.12, 0.1), "debris_size": 0.45}, b)
	s.set_meta("surface", "metal")
	s.set_meta("boom", boom)
	var body_m := _mat(Color(0.82, 0.12, 0.1) if boom else Color(0.15, 0.4, 0.85), 0.5, 0.3)
	s.add_child(_mi("Body", _box(Vector3(1.2, 0.6, 2.2)), body_m, Transform3D(Basis.IDENTITY, Vector3(0, 0.6, -0.2))))
	s.add_child(_mi("Seat", _box(Vector3(0.8, 0.3, 1.0)), black, Transform3D(Basis.IDENTITY, Vector3(0, 1.05, 0.4))))
	s.add_child(_mi("Screen", _box(Vector3(0.9, 0.5, 0.08)), _mat(Color(0.2, 0.25, 0.3, 0.7), 0.1), Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 1.1, -0.9))))
	for sx: float in [-1.0, 1.0]:
		s.add_child(_mi("Ski", _box(Vector3(0.12, 0.08, 1.6)), black, Transform3D(Basis.IDENTITY, Vector3(sx * 0.5, 0.05, -1.0))))
	s.add_child(_mi("Track", _box(Vector3(0.9, 0.35, 1.6)), black, Transform3D(Basis.IDENTITY, Vector3(0, 0.2, 0.6))))
	if boom:
		s.add_child(_mi("Fuel", _cyl(0.22, 0.6, -1.0, 8), _mat(Color(0.9, 0.6, 0.1), 0.5), Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 0.95, 1.2))))
	s.add_to_group("pr_snowmobile", true)


# ================================================================ the Blizzard's snow
## Snowdrifts that pile up in the storm (slow, powder) and the snowbanks it
## leaves in the alley (solid): hidden till then.
func _storm_snow(g0: Node) -> void:
	var g := _group("StormSnow", g0)
	var powder := _mat(Color(0.99, 0.995, 1.0), 1.0)
	var k := 0
	for d: Vector3 in [Vector3(80, 43, 3.5), Vector3(106, 43.5, 3.2), Vector3(-134, -51, 4.0), Vector3(88, -31, 3.5), Vector3(-30, 84, 4.5), Vector3(70, 64, 4.0)]:
		k += 1
		var sb := _drape("StormDrift%d" % k, _blob_rows(Vector2(d.x, d.y), d.z, 70 + k), 0.14, powder, g, "powder") as StaticBody3D
		sb.collision_layer = 0
		sb.visible = false
		sb.add_to_group("pr_storm_drift", true)
	for bk: Array in [[Rect2(82, 37.0, 5, 3.6), 1.3], [Rect2(97, 43.6, 5, 5.0), 1.3]]:
		var r: Rect2 = bk[0]
		var hgt: float = bk[1]
		var gy := _gy(r.get_center().x, r.get_center().y)
		var pts := PackedVector3Array([Vector3(-r.size.x * 0.5, -0.5, -r.size.y * 0.5), Vector3(r.size.x * 0.5, -0.5, -r.size.y * 0.5), Vector3(-r.size.x * 0.5, -0.5, r.size.y * 0.5), Vector3(r.size.x * 0.5, -0.5, r.size.y * 0.5),
			Vector3(-r.size.x * 0.25, hgt, -r.size.y * 0.15), Vector3(r.size.x * 0.25, hgt, -r.size.y * 0.15), Vector3(-r.size.x * 0.2, hgt * 0.9, r.size.y * 0.2), Vector3(r.size.x * 0.3, hgt * 0.85, r.size.y * 0.2)])
		var bb := _hull_body("StormBank%d" % (k + 1), pts, Transform3D(Basis.IDENTITY, Vector3(r.get_center().x, gy, r.get_center().y)), snow_m, g, "snow")
		bb.collision_layer = 0
		bb.visible = false
		bb.add_to_group("pr_storm_bank", true)
		k += 1


# ================================================================ the finds
func _finds(g0: Node) -> void:
	var g := _group("Finds", g0)
	var fy := _gy(132.0, TUN_Z) + 2.0
	_find("AbsoluteZero", "absolute_zero", Vector3(136.6, fy, TUN_Z), g)
	_item("FullHealthTunnel", "full_health", 1, Vector3(137.6, fy, TUN_Z + 3.0), g)
	var top := _gy(START.get_center().x, START.get_center().y)
	_find("SnowballEffect", "snowball", Vector3(-159.0, top + 0.45, -50.0), g, true)
	_item("Plate6", "plate", 6, Vector3(PLAT.position.x + 3.0, PLAT_Y, PLAT.position.y + 2.5), g)
	_find("PowerCache", "power", Vector3(PLAT.position.x + 3.0, PLAT_Y, PLAT.end.y - 2.5), g)
	_find("SnowTires", "tires", _g(-121.0, -52.6), g)
	_find("ThermalBattery", "battery", _g(-184.5, -30.0), g)
	_find("ChassisPlate", "chassis", _g(-69.0, RIDGE_Z - 3.0), g)
	_item("FullHealthPump", "full_health", 1, Vector3(100.5, _gy(100.5, -33.5), -33.5), g, true)


func _find(node_name: String, kind: String, pos: Vector3, parent: Node, hidden := false) -> void:
	var a := Area3D.new()
	a.name = node_name
	a.set_script(load("res://scripts/battle/tour/powder_ridge_find.gd"))
	a.set("kind", kind)
	a.set("hidden_until_shown", hidden)
	a.position = pos
	_own(a, parent)


func _item(node_name: String, kind: String, number: int, pos: Vector3, parent: Node, hidden := false) -> void:
	var a := Area3D.new()
	a.name = node_name
	a.set_script(load("res://scripts/battle/tour/tour_item.gd"))
	a.set("kind", kind)
	a.set("number", number)
	a.set("hidden_until_shown", hidden)
	a.position = pos
	_own(a, parent)


# ================================================================ the AI's routes
func _navs(g0: Node) -> void:
	super._navs(g0)
	var g := g0.get_node("Nav")
	# (The base's east edge route ran where the lift control room stands.)
	var b5 := g.get_node("Nav_b5")
	var l5 := PackedStringArray()
	for l in b5.get_meta("links"):
		if l != "pe":
			l5.append(l)
	b5.set_meta("links", l5)
	(g.get_node("Nav_i1") as Node).set_meta("no_spawn", true)
	var i2 := g.get_node("Nav_i2")
	i2.set_meta("no_spawn", true)
	i2.set_meta("ice_piece", "IceL4")
	# Out across the basin (each point goes when the ice under it does).
	var pts := {
		"ic": [Vector3(98, 0, 4), ["i1", "il1", "il2", "il3", "il4", "il5", "il6"], ""],
		"il1": [Vector3(75.5, 0, 1.5), ["dock", "ib11"], "IceL1"],
		"il2": [Vector3(120.5, 0, 6.5), ["ib8", "ib12"], "IceL2"],
		"il3": [Vector3(90.5, 0, -13.5), ["ib9", "ib11"], "IceL3"],
		"il4": [Vector3(105.5, 0, -13.5), ["ib9", "i2"], "IceL4"],
		"il5": [Vector3(90.5, 0, 21.5), ["ib10"], "IceL5"],
		"il6": [Vector3(105.5, 0, 21.5), ["ib10", "ib12"], "IceL6"],
		"ib8": [Vector3(128, 0, 9), ["ie"], "IceB8"],
		"ib9": [Vector3(98, 0, -16), ["in"], "IceB9"],
		"ib10": [Vector3(98, 0, 24), ["is"], "IceB10"],
		"ib11": [Vector3(83, 0, -6), [], "IceB11"],
		"ib12": [Vector3(113, 0, 14), [], "IceB12"],
		"ie": [Vector3(135, 0, 10), ["pe"], ""],
		"in": [Vector3(98, 0, -27), ["pn1", "pn2"], ""],
		"is": [Vector3(98, 0, 36), ["ps1", "ps2"], ""],
	}
	for id in pts:
		_nav(id, pts[id][0], pts[id][1], g)
		var m := g.get_node("Nav_" + id)
		m.set_meta("no_spawn", true)
		if str(pts[id][2]) != "":
			m.set_meta("ice_piece", pts[id][2])
	# The Lodge Terrace (up its ramp).
	_nav("tr_rf", Vector3(47.5, _gy(47.5, -45.0), -45), ["b2", "deck_f", "tr_w"], g)
	_nav("tr_w", Vector3(66.5, TERR_Y, -45), ["tr_c"], g)
	_nav("tr_c", Vector3(71.5, TERR_Y, -44.5), [], g)
	for id in ["tr_w", "tr_c"]:
		g.get_node("Nav_" + id).set_meta("no_spawn", true)
	# Opened by the Big Thaw: the north walkway, the frozen ramp.
	var later := {
		"iwn": [Vector3(98, 0, -11), ["in", "ic"], "thaw"],
		"fr_b": [Vector3(73, 0.05, -23), ["fr_t", "pn1", "in"], "thaw"],
		"fr_t": [Vector3(73, TERR_Y, -41.5), ["tr_c", "tr_w"], "thaw"],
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
