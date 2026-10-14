class_name OWTunnel
extends Node3D
## A loading tunnel on the open-world test map (job 1, Oct 14; Rauel: "between
## cities you drive through underground spirals while the next city loads").
## It replaces a stretch of the starting highway (OWWorld.start_road) just
## before Meriden:
##   a ramp down into the ground -> a spiral down -> a straight -> a spiral
##   back up -> a ramp up to the highway again
## Driving in from the Wallingford end starts loading Meriden's scene in the
## background (ResourceLoader.load_threaded_request); a gate before the
## climb out opens once it's in. Driving in from the Meriden end unloads it
## (to show the other half: a city going away).
## Everything is built here in code, in map coordinates under the world's
## "Places" node, so it moves with the world shift.

const START_AFTER := 30.0     ## how far along the highway from the start the tunnel begins
const SPAN := 190.0           ## the stretch of highway it replaces
const RAMP := 50.0            ## each ramp's length
const RAMP_DROP := 14.0       ## how far each ramp goes down
const RADIUS := 36.0          ## the spirals' radius (to the middle of the floor)
const TURNS := 2.0            ## turns in each spiral
const TURN_DROP := 10.0       ## height lost per turn
const WIDTH := 12.0           ## the floor's width
const HIGH := 8.0             ## floor to ceiling
const STEP := 2.0             ## path points this far apart

var world: Node
var town_path := ""
var path := PackedVector3Array()   ## the floor's middle line, map coordinates
var entry_i := 0                   ## path index of the load trigger
var gate_i := 0                    ## path index of the gate
var built := false
var loading := false
var load_started := 0
var load_ms := -1
var town: Node3D = null
var _gate: StaticBody3D
var _spacing := 8.0             # the ground's grid square (units)
var _car_i := -1                   ## where on the path the car is (-1 outside)
var _came_from_start := true
var _apron := 10.0


func setup(w: Node) -> void:
	world = w
	var map: OWMap = w.get("map")
	town_path = "res://scenes/openworld/meriden_%s.scn" % map.scale_name
	var sr: Array = w.get("start_road")
	if sr.is_empty():
		push_warning("OWTunnel: no start road, no tunnel")
		return
	var roads: OWRoads = w.get("roads")
	var routes: OWRoutes = w.get("routes")
	# Walk START_AFTER, then SPAN, along the highway toward Meriden (across
	# junctions: the Census splits highways into short pieces).
	var walk: Array = routes.follow(sr[0], sr[1], sr[2], START_AFTER + SPAN + 10.0)
	var pos := func(ref: Array) -> Vector3: return (roads.roads[ref[0]].pts as PackedVector3Array)[ref[1]]
	var walked := 0.0
	var ke := -1
	var kx := -1
	for k in range(1, walk.size()):
		walked += (pos.call(walk[k - 1]) as Vector3).distance_to(pos.call(walk[k]))
		if ke < 0 and walked >= START_AFTER:
			ke = k
		elif ke >= 0 and walked >= START_AFTER + SPAN:
			kx = k
			break
	if kx < 0:
		push_warning("OWTunnel: the highway's too short here for a tunnel")
		return
	var e: Vector3 = pos.call(walk[ke])
	var x: Vector3 = pos.call(walk[kx])
	var terrain: OWTerrain = w.get("terrain")
	_spacing = terrain.spacing
	# Take the highway out between the mouths (each road piece it covers).
	var spans := {}
	for k in range(ke, kx + 1):
		var ref: Array = walk[k]
		if not spans.has(ref[0]):
			spans[ref[0]] = [ref[1], ref[1]]
		spans[ref[0]][0] = mini(spans[ref[0]][0], ref[1])
		spans[ref[0]][1] = maxi(spans[ref[0]][1], ref[1])
	var touched := {}
	for ri in spans:
		touched.merge(roads.cut(ri, spans[ri][0], spans[ri][1]))
	var f := Vector3(x.x - e.x, 0, x.z - e.z).normalized()
	var r := Vector3(-f.z, 0, f.x)
	# Flat ground round each mouth, at the road's height.
	touched.merge(roads.add_pad(Vector2(e.x, e.z), 22.0 + terrain.spacing, e.y - 0.04, 26.0, 10))
	touched.merge(roads.add_pad(Vector2(x.x, x.z), 22.0 + terrain.spacing, x.y - 0.04, 26.0, 10))
	terrain.mark_dirty(touched)
	_make_path(e, x, f, r)
	# The holes are a grid square wider than the ramp each side (the ground
	# is cut in whole squares), and the aprons cover the ragged edge.
	var hole_len := RAMP * 0.8
	var hole_w := WIDTH + 2.0 + terrain.spacing * 2.0
	terrain.add_hole(Vector2(e.x, e.z) + Vector2(f.x, f.z) * (hole_len * 0.5 + 1.0), Vector2(f.x, f.z), Vector2(hole_w, hole_len))
	terrain.add_hole(Vector2(x.x, x.z) - Vector2(f.x, f.z) * (hole_len * 0.5 + 1.0), -Vector2(f.x, f.z), Vector2(hole_w, hole_len))
	_apron = 8.0 + terrain.spacing * 1.5
	_build_tube(e.y, x.y, hole_len)
	_build_mouth(e, f, r, hole_len)
	_build_mouth(x, -f, -r, hole_len)
	built = true
	print("OW TUNNEL: %d path points, %.0f units underground, gate at %d; mouths %.0f apart in a straight line (%s, %s)" % [path.size(), (path.size() - 1) * STEP, gate_i, Vector2(e.x - x.x, e.z - x.z).length(), e.snappedf(0.1), x.snappedf(0.1)])


