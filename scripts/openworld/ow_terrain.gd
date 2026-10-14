class_name OWTerrain
extends Node3D
## The test map's ground (open-world job 1, Oct 14): square chunks built
## around the car on worker threads and dropped when it's far away. Nearby
## chunks are fine-grained and solid (with their road surfaces); further out
## they get coarser (LOD), and only the near ones have collision. Each chunk's
## ground is flattened under its roads (OWRoads). Chunks sit at their true
## map position; OWWorld moves this whole node to keep the car near the
## origin (the world shift), so their meshes stay precise.
## Named "Terrain" in the scene: the chase camera treats it as ground.

signal chunk_ready(key: Vector2i, lod: int)

var map: OWMap
var roads: OWRoads
var chunk := 256.0          ## chunk size, game units
var spacing := 4.0          ## vertex spacing of the finest chunks
var view := 1600.0          ## how far chunks are kept
var lod_rings := [1.6, 3.2, 6.0]   ## chunk distances where each coarser LOD starts
var max_jobs := 3
## No ground here (tunnel mouths): [Transform2D from map to the hole's own
## space, half size], game units. The hole runs along its local y.
var holes: Array = []

var _chunks := {}           ## Vector2i -> {lod, node, body}
var _jobs := {}             ## Vector2i -> [task id, lod]
var _done: Array = []       ## finished job results, applied on the main thread
var _done_mutex := Mutex.new()
var _focus := Vector2.ZERO
var _t := 0.0
var _dirty := {}            ## chunks to rebuild (roads changed)
var _ground_mat: Material
var _road_mat: Material
var built_count := 0
## Trees (Oct 14; Rauel: "topography needs trees"): scattered on the near
## chunks (OWTrees: forests where the forest map says, clear of roads, pads
## and water), and the forests tinted darker on the ground at every distance.
var trees_step := 0.0       ## grid step of the tree scatter (0: no trees)
var forest_scale := 600.0   ## size of the forest patches (game units)
var trees_count := 0        ## trees on the ground now (for the tests)
var _tree_meshes: Array = []
var _trunk_shape: CylinderShape3D
var _lakes: Array = []      ## [Rect2 (game units), ring (game units)] of the bigger water areas


func setup(m: OWMap, r: OWRoads, cfg: Dictionary) -> void:
	map = m
	roads = r
	chunk = float(cfg.chunk)
	spacing = float(cfg.spacing)
	view = float(cfg.view)
	var gm := ShaderMaterial.new()
	gm.shader = load("res://shaders/openworld/ow_ground.gdshader")
	_ground_mat = gm
	var rm := ShaderMaterial.new()
	rm.shader = load("res://shaders/openworld/ow_road.gdshader")
	_road_mat = rm
	trees_step = float(cfg.get("trees", 0.0))
	forest_scale = float(cfg.get("forest", 600.0))
	if trees_step > 0.0:
		for kind in OWTrees.KINDS:
			_tree_meshes.append(load(OWTrees.DIR + kind + ".res"))
		_trunk_shape = CylinderShape3D.new()
		_trunk_shape.radius = 0.4
		_trunk_shape.height = 5.0
		for wa in map.water:
			var ring := PackedVector2Array()
			for q in (wa.ring as PackedVector2Array):
				ring.append(q * map.h)
			if ring.size() >= 3:
				var box := Rect2(ring[0], Vector2.ZERO)
				for q in ring:
					box = box.expand(q)
				_lakes.append([box, ring])


## The car's position on the map (absolute game units, x/z).
func set_focus(p: Vector2) -> void:
	_focus = p


func mark_dirty(keys: Dictionary) -> void:
	# (Also chunks still building: their build may have started before the
	# change, so they go round again.)
	for k in keys:
		if _chunks.has(k) or _jobs.has(k):
			_dirty[k] = true


func lod_for(key: Vector2i) -> int:
	var c := (Vector2(key) + Vector2(0.5, 0.5)) * chunk
	var d := c.distance_to(_focus) / chunk
	for i in lod_rings.size():
		if d < lod_rings[i]:
			return i
	return lod_rings.size()


