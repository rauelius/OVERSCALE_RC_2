extends "res://tools/arena_kit.gd"
## Battlesville arena 2: Meshomasic Missile Site, "Riverside Slide" (Rauel's
## Battlesville doc). A decommissioned missile base in a state forest, late
## autumn afternoon, black ice on old concrete:
##   the surface compound: pale concrete pads, red-and-white barriers,
##     olive crates, rusted blast doors as cover, a chain-link fence with
##     broken gaps (barbed wire), brush and pines all round
##   the west and east silos: a 40 m wide pit each, a spiral service ramp
##     down the wall to a shelf at tunnel level, the open shaft in the
##     middle (lethal, glowing hazard edge) crossed by a guarded catwalk
##   the control bunker (north centre): a big ground room (health, the
##     rear-bay spawn), a ramp well down to the tunnels, a flat roof reached
##     by the west ramp, and a ramp on to the radar platform
##   the radar platform (north east): the special charge, two ways up
##     (the bunker roof bridge, the long descent ramp to the east compound)
##   two watchtowers (north west, south east) up collapsed-wall ramps
##   the Riverside Slide (south centre): a steep chute of black ice down into
##     the launch pit, a narrow catwalk over its shaft (misses are wrecks),
##     a landing and the service tunnel back to the junction
##   the tunnels: the junction hall under the centre (weapons, a spawn
##     alcove), tunnels to both silo shelves, the bunker ramp well and the
##     service tunnel with its flooded dip (weapons jam); steam and sparks
## Four protected spawns: west compound, east compound, the bunker's rear
## bay, the tunnel alcove. The doc's 95 x 75 m at about 2.1x: 200 x 156 m.
## Run: godot --headless --path . --script res://tools/build_battle_missile_site.gd

const X0 := -100.0
const X1 := 100.0
const Z0 := -76.0
const Z1 := 80.0
const TUN := -8.0          # tunnels and silo shelves
const PIT := -14.0         # the launch pit floor (the slide's catch)
const ROOF := 7.0          # bunker roof
const RADAR := 10.0        # radar platform
const WS := Vector2(-62, 8)
const ES := Vector2(62, 8)
const R_PIT := 20.0        # silo pit radius
const R_SHAFT := 8.0       # the open shaft in it
const R_IN := 13.0         # the spiral ramp's inner edge (out to the wall)
const LP := Vector2(0, 49) # the launch shaft under the catch catwalk
const R_LP := 10.0
const BUNKER := Rect2(-30, -72, 54, 30)
const HALL := Rect2(-28, -30, 56, 38)
const WELL := Rect2(-26, -52, 32, 8.5)
const CHUTE := Rect2(-8, 12, 16, 26)
const PITR := Rect2(-16, 37, 32, 30)
const SLIDE_Z0 := 12.0
const SLIDE_LEN := 26.0
const TUN_ANGLE := -13.0   # where the west tunnel meets its silo (degrees)

var pad: Material
var wallc: Material
var dark: Material
var shaft_m: Material
var ramp_m: Material
var floor_t: Material
var roof_m: Material
var rust: Material
var steel: Material
var grate: Material
var olive: Material
var yellow: Material
var black: Material
var white: Material
var red: Material
var ice_m: Material
var lamp_m: Material
var grass_m: Material
var dirt_m: Material


func _configure() -> void:
	OUT = "res://scenes/battle/missile_site.tscn"
	TRACK_ID = "battle_missile_site"
	TRACK_NAME = "Meshomasic Missile Site"
	ARENA = true
	USE_TERRAIN = false
	SUN = {"color": Color(1.0, 0.88, 0.72), "energy": 1.0, "rot": Vector3(-26, 230, 0)}
	SKY = {"top": Color(0.42, 0.55, 0.72), "horizon": Color(0.72, 0.77, 0.82), "ground": Color(0.25, 0.25, 0.22)}
	LOOK = {"sky": "table_mountain_2_puresky", "sky_energy": 1.15, "warmth": 0.35, "sun_el": 26.0, "min_sun": 22.0,
		"haze": 0.0011, "saturation": 1.08, "ao": 2.4, "sun_energy": 1.7, "ambient": 0.7, "nature": true}


func _features() -> void:
	var g := _group("MissileSite")
	pad = _tex_mat(Color(0.86, 0.85, 0.8), "asphalt", 0.045, 0.95)
	wallc = _tex_mat(Color(0.78, 0.77, 0.73), "asphalt", 0.07, 0.95)
	dark = _tex_mat(Color(0.6, 0.6, 0.58), "asphalt", 0.08, 0.95)
	shaft_m = _tex_mat(Color(0.3, 0.3, 0.31), "asphalt", 0.08, 0.95)
	ramp_m = _tex_mat(Color(0.8, 0.78, 0.72), "asphalt", 0.06, 0.95)
	floor_t = _tex_mat(Color(0.56, 0.56, 0.56), "asphalt", 0.07, 0.95)
	roof_m = _tex_mat(Color(0.7, 0.71, 0.68), "asphalt", 0.06, 0.95)
	rust = _mat(Color(0.5, 0.25, 0.12), 0.9, 0.35)
	steel = _mat(Color(0.42, 0.44, 0.46), 0.5, 0.7)
	grate = _mat(Color(0.33, 0.35, 0.36), 0.6, 0.7)
	olive = _mat(Color(0.32, 0.35, 0.19), 0.85)
	yellow = _mat(Color(0.98, 0.76, 0.1), 0.6, 0.0, 0.8)
	black = _mat(Color(0.07, 0.07, 0.07), 0.7)
	white = _mat(Color(0.92, 0.92, 0.88), 0.6)
	red = _mat(Color(0.78, 0.13, 0.1), 0.6)
	lamp_m = _mat(Color(1.0, 0.88, 0.62), 0.4, 0.0, 3.0)
	var ice := ShaderMaterial.new()
	ice.shader = load("res://shaders/ice.gdshader")
	ice.set_shader_parameter("deep", Color(0.13, 0.17, 0.22))
	ice.set_shader_parameter("light", Color(0.55, 0.64, 0.72))
	ice.set_shader_parameter("glow", 0.06)
	ice_m = ice
	var lawn := ShaderMaterial.new()
	lawn.shader = load("res://shaders/lawn.gdshader")
	lawn.set_shader_parameter("grass_a", Color(0.52, 0.5, 0.24))
	lawn.set_shader_parameter("grass_b", Color(0.4, 0.4, 0.17))
	lawn.set_shader_parameter("stripe", 0.0)
	grass_m = lawn
	var dirt := ShaderMaterial.new()
	dirt.shader = load("res://shaders/dirt_floor.gdshader")
	dirt.set_shader_parameter("base_color", Color(0.33, 0.27, 0.17))
	dirt.set_shader_parameter("dark_color", Color(0.2, 0.16, 0.1))
	dirt_m = dirt
	_surface(g)
	_silo("WestSilo", WS, 1.0, g)
	_silo("EastSilo", ES, -1.0, g)
	_launch_pit(g)
	_tunnels(g)
	_bunker(g)
	_radar(g)
	_towers(g)
	_props(g)
	_boundary(g)
	_spawns(g)
	_pickups(g)
	_navs(g)
	_manager("BattleManager", "res://scripts/battle/battle_manager.gd", {
		"arena_id": "missile_site", "arena_name": "Meshomasic Missile Site", "arena_title": "Riverside Slide",
		"music_track": "dudleytown", "kill_height": -22.0})


# ================================================================ mesh helpers
## One triangle facing `hint` (flat normal), into the mesh and the collision.
func _tri(st: SurfaceTool, faces: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, hint: Vector3) -> void:
	var n := (c - a).cross(b - a)
	if n.length() < 0.000001:
		return
	var p1 := b
	var p2 := c
	if n.dot(hint) < 0.0:
		p1 = c
		p2 = b
		n = -n
	n = n.normalized()
	for v: Vector3 in [a, p1, p2]:
		st.set_normal(n)
		st.set_uv(Vector2(v.x + v.z, v.y) * 0.25)
		st.add_vertex(v)
	faces.append(a)
	faces.append(p1)
	faces.append(p2)


func _quad(st: SurfaceTool, faces: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3, hint: Vector3) -> void:
	_tri(st, faces, a, b, c, hint)
	_tri(st, faces, a, c, d, hint)


func _mesh_body(node_name: String, st: SurfaceTool, faces: PackedVector3Array, mat: Material, parent: Node, surface := "concrete", collide := true) -> Node3D:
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


func _ang(c: Vector2, deg: float, r: float, y: float) -> Vector3:
	var a := deg_to_rad(deg)
	return Vector3(c.x + cos(a) * r, y, c.y + sin(a) * r)


## A ring band round `c` (x, z) from angle a0 to a1 (degrees), radii r_in to
## r_out, its bottom going yb0 -> yb1 and its top yt0 -> yt1 along the arc
## (a spiral ramp, a rail on it, a wall, a floor ring). `every`/`offset`
## keep only some of the segments (hazard stripes).
func _band(node_name: String, c: Vector2, r_in: float, r_out: float, a0: float, a1: float, yb0: float, yb1: float, yt0: float, yt1: float, mat: Material, parent: Node, surface := "concrete", seg_deg := 6.0, collide := true, every := 1, offset := 0) -> Node3D:
	var n := maxi(1, int(ceil(absf(a1 - a0) / seg_deg)))
	var full := absf(absf(a1 - a0) - 360.0) < 0.01
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	for i in n:
		if every > 1 and i % every != offset:
			continue
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		var q0 := lerpf(a0, a1, t0)
		var q1 := lerpf(a0, a1, t1)
		var b0 := lerpf(yb0, yb1, t0)
		var b1 := lerpf(yb0, yb1, t1)
		var h0 := lerpf(yt0, yt1, t0)
		var h1 := lerpf(yt0, yt1, t1)
		var it0 := _ang(c, q0, r_in, h0)
		var it1 := _ang(c, q1, r_in, h1)
		var ot0 := _ang(c, q0, r_out, h0)
		var ot1 := _ang(c, q1, r_out, h1)
		var ib0 := _ang(c, q0, r_in, b0)
		var ib1 := _ang(c, q1, r_in, b1)
		var ob0 := _ang(c, q0, r_out, b0)
		var ob1 := _ang(c, q1, r_out, b1)
		var mid := (_ang(c, q0, 1.0, 0.0) + _ang(c, q1, 1.0, 0.0)) * 0.5 - Vector3(c.x, 0, c.y)
		_quad(st, faces, it0, ot0, ot1, it1, Vector3.UP)
		_quad(st, faces, ib0, ob0, ob1, ib1, Vector3.DOWN)
		_quad(st, faces, ib0, ib1, it1, it0, -mid)
		_quad(st, faces, ob0, ob1, ot1, ot0, mid)
		if not full or every > 1:
			var tan := (_ang(c, q1, 1.0, 0.0) - _ang(c, q0, 1.0, 0.0)).normalized()
			if i == 0 or every > 1:
				_quad(st, faces, ib0, ob0, ot0, it0, -tan)
			if i == n - 1 or every > 1:
				_quad(st, faces, ib1, ob1, ot1, it1, tan)
	return _mesh_body(node_name, st, faces, mat, parent, surface, collide)


## The same with gaps: `arcs` are the [from, to] pieces that stay.
func _bands(node_name: String, c: Vector2, r_in: float, r_out: float, arcs: Array, y0: float, y1: float, mat: Material, parent: Node, surface := "concrete", seg_deg := 6.0) -> void:
	for a in arcs:
		_band(node_name, c, r_in, r_out, float(a[0]), float(a[1]), y0, y0, y1, y1, mat, parent, surface, seg_deg)


func _ray_rect(c: Vector2, d: Vector2, rect: Rect2) -> Vector2:
	var t := INF
	if d.x > 0.000001:
		t = minf(t, (rect.end.x - c.x) / d.x)
	elif d.x < -0.000001:
		t = minf(t, (rect.position.x - c.x) / d.x)
	if d.y > 0.000001:
		t = minf(t, (rect.end.y - c.y) / d.y)
	elif d.y < -0.000001:
		t = minf(t, (rect.position.y - c.y) / d.y)
	return c + d * t


## A slab filling `rect` with a round hole of radius r at c, top at y.
func _rect_hole(node_name: String, rect: Rect2, c: Vector2, r: float, y: float, thick: float, mat: Material, parent: Node, surface := "concrete", segs := 64) -> Node3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var corners: Array[Vector2] = [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var d0 := Vector2(cos(a0), sin(a0))
		var d1 := Vector2(cos(a1), sin(a1))
		var p0 := c + d0 * r
		var p1 := c + d1 * r
		var poly: Array[Vector2] = [p0, _ray_rect(c, d0, rect)]
		for k in corners:
			var ak := fposmod(atan2(k.y - c.y, k.x - c.x), TAU)
			if ak > a0 and ak < a1:
				poly.append(k)
		poly.append(_ray_rect(c, d1, rect))
		poly.append(p1)
		for j in range(1, poly.size() - 1):
			_tri(st, faces, Vector3(poly[0].x, y, poly[0].y), Vector3(poly[j].x, y, poly[j].y), Vector3(poly[j + 1].x, y, poly[j + 1].y), Vector3.UP)
			_tri(st, faces, Vector3(poly[0].x, y - thick, poly[0].y), Vector3(poly[j].x, y - thick, poly[j].y), Vector3(poly[j + 1].x, y - thick, poly[j + 1].y), Vector3.DOWN)
		_quad(st, faces, Vector3(p0.x, y - thick, p0.y), Vector3(p1.x, y - thick, p1.y), Vector3(p1.x, y, p1.y), Vector3(p0.x, y, p0.y), -Vector3(d0.x + d1.x, 0, d0.y + d1.y))
	return _mesh_body(node_name, st, faces, mat, parent, surface)


## Floor slabs over `outer` leaving out the `holes` (Rect2s): the gaps
## between all the edges make cells, kept cells merge into strips.
func _floor_minus(node_name: String, outer: Rect2, holes: Array, y: float, mat: Material, parent: Node, surface := "concrete", thick := 2.0) -> Array:
	var xs: Array[float] = [outer.position.x, outer.end.x]
	var zs: Array[float] = [outer.position.y, outer.end.y]
	for h: Rect2 in holes:
		for v: float in [h.position.x, h.end.x]:
			if v > outer.position.x and v < outer.end.x and not xs.has(v):
				xs.append(v)
		for v: float in [h.position.y, h.end.y]:
			if v > outer.position.y and v < outer.end.y and not zs.has(v):
				zs.append(v)
	xs.sort()
	zs.sort()
	var rows: Array = []
	for j in zs.size() - 1:
		var start := -1
		for i in xs.size():
			var keep := false
			if i < xs.size() - 1:
				keep = true
				var cp := Vector2((xs[i] + xs[i + 1]) * 0.5, (zs[j] + zs[j + 1]) * 0.5)
				for h: Rect2 in holes:
					if h.has_point(cp):
						keep = false
						break
			if keep and start < 0:
				start = i
			elif not keep and start >= 0:
				rows.append(Rect2(xs[start], zs[j], xs[i] - xs[start], zs[j + 1] - zs[j]))
				start = -1
	# (strips with the same x span one above the other join up)
	var merged: Array = []
	for r: Rect2 in rows:
		var joined := false
		for k in merged.size():
			var m: Rect2 = merged[k]
			if is_equal_approx(m.position.x, r.position.x) and is_equal_approx(m.end.x, r.end.x) and is_equal_approx(m.end.y, r.position.y):
				merged[k] = Rect2(m.position, Vector2(m.size.x, m.size.y + r.size.y))
				joined = true
				break
		if not joined:
			merged.append(r)
	var i2 := 0
	for r: Rect2 in merged:
		_floor("%s%d" % [node_name, i2], r, y, mat, parent, surface, thick)
		i2 += 1
	return merged


## A tunnel along floor points `pts` (world, y = the floor): floor slabs
## and two walls (mitred at the bends) up to `wall_top`. `gaps`: [segment,
## side (+1 = left of the way), t0, t1] openings in a wall.
func _corridor_path(node_name: String, pts: Array, width: float, wall_top: float, floor_mat: Material, wall_mat: Material, parent: Node, gaps: Array = [], lamps := true, wt := 0.8, ft := 1.0) -> void:
	var g := _group(node_name, parent)
	var n := pts.size()
	var hw := width * 0.5
	var segn: Array[Vector2] = []
	for i in n - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var d := Vector2(b.x - a.x, b.z - a.z).normalized()
		segn.append(Vector2(-d.y, d.x))
	var miter: Array[Vector2] = []
	for i in n:
		if i == 0:
			miter.append(segn[0])
		elif i == n - 1:
			miter.append(segn[n - 2])
		else:
			var mm := (segn[i - 1] + segn[i]).normalized()
			miter.append(mm / maxf(mm.dot(segn[i]), 0.3))
	var ofs := func(i: int, w: float) -> Vector3:
		var p: Vector3 = pts[i]
		var m: Vector2 = miter[i]
		return Vector3(p.x + m.x * w, p.y, p.z + m.y * w)
	for i in n - 1:
		var ya: float = (pts[i] as Vector3).y
		var yb: float = (pts[i + 1] as Vector3).y
		var fl := PackedVector3Array()
		for w: float in [hw + wt, -(hw + wt)]:
			var pa: Vector3 = ofs.call(i, w)
			var pb: Vector3 = ofs.call(i + 1, w)
			fl.append_array([pa, pb, pa + Vector3.DOWN * ft, pb + Vector3.DOWN * ft])
		_hull_body("Floor%d" % i, fl, Transform3D.IDENTITY, floor_mat, g, "concrete")
		for s: float in [1.0, -1.0]:
			var pieces: Array = [[0.0, 1.0]]
			for gp in gaps:
				if int(gp[0]) == i and float(gp[1]) == s:
					pieces = [[0.0, float(gp[2])], [float(gp[3]), 1.0]]
			for pc in pieces:
				var t0: float = pc[0]
				var t1: float = pc[1]
				if t1 - t0 < 0.01:
					continue
				var ia: Vector3 = ofs.call(i, s * hw)
				var ib: Vector3 = ofs.call(i + 1, s * hw)
				var oa: Vector3 = ofs.call(i, s * (hw + wt))
				var ob: Vector3 = ofs.call(i + 1, s * (hw + wt))
				var w := PackedVector3Array()
				for p: Vector3 in [ia.lerp(ib, t0), ia.lerp(ib, t1), oa.lerp(ob, t0), oa.lerp(ob, t1)]:
					w.append(Vector3(p.x, p.y - ft, p.z))
					w.append(Vector3(p.x, wall_top, p.z))
				_hull_body("Wall", w, Transform3D.IDENTITY, wall_mat, g, "concrete")
	if not lamps:
		return
	# Strip lamps on the ceiling every ~10 m, a light every other one.
	var k := 0
	for i in n - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var len := Vector2(b.x - a.x, b.z - a.z).length()
		var cnt := maxi(1, int(len / 10.0))
		var yaw := atan2(-(b.x - a.x), -(b.z - a.z))
		for j in cnt:
			var p := a.lerp(b, (j + 0.5) / cnt)
			_own(_mi("Lamp", _box(Vector3(0.5, 0.14, 2.6)), lamp_m, Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, wall_top - 0.08, p.z))), g)
			if k % 2 == 0:
				_light("TunnelLight", Vector3(p.x, wall_top - 1.2, p.z), Color(1.0, 0.8, 0.55), 1.6, 15.0, g)
			k += 1