func _make_path(e: Vector3, x: Vector3, f: Vector3, r: Vector3) -> void:
	var pts := PackedVector3Array()
	var p1 := e + f * RAMP + Vector3.DOWN * RAMP_DROP
	var q1 := x - f * RAMP + Vector3.DOWN * RAMP_DROP
	var deep := TURNS * TURN_DROP
	# Ramp down.
	for k in int(RAMP / STEP):
		var t := k * STEP / RAMP
		pts.append(e + f * RAMP * t + Vector3.DOWN * _drop(RAMP * t))
	entry_i = 4
	# Spiral down round a centre on the right: starts and ends at p1, heading f.
	var ca := p1 + r * RADIUS
	var n := int(TAU * TURNS * RADIUS / STEP)
	for k in n:
		var th := TAU * TURNS * float(k) / n
		pts.append(ca - r * RADIUS * cos(th) + f * RADIUS * sin(th) + Vector3.DOWN * deep * float(k) / n)
	# The straight, low under the highway.
	var b1 := p1 + Vector3.DOWN * deep
	var b2 := q1 + Vector3.DOWN * deep
	var ns := maxi(2, int(b1.distance_to(b2) / STEP))
	for k in ns:
		pts.append(b1.lerp(b2, float(k) / ns))
	gate_i = pts.size() - ns / 3
	# Spiral back up round a centre on the right of q1, ending at q1.
	var cb := q1 + r * RADIUS
	for k in n:
		var th := TAU * TURNS * float(k) / n
		pts.append(cb - r * RADIUS * cos(th) + f * RADIUS * sin(th) + Vector3.DOWN * deep * (1.0 - float(k) / n))
	# Ramp up.
	for k in int(RAMP / STEP) + 1:
		var t := k * STEP / RAMP
		pts.append(x - f * RAMP * (1.0 - t) + Vector3.DOWN * _drop(RAMP * (1.0 - t)))
	path = pts