## True when the ground round `p` is solid (the near chunks have collision).
func solid_at(p: Vector2) -> bool:
	var key := Vector2i(floori(p.x / chunk), floori(p.y / chunk))
	return _chunks.has(key) and int(_chunks[key].lod) == 0 and _chunks[key].body != null


## A hole in the ground: a box `size` (across, along) centred at `c` (map,
## game units), its length along `dir`. Rebuilds the chunks it touches.
func add_hole(c: Vector2, dir: Vector2, size: Vector2) -> void:
	var xf := Transform2D(Vector2(dir.y, -dir.x), dir, c)   # x across, y along
	_done_mutex.lock()
	holes.append([xf.affine_inverse(), size * 0.5])
	_done_mutex.unlock()
	var r := size.length() * 0.5 + chunk * 0.1
	var keys := {}
	for cx in range(floori((c.x - r) / chunk), floori((c.x + r) / chunk) + 1):
		for cz in range(floori((c.y - r) / chunk), floori((c.y + r) / chunk) + 1):
			keys[Vector2i(cx, cz)] = true
	mark_dirty(keys)


func pending() -> int:
	return _jobs.size()


func _process(delta: float) -> void:
	if map == null:
		return
	_apply_done()
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.2
	var fk := Vector2i(floori(_focus.x / chunk), floori(_focus.y / chunk))
	var r := ceili(view / chunk)
	var wanted: Array = []
	var b := map.bounds()
	for cx in range(fk.x - r, fk.x + r + 1):
		for cz in range(fk.y - r, fk.y + r + 1):
			var key := Vector2i(cx, cz)
			var c := (Vector2(key) + Vector2(0.5, 0.5)) * chunk
			if c.distance_to(_focus) > view + chunk * 0.7:
				continue
			if not b.grow(chunk).has_point(c):
				continue
			var lod := lod_for(key)
			var have: int = int(_chunks[key].lod) if _chunks.has(key) else -1
			if have != lod or _dirty.has(key):
				wanted.append([c.distance_squared_to(_focus), key, lod])
	wanted.sort_custom(func(a, b2): return a[0] < b2[0])
	for w in wanted:
		if _jobs.size() >= max_jobs:
			break
		var key: Vector2i = w[1]
		if _jobs.has(key):
			continue
		_dirty.erase(key)
		var lod: int = w[2]
		var id := WorkerThreadPool.add_task(_build.bind(key, lod), false, "ow chunk")
		_jobs[key] = [id, lod]
	# Far chunks go.
	for key in _chunks.keys():
		var c := (Vector2(key) + Vector2(0.5, 0.5)) * chunk
		if c.distance_to(_focus) > view + chunk * 1.5 and not _jobs.has(key):
			var e: Dictionary = _chunks[key]
			e.node.queue_free()
			if e.body:
				e.body.queue_free()
			if e.get("trunks"):
				e.trunks.queue_free()
			trees_count -= int(e.get("trees", 0))
			_chunks.erase(key)