func _wall(node_name: String, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, mat: Material, parent: Node, surface := "concrete") -> StaticBody3D:
	return _solid_box(node_name, Vector3(x1 - x0, y1 - y0, z1 - z0), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)), mat, parent, surface)


## A collision-only cylinder (for scattered props drawn by _scatter).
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


## W silo angles as they are; the east one is its mirror image.
func _fa(m: float, deg: float) -> float:
	return deg if m > 0.0 else 180.0 - deg


## The spiral ramp's height at angle `deg` (west silo frame).
func _hy(deg: float) -> float:
	if deg <= 180.0:
		return 0.0
	if deg >= 300.0:
		return TUN
	return lerpf(0.0, TUN, (deg - 180.0) / 120.0)


func _slide_y(s: float) -> float:
	# 5 m bends top and bottom, a straight 33 degrees in between: 14 m down.
	var m := 14.0 / 21.0
	if s < 5.0:
		return -m * s * s / 10.0
	if s > 21.0:
		var u := SLIDE_LEN - s
		return PIT + m * u * u / 10.0
	return -m * 2.5 - m * (s - 5.0)


## Lethal boxes filling a round shaft (inscribed, so nothing on its rim
## counts), leaving out a band |x - c.x| < keep (the catwalk along z).
func _shaft_lethal(prefix: String, c: Vector2, r: float, keep: float, y_bot: float, y_top: float, parent: Node) -> void:
	var x0 := keep + 0.5
	var bands := 4
	for s: float in [-1.0, 1.0]:
		for k in bands:
			var a := lerpf(x0, r - 0.4, float(k) / bands)
			var b := lerpf(x0, r - 0.4, float(k + 1) / bands)
			var hz := sqrt(maxf(r * r - b * b, 0.0)) - 0.15
			_hazard("%s%d" % [prefix, k], "lethal", Vector3(c.x + s * (a + b) * 0.5, (y_bot + y_top) * 0.5, c.y), Vector3((b - a) * 0.5, (y_top - y_bot) * 0.5, hz), parent)


## A floodlight on a pole aimed at `target`.
func _floodlight(node_name: String, base: Vector3, height: float, target: Vector3, parent: Node, energy := 3.0) -> void:
	_solid_cyl(node_name + "Pole", 0.25, height, base + Vector3.UP * height * 0.5, steel, parent)
	var head := base + Vector3.UP * height
	var dir := (target - head).normalized()
	var b := Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.95 else Vector3.FORWARD)
	_own(_mi(node_name + "Head", _box(Vector3(2.2, 1.2, 0.8)), steel, Transform3D(b, head)), parent)
	_own(_mi(node_name + "Lens", _box(Vector3(1.9, 0.9, 0.1)), lamp_m, Transform3D(b, head + dir * 0.42)), parent)
	var sl := SpotLight3D.new()
	sl.name = node_name + "Spot"
	sl.light_color = Color(1.0, 0.9, 0.72)
	sl.light_energy = energy
	sl.spot_range = (target - head).length() * 1.8
	sl.spot_angle = 32.0
	sl.transform = Transform3D(b, head + dir * 0.6)
	_own(sl, parent)


## A warning sign with an icon (no words): a yellow triangle, a black mark.
func _sign(node_name: String, pos: Vector3, facing: Vector3, parent: Node, icon := "!") -> void:
	var f := Vector3(facing.x, 0, facing.z).normalized()
	var b := Basis(Vector3.UP, atan2(f.x, f.z))
	_solid_cyl(node_name + "Post", 0.1, 2.6, pos + Vector3.UP * 1.3, steel, parent)
	var tri := _cyl(1.2, 0.12, -1.0, 3)
	_own(_mi(node_name + "Plate", tri, yellow, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, PI * 0.5), pos + Vector3.UP * 3.1 + f * 0.12)), parent)
	if icon == "!":
		_own(_mi(node_name + "Mark", _box(Vector3(0.18, 0.62, 0.04)), black, Transform3D(b, pos + Vector3.UP * 3.15 + f * 0.2)), parent)
		_own(_mi(node_name + "Dot", _box(Vector3(0.18, 0.16, 0.04)), black, Transform3D(b, pos + Vector3.UP * 2.68 + f * 0.2)), parent)
	else:
		# (a falling car: a little box tipping over an edge)
		_own(_mi(node_name + "Car", _box(Vector3(0.5, 0.22, 0.04)), black, Transform3D(b * Basis(Vector3.BACK, -0.6), pos + Vector3.UP * 3.15 + f * 0.2)), parent)
		_own(_mi(node_name + "Edge", _box(Vector3(0.7, 0.08, 0.04)), black, Transform3D(b, pos + Vector3.UP * 2.75 + f * 0.2 - b.x * 0.3)), parent)


# ================================================================ the surface
func _silo_block(c: Vector2) -> Rect2:
	return Rect2(c.x - 23, c.y - 23, 46, 46)


func _surface(g0: Node) -> void:
	var g := _group("Surface", g0)
	var holes: Array = [_silo_block(WS), _silo_block(ES), CHUTE, PITR, WELL]
	var rects := _floor_minus("Pad", Rect2(X0, Z0, X1 - X0, Z1 - Z0), holes, 0.0, pad, g, "concrete", 2.0)
	for c: Vector2 in [WS, ES]:
		_rect_hole("SiloApron", _silo_block(c), c, R_PIT, 0.0, 2.0, pad, g, "concrete", 64)
	# Expansion joints (the pads), tar seams.
	var joints: Array = []
	for r: Rect2 in rects:
		var x := ceilf(r.position.x / 10.0) * 10.0
		while x < r.end.x - 0.2:
			if x > r.position.x + 0.2:
				joints.append(Transform3D(Basis.from_scale(Vector3(0.16, 0.02, r.size.y)), Vector3(x, 0.006, r.get_center().y)))
			x += 10.0
		var z := ceilf(r.position.y / 10.0) * 10.0
		while z < r.end.y - 0.2:
			if z > r.position.y + 0.2:
				joints.append(Transform3D(Basis.from_scale(Vector3(r.size.x, 0.02, 0.16)), Vector3(r.get_center().x, 0.006, z)))
			z += 10.0
	_scatter("Joints", _box(Vector3.ONE), _mat(Color(0.25, 0.25, 0.25), 0.9), joints, [], g, false)
	# Weather: oil and damp stains, lichen, patched slabs, fallen leaves.
	var ok := func(p: Vector3) -> bool:
		for h: Rect2 in holes:
			if h.grow(1.5).has_point(Vector2(p.x, p.z)):
				return false
		return Vector2(p.x - WS.x, p.z - WS.y).length() > R_PIT + 3.0 and Vector2(p.x - ES.x, p.z - ES.y).length() > R_PIT + 3.0
	var stains: Array = []
	var lichen: Array = []
	var patches: Array = []
	while stains.size() < 70:
		var p := Vector3(rng.randf_range(X0 + 6, X1 - 6), 0.012, rng.randf_range(Z0 + 6, Z1 - 6))
		if not ok.call(p):
			continue
		var r2 := rng.randf_range(1.2, 4.0)
		stains.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(r2, 0.01, r2 * rng.randf_range(0.5, 1.0))), p))
	while lichen.size() < 50:
		var p := Vector3(rng.randf_range(X0 + 4, X1 - 4), 0.014, rng.randf_range(Z0 + 4, Z1 - 4))
		if not ok.call(p):
			continue
		var r2 := rng.randf_range(0.8, 2.6)
		lichen.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(r2, 0.01, r2 * rng.randf_range(0.6, 1.0))), p))
	while patches.size() < 18:
		var p := Vector3(rng.randf_range(X0 + 8, X1 - 8), 0.01, rng.randf_range(Z0 + 8, Z1 - 8))
		if not ok.call(p):
			continue
		patches.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.1, 0.1)) * Basis.from_scale(Vector3(rng.randf_range(4, 9), 0.01, rng.randf_range(3, 8))), p))
	_scatter("Stains", _cyl(1.0, 1.0, -1.0, 14), _mat(Color(0.2, 0.2, 0.19, 0.4), 0.5), stains, [], g, false)
	_scatter("Lichen", _cyl(1.0, 1.0, -1.0, 10), _mat(Color(0.46, 0.48, 0.34, 0.3), 0.95), lichen, [], g, false)
	_scatter("Patches", _box(Vector3.ONE), _tex_mat(Color(0.74, 0.73, 0.69), "asphalt", 0.09, 0.95), patches, [], g, false)
	var leaves: Array = []
	var lcol: Array = []
	var leaf_cols := [Color(0.7, 0.45, 0.14), Color(0.6, 0.28, 0.1), Color(0.75, 0.6, 0.24), Color(0.45, 0.27, 0.12)]
	while leaves.size() < 900:
		var p := Vector3(rng.randf_range(X0 + 1, X1 - 1), 0.02, rng.randf_range(Z0 + 1, Z1 - 1))
		# (more of them near the fence and the forest)
		var edge := minf(minf(p.x - X0, X1 - p.x), minf(p.z - Z0, Z1 - p.z))
		if rng.randf() > 0.25 + 0.75 * clampf(1.0 - edge / 30.0, 0.0, 1.0) or not ok.call(p):
			continue
		leaves.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(rng.randf_range(0.22, 0.42), 0.02, rng.randf_range(0.16, 0.3))), p))
		lcol.append(leaf_cols[rng.randi() % leaf_cols.size()])
	_scatter("Leaves", _box(Vector3.ONE), _vertex_color_mat(0.9), leaves, lcol, g, false)
	# Faded white stencil stripes and lane arrows (the old marked entrances).
	var stripe := _mat(Color(0.88, 0.88, 0.84, 0.55), 0.8)
	var lines: Array = []
	for z: float in [-30.0, -26.0, -22.0]:
		lines.append(Transform3D(Basis.from_scale(Vector3(14, 0.02, 0.5)), Vector3(0, 0.017, z)))
	for x: float in [-26.0, 26.0]:
		for k in 6:
			lines.append(Transform3D(Basis.from_scale(Vector3(0.45, 0.02, 4.0)), Vector3(x, 0.017, -24.0 + k * 9.0)))
	for k in 8:
		lines.append(Transform3D(Basis.from_scale(Vector3(0.45, 0.02, 4.0)), Vector3(-92.0 + k * 24.0, 0.017, 60.0)))
	_scatter("Stencil", _box(Vector3.ONE), stripe, lines, [], g, false)
	# Black ice: glassy patches across a few lanes (low grip).
	var black_ice := _mat(Color(0.62, 0.68, 0.74, 0.4), 0.03, 0.55)
	for p: Vector3 in [Vector3(-52, 0, -42), Vector3(-34, 0, 18), Vector3(70, 0, -38), Vector3(36, 0, 22), Vector3(-80, 0, 40), Vector3(10, 0, -18), Vector3(44, 0, 64)]:
		var sz := Vector2(rng.randf_range(5.0, 7.0), rng.randf_range(3.5, 5.0))
		var yaw := rng.randf_range(-0.6, 0.6)
		var pts := PackedVector3Array()
		for k in 10:
			var a := TAU * k / 10.0
			var r := rng.randf_range(0.8, 1.0)
			pts.append(Vector3(cos(a) * sz.x * r, 0, sin(a) * sz.y * r))
			pts.append(Vector3(cos(a) * (sz.x * r - 0.4), 0.035, sin(a) * (sz.y * r - 0.4)))
		_hull_body("BlackIce", pts, Transform3D(Basis(Vector3.UP, yaw), p), black_ice, g, "ice")


