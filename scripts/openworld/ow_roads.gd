class_name OWRoads
extends RefCounted
## The test map's roads (open-world job 1): each road's line in game units,
## with a smoothed height profile laid over the ground, sorted into terrain
## chunks. OWTerrain asks it to flatten the ground under the roads and to
## build each chunk's road surface (a ribbon with edge and centre lines).
## Thread-safe for reading once set up (chunks build on worker threads);
## add() and remove() run on the main thread between builds.

const MARGIN := 0.75          ## flattened ground past the road edge, in vertex spacings
const LIFT := 0.08            ## the road surface above the flattened ground

var map: OWMap
var chunk := 256.0
var step := 6.0               ## spacing of the road's points, game units
var smooth := 60.0            ## height smoothing window, game units
## Roads: {k, n, w (half width), pts: PackedVector3Array, left: PackedVector2Array, group}
var roads: Array = []
var _bucket := {}             ## Vector2i chunk -> Array of [road index, segment index]
## Flat pads (a town's core, the ground round a tunnel mouth):
## [centre (Vector2), radius, height, blend width, priority], game units.
## Higher priorities are applied last, so they win where pads overlap
## (a tunnel mouth inside a town's core keeps the road's height).
var pads: Array = []
var _mutex := Mutex.new()


func setup(m: OWMap, chunk_size: float, road_step: float, smooth_window: float) -> void:
	map = m
	chunk = chunk_size
	step = road_step
	smooth = smooth_window
	var lines: Array = []
	for r in map.roads:
		var p := PackedVector2Array()
		for q in r.p:
			p.append((q as Vector2) * map.h)
		lines.append({"k": r.k, "n": r.n, "p": p})
	add(lines, "map")


## Adds roads: [{k, n, p: PackedVector2Array in GAME units}]. Heights follow
## the ground, smoothed; or `flat_y` (a town's flattened core) if given.
## Returns the chunks they touch (for rebuilding).
func add(lines: Array, group: String, flat_y := NAN) -> Dictionary:
	var touched := {}
	for l in lines:
		var src: PackedVector2Array = l.p
		if src.size() < 2:
			continue
		var pts := PackedVector3Array()
		for i in src.size() - 1:
			var a := src[i]
			var b := src[i + 1]
			var n := maxi(1, ceili(a.distance_to(b) / step))
			for k in n:
				var q := a.lerp(b, float(k) / n)
				pts.append(Vector3(q.x, 0.0, q.y))
		var last := src[src.size() - 1]
		pts.append(Vector3(last.x, 0.0, last.y))
		var hs := PackedFloat32Array()
		hs.resize(pts.size())
		for i in pts.size():
			hs[i] = flat_y if not is_nan(flat_y) else map.height_at(pts[i].x, pts[i].z)
		if is_nan(flat_y):
			hs = _smoothed(hs, maxi(1, roundi(smooth / step * 0.5)))
		for i in pts.size():
			pts[i].y = hs[i]
		var left := PackedVector2Array()
		left.resize(pts.size())
		for i in pts.size():
			var a := pts[maxi(i - 1, 0)]
			var b := pts[mini(i + 1, pts.size() - 1)]
			var d := Vector2(b.x - a.x, b.z - a.z).normalized()
			left[i] = Vector2(d.y, -d.x)
		var w: float = float(OWMap.ROAD_WIDTH.get(l.k, 6.0)) * 0.5
		_mutex.lock()
		var ri := roads.size()
		roads.append({"k": l.k, "n": l.n, "w": w, "pts": pts, "left": left, "group": group, "skip": Vector2i(-1, -1)})
		var reach := w + chunk * 0.02 + 24.0
		for i in pts.size() - 1:
			var lo := Vector2(minf(pts[i].x, pts[i + 1].x), minf(pts[i].z, pts[i + 1].z)) - Vector2.ONE * reach
			var hi := Vector2(maxf(pts[i].x, pts[i + 1].x), maxf(pts[i].z, pts[i + 1].z)) + Vector2.ONE * reach
			for cx in range(floori(lo.x / chunk), floori(hi.x / chunk) + 1):
				for cz in range(floori(lo.y / chunk), floori(hi.y / chunk) + 1):
					var key := Vector2i(cx, cz)
					if not _bucket.has(key):
						_bucket[key] = []
					_bucket[key].append([ri, i])
					touched[key] = true
		_mutex.unlock()
	return touched