func _apply_done() -> void:
	_done_mutex.lock()
	var list := _done.duplicate()
	_done.clear()
	_done_mutex.unlock()
	for res in list:
		var key: Vector2i = res.key
		if _jobs.has(key):
			WorkerThreadPool.wait_for_task_completion(_jobs[key][0])
			_jobs.erase(key)
		var mi := MeshInstance3D.new()
		mi.name = "C%d_%d" % [key.x, key.y]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, res.ground)
		mesh.surface_set_material(0, _ground_mat)
		if res.road != null:
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, res.road)
			mesh.surface_set_material(1, _road_mat)
		mi.mesh = mesh
		mi.position = Vector3(key.x * chunk, 0.0, key.y * chunk)
		add_child(mi)
		var body: StaticBody3D = null
		if res.faces != null:
			body = StaticBody3D.new()
			body.name = "Solid%d_%d" % [key.x, key.y]
			body.set_meta("surface", "asphalt")
			var cs := CollisionShape3D.new()
			var sh := ConcavePolygonShape3D.new()
			sh.backface_collision = true
			sh.set_faces(res.faces)
			cs.shape = sh
			body.add_child(cs)
			body.position = mi.position
			add_child(body)
		var trunks: StaticBody3D = null
		var tree_n := 0
		if not (res.trees as Array).is_empty():
			var bufs: Array = res.trees[0]
			for k in bufs.size():
				var buf: PackedFloat32Array = bufs[k]
				if buf.is_empty():
					continue
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.use_colors = true
				mm.mesh = _tree_meshes[k]
				mm.instance_count = buf.size() / 16
				mm.buffer = buf
				tree_n += mm.instance_count
				var tmi := MultiMeshInstance3D.new()
				tmi.name = "Trees%d" % k
				tmi.multimesh = mm
				tmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if res.lod == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.add_child(tmi)
			var trunk_at: PackedVector3Array = res.trees[1]
			if res.lod == 0 and not trunk_at.is_empty():
				# The trunks are solid (one body, its shapes added straight
				# to the physics server: hundreds of nodes a chunk otherwise).
				trunks = StaticBody3D.new()
				trunks.name = "Trunks%d_%d" % [key.x, key.y]
				trunks.position = mi.position
				for p in trunk_at:
					PhysicsServer3D.body_add_shape(trunks.get_rid(), _trunk_shape.get_rid(), Transform3D(Basis.IDENTITY, p + Vector3.UP * 2.5))
				add_child(trunks)
		if _chunks.has(key):
			var old: Dictionary = _chunks[key]
			old.node.queue_free()
			if old.body:
				old.body.queue_free()
			if old.get("trunks"):
				old.trunks.queue_free()
			trees_count -= int(old.get("trees", 0))
		trees_count += tree_n
		_chunks[key] = {"lod": res.lod, "node": mi, "body": body, "trunks": trunks, "trees": tree_n}
		built_count += 1
		chunk_ready.emit(key, res.lod)