# ================================================================ the silos
## One silo pit (m = 1 west, -1 east, its mirror): the wall, the spiral
## service ramp from the surface ledge down to the shelf, the open shaft
## with its glowing hazard edge, the guarded catwalk across it, the tunnel
## mouth, lights.
func _silo(node_name: String, c: Vector2, m: float, g0: Node) -> void:
	var g := _group(node_name, g0)
	var tt := TUN_ANGLE
	# The shelf (tunnel level) and the shaft going down from its inner edge.
	_band("Shelf", c, R_SHAFT, R_PIT, 0.0, 360.0, TUN - 1.0, TUN - 1.0, TUN, TUN, floor_t, g, "concrete", 6.0)
	_band("ShaftWall", c, R_SHAFT, R_SHAFT + 1.2, 0.0, 360.0, -40.0, -40.0, TUN - 1.0, TUN - 1.0, shaft_m, g, "", 8.0)
	_own(_mi("ShaftBottom", _cyl(R_SHAFT + 0.5, 0.4, -1.0, 24), _mat(Color(0.05, 0.03, 0.02), 1.0), Transform3D(Basis.IDENTITY, Vector3(c.x, -40.0, c.y))), g)
	# The pit wall (open at the tunnel mouth) and the rim barrier on the
	# surface (open where the ledge comes in).
	_band("PitWall", c, R_PIT, R_PIT + 1.5, _fa(m, tt + 13.5), _fa(m, tt + 346.5), TUN - 1.0, TUN - 1.0, -2.0, -2.0, wallc, g, "concrete", 5.0)
	_band("Rim", c, R_PIT, R_PIT + 1.0, _fa(m, 180.0), _fa(m, 500.0), 0.0, 0.0, 1.2, 1.2, wallc, g, "concrete", 5.0)
	_band("RimStripeY", c, R_PIT - 0.02, R_PIT + 1.02, _fa(m, 180.0), _fa(m, 500.0), 1.2, 1.2, 1.26, 1.26, yellow, g, "", 5.0, false, 2, 0)
	_band("RimStripeK", c, R_PIT - 0.02, R_PIT + 1.02, _fa(m, 180.0), _fa(m, 500.0), 1.2, 1.2, 1.26, 1.26, black, g, "", 5.0, false, 2, 1)
	# A painted warning ring on the apron round the rim.
	_band("ApronPaint", c, R_PIT + 1.6, R_PIT + 2.4, 0.0, 360.0, 0.0, 0.0, 0.015, 0.015, _mat(Color(0.9, 0.7, 0.15, 0.7), 0.8), g, "", 6.0, false, 3, 0)
	# The service ramp: a ledge at surface level, then 120 degrees of spiral
	# down the wall to the shelf, with a rail on its inner edge (broken in
	# places) and a stop across the ledge's blind end.
	_band("Ledge", c, R_IN, R_PIT, _fa(m, 140.0), _fa(m, 180.0), TUN - 1.0, TUN - 1.0, 0.0, 0.0, ramp_m, g, "concrete", 5.0)
	_band("Spiral", c, R_IN, R_PIT, _fa(m, 180.0), _fa(m, 300.0), TUN - 1.0, TUN - 1.0, 0.0, TUN, ramp_m, g, "concrete", 3.0)
	_band("LedgeStop", c, R_IN, R_PIT, _fa(m, 140.0), _fa(m, 141.2), 0.0, 0.0, 1.1, 1.1, wallc, g, "concrete", 2.0)
	for arc: Array in [[141.2, 176.0], [186.0, 228.0], [238.0, 262.0], [272.0, 296.0]]:
		var a0: float = arc[0]
		var a1: float = arc[1]
		_band("SpiralRail", c, R_IN, R_IN + 0.35, _fa(m, a0), _fa(m, a1), _hy(a0), _hy(a1), _hy(a0) + 0.95, _hy(a1) + 0.95, steel, g, "metal", 3.0)
		_band("SpiralRailStripe", c, R_IN - 0.02, R_IN + 0.37, _fa(m, a0), _fa(m, a1), _hy(a0) + 0.95, _hy(a1) + 0.95, _hy(a0) + 1.0, _hy(a1) + 1.0, yellow, g, "", 6.0, false, 2, 0)
	# Painted chevrons down the spiral (the way down).
	var chev: Array = []
	for k in 7:
		var a := 186.0 + k * 16.0
		var p := _ang(c, _fa(m, a), 16.5, _hy(a) + 0.03)
		var tan := (_ang(c, _fa(m, a + 1.0), 16.5, _hy(a + 1.0)) - _ang(c, _fa(m, a - 1.0), 16.5, _hy(a - 1.0))).normalized()
		var bas := Basis.looking_at(tan, Vector3.UP)
		for s: float in [-1.0, 1.0]:
			chev.append(Transform3D(bas * Basis(Vector3.UP, s * 0.6) * Basis.from_scale(Vector3(0.45, 0.03, 2.6)), p + bas.x * s * 0.75))
	_scatter("Chevrons", _box(Vector3.ONE), _mat(Color(0.95, 0.95, 0.9, 0.7), 0.7), chev, [], g, false)
	# The shaft's edge: a guard rail (gaps for the catwalk and two broken
	# bits), glowing yellow-and-black stripes on the lip.
	_bands("ShaftGuard", c, R_SHAFT + 0.7, R_SHAFT + 1.0, [[110.0, 160.0], [168.0, 250.0], [290.0, 335.0], [343.0, 430.0]], TUN, TUN + 0.95, steel, g, "metal", 5.0)
	_band("LipY", c, R_SHAFT + 0.02, R_SHAFT + 0.6, 0.0, 360.0, TUN, TUN, TUN + 0.02, TUN + 0.02, yellow, g, "", 7.5, false, 2, 0)
	_band("LipK", c, R_SHAFT + 0.02, R_SHAFT + 0.6, 0.0, 360.0, TUN, TUN, TUN + 0.02, TUN + 0.02, black, g, "", 7.5, false, 2, 1)
	_band("GlowY", c, R_SHAFT - 0.12, R_SHAFT, 0.0, 360.0, TUN - 1.6, TUN - 1.6, TUN - 0.02, TUN - 0.02, _mat(Color(1.0, 0.7, 0.1), 0.5, 0.0, 2.2), g, "", 7.5, false, 2, 0)
	_band("GlowK", c, R_SHAFT - 0.12, R_SHAFT, 0.0, 360.0, TUN - 1.6, TUN - 1.6, TUN - 0.02, TUN - 0.02, black, g, "", 7.5, false, 2, 1)
	_shaft_lethal(node_name + "Shaft", c, R_SHAFT, 2.5, -40.0, -5.5, g)
	var glow := _light("ShaftGlow", Vector3(c.x, -20.0, c.y), Color(1.0, 0.45, 0.15), 4.0, 18.0, g)
	glow.shadow_enabled = false
	# The catwalk across the shaft (along z), rails both sides. The east
	# one is the weak one: a rail section is gone.
	_solid_box("Catwalk", Vector3(5.0, 0.5, R_SHAFT * 2.0), Transform3D(Basis.IDENTITY, Vector3(c.x, TUN - 0.23, c.y)), grate, g, "metal")
	for s: float in [-1.0, 1.0]:
		if m < 0.0 and s > 0.0:
			_solid_box("CatRail", Vector3(0.18, 0.9, 5.0), Transform3D(Basis.IDENTITY, Vector3(c.x + s * 2.6, TUN + 0.47, c.y - 5.5)), rust, g, "metal")
			_solid_box("CatRail", Vector3(0.18, 0.9, 5.0), Transform3D(Basis.IDENTITY, Vector3(c.x + s * 2.6, TUN + 0.47, c.y + 5.5)), rust, g, "metal")
		else:
			_solid_box("CatRail", Vector3(0.18, 0.9, R_SHAFT * 2.0), Transform3D(Basis.IDENTITY, Vector3(c.x + s * 2.6, TUN + 0.47, c.y)), steel, g, "metal")
		var posts: Array = []
		for k in 6:
			posts.append(Transform3D(Basis.from_scale(Vector3(0.12, 1.0, 0.12)), Vector3(c.x + s * 2.6, TUN + 0.5, c.y - 7.0 + k * 2.8)))
		_scatter("CatPosts", _cyl(1.0, 1.0, -1.0, 6), steel, posts, [], g)
	var bands_r: Array = []
	for k in 5:
		bands_r.append(Transform3D(Basis.from_scale(Vector3(5.02, 0.06, 0.6)), Vector3(c.x, TUN + 0.03, c.y - 6.0 + k * 3.0)))
	_scatter("CatStripes", _box(Vector3.ONE), yellow, bands_r, [], g, false)
	# The tunnel mouth: a rusted blast-door frame and its leaf slid back.
	var mouth := _ang(c, _fa(m, tt), R_PIT + 0.2, TUN)
	var out_dir := (mouth - Vector3(c.x, TUN, c.y)).normalized()
	var side := Vector3(-out_dir.z, 0, out_dir.x)
	var fb := Basis.looking_at(out_dir, Vector3.UP)
	for s: float in [-1.0, 1.0]:
		_solid_box("MouthPost", Vector3(1.0, 6.0, 1.4), Transform3D(fb, mouth + side * s * 5.0 + Vector3.UP * 3.0), rust, g, "metal")
	_own(_mi("MouthLintel", _box(Vector3(11.0, 0.9, 1.4)), rust, Transform3D(fb, mouth + Vector3.UP * 5.6)), g)
	_solid_box("MouthDoor", Vector3(5.6, 5.4, 0.7), Transform3D(fb, mouth + side * 8.6 - out_dir * 0.9 + Vector3.UP * 2.7), rust, g, "metal")
	var hz: Array = []
	for k in 6:
		hz.append(Transform3D(fb * Basis(Vector3.BACK, 0.7) * Basis.from_scale(Vector3(0.35, 1.6, 0.05)), mouth + side * (6.4 + k * 0.9) - out_dir * 1.28 + Vector3.UP * 4.6))
	_scatter("DoorStripes", _box(Vector3.ONE), yellow, hz, [], g, false)
	_own(_mi("MouthLamp", _box(Vector3(2.4, 0.3, 0.5)), lamp_m, Transform3D(fb, mouth + Vector3.UP * 5.0 - out_dir * 0.8)), g)
	var ml := _light("MouthLight", mouth + Vector3.UP * 4.0 - out_dir * 2.5, Color(1.0, 0.82, 0.55), 2.0, 14.0, g)
	ml.shadow_enabled = false
	# Lights over the shelf, pipes and cable trays on the wall, rust streaks.
	for a: float in [60.0, 330.0, 240.0]:
		var r := 16.0 if a != 240.0 else 10.5
		var l := _light("ShelfLight", _ang(c, _fa(m, a), r, -3.0), Color(0.85, 0.9, 1.0), 1.8, 22.0, g)
		l.shadow_enabled = false
	_tube("WallPipe", [_ang(c, _fa(m, 20.0), R_PIT - 0.5, -4.0), _ang(c, _fa(m, 50.0), R_PIT - 0.5, -4.0), _ang(c, _fa(m, 80.0), R_PIT - 0.5, -4.0), _ang(c, _fa(m, 110.0), R_PIT - 0.5, -4.0)], 0.4, _mat(Color(0.55, 0.33, 0.2), 0.6, 0.5), g)
	_tube("WallPipe2", [_ang(c, _fa(m, 25.0), R_PIT - 0.4, -5.2), _ang(c, _fa(m, 55.0), R_PIT - 0.4, -5.2), _ang(c, _fa(m, 85.0), R_PIT - 0.4, -5.2), _ang(c, _fa(m, 115.0), R_PIT - 0.4, -5.2)], 0.25, steel, g)
	var streaks: Array = []
	for k in 40:
		var a := rng.randf() * 360.0
		var hh := rng.randf_range(1.5, 4.0)
		var p := _ang(c, a, R_PIT - 0.03, -2.2 - hh * 0.5)
		var sw := rng.randf_range(0.3, 0.9)
		# (none in the tunnel mouth's gap in the wall: they hung in the air
		# there, Oct 11 notes)
		if absf(wrapf(a - _fa(m, tt), -180.0, 180.0)) < 17.0:
			continue
		streaks.append(Transform3D(Basis(Vector3.UP, -deg_to_rad(a) + PI * 0.5) * Basis.from_scale(Vector3(sw, hh, 0.04)), p))
	_scatter("RustStreaks", _box(Vector3.ONE), _mat(Color(0.45, 0.24, 0.12, 0.6), 0.9), streaks, [], g, false)
	var ledge_mid := _ang(c, _fa(m, 160.0), R_PIT + 3.5, 0.0)
	_sign(node_name + "Sign", _ang(c, _fa(m, 136.0), R_PIT + 2.0, 0.0), (ledge_mid - Vector3(c.x, 0, c.y)).normalized(), g, "fall")
	_sign(node_name + "Sign2", _ang(c, _fa(m, 186.0), R_PIT + 2.0, 0.0), (ledge_mid - Vector3(c.x, 0, c.y)).normalized(), g)
	_floodlight(node_name + "Flood1", _ang(c, _fa(m, 60.0), R_PIT + 3.5, 0.0), 12.0, Vector3(c.x, TUN, c.y), g, 2.5)
	_floodlight(node_name + "Flood2", _ang(c, _fa(m, 250.0), R_PIT + 3.5, 0.0), 12.0, Vector3(c.x, TUN, c.y), g, 2.5)
	if m < 0.0:
		# A white dummy rocket standing in the east shaft (inert, toy-like).
		var rb := Vector3(c.x, -40.0, c.y)
		_own(_mi("RocketBody", _cyl(3.0, 24.0, -1.0, 20), white, Transform3D(Basis.IDENTITY, rb + Vector3.UP * 12.0)), g)
		_own(_mi("RocketNose", _cyl(3.0, 6.0, 0.0, 20), red, Transform3D(Basis.IDENTITY, rb + Vector3.UP * 27.0)), g)
		for k in 3:
			_own(_mi("RocketBand", _cyl(3.05, 0.8, -1.0, 20), red if k % 2 == 0 else black, Transform3D(Basis.IDENTITY, rb + Vector3.UP * (18.0 + k * 1.8))), g)


# ================================================================ the slide
func _launch_pit(g0: Node) -> void:
	var g := _group("RiversideSlide", g0)
	# The slide: black ice on concrete, 14 m down in 26 m.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var n := 26
	for i in n:
		var s0 := SLIDE_LEN * i / n
		var s1 := SLIDE_LEN * (i + 1) / n
		var y0 := _slide_y(s0)
		var y1 := _slide_y(s1)
		var z0 := SLIDE_Z0 + s0
		var z1 := SLIDE_Z0 + s1
		_quad(st, faces, Vector3(-7, y0, z0), Vector3(7, y0, z0), Vector3(7, y1, z1), Vector3(-7, y1, z1), Vector3.UP)
		_quad(st, faces, Vector3(-7, y0 - 0.6, z0), Vector3(7, y0 - 0.6, z0), Vector3(7, y1 - 0.6, z1), Vector3(-7, y1 - 0.6, z1), Vector3.DOWN)
	_mesh_body("Slide", st, faces, ice_m, g, "ice")
	# Braking-zone bars across the ice (paint under the glaze).
	var bars: Array = []
	for s: float in [2.5, 3.5, 9.0, 16.0, 23.0]:
		var y := _slide_y(s)
		var slope := (_slide_y(s + 0.2) - _slide_y(s - 0.2)) / 0.4
		bars.append(Transform3D(Basis(Vector3.RIGHT, -atan(slope)) * Basis.from_scale(Vector3(13.6, 0.03, 0.6)), Vector3(0, y + 0.03, SLIDE_Z0 + s)))
	_scatter("BrakeBars", _box(Vector3.ONE), _mat(Color(0.9, 0.2, 0.15, 0.75), 0.4), bars, [], g, false)
	# The chute walls (their tops are the barrier on the surface).
	for s: float in [-1.0, 1.0]:
		_wall("ChuteWall", s * 7.0 - (1.0 if s < 0.0 else 0.0), s * 7.0 + (1.0 if s > 0.0 else 0.0), CHUTE.position.y, CHUTE.end.y, -15.0, 1.2, dark, g)
		var marks: Array = []
		for k in 6:
			marks.append(Transform3D(Basis.from_scale(Vector3(0.05, 0.6, 1.4)), Vector3(s * 6.98, _slide_y(2.0 + k * 4.4) + 1.6, SLIDE_Z0 + 2.0 + k * 4.4)))
		_scatter("WallMarks", _box(Vector3.ONE), red, marks, [], g, false)
		var tops: Array = []
		for k in 13:
			tops.append(Transform3D(Basis.from_scale(Vector3(1.04, 0.06, 1.0)), Vector3(s * 7.5, 1.23, CHUTE.position.y + 1.0 + k * 2.0)))
		_scatter("WallTopY", _box(Vector3.ONE), yellow, tops, [], g, false)
	# The launch pit's walls (the west one opens on to the service tunnel).
	_wall("PitWallW", -16, -15, 37, 59, -15, 1.2, dark, g)
	_wall("PitWallW", -16, -15, 59, 66, -2, 1.2, dark, g)
	_wall("PitWallW", -16, -15, 66, 67, -15, 1.2, dark, g)
	_wall("PitWallE", 15, 16, 37, 67, -15, 1.2, dark, g)
	_wall("PitWallS", -16, 16, 66, 67, -15, 1.2, dark, g)
	_wall("PitWallN", -16, -8, 37, 38, -15, 1.2, dark, g)
	_wall("PitWallN", 8, 16, 37, 38, -15, 1.2, dark, g)
	var caps: Array = []
	for k in 16:
		for z: float in [66.5]:
			caps.append(Transform3D(Basis.from_scale(Vector3(1.0, 0.06, 1.04)), Vector3(-15.0 + k * 2.0, 1.23, z)))
		for x: float in [-15.5, 15.5]:
			if k < 15:
				caps.append(Transform3D(Basis.from_scale(Vector3(1.04, 0.06, 1.0)), Vector3(x, 1.23, 38.5 + k * 2.0)))
	_scatter("PitCapY", _box(Vector3.ONE), yellow, caps, [], g, false)
	# The floor: the slide's foot, the corners and the landing round the
	# launch shaft.
	_rect_hole("PitFloor", Rect2(-15, 38, 30, 28), LP, R_LP, PIT, 1.0, floor_t, g, "concrete", 48)
	_band("LaunchShaft", LP, R_LP, R_LP + 1.2, 0.0, 360.0, -40.0, -40.0, PIT - 1.0, PIT - 1.0, shaft_m, g, "", 8.0)
	_band("LipY", LP, R_LP - 0.12, R_LP, 0.0, 360.0, PIT - 1.6, PIT - 1.6, PIT - 0.02, PIT - 0.02, _mat(Color(1.0, 0.7, 0.1), 0.5, 0.0, 2.2), g, "", 7.5, false, 2, 0)
	_band("LipK", LP, R_LP - 0.12, R_LP, 0.0, 360.0, PIT - 1.6, PIT - 1.6, PIT - 0.02, PIT - 0.02, black, g, "", 7.5, false, 2, 1)
	_band("LipPaintY", LP, R_LP + 0.02, R_LP + 0.7, 0.0, 360.0, PIT, PIT, PIT + 0.02, PIT + 0.02, yellow, g, "", 7.5, false, 2, 0)
	_band("LipPaintK", LP, R_LP + 0.02, R_LP + 0.7, 0.0, 360.0, PIT, PIT, PIT + 0.02, PIT + 0.02, black, g, "", 7.5, false, 2, 1)
	_own(_mi("ShaftBottom", _cyl(R_LP + 0.5, 0.4, -1.0, 24), _mat(Color(0.05, 0.03, 0.02), 1.0), Transform3D(Basis.IDENTITY, Vector3(LP.x, -40.0, LP.y))), g)
	_shaft_lethal("LaunchShaft", LP, R_LP, 2.5, -40.0, -11.5, g)
	var glow := _light("ShaftGlow", Vector3(LP.x, -24.0, LP.y), Color(1.0, 0.4, 0.12), 5.0, 20.0, g)
	glow.shadow_enabled = false
	# The narrow catch catwalk, low rails.
	_solid_box("CatchCatwalk", Vector3(5.0, 0.4, R_LP * 2.0), Transform3D(Basis.IDENTITY, Vector3(LP.x, PIT - 0.18, LP.y)), grate, g, "metal")
	for s: float in [-1.0, 1.0]:
		_solid_box("CatchRail", Vector3(0.18, 0.8, R_LP * 2.0 - 1.0), Transform3D(Basis.IDENTITY, Vector3(LP.x + s * 2.6, PIT + 0.42, LP.y)), steel, g, "metal")
		var posts: Array = []
		for k in 8:
			posts.append(Transform3D(Basis.from_scale(Vector3(0.12, 0.9, 0.12)), Vector3(LP.x + s * 2.6, PIT + 0.45, LP.y - 9.0 + k * 2.57)))
		_scatter("CatchPosts", _cyl(1.0, 1.0, -1.0, 6), steel, posts, [], g)
	var cstripes: Array = []
	for k in 7:
		cstripes.append(Transform3D(Basis.from_scale(Vector3(5.02, 0.06, 0.6)), Vector3(LP.x, PIT + 0.04, LP.y - 8.4 + k * 2.8)))
	_scatter("CatchStripes", _box(Vector3.ONE), yellow, cstripes, [], g, false)
	# Pipes, a ladder and hazard bands on the pit walls.
	for s: float in [-1.0, 1.0]:
		# (the west wall's pipes and bands stop at the service tunnel's
		# opening, z 59-66: they hung across it, Oct 11 notes)
		var pz := 65.0 if s > 0.0 else 59.0
		_tube("PitPipe", [Vector3(s * 14.6, -6.0, 39.0), Vector3(s * 14.6, -6.0, pz)], 0.35, _mat(Color(0.55, 0.33, 0.2), 0.6, 0.5), g)
		_tube("PitPipe", [Vector3(s * 14.7, -7.2, 39.0), Vector3(s * 14.7, -7.2, pz)], 0.22, steel, g)
		var hb: Array = []
		for k in (13 if s > 0.0 else 10):
			hb.append(Transform3D(Basis.from_scale(Vector3(0.05, 0.7, 1.0)), Vector3(s * 14.98, PIT + 0.6, 39.0 + k * 2.0)))
		_scatter("PitBandY", _box(Vector3.ONE), yellow, hb, [], g, false)
	var rungs: Array = []
	for k in 18:
		rungs.append(Transform3D(Basis.from_scale(Vector3(1.0, 0.08, 0.08)), Vector3(10.0, PIT + 0.6 + k * 0.75, 65.85)))
	_scatter("LadderRungs", _box(Vector3.ONE), steel, rungs, [], g)
	for x: float in [9.5, 10.5]:
		_own(_mi("LadderRail", _box(Vector3(0.1, 14.0, 0.1)), steel, Transform3D(Basis.IDENTITY, Vector3(x, PIT + 7.0, 65.85))), g)
	# The landing's tyre wall (the run-out) and lights down here.
	var tyres: Array = []
	for row in 3:
		for k in 14:
			tyres.append(Transform3D(Basis.from_scale(Vector3(1.0, 0.45, 1.0)), Vector3(-13.0 + k * 2.0 + (row % 2) * 1.0, PIT + 0.25 + row * 0.5, 65.0)))
	_scatter("Tyres", _cyl(1.0, 1.0, -1.0, 12), _mat(Color(0.08, 0.08, 0.08), 0.85), tyres, [], g)
	_wall("TyreWall", -14.5, 14.5, 64.0, 66.0, PIT, PIT + 1.5, _mat(Color(0.08, 0.08, 0.08), 0.85), g, "concrete").get_child(1).visible = false
	for p: Vector3 in [Vector3(-12, -5, 44), Vector3(12, -5, 54), Vector3(0, -6, 62), Vector3(-10, -6, 62)]:
		var l := _light("PitLight", p, Color(0.85, 0.9, 1.0), 1.6, 20.0, g)
		l.shadow_enabled = false
	for p: Vector3 in [Vector3(-14.4, -5.0, 44.0), Vector3(14.4, -5.0, 54.0)]:
		_own(_mi("PitLamp", _box(Vector3(0.2, 0.4, 2.2)), lamp_m, Transform3D(Basis.IDENTITY, p)), g)
	# The commitment point: a gate over the mouth with the warning stripes,
	# a turbo on the approach, painted chevrons.
	for s: float in [-1.0, 1.0]:
		_solid_cyl("GatePost", 0.35, 6.0, Vector3(s * 8.6, 3.0, SLIDE_Z0 - 0.6), rust, g)
	var gy: Array = []
	var gk: Array = []
	for k in 11:
		(gy if k % 2 == 0 else gk).append(Transform3D(Basis.from_scale(Vector3(1.6, 0.9, 0.5)), Vector3(-8.0 + k * 1.6, 5.6, SLIDE_Z0 - 0.6)))
	_scatter("GateY", _box(Vector3.ONE), yellow, gy, [], g)
	_scatter("GateK", _box(Vector3.ONE), black, gk, [], g)
	var chev: Array = []
	for k in 3:
		for s: float in [-1.0, 1.0]:
			chev.append(Transform3D(Basis(Vector3.UP, s * 0.7) * Basis.from_scale(Vector3(5.0, 0.02, 0.8)), Vector3(s * 1.8, 0.018, 0.0 + k * 3.5)))
	_scatter("SlideChevrons", _box(Vector3.ONE), _mat(Color(0.9, 0.2, 0.15, 0.7), 0.7), chev, [], g, false)
	_sign("SlideSign", Vector3(-10.5, 0, 9.5), Vector3(0, 0, -1), g, "fall")
	_sign("SlideSign2", Vector3(10.5, 0, 9.5), Vector3(0, 0, -1), g, "fall")