## How far down a ramp is `d` in from its mouth. Level for the first half
## grid square or so: the ground's cut in whole squares, so a square can
## overhang the start of the hole there (Oct 14: on Story Mode's map one
## made a low ceiling right at the exit's mouth that stopped the car).
func _drop(d: float) -> float:
	var flat := _spacing * 0.5 + 1.5
	return RAMP_DROP * clampf((d - flat) / (RAMP - flat), 0.0, 1.0)


## The tube: a road floor, walls and a ceiling swept along the path (open on
## top along the mouths, where the ground's cut away), with a lit stripe.
func _build_tube(ye: float, yx: float, hole_len: float) -> void:
	var floor_st := SurfaceTool.new()
	floor_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wall_st := SurfaceTool.new()
	wall_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var n := path.size()
	var open_n := int(hole_len / STEP) + 1
	var lefts: Array[Vector3] = []
	for i in n:
		var a := path[maxi(i - 1, 0)]
		var b := path[mini(i + 1, n - 1)]
		var t := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
		lefts.append(Vector3(t.z, 0, -t.x))
	var hw := WIDTH * 0.5
	for i in n - 1:
		var a := path[i]
		var b := path[i + 1]
		var la := lefts[i] * hw
		var lb := lefts[i + 1] * hw
		var open := i < open_n or i >= n - 1 - open_n
		var top_a := a.y + HIGH
		var top_b := b.y + HIGH
		if open:
			# Along the mouth the walls reach up past the ground.
			var surf := ye if i < open_n else yx
			top_a = maxf(top_a, surf + 1.6)
			top_b = maxf(top_b, surf + 1.6)
		var fl := [a + la, a - la, b + la, b - la]
		_quad(floor_st, fl[0], fl[1], fl[2], fl[3], Vector2(0, i * STEP), Vector2(1, (i + 1) * STEP))
		faces.append_array(PackedVector3Array([fl[0], fl[2], fl[1], fl[1], fl[2], fl[3]]))
		for side: float in [1.0, -1.0]:
			var sa := a + la * side
			var sb := b + lb * side
			var w0 := sa
			var w1 := sb
			var w2 := Vector3(sa.x, top_a, sa.z)
			var w3 := Vector3(sb.x, top_b, sb.z)
			_quad(wall_st, w0, w2, w1, w3, Vector2(0, i * STEP), Vector2((top_a - a.y) / HIGH, (i + 1) * STEP))
			faces.append_array(PackedVector3Array([w0, w1, w2, w2, w1, w3]))
		if not open:
			var c0 := a + la + Vector3.UP * HIGH
			var c1 := a - la + Vector3.UP * HIGH
			var c2 := b + lb + Vector3.UP * HIGH
			var c3 := b - lb + Vector3.UP * HIGH
			_quad(wall_st, c0, c1, c2, c3, Vector2(2, i * STEP), Vector2(2, (i + 1) * STEP))
			faces.append_array(PackedVector3Array([c0, c2, c1, c1, c2, c3]))
	var floor_mat := ShaderMaterial.new()
	floor_mat.shader = load("res://shaders/openworld/ow_road.gdshader")
	var wall_mat := ShaderMaterial.new()
	wall_mat.shader = load("res://shaders/openworld/ow_tunnel.gdshader")
	floor_st.generate_normals()
	wall_st.generate_normals()
	var fm := MeshInstance3D.new()
	fm.name = "TunnelFloor"
	fm.mesh = floor_st.commit()
	fm.material_override = floor_mat
	add_child(fm)
	var wm := MeshInstance3D.new()
	wm.name = "TunnelWalls"
	wm.mesh = wall_st.commit()
	wm.material_override = wall_mat
	wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wm)
	var body := StaticBody3D.new()
	body.name = "TunnelSolid"
	body.add_to_group("magnetic")
	body.set_meta("surface", "asphalt")
	var cs := CollisionShape3D.new()
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	sh.set_faces(faces)
	cs.shape = sh
	body.add_child(cs)
	add_child(body)
	# Lamps every so often.
	for i in range(open_n + 10, n - open_n - 5, 24):
		var l := OmniLight3D.new()
		l.position = path[i] + Vector3.UP * (HIGH - 1.5)
		l.light_color = Color(1.0, 0.72, 0.4)
		l.light_energy = 1.6
		l.omni_range = 22.0
		l.shadow_enabled = false
		add_child(l)
	# The gate: shut until the next town's in.
	_gate = StaticBody3D.new()
	_gate.name = "Gate"
	var gs := CollisionShape3D.new()
	var gb := BoxShape3D.new()
	gb.size = Vector3(WIDTH, HIGH, 1.0)
	gs.shape = gb
	_gate.add_child(gs)
	var gm := MeshInstance3D.new()
	var gbm := BoxMesh.new()
	gbm.size = gb.size
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.95, 0.55, 0.1)
	gmat.emission_enabled = true
	gmat.emission = Color(0.95, 0.45, 0.05)
	gmat.emission_energy_multiplier = 0.6
	gbm.material = gmat
	gm.mesh = gbm
	_gate.add_child(gm)
	var gp := path[gate_i]
	var gd := (path[gate_i + 1] - path[gate_i - 1]).normalized()
	_gate.transform = Transform3D(Basis.looking_at(Vector3(gd.x, 0, gd.z).normalized(), Vector3.UP), gp + Vector3.UP * HIGH * 0.5)
	add_child(_gate)
	_set_gate(false)   # (shut only while a town is loading)