## Worker thread: one chunk's ground (and road surface and collision when
## it's a near chunk).
func _build(key: Vector2i, lod: int) -> void:
	var s := spacing * float(1 << lod)
	var n := int(round(chunk / s))
	var ox := key.x * chunk
	var oz := key.y * chunk
	var w := n + 3                 # samples from -1 to n + 1 (normals across edges)
	var hs := PackedFloat32Array()
	hs.resize(w * w)
	for j in w:
		for i in w:
			hs[j * w + i] = map.height_at(ox + (i - 1) * s, oz + (j - 1) * s)
	roads.flatten(key, ox - s, oz - s, s, w, hs)
	_done_mutex.lock()
	var hole_list := holes.duplicate()
	_done_mutex.unlock()
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var sea := 0.6 * map.v
	for j in range(n + 1):
		for i in range(n + 1):
			var y := hs[(j + 1) * w + i + 1]
			var dx := hs[(j + 1) * w + i + 2] - hs[(j + 1) * w + i]
			var dz := hs[(j + 2) * w + i + 1] - hs[j * w + i + 1]
			var nrm := Vector3(-dx, 2.0 * s, -dz).normalized()
			verts.append(Vector3(i * s, y, j * s))
			norms.append(nrm)
			var c := Color(0.36, 0.55, 0.25)
			if trees_step > 0.0:
				c = c.lerp(OWTrees.FOREST_FLOOR, OWTrees.forest(ox + i * s, oz + j * s, y / map.v, forest_scale))
			if y < sea:
				c = Color(0.78, 0.72, 0.52) if y > -0.5 * map.v else Color(0.3, 0.32, 0.3)
			elif nrm.y < 0.7:      # bare rock (was 0.82: on Story Mode's steeper hills that greyed whole hillsides)
				c = Color(0.48, 0.46, 0.42)
			cols.append(c)
	var solid := lod == 0
	var faces := PackedVector3Array()
	for j in n:
		for i in n:
			var a := j * (n + 1) + i
			var bq := a + 1
			var c2 := a + n + 1
			var d := c2 + 1
			if not hole_list.is_empty():
				var mid := Vector2(ox + (i + 0.5) * s, oz + (j + 0.5) * s)
				var cut := false
				for hr in hole_list:
					var l: Vector2 = (hr[0] as Transform2D) * mid
					if absf(l.x) < hr[1].x and absf(l.y) < hr[1].y:
						cut = true
						break
				if cut:
					continue
			idx.append_array(PackedInt32Array([a, bq, c2, bq, d, c2]))
			if solid:
				faces.append_array(PackedVector3Array([verts[a], verts[bq], verts[c2], verts[bq], verts[d], verts[c2]]))
	# Skirts round the edge hide the cracks between chunks of different detail.
	var drop := s * 1.5
	var edge := func(ia: int, ib: int) -> void:
		var base := verts.size()
		verts.append(verts[ia] - Vector3(0, drop, 0))
		verts.append(verts[ib] - Vector3(0, drop, 0))
		norms.append(norms[ia])
		norms.append(norms[ib])
		cols.append(cols[ia])
		cols.append(cols[ib])
		idx.append_array(PackedInt32Array([ia, base, ib, ib, base, base + 1]))
	for k in n:
		edge.call(k + 1, k)                                         # north edge
		edge.call(n * (n + 1) + k, n * (n + 1) + k + 1)             # south edge
		edge.call(k * (n + 1), (k + 1) * (n + 1))                   # west edge
		edge.call((k + 1) * (n + 1) + n, k * (n + 1) + n)           # east edge
	var ground := []
	ground.resize(Mesh.ARRAY_MAX)
	ground[Mesh.ARRAY_VERTEX] = verts
	ground[Mesh.ARRAY_NORMAL] = norms
	ground[Mesh.ARRAY_COLOR] = cols
	ground[Mesh.ARRAY_INDEX] = idx
	var road = null
	if lod <= 2:
		var rb: Array = roads.ribbon(key, ox, oz)
		if not hole_list.is_empty() and (rb[2] as PackedInt32Array).size() > 0:
			# No road surface over a tunnel mouth either.
			var rv0: PackedVector3Array = rb[0]
			var ri0: PackedInt32Array = rb[2]
			var keep := PackedInt32Array()
			for t in range(0, ri0.size(), 3):
				var m := (rv0[ri0[t]] + rv0[ri0[t + 1]] + rv0[ri0[t + 2]]) / 3.0
				var mid2 := Vector2(ox + m.x, oz + m.z)
				var cut2 := false
				for hr in hole_list:
					var l2: Vector2 = (hr[0] as Transform2D) * mid2
					if absf(l2.x) < hr[1].x and absf(l2.y) < hr[1].y:
						cut2 = true
						break
				if not cut2:
					keep.append_array(PackedInt32Array([ri0[t], ri0[t + 1], ri0[t + 2]]))
			rb[2] = keep
		if (rb[2] as PackedInt32Array).size() > 0:
			road = []
			road.resize(Mesh.ARRAY_MAX)
			road[Mesh.ARRAY_VERTEX] = rb[0]
			road[Mesh.ARRAY_TEX_UV] = rb[1]
			road[Mesh.ARRAY_INDEX] = rb[2]
			var rn := PackedVector3Array()
			rn.resize((rb[0] as PackedVector3Array).size())
			rn.fill(Vector3.UP)
			road[Mesh.ARRAY_NORMAL] = rn
			# (The road surfaces aren't solid since Oct 14: the car drives on
			# the ground, which is flattened to the roads' heights, a single
			# surface. Where two roads met or crossed at different heights
			# their solid surfaces overlapped, and a car on the lower one got
			# wedged under the edge of the higher: the timed drives stuck at
			# junctions all over the real map.)
	_done_mutex.lock()
	var trees: Array = []
	if trees_step > 0.0 and lod <= 1:
		trees = OWTrees.scatter(self, key, lod, hs, w, s, hole_list)
	_done.append({"key": key, "lod": lod, "ground": ground, "road": road, "faces": faces if solid else null, "trees": trees})
	_done_mutex.unlock()


func _exit_tree() -> void:
	# Chunks still building on worker threads read the map: let them finish.
	for key in _jobs.keys():
		WorkerThreadPool.wait_for_task_completion(_jobs[key][0])
	_jobs.clear()