# ================================================================ underground
func _tunnels(g0: Node) -> void:
	var g := _group("Tunnels", g0)
	var h := HALL
	# The junction hall: floor, walls with its five openings, pillars.
	_floor("HallFloor", Rect2(h.position.x - 1, h.position.y - 1, h.size.x + 2, h.size.y + 2), TUN, floor_t, g, "concrete", 1.0)
	var y0 := TUN - 1.0
	var y1 := -2.0
	_wall("HallN", -29, -26, -31, -30, y0, y1, dark, g)
	_wall("HallN", -18, 29, -31, -30, y0, y1, dark, g)
	_wall("HallS", -29, -25.5, 8, 9, y0, y1, dark, g)
	_wall("HallS", -18.5, 12, 8, 9, y0, y1, dark, g)
	_wall("HallS", 22, 29, 8, 9, y0, y1, dark, g)
	for s: float in [-1.0, 1.0]:
		var x0 := -29.0 if s < 0.0 else 28.0
		_wall("HallSide", x0, x0 + 1.0, -30, -2.5, y0, y1, dark, g)
		_wall("HallSide", x0, x0 + 1.0, 6.5, 8, y0, y1, dark, g)
	var pillars := [Vector2(-12, -14), Vector2(12, -14), Vector2(0, -26)]
	for p: Vector2 in pillars:
		_solid_box("Pillar", Vector3(2.4, 6.0, 2.4), Transform3D(Basis.IDENTITY, Vector3(p.x, TUN + 3.0, p.y)), wallc, g, "concrete")
		var bands: Array = []
		for k in 4:
			bands.append(Transform3D(Basis(Vector3.UP, k * PI * 0.5) * Basis.from_scale(Vector3(2.44, 0.5, 0.05)), Vector3(p.x, TUN + 0.8, p.y) + Basis(Vector3.UP, k * PI * 0.5) * Vector3(0, 0, 1.21)))
		_scatter("PillarStripe", _box(Vector3.ONE), yellow, bands, [], g, false)
	# Ceiling beams (looks), lamps and lights.
	for z: float in [-22.0, -6.0]:
		_own(_mi("Beam", _box(Vector3(56, 0.7, 1.0)), wallc, Transform3D(Basis.IDENTITY, Vector3(0, -2.35, z))), g)
	for x: float in [-12.0, 12.0]:
		_own(_mi("Beam", _box(Vector3(1.0, 0.7, 38)), wallc, Transform3D(Basis.IDENTITY, Vector3(x, -2.36, -11))), g)
	for p: Vector3 in [Vector3(-20, 0, -22), Vector3(20, 0, -22), Vector3(-20, 0, 0), Vector3(20, 0, 0), Vector3(0, 0, -12)]:
		_own(_mi("HallLamp", _box(Vector3(3.0, 0.16, 0.6)), lamp_m, Transform3D(Basis.IDENTITY, Vector3(p.x, -2.1, p.z))), g)
		var l := _light("HallLight", Vector3(p.x, -3.4, p.z), Color(1.0, 0.82, 0.58), 1.8, 18.0, g)
		l.shadow_enabled = false
	# Painted floor: lane lines, a big centre ring, hazard corners.
	var paint: Array = []
	for x: float in [-22.0, 22.0]:
		for k in 7:
			paint.append(Transform3D(Basis.from_scale(Vector3(0.35, 0.02, 3.0)), Vector3(x, TUN + 0.015, -27.0 + k * 5.0)))
	_scatter("HallLines", _box(Vector3.ONE), _mat(Color(0.9, 0.75, 0.2, 0.7), 0.7), paint, [], g, false)
	_band("HallRing", Vector2(0, -12), 5.0, 5.6, 0.0, 360.0, TUN, TUN, TUN + 0.016, TUN + 0.016, _mat(Color(0.9, 0.9, 0.85, 0.6), 0.7), g, "", 8.0, false)
	# A half-open blast door at the bunker passage (its leaf slid aside),
	# an electrical cabinet sparking on a pillar, crates in the corners.
	_solid_box("HallDoor", Vector3(7.0, 5.6, 0.8), Transform3D(Basis.IDENTITY, Vector3(-12.5, TUN + 2.8, -29.4)), rust, g, "metal")
	_solid_box("Cabinet", Vector3(1.4, 2.4, 0.8), Transform3D(Basis.IDENTITY, Vector3(12, TUN + 1.2, -12.4)), _mat(Color(0.3, 0.36, 0.3), 0.6, 0.4), g, "metal")
	_tube("Cable", [Vector3(12.3, TUN + 2.4, -12.2), Vector3(12.6, TUN + 1.0, -11.0), Vector3(13.0, TUN + 0.1, -10.2)], 0.09, black, g)
	_hazard("Sparks", "damage", Vector3(12.8, TUN + 0.9, -10.6), Vector3(1.2, 0.9, 1.0), g, {"dps": 16.0, "pulse_on": 0.6, "pulse_off": 1.8, "fx": "sparks"})
	for p: Vector3 in [Vector3(-7, 0, -27), Vector3(7, 0, -27)]:
		_crate_stack(Vector3(p.x, TUN, p.z), rng.randf_range(-0.15, 0.15), 1, g)
	for p: Vector3 in [Vector3(-25.5, 0, -12), Vector3(25.5, 0, -12)]:
		_crate_stack(Vector3(p.x, TUN, p.z), PI * 0.5, 2, g)
	_audio_zone("HallEcho", Vector3(0, -5, -11), Vector3(56, 6, 38), ["echo"], g)
	# Pipes and an olive band round the walls; each way out has its own
	# colour (frame and floor arrows) so you know where you're going.
	var band := _mat(Color(0.34, 0.37, 0.22), 0.85)
	# (in pieces between the openings: one band the whole width ran across
	# every way out, Oct 11 notes)
	for xs: Array in [[-28.0, -26.0], [-18.0, 28.0]]:
		_own(_mi("WallBand", _box(Vector3(xs[1] - xs[0], 0.9, 0.05)), band, Transform3D(Basis.IDENTITY, Vector3((xs[0] + xs[1]) * 0.5, TUN + 0.9, -29.97))), g)
	for xs: Array in [[-28.0, -25.5], [-18.5, 12.0], [22.0, 28.0]]:
		_own(_mi("WallBand", _box(Vector3(xs[1] - xs[0], 0.9, 0.05)), band, Transform3D(Basis.IDENTITY, Vector3((xs[0] + xs[1]) * 0.5, TUN + 0.9, 7.97))), g)
	for s: float in [-1.0, 1.0]:
		for zs: Array in [[-30.0, -2.5], [6.5, 8.0]]:
			_own(_mi("WallBand", _box(Vector3(0.05, 0.9, zs[1] - zs[0])), band, Transform3D(Basis.IDENTITY, Vector3(s * 27.97, TUN + 0.9, (zs[0] + zs[1]) * 0.5))), g)
		_tube("HallPipe", [Vector3(-17, -3.0, -29.5 if s < 0.0 else 7.5), Vector3(28.0 if s < 0.0 else 11.5, -3.0, -29.5 if s < 0.0 else 7.5)], 0.3, _mat(Color(0.55, 0.33, 0.2), 0.6, 0.5), g)
	var exits := [[Vector3(-22, TUN, -29.6), Vector3(0, 0, -1), Color(0.95, 0.75, 0.15)], [Vector3(-27.6, TUN, 2), Vector3(-1, 0, 0), Color(0.25, 0.55, 0.95)],
		[Vector3(27.6, TUN, 2), Vector3(1, 0, 0), Color(0.9, 0.25, 0.2)], [Vector3(-22, TUN, 7.6), Vector3(0, 0, 1), Color(0.3, 0.8, 0.4)], [Vector3(17, TUN, 7.6), Vector3(0, 0, 1), Color(0.95, 0.5, 0.1)]]
	for ex: Array in exits:
		var p: Vector3 = ex[0]
		var d: Vector3 = ex[1]
		var col: Color = ex[2]
		var cm := _mat(col, 0.6, 0.0, 0.4)
		var side := Vector3(-d.z, 0, d.x)
		# (the posts stand on the wall ends, just outside the opening)
		var w := 9.5 if absf(d.x) > 0.5 else (10.5 if p.x > 0.0 else (8.5 if d.z < 0.0 else 7.5))
		for s: float in [-1.0, 1.0]:
			_own(_mi("ExitPost", _box(Vector3(0.5, 6.0, 0.5)), cm, Transform3D(Basis.IDENTITY, p + side * s * w * 0.5 + Vector3.UP * 3.0)), g)
		_own(_mi("ExitTop", _box(Vector3(0.5, 0.5, 0.5) + (Vector3(0, 0, w) if absf(d.x) > 0.5 else Vector3(w, 0, 0))), cm, Transform3D(Basis.IDENTITY, p + Vector3.UP * 5.75)), g)
		var bas := Basis.looking_at(d, Vector3.UP)
		var arrows: Array = []
		for k in 2:
			var at := p - d * (4.0 + k * 3.0) + Vector3.UP * 0.02
			for s: float in [-1.0, 1.0]:
				arrows.append(Transform3D(bas * Basis(Vector3.UP, s * 0.75) * Basis.from_scale(Vector3(0.5, 0.02, 2.4)), at + bas * Vector3(s * 0.75, 0, 0.6)))
		_scatter("ExitArrows", _box(Vector3.ONE), _mat(Color(col.r, col.g, col.b, 0.75), 0.7), arrows, [], g, false)
	# The bunker passage: from the ramp well's foot to the hall.
	_corridor_path("BunkerPassage", [Vector3(-22, TUN, -43.5), Vector3(-22, TUN, -29.6)], 8.0, -2.0, floor_t, dark, g)
	# The silo tunnels (the west one has a niche, the east one steam).
	var wpts := [Vector3(-28.5, TUN, 2), Vector3(-36, TUN, 2), Vector3(WS.x + 20.3 * 0.9745, TUN, WS.y - 20.3 * 0.2249)]
	var epts: Array = []
	for p: Vector3 in wpts:
		epts.append(Vector3(-p.x, p.y, p.z))
	_corridor_path("WestTunnel", wpts, 9.0, -2.0, floor_t, dark, g, [[0, 1.0, 0.0667, 0.867]])
	_corridor_path("EastTunnel", epts, 9.0, -2.0, floor_t, dark, g)
	# The niche (health) off the west tunnel.
	_floor("NicheFloor", Rect2(-35, -9.3, 6, 6.1), TUN, floor_t, g, "concrete", 1.0)
	_wall("NicheW", -35.8, -35, -10.1, -2.5, y0, y1, dark, g)
	_wall("NicheN", -35.8, -29, -10.1, -9.3, y0, y1, dark, g)
	_own(_mi("NicheLamp", _box(Vector3(2.0, 0.14, 0.5)), lamp_m, Transform3D(Basis.IDENTITY, Vector3(-32, -2.1, -7.5))), g)
	_light("NicheLight", Vector3(-32, -3.4, -6.5), Color(0.7, 1.0, 0.75), 1.4, 9.0, g)
	_own(_mi("NicheCross", _box(Vector3(2.0, 0.6, 0.05)), _mat(Color(0.9, 0.95, 0.9), 0.6), Transform3D(Basis.IDENTITY, Vector3(-32, -4.5, -9.28))), g)
	_own(_mi("NicheCross", _box(Vector3(0.6, 2.0, 0.05)), _mat(Color(0.9, 0.95, 0.9), 0.6), Transform3D(Basis.IDENTITY, Vector3(-32, -4.5, -9.27))), g)
	# Steam from a burst pipe along the east tunnel's north side.
	_tube("SteamPipe", [Vector3(28.5, TUN + 0.6, -1.9), Vector3(36, TUN + 0.6, -1.9), Vector3(42, TUN + 0.6, -0.5)], 0.4, _mat(Color(0.55, 0.38, 0.25), 0.6, 0.6), g)
	_hazard("Steam", "damage", Vector3(33, TUN + 1.5, -1.3), Vector3(3.5, 1.5, 1.2), g, {"dps": 14.0, "pulse_on": 1.4, "pulse_off": 3.0, "fx": "steam"})
	# The service tunnel from the launch pit's landing back to the hall:
	# up a ramp, through the flooded dip (weapons jam in the water).
	var spts := [Vector3(-15.5, PIT, 62.5), Vector3(-22, PIT, 62.5), Vector3(-22, TUN, 44), Vector3(-22, TUN, 40),
		Vector3(-22, TUN - 1.2, 35), Vector3(-22, TUN - 1.2, 26), Vector3(-22, TUN, 21), Vector3(-22, TUN, 8.6)]
	_corridor_path("ServiceTunnel", spts, 7.0, -2.0, floor_t, dark, g)
	var water := ShaderMaterial.new()
	water.shader = load("res://shaders/water.gdshader")
	water.set_shader_parameter("shallow", Color(0.22, 0.3, 0.26))
	water.set_shader_parameter("deep", Color(0.06, 0.12, 0.12))
	_own(_mi("FloodWater", _box(Vector3(7.0, 0.05, 15.2)), water, Transform3D(Basis.IDENTITY, Vector3(-22, TUN - 0.5, 30.5))), g)
	_hazard("Flood", "jam", Vector3(-22, TUN - 0.4, 30.5), Vector3(3.5, 1.0, 6.5), g)
	_own(_mi("Waterline", _box(Vector3(0.05, 0.12, 15.2)), yellow, Transform3D(Basis.IDENTITY, Vector3(-25.48, TUN + 0.2, 30.5))), g)
	_own(_mi("Waterline", _box(Vector3(0.05, 0.12, 15.2)), yellow, Transform3D(Basis.IDENTITY, Vector3(-18.52, TUN + 0.2, 30.5))), g)
	_audio_zone("ServiceEcho", Vector3(-22, -6, 36), Vector3(8, 10, 56), ["echo"], g)
	# The spawn alcove off the hall's south side.
	_floor("AlcoveFloor", Rect2(12, 8, 10, 8), TUN, floor_t, g, "concrete", 1.0)
	_wall("AlcoveW", 11, 12, 8, 17, y0, y1, dark, g)
	_wall("AlcoveE", 22, 23, 8, 17, y0, y1, dark, g)
	_wall("AlcoveS", 11, 23, 16, 17, y0, y1, dark, g)
	_own(_mi("AlcoveLamp", _box(Vector3(3.0, 0.16, 0.6)), lamp_m, Transform3D(Basis.IDENTITY, Vector3(17, -2.1, 12))), g)
	_light("AlcoveLight", Vector3(17, -3.6, 12), Color(1.0, 0.82, 0.58), 1.5, 12.0, g)