## The mouth: concrete aprons either side of the cut and a portal over the
## tube's start, covering the ground's ragged edge round the hole.
func _build_mouth(at: Vector3, f: Vector3, r: Vector3, hole_len: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.62, 0.62, 0.6)
	mat.roughness = 0.9
	var orange := StandardMaterial3D.new()
	orange.albedo_color = Color(1.0, 0.5, 0.1)
	var basis := Basis.looking_at(f, Vector3.UP)
	var hw := WIDTH * 0.5
	var apron := _apron
	# Aprons (thin slabs at road height) along both sides and over the end.
	for side: float in [1.0, -1.0]:
		_box(Vector3(apron, 0.3, hole_len + 6.0), Transform3D(basis, at + r * side * (hw + 1.0 + apron * 0.5) + f * (hole_len * 0.5 + 1.0) + Vector3.UP * 0.0), mat, true)
	_box(Vector3(WIDTH + 2.0 + apron * 2.0, 3.0, 8.0), Transform3D(basis, at + f * (hole_len + 5.0) + Vector3.UP * 1.0), mat, true)
	# The portal frame over where the roof starts.
	var top := at + f * (hole_len + 1.0)
	for side: float in [1.0, -1.0]:
		_box(Vector3(1.2, 6.0, 1.2), Transform3D(basis, top + r * side * (hw + 1.0) + Vector3.UP * 3.0), orange, true)
	_box(Vector3(WIDTH + 3.4, 1.2, 1.2), Transform3D(basis, top + Vector3.UP * 6.4), orange, true)


func _box(size: Vector3, xf: Transform3D, mat: Material, solid: bool) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	mi.transform = xf
	add_child(mi)
	if solid:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		body.add_child(cs)
		body.transform = xf
		add_child(body)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, uv0: Vector2, uv1: Vector2) -> void:
	# a b along one edge, c d along the next (a-c, b-d running along the path).
	st.set_uv(Vector2(uv0.x, uv0.y))
	st.add_vertex(a)
	st.set_uv(Vector2(uv0.x, uv1.y))
	st.add_vertex(c)
	st.set_uv(Vector2(uv1.x, uv0.y))
	st.add_vertex(b)
	st.set_uv(Vector2(uv1.x, uv0.y))
	st.add_vertex(b)
	st.set_uv(Vector2(uv0.x, uv1.y))
	st.add_vertex(c)
	st.set_uv(Vector2(uv1.x, uv1.y))
	st.add_vertex(d)