## Removes a group of roads (a town's streets when it unloads). Returns the
## chunks they touched.
func remove(group: String) -> Dictionary:
	var touched := {}
	_mutex.lock()
	for key in _bucket.keys():
		var keep: Array = []
		for e in _bucket[key]:
			if roads[e[0]].group == group:
				touched[key] = true
			else:
				keep.append(e)
		_bucket[key] = keep
	for r in roads:
		if r.group == group:
			r.pts = PackedVector3Array()   # (kept in place: indices stay valid)
	_mutex.unlock()
	return touched


## Flattens a disc of ground to `y` (blending back over `blend`). Returns
## the chunks it touches.
func add_pad(c: Vector2, radius: float, y: float, blend: float, priority := 0) -> Dictionary:
	_mutex.lock()
	pads.append([c, radius, y, blend, priority])
	pads.sort_custom(func(a, b): return int(a[4]) < int(b[4]))
	_mutex.unlock()
	var touched := {}
	var r := radius + blend
	for cx in range(floori((c.x - r) / chunk), floori((c.x + r) / chunk) + 1):
		for cz in range(floori((c.y - r) / chunk), floori((c.y + r) / chunk) + 1):
			touched[Vector2i(cx, cz)] = true
	return touched


## Takes segments i0 to i1 - 1 of road `ri` out (no surface, no flattening):
## a tunnel replaces that stretch. Returns the chunks they touched.
func cut(ri: int, i0: int, i1: int) -> Dictionary:
	_mutex.lock()
	roads[ri].skip = Vector2i(i0, i1)
	_mutex.unlock()
	var touched := {}
	var pts: PackedVector3Array = roads[ri].pts
	for i in range(maxi(i0 - 2, 0), mini(i1 + 2, pts.size())):
		touched[Vector2i(floori(pts[i].x / chunk), floori(pts[i].z / chunk))] = true
	return touched


func _skipped(r: Dictionary, i: int) -> bool:
	var sk: Vector2i = r.skip
	return i >= sk.x and i < sk.y


func _smoothed(hs: PackedFloat32Array, k: int) -> PackedFloat32Array:
	var out := hs
	for pass_i in 2:
		var src := out.duplicate()
		var n := src.size()
		var sum := 0.0
		var cnt := 0
		for i in range(-k, n):
			var add_i := i + k
			if add_i < n:
				sum += src[add_i]
				cnt += 1
			var drop_i := i - k - 1
			if drop_i >= 0:
				sum -= src[drop_i]
				cnt -= 1
			if i >= 0:
				out[i] = sum / cnt
	return out


func _entries(key: Vector2i) -> Array:
	_mutex.lock()
	var e: Array = (_bucket.get(key, []) as Array).duplicate()
	_mutex.unlock()
	return e


## Flattens a chunk's height grid under its roads: `hs` is w x w samples
## starting at (ox, oz), `s` apart. Each sample near a road takes the road's
## height (the nearest road wins), blending back to the ground at the edge.
func flatten(key: Vector2i, ox: float, oz: float, s: float, w: int, hs: PackedFloat32Array) -> void:
	var best := PackedFloat32Array()
	best.resize(w * w)
	best.fill(INF)
	var target := PackedFloat32Array()
	target.resize(w * w)
	_mutex.lock()
	var pad_list := pads.duplicate()
	_mutex.unlock()
	for pad in pad_list:
		var c: Vector2 = pad[0]
		var reach_p: float = pad[1] + pad[3]
		if c.x + reach_p < ox or c.x - reach_p > ox + w * s or c.y + reach_p < oz or c.y - reach_p > oz + w * s:
			continue
		for j in w:
			for i in w:
				var d := Vector2(ox + i * s, oz + j * s).distance_to(c)
				if d < reach_p:
					var k := 0.0 if d <= pad[1] else smoothstep(0.0, 1.0, (d - pad[1]) / pad[3])
					hs[j * w + i] = lerpf(pad[2], hs[j * w + i], k)
	for e in _entries(key):
		var r: Dictionary = roads[e[0]]
		var pts: PackedVector3Array = r.pts
		if pts.size() < 2 or _skipped(r, e[1]):
			continue
		var a := pts[e[1]]
		var b := pts[e[1] + 1]
		var reach: float = r.w + s * MARGIN + s
		var i0 := maxi(0, floori((minf(a.x, b.x) - reach - ox) / s))
		var i1 := mini(w - 1, ceili((maxf(a.x, b.x) + reach - ox) / s))
		var j0 := maxi(0, floori((minf(a.z, b.z) - reach - oz) / s))
		var j1 := mini(w - 1, ceili((maxf(a.z, b.z) + reach - oz) / s))
		if i0 > i1 or j0 > j1:
			continue
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var len2 := maxf(ab.length_squared(), 0.0001)
		for j in range(j0, j1 + 1):
			for i in range(i0, i1 + 1):
				var p := Vector2(ox + i * s - a.x, oz + j * s - a.z)
				var t := clampf(p.dot(ab) / len2, 0.0, 1.0)
				var d := (p - ab * t).length()
				var idx := j * w + i
				if d < reach and d < best[idx]:
					best[idx] = d
					target[idx] = lerpf(a.y, b.y, t) - 0.04
		pass
	for idx in w * w:
		if best[idx] == INF:
			continue
		hs[idx] = target[idx]