# ================================================================ the bunker
func _bunker(g0: Node) -> void:
	var g := _group("Bunker", g0)
	var bw := _tex_mat(Color(0.8, 0.79, 0.74), "asphalt", 0.06, 0.95)
	# Walls (from inside the ground slab up to the roof).
	_wall("WallN", -30, 24, -72, -70.5, -2, 6, bw, g)
	_wall("WallS", -30, 8, -43.5, -42, -2, 6, bw, g)
	_wall("WallS", 8, 20, -43.5, -42, 5, 6, bw, g)
	_wall("WallS", 20, 24, -43.5, -42, -2, 6, bw, g)
	_wall("WallW", -30, -28.5, -70.5, -43.5, -2, 6, bw, g)
	_wall("WallE", 22.5, 24, -70.5, -62, -2, 6, bw, g)
	_wall("WallE", 22.5, 24, -62, -52, 5, 6, bw, g)
	_wall("WallE", 22.5, 24, -52, -43.5, -2, 6, bw, g)
	# An olive band round the outside and the floodlit door frames.
	# (the south and east bands stop at the doors: they ran across both
	# doorways, Oct 11 notes)
	_own(_mi("Band", _box(Vector3(54.2, 1.2, 0.05)), olive, Transform3D(Basis.IDENTITY, Vector3(-3, 4.6, -72.05))), g)
	for xs: Array in [[-30.1, 7.4], [20.6, 24.1]]:
		_own(_mi("Band", _box(Vector3(xs[1] - xs[0], 1.2, 0.05)), olive, Transform3D(Basis.IDENTITY, Vector3((xs[0] + xs[1]) * 0.5, 4.6, -41.95))), g)
	_own(_mi("Band", _box(Vector3(0.05, 1.2, 30.2)), olive, Transform3D(Basis.IDENTITY, Vector3(-30.05, 4.6, -57))), g)
	for zs: Array in [[-72.1, -62.0], [-52.0, -41.9]]:
		_own(_mi("Band", _box(Vector3(0.05, 1.2, zs[1] - zs[0])), olive, Transform3D(Basis.IDENTITY, Vector3(24.05, 4.6, (zs[0] + zs[1]) * 0.5))), g)
	_solid_box("DoorFrame", Vector3(14.0, 0.8, 1.2), Transform3D(Basis.IDENTITY, Vector3(14, 5.5, -41.6)), rust, g, "metal")
	for x: float in [7.4, 20.6]:
		_solid_box("DoorJamb", Vector3(1.2, 6.0, 1.4), Transform3D(Basis.IDENTITY, Vector3(x, 3.0, -41.6)), rust, g, "metal")
	# (the slid-back leaf, bevelled at its free end so nothing catches on it)
	_hull_body("DoorLeaf", PackedVector3Array([Vector3(0.6, 0, -42), Vector3(6.8, 0, -42), Vector3(1.4, 0, -41.2), Vector3(6.8, 0, -41.2),
		Vector3(0.6, 5, -42), Vector3(6.8, 5, -42), Vector3(1.4, 5, -41.2), Vector3(6.8, 5, -41.2)]), Transform3D.IDENTITY, rust, g, "metal")
	var stripes: Array = []
	for k in 7:
		stripes.append(Transform3D(Basis(Vector3.BACK, 0.7) * Basis.from_scale(Vector3(0.4, 1.3, 0.05)), Vector3(1.6 + k * 0.75, 4.3, -41.17)))
	_scatter("LeafStripes", _box(Vector3.ONE), yellow, stripes, [], g, false)
	_solid_box("EastFrame", Vector3(1.2, 0.8, 12.0), Transform3D(Basis.IDENTITY, Vector3(24.4, 5.5, -57)), rust, g, "metal")
	for p: Vector3 in [Vector3(14, 6.2, -41.3), Vector3(24.7, 6.2, -57)]:
		_own(_mi("DoorLamp", _box(Vector3(2.6, 0.4, 0.6)), lamp_m, Transform3D(Basis.IDENTITY, p)), g)
	_floodlight("DoorFlood", Vector3(4, 0, -38.5), 9.0, Vector3(14, 0, -34), g, 3.0)
	_floodlight("DoorFlood2", Vector3(27.5, 0, -45), 9.0, Vector3(30, 0, -56), g, 2.5)
	# Inside: a painted floor, consoles, a status board, lights.
	_own(_mi("FloorPaint", _box(Vector3(51, 0.02, 18.4)), _mat(Color(0.36, 0.4, 0.33), 0.85), Transform3D(Basis.IDENTITY, Vector3(-3, 0.012, -61.3))), g)
	_own(_mi("FloorPaint", _box(Vector3(16.4, 0.02, 8.4)), _mat(Color(0.36, 0.4, 0.33), 0.85), Transform3D(Basis.IDENTITY, Vector3(14.3, 0.012, -47.8))), g)
	for k in 5:
		var x := -20.0 + k * 6.0
		_solid_box("Console", Vector3(5.0, 1.4, 1.8), Transform3D(Basis.IDENTITY, Vector3(x, 0.7, -69.2)), _mat(Color(0.5, 0.52, 0.45), 0.6, 0.3), g, "metal")
		_own(_mi("Screen", _box(Vector3(3.6, 0.8, 0.05)), _mat(Color(0.3, 0.9, 0.5), 0.3, 0.0, 1.4), Transform3D(Basis(Vector3.RIGHT, -0.4), Vector3(x, 1.55, -68.4))), g)
	_own(_mi("Board", _box(Vector3(18.0, 3.4, 0.1)), _mat(Color(0.12, 0.16, 0.2), 0.5), Transform3D(Basis.IDENTITY, Vector3(-6, 3.6, -70.43))), g)
	var dots: Array = []
	var dcol: Array = []
	for k in 40:
		dots.append(Transform3D(Basis.from_scale(Vector3(0.3, 0.3, 0.04)), Vector3(-14.5 + (k % 10) * 1.9, 2.4 + (k / 10) * 0.8, -70.37)))
		dcol.append([Color(1.0, 0.25, 0.2), Color(0.3, 1.0, 0.4), Color(1.0, 0.8, 0.2)][rng.randi() % 3])
	var dm := _vertex_color_mat(0.4)
	dm.emission_enabled = true
	dm.emission = Color(0.6, 0.6, 0.5)
	_scatter("BoardLights", _box(Vector3.ONE), dm, dots, dcol, g, false)
	_solid_box("Pillar", Vector3(1.8, 6.0, 1.8), Transform3D(Basis.IDENTITY, Vector3(-4, 3.0, -58)), bw, g, "concrete")
	for p: Vector3 in [Vector3(-18, 5.2, -62), Vector3(0, 5.2, -64), Vector3(14, 5.2, -56), Vector3(14, 5.2, -48)]:
		_own(_mi("RoomLamp", _box(Vector3(3.0, 0.15, 0.6)), lamp_m, Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.7)), g)
		var l := _light("RoomLight", p, Color(1.0, 0.86, 0.62), 1.8, 18.0, g)
		l.shadow_enabled = false
	_crate_stack(Vector3(-21, 0, -60), 0.1, 1, g)
	_audio_zone("BunkerEcho", Vector3(-3, 3, -57), Vector3(50, 6, 26), ["echo"], g)
	# The ramp well down to the tunnels (along the south wall, going west).
	_wall("WellN", -26.8, 6, -52.8, -52, TUN - 1.0, 0, dark, g)
	_wall("WellW", -26.8, -26, -52.8, -43.5, TUN - 1.0, 0, dark, g)
	# (no slot between the well and the west wall: a solid pier fills it)
	_wall("Pier", -28.5, -26, -52.8, -43.5, 0, 6, bw, g)
	# Bevelled fillets in the room's inside corners (cars slide out of them).
	for cn: Array in [[Vector2(-28.5, -52.8), Vector2(1, 0), Vector2(0, -1)], [Vector2(-28.5, -70.5), Vector2(1, 0), Vector2(0, 1)],
			[Vector2(22.5, -70.5), Vector2(-1, 0), Vector2(0, 1)], [Vector2(22.5, -43.5), Vector2(-1, 0), Vector2(0, -1)]]:
		var o: Vector2 = cn[0]
		var a2: Vector2 = o + (cn[1] as Vector2) * 2.2
		var b2: Vector2 = o + (cn[2] as Vector2) * 2.2
		_hull_body("Fillet", PackedVector3Array([Vector3(o.x, 0, o.y), Vector3(a2.x, 0, a2.y), Vector3(b2.x, 0, b2.y),
			Vector3(o.x, 1.6, o.y), Vector3(a2.x, 1.6, a2.y), Vector3(b2.x, 1.6, b2.y)]), Transform3D.IDENTITY, bw, g, "concrete")
	_wall("WellS", -18, 6, -43.5, -42, TUN - 1.0, -2, dark, g)
	_kicker("WellRamp", Vector3(-18, TUN, -47.75), -PI * 0.5, 24.0, 8.5, -TUN, ramp_m, g, 0.0, "concrete")
	_floor("WellFoot", Rect2(-26, -52, 8, 8.5), TUN, floor_t, g, "concrete", 1.0)
	_wall("WellRail", -26, -12, -52.4, -52.0, 0, 1.0, steel, g, "metal")
	_wall("WellRail", -8, 6, -52.4, -52.0, 0, 1.0, steel, g, "metal")
	var wr: Array = []
	for k in 8:
		wr.append(Transform3D(Basis.from_scale(Vector3(1.6, 0.06, 0.42)), Vector3(-24.0 + k * 4.0, 1.03, -52.2)))
	_scatter("WellRailY", _box(Vector3.ONE), yellow, wr, [], g, false)
	for p: Vector3 in [Vector3(-20, -3.0, -48), Vector3(-4, -2.0, -48)]:
		var l := _light("WellLight", p, Color(1.0, 0.82, 0.58), 1.6, 14.0, g)
		l.shadow_enabled = false
	# The roof: slab, parapets (open at the west landing and the radar
	# ramp), the ramp on to the radar bridge, antennas, vents, sandbags.
	_floor("Roof", Rect2(-30, -72, 54, 30), ROOF, roof_m, g, "concrete", 1.0)
	_wall("Parapet", -30, 0, -72, -71.4, ROOF, ROOF + 1.0, bw, g)
	_wall("Parapet", -30, 24, -42.6, -42, ROOF, ROOF + 1.0, bw, g)
	_wall("Parapet", -30, -29.4, -62, -42.6, ROOF, ROOF + 1.0, bw, g)
	_wall("Parapet", 23.4, 24, -64, -42.6, ROOF, ROOF + 1.0, bw, g)
	_kicker("RadarRamp", Vector3(0, ROOF, -68), -PI * 0.5, 24.0, 8.0, RADAR - ROOF, roof_m, g, 0.0, "concrete")
	_hull_body("RadarRampRail", PackedVector3Array([Vector3(0, ROOF, -72), Vector3(24, RADAR, -72), Vector3(0, ROOF + 1.0, -72), Vector3(24, RADAR + 1.0, -72),
		Vector3(0, ROOF, -71.6), Vector3(24, RADAR, -71.6), Vector3(0, ROOF + 1.0, -71.6), Vector3(24, RADAR + 1.0, -71.6)]), Transform3D.IDENTITY, steel, g, "metal")
	for p: Vector3 in [Vector3(-22, ROOF, -55), Vector3(8, ROOF, -58)]:
		_solid_box("Vent", Vector3(3.2, 1.6, 3.2), Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.8), steel, g, "metal")
		_own(_mi("VentCap", _box(Vector3(3.8, 0.3, 3.8)), steel, Transform3D(Basis.IDENTITY, p + Vector3.UP * 2.0)), g)
	_sandbags(Vector3(-18, ROOF, -45.5), 0.0, 9.0, g)
	_sandbags(Vector3(12, ROOF, -45.5), 0.0, 7.0, g)
	for p: Vector3 in [Vector3(-26, ROOF, -46), Vector3(19, ROOF, -60)]:
		_antenna(p, 14.0, g)
	_floodlight("RoofFlood", Vector3(-27, ROOF, -45), 6.0, Vector3(-10, ROOF, -60), g, 2.0)
	# The west ramp up to the roof (from the compound) and its landing.
	_kicker("WestRoofRamp", Vector3(-35, 0, -36), 0.0, 26.0, 10.0, ROOF, ramp_m, g, 0.0, "concrete")
	_solid_box("RoofLanding", Vector3(10, ROOF, 10), Transform3D(Basis.IDENTITY, Vector3(-35, ROOF * 0.5, -67)), bw, g, "concrete")
	_own(_mi("LandingTop", _box(Vector3(10, 0.04, 10)), roof_m, Transform3D(Basis.IDENTITY, Vector3(-35, ROOF + 0.02, -67))), g)
	_wall("Parapet", -40, -30, -72, -71.4, ROOF, ROOF + 1.0, bw, g)
	_wall("Parapet", -40, -39.4, -71.4, -62, ROOF, ROOF + 1.0, bw, g)
	# (its outer rail broken half way up)
	for seg: Array in [[-36.0, -44.0], [-50.0, -62.0]]:
		var za: float = seg[0]
		var zb: float = seg[1]
		var ya := ROOF * (-36.0 - za) / 26.0
		var yb := ROOF * (-36.0 - zb) / 26.0
		_hull_body("RampRail", PackedVector3Array([Vector3(-40, ya, za), Vector3(-40, yb, zb), Vector3(-40, ya + 1.0, za), Vector3(-40, yb + 1.0, zb),
			Vector3(-39.6, ya, za), Vector3(-39.6, yb, zb), Vector3(-39.6, ya + 1.0, za), Vector3(-39.6, yb + 1.0, zb)]), Transform3D.IDENTITY, steel, g, "metal")


func _antenna(p: Vector3, h: float, g: Node) -> void:
	_solid_cyl("Mast", 0.22, h, p + Vector3.UP * h * 0.5, steel, g)
	for k in 3:
		_own(_mi("Arm", _box(Vector3(3.0 - k * 0.7, 0.12, 0.12)), steel, Transform3D(Basis(Vector3.UP, k * 0.6), p + Vector3.UP * (h * 0.55 + k * 1.8))), g)
	_own(_mi("Tip", _sphere(0.35, 8), _mat(Color(1.0, 0.2, 0.15), 0.5, 0.0, 3.0), Transform3D(Basis.IDENTITY, p + Vector3.UP * (h + 0.2))), g)