func _physics_process(_delta: float) -> void:
	if not built or world == null or not bool(world.get("ready_to_drive")):
		return
	var car: Node3D = world.get("car")
	var p: Vector3 = world.call("car_map_position")
	# Where on the path the car is (only when it's near the tunnel at all).
	var i := -1
	var bd := 9.0
	var lo := maxi(_car_i - 12, 0) if _car_i >= 0 else 0
	var hi := mini(_car_i + 12, path.size() - 1) if _car_i >= 0 else path.size() - 1
	for k in range(lo, hi + 1, 1 if _car_i >= 0 else 3):
		var d := path[k].distance_to(p)
		if d < bd:
			bd = d
			i = k
	if i < 0 and _car_i >= 0:
		# Lost it (left the tunnel): search all next time.
		_car_i = -1
		return
	if i >= 0 and _car_i < 0:
		_came_from_start = i < path.size() / 2
	_car_i = i
	if i >= entry_i and i < entry_i + 8 and _came_from_start and town == null and not loading:
		_start_load()
	if i > path.size() - 30 and not _came_from_start and town != null:
		town.queue_free()
		town = null
		world.call("status", "")
		print("OW TUNNEL: Meriden unloaded")
	if loading:
		var prog: Array = []
		var st := ResourceLoader.load_threaded_get_status(town_path, prog)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			world.call("status", "LOADING MERIDEN  %d%%" % int(float(prog[0]) * 100.0) if not prog.is_empty() else "LOADING MERIDEN")
		elif st == ResourceLoader.THREAD_LOAD_LOADED:
			var ps := ResourceLoader.load_threaded_get(town_path) as PackedScene
			town = ps.instantiate() as Node3D
			(world.get("places") as Node3D).add_child(town)
			town.call("attach", world)
			loading = false
			load_ms = Time.get_ticks_msec() - load_started
			_set_gate(false)
			world.call("status", "")
			print("OW TUNNEL: Meriden in after %d ms (%d buildings)" % [load_ms, int(town.get("building_count"))])
		else:
			loading = false
			world.call("status", "Meriden failed to load")
			push_error("OWTunnel: couldn't load " + town_path)
	elif town == null and _car_i >= 0 and _car_i > gate_i - 40 and _came_from_start:
		world.call("status", "WAITING FOR MERIDEN")
	if car == null:
		return


func _start_load() -> void:
	loading = true
	load_started = Time.get_ticks_msec()
	_set_gate(true)
	ResourceLoader.load_threaded_request(town_path, "", true)
	print("OW TUNNEL: loading ", town_path)


func _set_gate(shut: bool) -> void:
	if _gate == null:
		return
	_gate.visible = shut
	_gate.process_mode = Node.PROCESS_MODE_INHERIT if shut else Node.PROCESS_MODE_DISABLED
	(_gate.get_child(0) as CollisionShape3D).disabled = not shut


## A route (map points) that runs along the highway over the tunnel goes
## through it instead (either way). Used by OWRoutes users: the timed
## drives, later the NPC challenges.
func splice(pts: PackedVector3Array) -> PackedVector3Array:
	if not built or pts.size() < 2:
		return pts
	var e := path[0]
	var x := path[path.size() - 1]
	var ie := -1
	var ix := -1
	var de := 4.0
	var dx := 4.0
	for i in pts.size():
		var a := Vector2(pts[i].x - e.x, pts[i].z - e.z).length()
		var b := Vector2(pts[i].x - x.x, pts[i].z - x.z).length()
		if a < de:
			de = a
			ie = i
		if b < dx:
			dx = b
			ix = i
	if ie < 0 or ix < 0:
		return pts
	var inside := path.duplicate()
	if ie > ix:
		inside.reverse()
	var lo := mini(ie, ix)
	var hi := maxi(ie, ix)
	var out := pts.slice(0, lo)
	out.append_array(inside)
	out.append_array(pts.slice(hi + 1))
	return out