## The road surfaces whose segments start in this chunk, in chunk-local
## coordinates: [vertices, uvs, indices] (u across 0..1, v along in units).
func ribbon(key: Vector2i, ox: float, oz: float) -> Array:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for e in _entries(key):
		var r: Dictionary = roads[e[0]]
		var pts: PackedVector3Array = r.pts
		if pts.size() < 2 or _skipped(r, e[1]):
			continue
		var i: int = e[1]
		var a := pts[i]
		if floori(a.x / chunk) != key.x or floori(a.z / chunk) != key.y:
			continue
		var b := pts[i + 1]
		var la: Vector2 = r.left[i] * r.w
		var lb: Vector2 = r.left[i + 1] * r.w
		var base := verts.size()
		var off := Vector3(ox, -LIFT, oz)
		verts.append(Vector3(a.x + la.x, a.y, a.z + la.y) - off)
		verts.append(Vector3(a.x - la.x, a.y, a.z - la.y) - off)
		verts.append(Vector3(b.x + lb.x, b.y, b.z + lb.y) - off)
		verts.append(Vector3(b.x - lb.x, b.y, b.z - lb.y) - off)
		var va := i * step
		var vb := (i + 1) * step
		uvs.append(Vector2(0, va))
		uvs.append(Vector2(1, va))
		uvs.append(Vector2(0, vb))
		uvs.append(Vector2(1, vb))
		idx.append_array(PackedInt32Array([base, base + 2, base + 1, base + 1, base + 2, base + 3]))
	return [verts, uvs, idx]


## The nearest road point to (x, z) within `reach`: [road index, point
## index, distance], or [] if none. For spawning and the timed drives.
func nearest(x: float, z: float, reach: float, kind := "") -> Array:
	var best: Array = []
	var bd := reach
	var key := Vector2i(floori(x / chunk), floori(z / chunk))
	var r := ceili(reach / chunk)
	for cx in range(key.x - r, key.x + r + 1):
		for cz in range(key.y - r, key.y + r + 1):
			for e in _entries(Vector2i(cx, cz)):
				var road: Dictionary = roads[e[0]]
				if kind != "" and road.k != kind:
					continue
				var pts: PackedVector3Array = road.pts
				if pts.size() < 2:
					continue
				var p := pts[e[1]]
				var d := Vector2(p.x - x, p.z - z).length()
				if d < bd:
					bd = d
					best = [e[0], e[1], d]
	return best


## How far (x, z) is from the edge of the nearest road surface (game units;
## negative inside a road; `reach` if nothing's that close).
func clearance(x: float, z: float, reach: float) -> float:
	var best := reach
	var p := Vector2(x, z)
	var key := Vector2i(floori(x / chunk), floori(z / chunk))
	for e in _entries(key):
		var r: Dictionary = roads[e[0]]
		var pts: PackedVector3Array = r.pts
		if pts.size() < 2 or _skipped(r, e[1]):
			continue
		var a := Vector2(pts[e[1]].x, pts[e[1]].z)
		var b := Vector2(pts[e[1] + 1].x, pts[e[1] + 1].z)
		var d := Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) - float(r.w)
		best = minf(best, d)
	return best