# ================================================================ radar
func _radar(g0: Node) -> void:
	var g := _group("Radar", g0)
	# The platform: a retaining-walled mound, grass on top, a concrete pad.
	_solid_box("Mound", Vector3(24, RADAR - 0.4, 22), Transform3D(Basis.IDENTITY, Vector3(46, (RADAR - 0.4) * 0.5, -61)), wallc, g, "concrete")
	_floor("MoundTop", Rect2(34, -72, 24, 22), RADAR, grass_m, g, "concrete", 0.4)
	_own(_mi("Pad", _cyl(7.0, 0.04, -1.0, 32), pad, Transform3D(Basis.IDENTITY, Vector3(48, RADAR + 0.02, -63))), g)
	var ov: Array = []
	for k in 30:
		var t := rng.randf()
		var p: Vector3
		match k % 3:
			0:
				p = Vector3(lerpf(34, 58, t), RADAR - 0.3, -49.7)
			1:
				p = Vector3(58.3, RADAR - 0.3, lerpf(-72, -50, t))
			_:
				p = Vector3(33.7, RADAR - 0.3, lerpf(-64, -50, t))
		ov.append(Transform3D(Basis.from_scale(Vector3(rng.randf_range(1.0, 2.4), rng.randf_range(0.6, 1.2), rng.randf_range(1.0, 2.0))), p))
	_kit_scatter("MoundBush", KIT_BUSHES, ov, [], g, 1.6)
	_wall("Rail", 34, 58, -72, -71.5, RADAR, RADAR + 1.0, wallc, g)
	_wall("Rail", 57.5, 58, -71.5, -50, RADAR, RADAR + 1.0, wallc, g)
	_wall("Rail", 34, 40, -50.5, -50, RADAR, RADAR + 1.0, wallc, g)
	_wall("Rail", 56, 58, -50.5, -50, RADAR, RADAR + 1.0, wallc, g)
	_wall("Rail", 34, 34.5, -64, -55, RADAR, RADAR + 1.0, wallc, g)
	# The bridge from the bunker roof ramp.
	_floor("Bridge", Rect2(24, -72, 10, 8), RADAR, grate, g, "metal", 0.5)
	_wall("BridgeRail", 24, 34, -72, -71.7, RADAR, RADAR + 1.0, steel, g, "metal")
	_wall("BridgeRail", 24, 34, -64.3, -64, RADAR, RADAR + 1.0, steel, g, "metal")
	_solid_cyl("BridgeLeg", 0.45, RADAR - 0.5, Vector3(29, (RADAR - 0.5) * 0.5, -68), steel, g)
	# The bank behind the bunker and the radar (no blind alley along the
	# north fence).
	# (from the north-west tower's ramp, which it backs, to the radar's
	# far corner)
	_solid_box("Bank", Vector3(140.5, 3.0, 4.0), Transform3D(Basis.IDENTITY, Vector3(-11.75, 1.5, -74.0)), dirt_m, g, "concrete")
	_floor("BankTop", Rect2(-82, -76, 140.5, 4.0), 3.02, grass_m, g, "concrete", 0.1)
	_solid_box("Bank", Vector3(22.0, 3.0, 3.0), Transform3D(Basis.IDENTITY, Vector3(-71.0, 1.5, -70.5)), dirt_m, g, "concrete")
	_floor("BankTop", Rect2(-82, -72, 22.0, 3.0), 3.02, grass_m, g, "concrete", 0.1)
	var bb: Array = []
	for k in 60:
		var s2 := rng.randf_range(1.0, 2.0)
		var bx := rng.randf_range(-81, 57)
		bb.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(s2, s2 * 0.7, s2)), Vector3(bx, 3.0, rng.randf_range(-75.5, -72.5 if bx > -60.0 else -69.5))))
	_kit_scatter("BankBush", KIT_BUSHES, bb, [], g, 1.0)
	# The long descent to the east compound.
	_kicker("Descent", Vector3(49, 0, -22), 0.0, 28.0, 10.0, RADAR, ramp_m, g, 0.0, "concrete")
	for seg: Array in [[-22.0, -34.0], [-40.0, -50.0]]:
		for x: float in [44.0, 53.6]:
			var za: float = seg[0]
			var zb: float = seg[1]
			var ya := RADAR * (-22.0 - za) / 28.0
			var yb := RADAR * (-22.0 - zb) / 28.0
			_hull_body("DescentRail", PackedVector3Array([Vector3(x, ya, za), Vector3(x, yb, zb), Vector3(x, ya + 1.0, za), Vector3(x, yb + 1.0, zb),
				Vector3(x + 0.4, ya, za), Vector3(x + 0.4, yb, zb), Vector3(x + 0.4, ya + 1.0, za), Vector3(x + 0.4, yb + 1.0, zb)]), Transform3D.IDENTITY, steel, g, "metal")
	# The dish (it turns slowly), its pedestal, struts and the mast.
	_solid_cyl("Pedestal", 1.8, 4.0, Vector3(48, RADAR + 2.0, -63), steel, g)
	var dish := Node3D.new()
	dish.name = "Dish"
	dish.position = Vector3(48, RADAR + 4.0, -63)
	dish.set_script(load("res://scripts/spinner.gd"))
	dish.set("axis", Vector3.UP)
	dish.set("speed", 0.04)
	var dm := _mat(Color(0.86, 0.87, 0.85), 0.5, 0.2)
	var tilt := Basis(Vector3.RIGHT, -0.55)
	dish.add_child(_mi("Yoke", _box(Vector3(5.0, 1.2, 1.6)), steel, Transform3D(Basis.IDENTITY, Vector3(0, 0.6, 0))))
	dish.add_child(_mi("Bowl", _cyl(7.0, 2.4, 1.4, 28), dm, Transform3D(tilt * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 4.5, 0.5))))
	dish.add_child(_mi("Back", _cyl(1.6, 1.6, 1.2, 16), steel, Transform3D(tilt * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 4.0, 2.0))))
	for k in 3:
		var a := TAU * k / 3.0
		var tipp := tilt * Vector3(0, 0, -5.5) + Vector3(0, 4.5, 0.5)
		var rim := tilt * Vector3(cos(a) * 6.0, sin(a) * 6.0, -0.8) + Vector3(0, 4.5, 0.5)
		var d := tipp - rim
		dish.add_child(_mi("Strut", _cyl(0.1, d.length()), steel, Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), (tipp + rim) * 0.5)))
	dish.add_child(_mi("Feed", _sphere(0.5, 8), _mat(Color(0.9, 0.3, 0.2), 0.5), Transform3D(Basis.IDENTITY, tilt * Vector3(0, 0, -5.5) + Vector3(0, 4.5, 0.5))))
	_own(dish, g)
	_antenna(Vector3(55, RADAR, -69), 12.0, g)
	_sandbags(Vector3(39, RADAR, -58), PI * 0.5, 6.0, g)
	_sandbags(Vector3(52, RADAR, -54.5), 0.0, 6.0, g)
	_floodlight("RadarFlood", Vector3(56.5, RADAR, -52), 5.0, Vector3(46, RADAR, -64), g, 2.0)


# ================================================================ watchtowers
func _towers(g0: Node) -> void:
	var g := _group("Watchtowers", g0)
	# [platform, ramp foot, ramp yaw, inner side broken]
	_tower("TowerNW", Rect2(-92, -70, 10, 10), Vector3(-60, 0, -65), PI * 0.5, g, ["s"], ["n", "w"])
	_tower("TowerSE", Rect2(82, 60, 10, 10), Vector3(60, 0, 65), -PI * 0.5, g, ["n"], ["s", "e"])


## A rusted watchtower: a platform at 6 m on four legs, a roof over it, a
## collapsed concrete wall leaning up to it as the ramp. `broken` sides
## have gaps in their rail; `solid` sides (towards the fence) are intact.
func _tower(node_name: String, plat: Rect2, foot: Vector3, yaw: float, parent: Node, broken: Array, solid: Array) -> void:
	var g := _group(node_name, parent)
	var hgt := 6.0
	var c := plat.get_center()
	_floor("Deck", plat, hgt, _mat(Color(0.4, 0.33, 0.26), 0.8, 0.3), g, "metal", 0.6)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_solid_box("Leg", Vector3(0.7, hgt - 0.6, 0.7), Transform3D(Basis.IDENTITY, Vector3(c.x + sx * 4.4, (hgt - 0.6) * 0.5, c.y + sz * 4.4)), rust, g, "metal")
			_solid_cyl("RoofPost", 0.15, 3.2, Vector3(c.x + sx * 4.6, hgt + 1.6, c.y + sz * 4.6), rust, g)
	for k in 2:
		_tube("Brace", [Vector3(c.x - 4.4, 0.5 + k * 2.6, c.y - 4.4), Vector3(c.x + 4.4, 2.6 + k * 2.6, c.y - 4.4), Vector3(c.x + 4.4, 0.5 + k * 2.6, c.y + 4.4), Vector3(c.x - 4.4, 2.6 + k * 2.6, c.y + 4.4), Vector3(c.x - 4.4, 0.5 + k * 2.6, c.y - 4.4)], 0.09, rust, g)
	_own(_mi("Roof", _box(Vector3(11, 0.4, 11)), _mat(Color(0.3, 0.33, 0.22), 0.8, 0.3), Transform3D(Basis(Vector3.RIGHT, 0.06), Vector3(c.x, hgt + 3.3, c.y))), g)
	var lamp := _light("TowerLamp", Vector3(c.x, hgt + 2.6, c.y), Color(1.0, 0.85, 0.6), 1.2, 12.0, g)
	lamp.shadow_enabled = false
	# The rails: n/s/e/w sides of the deck; the ramp side stays open.
	var ramp_side := "e" if foot.x > c.x + 5.0 else ("w" if foot.x < c.x - 5.0 else ("s" if foot.z > c.y else "n"))
	for side: String in ["n", "s", "e", "w"]:
		if side == ramp_side:
			continue
		var along_x := side == "n" or side == "s"
		var fixed := (plat.position.y + 0.2 if side == "n" else plat.end.y - 0.2) if along_x else (plat.position.x + 0.2 if side == "w" else plat.end.x - 0.2)
		var lo := plat.position.x if along_x else plat.position.y
		var hi := plat.end.x if along_x else plat.end.y
		var pieces: Array = [[lo, hi]]
		if side in broken:
			pieces = [[lo, lo + 3.0], [hi - 2.5, hi]]
		var h2 := 1.2 if side in solid else 1.0
		for pc in pieces:
			var a: float = pc[0]
			var b: float = pc[1]
			if along_x:
				_wall("Rail", a, b, fixed - 0.2, fixed + 0.2, hgt, hgt + h2, rust, g, "metal")
			else:
				_wall("Rail", fixed - 0.2, fixed + 0.2, a, b, hgt, hgt + h2, rust, g, "metal")
	# The collapsed wall: a broken slab leaning up to the deck.
	var len := absf(foot.x - (plat.end.x if foot.x > c.x else plat.position.x))
	var slab := _tex_mat(Color(0.62, 0.61, 0.57), "stone", 0.15)
	_kicker("Collapsed", foot, yaw, len, 8.0, hgt, slab, g, 0.0, "concrete")
	var rb: Array = []
	var dirx := -signf(foot.x - c.x)
	for k in 10:
		rb.append(Transform3D(Basis(Vector3.FORWARD, rng.randf_range(-0.5, 0.5)) * Basis.from_scale(Vector3(0.07, rng.randf_range(0.8, 1.8), 0.07)), Vector3(foot.x + dirx * rng.randf_range(2, len - 2), 0.2, foot.z + (4.15 if k % 2 == 0 else -4.15))))
	_scatter("Rebar", _cyl(1.0, 1.0, -1.0, 5), rust, rb, [], g)
	for k in 6:
		var p := Vector3(foot.x + dirx * rng.randf_range(1, len - 1), 0.4, foot.z + signf(foot.z) * 5.2 + rng.randf_range(-0.5, 0.5))
		_solid_box("Rubble", Vector3.ONE * rng.randf_range(0.8, 1.4), Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf())), p), slab, g, "concrete")
	# A searchlight on the deck rail.
	_own(_mi("Searchlight", _cyl(0.6, 1.0, 0.8, 12), steel, Transform3D(Basis(Vector3.RIGHT, PI * 0.4), Vector3(c.x + 3.5, hgt + 1.9, c.y - 3.5))), g)


# ================================================================ props
func _crate_stack(at: Vector3, yaw: float, rows: int, parent: Node) -> void:
	var b := Basis(Vector3.UP, yaw)
	var cm := _mat(Color(0.34, 0.37, 0.2), 0.85)
	var frame := _mat(Color(0.24, 0.26, 0.14), 0.85)
	var cells := [[Vector3(-1.6, 0, 0), 0], [Vector3(1.6, 0, 0), 0], [Vector3(0, 0, 0), 1]]
	for cl in cells:
		var lvl: int = cl[1]
		if lvl >= rows:
			continue
		var p: Vector3 = at + b * ((cl[0] as Vector3) + Vector3.UP * (1.5 + lvl * 3.0))
		_solid_box("Crate", Vector3(3.0, 3.0, 3.0), Transform3D(b, p), cm, parent, "metal")
		var edges: Array = []
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				edges.append(Transform3D(b * Basis.from_scale(Vector3(0.2, 3.04, 0.2)), p + b * Vector3(sx * 1.45, 0, sz * 1.45)))
		edges.append(Transform3D(b * Basis.from_scale(Vector3(0.12, 0.5, 3.04)), p + b * Vector3(1.51, 0.4, 0)))
		edges.append(Transform3D(b * Basis.from_scale(Vector3(0.12, 0.5, 3.04)), p + b * Vector3(-1.51, 0.4, 0)))
		_scatter("CrateFrame", _box(Vector3.ONE), frame, edges, [], parent)
		_own(_mi("Stencil", _box(Vector3(1.4, 0.35, 0.04)), _mat(Color(0.85, 0.85, 0.75, 0.7), 0.8), Transform3D(b, p + b * Vector3(0, -0.4, 1.53))), parent)


func _sandbags(at: Vector3, yaw: float, length: float, parent: Node) -> void:
	var b := Basis(Vector3.UP, yaw)
	var bags: Array = []
	var n := int(length / 1.1)
	for row in 3:
		for k in n - (row % 2):
			var x := -length * 0.5 + 0.55 + k * 1.1 + (row % 2) * 0.55
			bags.append(Transform3D(b * Basis(Vector3.BACK, PI * 0.5) * Basis.from_scale(Vector3(0.75, 1.0, 1.0)), at + b * Vector3(x, 0.22 + row * 0.4, 0)))
	var bag := CapsuleMesh.new()
	bag.radius = 0.3
	bag.height = 1.15
	bag.radial_segments = 8
	bag.rings = 2
	_scatter("Sandbags", bag, _mat(Color(0.52, 0.5, 0.36), 0.95), bags, [], parent)
	_collider("SandbagWall", _box_shape(Vector3(length, 1.3, 0.9)), Transform3D(b, at + Vector3.UP * 0.65), parent, "concrete")


## A red-and-white jersey barrier run from a to b.
func _barriers(a: Vector3, bpt: Vector3, parent: Node) -> void:
	var d := bpt - a
	var n := maxi(1, int(round(d.length() / 3.2)))
	var yaw := atan2(d.x, d.z)
	var bs := Basis(Vector3.UP, yaw)
	for k in n:
		var p := a.lerp(bpt, (k + 0.5) / n)
		var hw := 0.38
		var pts := PackedVector3Array([Vector3(-0.8, 0, -1.55), Vector3(0.8, 0, -1.55), Vector3(-0.8, 0, 1.55), Vector3(0.8, 0, 1.55),
			Vector3(-hw, 0.3, -1.55), Vector3(hw, 0.3, -1.55), Vector3(-hw, 0.3, 1.55), Vector3(hw, 0.3, 1.55),
			Vector3(-0.22, 1.1, -1.55), Vector3(0.22, 1.1, -1.55), Vector3(-0.22, 1.1, 1.55), Vector3(0.22, 1.1, 1.55)])
		_hull_body("Barrier", pts, Transform3D(bs, p), red if k % 2 == 0 else white, parent, "concrete")


## A free-standing blast door in its frame (big cover).
func _blast_door(at: Vector3, yaw: float, parent: Node) -> void:
	var b := Basis(Vector3.UP, yaw)
	for s: float in [-1.0, 1.0]:
		_solid_box("FramePost", Vector3(1.4, 6.5, 1.8), Transform3D(b, at + b * Vector3(s * 4.2, 3.25, 0)), wallc, parent, "concrete")
	_solid_box("FrameTop", Vector3(9.8, 1.2, 1.8), Transform3D(b, at + b * Vector3(0, 7.1, 0)), wallc, parent, "concrete")
	_solid_box("Door", Vector3(7.0, 6.2, 1.0), Transform3D(b * Basis(Vector3.UP, 0.08), at + b * Vector3(0, 3.1, 0.3)), rust, parent, "metal")
	# (sloped fillets either side so a car can't wedge between door and post)
	for s: float in [-1.0, 1.0]:
		_hull_body("Fillet", PackedVector3Array([Vector3(s * 3.4, 0, -0.9), Vector3(s * 3.4, 0, 0.9), Vector3(s * 3.5, 6.2, -0.9), Vector3(s * 3.5, 6.2, 0.9),
			Vector3(s * 4.2, 0, -0.9), Vector3(s * 4.2, 0, 0.9), Vector3(s * 4.2, 6.2, -0.9), Vector3(s * 4.2, 6.2, 0.9)]), Transform3D(b, at), wallc, parent, "concrete")
	var st: Array = []
	for k in 8:
		st.append(Transform3D(b * Basis(Vector3.UP, 0.08) * Basis(Vector3.BACK, 0.7) * Basis.from_scale(Vector3(0.35, 1.3, 1.04)), at + b * Vector3(-3.0 + k * 0.86, 5.6, 0.3)))
	_scatter("DoorStripes", _box(Vector3.ONE), yellow, st, [], parent, false)
	var rv: Array = []
	var db := b * Basis(Vector3.UP, 0.08)
	for k in 24:
		var f2 := 0.52 if k < 12 else -0.52
		rv.append(Transform3D(db * Basis.from_scale(Vector3.ONE * 0.16), at + b * Vector3(0, 0, 0.3) + db * Vector3(-3.0 + (k % 6) * 1.2, 1.0 + ((k % 12) / 6) * 3.2, f2)))
	_scatter("Rivets", _sphere(1.0, 6), steel, rv, [], parent, false)


func _drums(at: Vector3, count: int, parent: Node) -> void:
	var cols := [Color(0.3, 0.36, 0.2), Color(0.55, 0.22, 0.12), Color(0.24, 0.3, 0.38)]
	# (packed tight: no gaps between them to wedge a car in)
	for k in count:
		var p := at + Vector3((k % 2) * 1.26 - 0.63, 0, (k / 2) * 1.26 - (count / 2) * 0.63)
		_solid_cyl("Drum", 0.62, 1.8, p + Vector3.UP * 0.9, _mat(cols[rng.randi() % cols.size()], 0.7, 0.3), parent)
		_own(_mi("DrumRim", _cyl(0.64, 0.08, -1.0, 14), _mat(Color(0.2, 0.2, 0.2), 0.5, 0.5), Transform3D(Basis.IDENTITY, p + Vector3.UP * 1.2)), parent)


## Giant pine cones (toy scale), lying about. Collision only if `solid`.
func _cones(spots: Array, parent: Node, solid: bool) -> void:
	var bodies: Array = []
	var scales: Array = []
	for s in spots:
		var p: Vector3 = s[0]
		var sz: float = s[1]
		var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, PI * 0.5 - 0.15)
		bodies.append(Transform3D(b * Basis.from_scale(Vector3(0.75, 1.3, 0.75) * sz), p + Vector3.UP * sz * 0.7))
		for k in 5:
			var off := b * Vector3(0, (-0.9 + k * 0.45) * sz, 0)
			scales.append(Transform3D(b * Basis.from_scale(Vector3(0.95 - absf(k - 1.8) * 0.15, 0.22, 0.95 - absf(k - 1.8) * 0.15) * sz), p + Vector3.UP * sz * 0.7 + off))
		if solid:
			_collider("Cone", _cyl_shape(sz * 0.8, sz * 2.4), Transform3D(b, p + Vector3.UP * sz * 0.7), parent, "wood")
	_scatter("ConeCore", _sphere(1.0, 10), _mat(Color(0.42, 0.27, 0.14), 0.9), bodies, [], parent)
	_scatter("ConeScales", _cyl(1.0, 1.0, 0.7, 10), _mat(Color(0.5, 0.33, 0.17), 0.9), scales, [], parent)


func _props(g0: Node) -> void:
	var g := _group("Compound", g0)
	# Red-and-white barrier runs (cover across the open pads).
	for run: Array in [
			[Vector3(-82, 0, -24), Vector3(-72, 0, -24)], [Vector3(-50, 0, -58), Vector3(-42, 0, -58)],
			[Vector3(-96, 0, 2), Vector3(-96, 0, 12)], [Vector3(-52, 0, 40), Vector3(-42, 0, 40)],
			[Vector3(48, 0, -32), Vector3(42, 0, -38)],
			[Vector3(42, 0, 40), Vector3(52, 0, 40)], [Vector3(-12, 0, -4), Vector3(-6, 0, -4)], [Vector3(6, 0, -4), Vector3(12, 0, -4)],
			[Vector3(-44, 0, 64), Vector3(-36, 0, 64)], [Vector3(36, 0, 66), Vector3(44, 0, 66)], [Vector3(66, 0, -50), Vector3(66, 0, -42)]]:
		_barriers(run[0], run[1], g)
	# Military crates.
	for c: Array in [[Vector3(-81, 0, -52), 0.2, 2], [Vector3(-46, 0, -62), -0.3, 1], [Vector3(-14, 0, 30), 0.1, 2],
			[Vector3(89, 0, -47), -0.2, 2], [Vector3(14, 0, 32), 0.3, 1], [Vector3(70, 0, 36), 0.5, 1], [Vector3(-74, 0, 50), -0.4, 2],
			[Vector3(-24, 0, -18), 0.0, 1], [Vector3(39, 0, -36), 0.2, 2], [Vector3(88, 0, -66), 0.0, 1]]:
		_crate_stack(c[0], c[1], c[2], g)
	# Blast doors standing as cover.
	_blast_door(Vector3(-52, 0, -50), 0.4, g)
	_blast_door(Vector3(76, 0, -8), PI * 0.5, g)
	_blast_door(Vector3(-24, 0, 50), PI * 0.5, g)
	_blast_door(Vector3(24, 0, 52), PI * 0.5, g)
	# Fuel drums, sandbags round the pits.
	_drums(Vector3(-80, 0, -16), 6, g)
	_drums(Vector3(93, 0, 4), 6, g)
	_drums(Vector3(59.3, 0, -64), 6, g)
	_sandbags(Vector3(-62, 0, -18), 0.0, 8.0, g)
	_sandbags(Vector3(62, 0, -18), 0.0, 8.0, g)
	_sandbags(Vector3(-20, 0, 38), PI * 0.5, 7.0, g)
	_sandbags(Vector3(20, 0, 44), PI * 0.5, 7.0, g)
	# The launcher: a trailer with a rusting rail and the white dummy rocket.
	_launcher(Vector3(-64, 0, 62), 0.25, g)
	# The old guard shack by the north-west gate.
	_shack(Vector3(-93, 0, -54), PI * 0.5, g)
	# Floodlight towers over the compound.
	_floodlight("Flood", Vector3(-96, 0, -72), 14.0, Vector3(-70, 0, -40), g)
	_floodlight("Flood", Vector3(96, 0, -44), 14.0, Vector3(70, 0, -30), g)
	_floodlight("Flood", Vector3(-96, 0, 76), 14.0, Vector3(-60, 0, 46), g)
	_floodlight("Flood", Vector3(96, 0, 76), 14.0, Vector3(60, 0, 50), g)
	_floodlight("Flood", Vector3(-30, 0, -40), 12.0, Vector3(-10, 0, -20), g, 2.0)
	# Signs by the pits and the tunnels.
	_sign("Sign", Vector3(-18, 0, 34), Vector3(-1, 0, 0), g)
	_sign("Sign", Vector3(18, 0, 34), Vector3(1, 0, 0), g)
	_sign("Sign", Vector3(-30, 0, -39), Vector3(0, 0, 1), g)
	# Giant pine cones (solid ones out on the pads).
	# (all well away from walls and each other: nothing to wedge a car in)
	_cones([[Vector3(-92, 0, -26), 1.3], [Vector3(-46, 0, 52), 1.1], [Vector3(90, 0, -62), 1.4],
		[Vector3(30, 0, 74), 1.2], [Vector3(-92, 0, 30), 1.0], [Vector3(-12, 0, -22), 0.9]], g, true)


func _launcher(at: Vector3, yaw: float, parent: Node) -> void:
	var g := _group("Launcher", parent)
	var b := Basis(Vector3.UP, yaw)
	_solid_box("Trailer", Vector3(5.0, 1.6, 16.0), Transform3D(b, at + Vector3.UP * 1.6), olive, g, "metal")
	var wh: Array = []
	for s: float in [-1.0, 1.0]:
		for z: float in [-5.0, -2.6, 4.5]:
			wh.append(Transform3D(b * Basis(Vector3.FORWARD, PI * 0.5) * Basis.from_scale(Vector3(1.1, 0.7, 1.1)), at + b * Vector3(s * 2.6, 1.1, z)))
	_scatter("Wheels", _cyl(1.0, 1.0, -1.0, 14), _mat(Color(0.08, 0.08, 0.08), 0.9), wh, [], g)
	# The rail, raised at 35 degrees.
	var rb := b * Basis(Vector3.RIGHT, 0.6)
	var rc := at + b * Vector3(0, 7.0, 1.0)
	_solid_box("Rail", Vector3(1.6, 0.8, 18.0), Transform3D(rb, rc), rust, g, "metal")
	_solid_box("RailStrut", Vector3(1.0, 6.0, 1.0), Transform3D(b * Basis(Vector3.RIGHT, -0.3), at + b * Vector3(0, 4.6, 3.5)), rust, g, "metal")
	var up := rb * Vector3(0, 1, 0)
	var along := rb * Vector3(0, 0, -1)
	var rk := rc + up * 2.0
	var rkb := Basis(Quaternion(Vector3.UP, along))
	_own(_mi("Rocket", _cyl(1.5, 14.0, -1.0, 20), white, Transform3D(rkb, rk)), g)
	_own(_mi("Nose", _cyl(1.5, 3.6, 0.0, 20), red, Transform3D(rkb, rk + along * 8.8)), g)
	_own(_mi("Band", _cyl(1.53, 0.7, -1.0, 20), red, Transform3D(rkb, rk + along * 3.5)), g)
	for k in 4:
		var a := k * PI * 0.5
		_own(_mi("Fin", _box(Vector3(0.15, 2.6, 2.2)), red, Transform3D(rkb * Basis(Vector3.UP, a), rk - along * 6.0 + rkb * Basis(Vector3.UP, a) * Vector3(1.6, 0, 0))), g)


func _shack(at: Vector3, yaw: float, parent: Node) -> void:
	var g := _group("GuardShack", parent)
	var b := Basis(Vector3.UP, yaw)
	var wm := _mat(Color(0.62, 0.6, 0.5), 0.85)
	_solid_box("Hut", Vector3(6.0, 4.2, 5.0), Transform3D(b, at + Vector3.UP * 2.1), wm, g, "wood")
	_own(_mi("Roof", _box(Vector3(7.0, 0.4, 6.0)), _mat(Color(0.3, 0.33, 0.24), 0.8), Transform3D(b * Basis(Vector3.RIGHT, 0.08), at + Vector3.UP * 4.4)), g)
	_own(_mi("Window", _box(Vector3(3.0, 1.4, 0.05)), _mat(Color(0.12, 0.16, 0.18), 0.3, 0.3), Transform3D(b, at + b * Vector3(0, 2.6, 2.52))), g)
	_own(_mi("Door", _box(Vector3(1.4, 3.0, 0.05)), _mat(Color(0.35, 0.28, 0.2), 0.8), Transform3D(b, at + b * Vector3(3.02, 1.5, 0) * Vector3(1, 1, 1) + b * Vector3(0, 0, 0))), g)
	# The gate barrier arm (raised).
	_solid_cyl("GatePost", 0.3, 1.4, at + b * Vector3(0, 0.7, 4.2), red, g)
	_own(_mi("GateArm", _box(Vector3(0.25, 0.25, 8.0)), white, Transform3D(b * Basis(Vector3.RIGHT, 1.2), at + b * Vector3(0, 1.4 + 3.7, 4.2 - 1.4))), g)


# ================================================================ boundary
func _boundary(g0: Node) -> void:
	var g := _group("Boundary", g0)
	# The chain-link fence, with broken gaps (stopped by barbed wire coils).
	var gaps := {"w": [16.0, 24.0], "e": [-34.0, -26.0], "n": [64.0, 72.0], "s": [-56.0, -48.0]}
	var sides := [["w", Vector3(X0, 0, Z0), Vector3(X0, 0, Z1)], ["e", Vector3(X1, 0, Z0), Vector3(X1, 0, Z1)],
		["n", Vector3(X0, 0, Z0), Vector3(X1, 0, Z0)], ["s", Vector3(X0, 0, Z1), Vector3(X1, 0, Z1)]]
	for sd in sides:
		var key: String = sd[0]
		var a: Vector3 = sd[1]
		var b: Vector3 = sd[2]
		var gp: Array = gaps[key]
		var along_z := key == "w" or key == "e"
		var g0p := Vector3(a.x, 0, gp[0]) if along_z else Vector3(gp[0], 0, a.z)
		var g1p := Vector3(a.x, 0, gp[1]) if along_z else Vector3(gp[1], 0, a.z)
		_fence_line("Fence" + key, a, g0p, 3.6, g)
		_fence_line("Fence" + key, g1p, b, 3.6, g)
		for seg: Array in [[a, g0p], [g1p, b]]:
			_tube("Wire", [(seg[0] as Vector3) + Vector3.UP * 3.75, (seg[1] as Vector3) + Vector3.UP * 3.75], 0.04, steel, g)
			_tube("Wire", [(seg[0] as Vector3) + Vector3.UP * 3.95, (seg[1] as Vector3) + Vector3.UP * 3.95], 0.04, steel, g)
		# The gap: a fallen panel outside, coils of wire across it.
		var mid := (g0p + g1p) * 0.5
		var out := Vector3(-1, 0, 0) if key == "w" else (Vector3(1, 0, 0) if key == "e" else (Vector3(0, 0, -1) if key == "n" else Vector3(0, 0, 1)))
		var along := (g1p - g0p).normalized()
		var pm := _mat(Color(0.55, 0.6, 0.62, 0.35), 0.5, 0.6)
		pm.cull_mode = BaseMaterial3D.CULL_DISABLED
		_own(_mi("FallenPanel", _box(Vector3(8.0, 0.08, 3.4)), pm, Transform3D(Basis.looking_at(along, Vector3.UP) * Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, 0.12), mid + out * 2.6 + Vector3.UP * 0.3)), g)
		var coil: Array = []
		for row: float in [-0.6, 0.6]:
			for k in 18:
				var tilt := Basis(along.cross(Vector3.UP).normalized(), 0.35 if k % 2 == 0 else -0.35)
				coil.append(Transform3D(tilt * Basis(Quaternion(Vector3.UP, along)) * Basis.from_scale(Vector3.ONE * 0.8), g0p + along * (0.4 + k * 0.42) - out * (0.6 + row) + Vector3.UP * 0.8))
		var torus := TorusMesh.new()
		torus.inner_radius = 0.92
		torus.outer_radius = 1.0
		torus.rings = 16
		torus.ring_segments = 4
		_scatter("Coil", torus, _mat(Color(0.55, 0.57, 0.6), 0.35, 0.85), coil, [], g, false)
		_collider("CoilBlock", _box_shape(Vector3(1.6, 1.6, 8.0)), Transform3D(Basis.looking_at(along, Vector3.UP), mid - out * 0.6 + Vector3.UP * 0.8), g, "metal")
		_hazard("Wire" + key, "damage", mid - out * 1.6 + Vector3.UP * 0.8, (Vector3(1.2, 0.9, 4.0) if along_z else Vector3(4.0, 0.9, 1.2)), g, {"dps": 10.0})
		_sign("WireSign", mid - out * 3.6 + along * 5.0, -out, g)
	# Brush just inside the fence: soft ground that slows you, bushes.
	var brush := 4.0
	var strips := [Rect2(X0, Z0, X1 - X0, brush), Rect2(X0, Z1 - brush, X1 - X0, brush), Rect2(X0, Z0 + brush, brush, Z1 - Z0 - brush * 2), Rect2(X1 - brush, Z0 + brush, brush, Z1 - Z0 - brush * 2)]
	for r: Rect2 in strips:
		var pts := PackedVector3Array([Vector3(r.position.x, 0, r.position.y), Vector3(r.end.x, 0, r.position.y), Vector3(r.position.x, 0, r.end.y), Vector3(r.end.x, 0, r.end.y),
			Vector3(r.position.x + 0.3, 0.06, r.position.y + 0.3), Vector3(r.end.x - 0.3, 0.06, r.position.y + 0.3), Vector3(r.position.x + 0.3, 0.06, r.end.y - 0.3), Vector3(r.end.x - 0.3, 0.06, r.end.y - 0.3)])
		_hull_body("Brush", pts, Transform3D.IDENTITY, dirt_m, g, "soft_sand")
	var bushes: Array = []
	var bcol: Array = []
	var cones: Array = []
	for k in 260:
		var r: Rect2 = strips[k % 4]
		var p := Vector3(rng.randf_range(r.position.x + 0.8, r.end.x - 0.8), 0.05, rng.randf_range(r.position.y + 0.8, r.end.y - 0.8))
		var s := rng.randf_range(0.8, 1.7)
		bushes.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(s, s * 0.6, s)), p))
		bcol.append(Color(1.0, rng.randf_range(0.6, 0.9), rng.randf_range(0.3, 0.6)))
		if k % 9 == 0:
			cones.append([p + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)), rng.randf_range(0.5, 0.8)])
	_kit_scatter("Bushes", KIT_BUSHES, bushes, bcol, g, 1.0)
	_cones(cones, g, false)
	# The forest floor outside and the forest: tall pines, autumn trees.
	var ff := 300.0
	for r: Rect2 in [Rect2(X0 - ff, Z0 - ff, X1 - X0 + ff * 2, ff), Rect2(X0 - ff, Z1, X1 - X0 + ff * 2, ff), Rect2(X0 - ff, Z0, ff, Z1 - Z0), Rect2(X1, Z0, ff, Z1 - Z0)]:
		_floor("ForestFloor", r, 0.0, dirt_m, g, "soft_sand", 2.0)
	# (Nothing gets out: past the first trees is a wreck, should a car ever
	# clear the fence.)
	for hz: Array in [[Vector3(0, 2, Z0 - 16), Vector3(X1 + 30, 3, 4)], [Vector3(0, 2, Z1 + 16), Vector3(X1 + 30, 3, 4)],
			[Vector3(X0 - 16, 2, 2), Vector3(4, 3, (Z1 - Z0) * 0.5 + 30)], [Vector3(X1 + 16, 2, 2), Vector3(4, 3, (Z1 - Z0) * 0.5 + 30)]]:
		_hazard("OutOfBounds", "lethal", hz[0], hz[1], g)
	var pines: Array = []
	var pcol: Array = []
	var autumn: Array = []
	var trunks: Array = []
	var acol: Array = []
	var gold := [Color(0.78, 0.55, 0.16), Color(0.7, 0.36, 0.11), Color(0.6, 0.22, 0.09), Color(0.82, 0.66, 0.24), Color(0.5, 0.45, 0.16), Color(0.42, 0.4, 0.15)]
	var tries := 0
	while pines.size() < 1500 and tries < 40000:
		tries += 1
		var x := rng.randf_range(X0 - 140, X1 + 140)
		var z := rng.randf_range(Z0 - 120, Z1 + 120)
		var dx := maxf(X0 - x, x - X1)
		var dz := maxf(Z0 - z, z - Z1)
		var d := maxf(dx, dz)
		if d < 3.0:
			continue
		if rng.randf() > clampf(1.6 - d / 50.0, 0.12, 1.0):
			continue
		if rng.randf() < 0.22 and d < 80.0:
			var s := rng.randf_range(9.0, 15.0)
			trunks.append(Transform3D(Basis.from_scale(Vector3(0.8, s * 0.55, 0.8)), Vector3(x, s * 0.27, z)))
			var col: Color = gold[rng.randi() % gold.size()]
			for k in 3:
				var off := Vector3(rng.randf_range(-0.25, 0.25) * s, (0.85 + k * 0.18) * s, rng.randf_range(-0.25, 0.25) * s) if k > 0 else Vector3(0, s * 0.85, 0)
				var r2 := s * (0.42 - k * 0.08)
				autumn.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(r2, r2 * 1.1, r2)), Vector3(x, 0, z) + off))
				acol.append(col.lightened(k * 0.06))
			continue
		var h := rng.randf_range(18.0, 34.0)
		pines.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(h * rng.randf_range(0.42, 0.55), h, h * rng.randf_range(0.42, 0.55))), Vector3(x, 0, z)))
		var v := rng.randf_range(0.8, 1.1)
		pcol.append(Color(v, v, v * 0.92))
	# (the far ones cast no shadow: cheaper, and the haze hides it)
	var near_p: Array = []
	var near_c: Array = []
	var far_p: Array = []
	var far_c: Array = []
	for i in pines.size():
		var o: Vector3 = (pines[i] as Transform3D).origin
		if maxf(maxf(X0 - o.x, o.x - X1), maxf(Z0 - o.z, o.z - Z1)) < 28.0:
			near_p.append(pines[i])
			near_c.append(pcol[i])
		else:
			far_p.append(pines[i])
			far_c.append(pcol[i])
	_kit_scatter("Pines", KIT_PINES, near_p, near_c, g, 1.0, true)
	_kit_scatter("FarPines", KIT_PINES, far_p, far_c, g, 1.0, true, false)
	_scatter("AutumnTrunks", _cyl(1.0, 1.0, 0.7, 8), _mat(Color(0.32, 0.22, 0.14), 0.9), trunks, [], g)
	_scatter("AutumnCrowns", _sphere(1.0, 10), _vertex_color_mat(0.85), autumn, acol, g)
	# Far hills under the haze.
	var hills: Array = []
	for i in 44:
		var a := TAU * i / 44.0 + rng.randf_range(-0.05, 0.05)
		var r2 := rng.randf_range(480, 640)
		var s := rng.randf_range(110, 200)
		hills.append(Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(s * 1.6, s * rng.randf_range(0.14, 0.24), s)), Vector3(cos(a) * r2, -s * 0.04, sin(a) * r2)))
	_scatter("Hills", _sphere(1.0, 16), _mat(Color(0.15, 0.2, 0.17), 0.95), hills, [], g, false)


# ================================================================ spawns etc
func _spawns(g0: Node) -> void:
	var g := _group("Spawns", g0)
	# West compound: back to the fence, facing east along the north lanes.
	_bay("Spawn1", Vector3(-84, 0, -36), Vector3(1, 0, 0), g, true)
	# East compound: back to the fence, facing west south of the east silo.
	_bay("Spawn2", Vector3(84, 0, 34), Vector3(-1, 0, 0), g, true)
	# The bunker's rear bay (north-east corner of the ground room).
	# (in the room's corner: the walls are the bay, nothing to get caught on)
	_battle_spawn("Spawn3", Vector3(18.0, 0, -66), Vector3(0, 0, 1), g)
	_own(_mi("BayPaint", _box(Vector3(6.0, 0.02, 7.0)), _mat(Color(0.95, 0.5, 0.1, 0.35), 0.6), Transform3D(Basis.IDENTITY, Vector3(18.0, 0.015, -66.5))), g)
	# The tunnel alcove off the junction hall.
	_battle_spawn("Spawn4", Vector3(17, TUN, 13), Vector3(0, 0, -1), g)
	_own(_mi("BayPaint", _box(Vector3(5.6, 0.02, 6.0)), _mat(Color(0.95, 0.5, 0.1, 0.35), 0.6), Transform3D(Basis.IDENTITY, Vector3(17, TUN + 0.015, 12.4))), g)


func _bay(node_name: String, p: Vector3, facing: Vector3, g: Node, back: bool) -> void:
	var f := facing.normalized()
	_battle_spawn(node_name, p, f, g)
	var b := Basis(Vector3.UP, atan2(-f.x, -f.z))
	if back:
		_solid_box("BayBack", Vector3(7, 1.6, 0.6), Transform3D(b, p + b * Vector3(0, 0.8, 3.6)), wallc, g, "concrete")
	for k: float in [-1.0, 1.0]:
		_solid_box("BaySide", Vector3(0.6, 1.6, 5.0), Transform3D(b, p + b * Vector3(k * 3.8, 0.8, 1.4)), wallc, g, "concrete")
	_own(_mi("BayPaint", _box(Vector3(5.6, 0.02, 6.0)), _mat(Color(0.95, 0.5, 0.1, 0.35), 0.6), Transform3D(b, p + b * Vector3(0, 0.015, 0.6))), g)


func _pickups(g0: Node) -> void:
	var g := _group("Pickups", g0)
	# The doc's plan: health in the bunker's ground room and the west
	# tunnel niche, turbo on an east compound crate and at the slide's
	# approach, weapons by the compound barriers and in the junction,
	# special charge on the radar platform.
	_battle_pickup("health", Vector3(-12, 0, -62), g)
	_battle_pickup("health", Vector3(-32, TUN, -6.3), g)
	_battle_pickup("turbo", Vector3(83, 0, -44), g)
	_battle_pickup("turbo", Vector3(0, 0, 4), g)
	_battle_pickup("weapon", Vector3(-77, 0, -28), g)
	_battle_pickup("weapon", Vector3(47, 0, 43.5), g)
	_battle_pickup("weapon", Vector3(0, TUN, -12), g)
	_battle_pickup("special", Vector3(41, RADAR, -62), g)
	# Extras on the other approaches (all on the route points).
	_battle_pickup("weapon", Vector3(-86, 6, -65), g, "homing")
	_battle_pickup("weapon", Vector3(87, 6, 65), g, "homing")
	_battle_pickup("weapon", Vector3(-8, ROOF, -52), g)
	_battle_pickup("weapon", _ang(WS, 60.0, 16.5, TUN), g)
	_battle_pickup("weapon", _ang(ES, 120.0, 16.5, TUN), g)
	_battle_pickup("weapon", Vector3(-86, 0, 48), g)
	_battle_pickup("weapon", Vector3(30, 0, 40), g)
	_battle_pickup("weapon", Vector3(-28, 0, 62), g)
	_battle_pickup("weapon", Vector3(34, 0, -10), g)
	_battle_pickup("weapon", Vector3(66, 0, -30), g)
	_battle_pickup("weapon", Vector3(22, TUN, -24), g, "mine")
	_battle_pickup("turbo", Vector3(-6, PIT, 62.5), g)
	_battle_pickup("turbo", Vector3(-90, 0, -8), g)
	_battle_pickup("health", Vector3(0, 0, 71.5), g)
	_battle_pickup("health", Vector3(90, 0, -8), g)
	_battle_pickup("health", Vector3(-22, TUN, 14), g)
	_battle_pickup("special", Vector3(4, TUN, 2), g)


func _navs(g0: Node) -> void:
	var g := _group("Nav", g0)
	var pts := {
		# west compound
		"wsp": [Vector3(-78, 0, -36), ["wnw", "wn", "nw"]],
		"nw": [Vector3(-70, 0, -50), ["wsp", "wn", "tw0", "wr0"]],
		"wn": [Vector3(-66, 0, -30), ["wsp", "nw", "wr0", "wne"]],
		"wnw": [Vector3(-90, 0, -8), ["wsp", "wled"]],
		"wled": [Vector3(-87.4, 0, 17.2), ["wnw", "wsw", "w_l"]],
		"wsw": [Vector3(-86, 0, 48), ["wled", "ws"]],
		"ws": [Vector3(-60, 0, 46), ["wsw", "wse", "pw"]],
		"wse": [Vector3(-30, 0, 40), ["ws", "pw", "csw", "wne"]],
		"wne": [Vector3(-34, 0, -10), ["wn", "wr0", "csw", "wse", "c0"]],
		"wr0": [Vector3(-35, 0, -30), ["nw", "wn", "wne", "cw", "wra"]],
		"wra": [Vector3(-35, 2.42, -45), ["wr0", "wrb"]],
		"wrb": [Vector3(-35, 4.85, -54), ["wra", "wr1"]],
		"tw0": [Vector3(-54, 0, -65), ["nw", "twm"]],
		"twm": [Vector3(-71, 3.0, -65), ["tw0", "twt"]],
		"twt": [Vector3(-81, 5.73, -65), ["twm", "tw1"]],
		"tw1": [Vector3(-86, 6, -65), ["twt"]],
		# the centre (over the junction hall)
		"cw": [Vector3(-16, 0, -36), ["wr0", "c0", "cn", "wne"]],
		"cn": [Vector3(14, 0, -34), ["cw", "c0", "bd", "ebs", "enw"]],
		"c0": [Vector3(0, 0, -14), ["cw", "cn", "csw", "cse", "sa", "wne", "enw"]],
		"sa": [Vector3(0, 0, 4), ["c0", "csw", "cse"]],
		"csw": [Vector3(-24, 0, 4), ["c0", "sa", "wse", "wne"]],
		"cse": [Vector3(24, 0, 4), ["c0", "sa", "ese", "enw"]],
		# south lane round the launch pit
		"pw": [Vector3(-26, 0, 70), ["ws", "wse", "ss"]],
		"ss": [Vector3(0, 0, 71.5), ["pw", "pe"]],
		"pe": [Vector3(26, 0, 70), ["ss", "es", "ese"]],
		# east compound
		"ese": [Vector3(30, 0, 40), ["es", "pe", "cse", "enw"]],
		"es": [Vector3(60, 0, 46), ["ese", "pe", "se"]],
		"se": [Vector3(84, 0, 48), ["es", "esp", "te0"]],
		"esp": [Vector3(78, 0, 34), ["se", "eled"]],
		"eled": [Vector3(87.4, 0, 17.2), ["esp", "ene", "e_l"]],
		"ene": [Vector3(90, 0, -8), ["eled", "en", "ne"]],
		"en": [Vector3(66, 0, -30), ["ene", "ne", "rd0"]],
		"ne": [Vector3(80, 0, -60), ["en", "ene"]],
		"enw": [Vector3(34, 0, -10), ["cn", "c0", "cse", "ese", "rd0", "ebs"]],
		"ebs": [Vector3(29, 0, -36), ["cn", "eb", "enw"]],
		"eb": [Vector3(29, 0, -52), ["ebs", "bed"]],
		"te0": [Vector3(54, 0, 65), ["se", "es", "tem", "tes"]],
		"tes": [Vector3(62, 0, 73), ["te0", "pe", "tes2"]],
		"tes2": [Vector3(78, 0, 72.5), ["tes"]],
		"tem": [Vector3(71, 3.0, 65), ["te0", "tet"]],
		"tet": [Vector3(81, 5.73, 65), ["tem", "te1"]],
		"te1": [Vector3(87, 6, 65), ["tet"]],
		# radar descent
		"rd0": [Vector3(49, 0, -17), ["enw", "en", "rda"]],
		"rda": [Vector3(49, 2.5, -29), ["rd0", "rdb"]],
		"rdb": [Vector3(49, 5.0, -36), ["rda", "rdc"]],
		"rdc": [Vector3(49, 7.5, -43), ["rdb", "rdd"]],
		"rdd": [Vector3(49, RADAR, -50), ["rdc", "rd1"]],
		"rd1": [Vector3(49, RADAR, -54), ["rdd", "rad"]],
		"rad": [Vector3(42, RADAR, -62), ["rd1", "rr1"]],
		"rr1": [Vector3(28, RADAR, -68), ["rad", "rr0"]],
		# bunker roof
		"rr0": [Vector3(-2, ROOF, -68), ["rr1", "rf1"]],
		"rf1": [Vector3(-14, ROOF, -68), ["rr0", "wr1", "rf2"]],
		"rf2": [Vector3(-8, ROOF, -52), ["rf1", "rf3"]],
		"rf3": [Vector3(14, ROOF, -52), ["rf2"]],
		"wr1": [Vector3(-35, ROOF, -66), ["wrb", "rf1"]],
		# bunker ground room and ramp well
		"bd": [Vector3(14, 0, -47), ["cn", "bin", "brt", "bed"]],
		"bin": [Vector3(2, 0, -62), ["bd", "bh", "bed"]],
		"bh": [Vector3(-12, 0, -62), ["bin"]],
		"bed": [Vector3(18, 0, -57), ["bd", "bin", "eb"]],
		"brt": [Vector3(6.5, 0, -48), ["bd", "bra"]],
		"bra": [Vector3(-1.5, -2.5, -48), ["brt", "brb"]],
		"brb": [Vector3(-9, -5.0, -48), ["bra", "brc"]],
		"brc": [Vector3(-16.5, -7.5, -48), ["brb", "brl"]],
		"brl": [Vector3(-22, TUN, -48), ["brc", "bc"]],
		"bc": [Vector3(-22, TUN, -38), ["brl", "hn"]],
		# the junction hall and tunnels
		"hn": [Vector3(-22, TUN, -24), ["bc", "hc", "hw"]],
		"hc": [Vector3(0, TUN, -12), ["hn", "hne", "hw", "he", "hs"]],
		"hne": [Vector3(22, TUN, -24), ["hc", "he"]],
		"hw": [Vector3(-22, TUN, 2), ["hn", "hc", "wt", "sv4", "hs"]],
		"he": [Vector3(22, TUN, 2), ["hne", "hc", "et", "alc", "hs"]],
		"hs": [Vector3(4, TUN, 2), ["hc", "hw", "he", "alc"]],
		"alc": [Vector3(17, TUN, 11), ["he", "hs"]],
		"wt": [Vector3(-36, TUN, 2.2), ["hw", "w_tm"]],
		"et": [Vector3(36, TUN, 2.2), ["he", "e_tm"]],
		"sv4": [Vector3(-22, TUN, 14), ["hw", "sv3"]],
		"sv3": [Vector3(-22, TUN - 1.2, 30.5), ["sv4", "sv2"]],
		"sv2": [Vector3(-22, TUN, 42), ["sv3", "sva"]],
		"sva": [Vector3(-22, -9.5, 48.6), ["sv2", "svb"]],
		"svb": [Vector3(-22, -11.0, 53.2), ["sva", "svc"]],
		"svc": [Vector3(-22, -12.5, 57.9), ["svb", "sv1"]],
		"sv1": [Vector3(-21, PIT, 62.5), ["svc", "sv0"]],
		"sv0": [Vector3(-6, PIT, 62.5), ["sv1", "pe2"]],
		# the launch pit's floor either side of the shaft (out of the corners
		# by the slide's foot)
		"pnw": [Vector3(-12.5, PIT, 40), ["pw2"]],
		"pw2": [Vector3(-12.5, PIT, 60), ["pnw", "sv1"]],
		"pne": [Vector3(12.5, PIT, 40), ["pe2"]],
		"pe2": [Vector3(12.5, PIT, 60), ["pne", "sv0"]],
	}
	# The silos (west, and the east as its mirror).
	for sl: Array in [["w", WS, 1.0], ["e", ES, -1.0]]:
		var p: String = sl[0]
		var c: Vector2 = sl[1]
		var m: float = sl[2]
		var ids: Array = []
		pts[p + "_l"] = [_ang(c, _fa(m, 160.0), 16.5, 0.0), [p + "led", p + "_h180"]]
		var prev := p + "_l"
		for a: float in [180.0, 210.0, 240.0, 270.0, 300.0]:
			var id := "%s_h%d" % [p, int(a)]
			pts[id] = [_ang(c, _fa(m, a), 16.5, _hy(a)), [prev]]
			prev = id
			ids.append(id)
		pts[p + "_330"] = [_ang(c, _fa(m, 330.0), 16.5, TUN), [prev, p + "_tm", p + "_i300"]]
		pts[p + "_tm"] = [_ang(c, _fa(m, TUN_ANGLE), 16.5, TUN), [p + "_330", p + "_30", p + "t"]]
		pts[p + "_30"] = [_ang(c, _fa(m, 30.0), 16.5, TUN), [p + "_tm", p + "_60"]]
		pts[p + "_60"] = [_ang(c, _fa(m, 60.0), 16.5, TUN), [p + "_30", p + "_90"]]
		pts[p + "_90"] = [_ang(c, _fa(m, 90.0), 16.5, TUN), [p + "_60", p + "_120", p + "_cs"]]
		pts[p + "_120"] = [_ang(c, _fa(m, 120.0), 16.5, TUN), [p + "_90"]]
		pts[p + "_cs"] = [_ang(c, _fa(m, 90.0), 10.5, TUN), [p + "_90", p + "_cn"]]
		pts[p + "_cn"] = [_ang(c, _fa(m, 270.0), 10.5, TUN), [p + "_cs", p + "_i300"]]
		pts[p + "_i300"] = [_ang(c, _fa(m, 300.0), 10.5, TUN), [p + "_cn", p + "_330"]]
	for id in pts:
		_nav(id, pts[id][0], pts[id][1], g)
