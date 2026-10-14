class_name OWRoutes
extends RefCounted
## Routes on the open-world test map's highways (job 1, Oct 14): the roads
## joined where their ends meet (the Census lines are split at junctions),
## and the shortest way between two points along them. Used to time drives
## between towns (tools/tests/ow_drive_test.gd); later the NPC challenges
## could use it for their point-to-point courses.

var roads: OWRoads
var _node_of := {}            ## Vector2i (snapped end position) -> node id
var _pos: Array[Vector2] = []
var _edges: Array = []        ## node id -> Array of [other node, length, road index, forward?]


func setup(r: OWRoads, kinds := ["I", "S"]) -> void:
	roads = r
	for ri in roads.roads.size():
		var road: Dictionary = roads.roads[ri]
		var pts: PackedVector3Array = road.pts
		if pts.size() < 2 or not (road.k in kinds) or str(road.group) != "map":
			continue
		var length := 0.0
		for i in pts.size() - 1:
			length += pts[i].distance_to(pts[i + 1])
		var a := _node(Vector2(pts[0].x, pts[0].z))
		var b := _node(Vector2(pts[pts.size() - 1].x, pts[pts.size() - 1].z))
		_edges[a].append([b, length, ri, true])
		_edges[b].append([a, length, ri, false])


func _node(p: Vector2) -> int:
	var key := Vector2i(roundi(p.x * 4.0), roundi(p.y * 4.0))   # ends within a quarter unit join
	if _node_of.has(key):
		return _node_of[key]
	var id := _pos.size()
	_node_of[key] = id
	_pos.append(p)
	_edges.append([])
	return id


func node_count() -> int:
	return _pos.size()


func _nearest_node(p: Vector2) -> int:
	var best := -1
	var bd := INF
	for i in _pos.size():
		if _edges[i].is_empty():
			continue
		var d := _pos[i].distance_squared_to(p)
		if d < bd:
			bd = d
			best = i
	return best


## The shortest route from near `from` to near `to` (game units, x/z): the
## points along it (PackedVector3Array, with the roads' heights) and its
## length. Empty if they aren't connected.
## (Oct 14: on the real Census data the highways cross and meet part way
## along each other, not only at their ends, so routes use a second graph,
## built the first time one's asked for, with a junction wherever two roads
## come within JOIN of each other. follow() still uses the ends.)
func route(from: Vector2, to: Vector2) -> Dictionary:
	if _g_pos.is_empty():
		_build_crossings()
	var s := _g_nearest(from)
	var t := _g_nearest(to)
	if s < 0 or t < 0:
		return {}
	var dist := PackedFloat64Array()
	dist.resize(_g_pos.size())
	dist.fill(INF)
	var prev: Array = []
	prev.resize(_g_pos.size())
	dist[s] = 0.0
	var heap: Array = [[0.0, s]]   # binary heap of [distance, node]
	while not heap.is_empty():
		var top: Array = _pop(heap)
		var u: int = top[1]
		if top[0] > dist[u]:
			continue
		if u == t:
			break
		for e in _g_edges[u]:
			var nd: float = dist[u] + float(e[1])
			if nd < dist[e[0]]:
				dist[e[0]] = nd
				prev[e[0]] = [u, e]
				_push(heap, [nd, e[0]])
	if dist[t] == INF:
		return {}
	# Walk back and string the pieces of road together.
	var legs: Array = []
	var v := t
	while v != s:
		legs.push_front(prev[v][1])
		v = prev[v][0]
	var pts := PackedVector3Array()
	for e in legs:
		var rp: PackedVector3Array = roads.roads[e[2]].pts
		var i0: int = e[3]
		var i1: int = e[4]
		var piece := rp.slice(mini(i0, i1), maxi(i0, i1) + 1)
		if i0 > i1:
			piece.reverse()
		if not pts.is_empty():
			piece = piece.slice(1)
		pts.append_array(piece)
	return {"points": pts, "length": dist[t], "from_gap": _g_pos[s].distance_to(from), "to_gap": _g_pos[t].distance_to(to)}


## Roads within this of each other are joined (game units).
const JOIN := 6.0
var _g_pos: Array[Vector2] = []
var _g_edges: Array = []      ## node -> Array of [other node, length, road, from point, to point]
var _g_kinds := ["I", "S", "R"]


func _build_crossings() -> void:
	var cell := JOIN * 2.0
	var grid := {}                # Vector2i -> Array of [road, point]
	var use: Array[int] = []
	for ri in roads.roads.size():
		var road: Dictionary = roads.roads[ri]
		if (road.pts as PackedVector3Array).size() < 2 or not (road.k in _g_kinds) or str(road.group) != "map":
			continue
		use.append(ri)
		var pts: PackedVector3Array = road.pts
		for pi in pts.size():
			var key := Vector2i(floori(pts[pi].x / cell), floori(pts[pi].z / cell))
			if not grid.has(key):
				grid[key] = []
			(grid[key] as Array).append([ri, pi])
	# Where each road meets another: its split points.
	var splits := {}              # road -> {point: true}
	for ri in use:
		var pts: PackedVector3Array = roads.roads[ri].pts
		var sp := {0: true, pts.size() - 1: true}
		splits[ri] = sp
	for ri in use:
		var pts: PackedVector3Array = roads.roads[ri].pts
		for pi in pts.size():
			var p := Vector2(pts[pi].x, pts[pi].z)
			var key := Vector2i(floori(p.x / cell), floori(p.y / cell))
			for dx in range(-1, 2):
				for dz in range(-1, 2):
					for o in grid.get(Vector2i(key.x + dx, key.y + dz), []):
						if int(o[0]) == ri:
							continue
						var q: Vector3 = roads.roads[o[0]].pts[o[1]]
						if Vector2(q.x, q.z).distance_to(p) < JOIN:
							splits[ri][pi] = true
	# Nodes: split points within JOIN of each other are one junction.
	var ngrid := {}
	var node_at := {}             # Vector2i(road, point) -> node
	for ri in use:
		var pts: PackedVector3Array = roads.roads[ri].pts
		for pi in (splits[ri] as Dictionary).keys():
			var p := Vector2(pts[pi].x, pts[pi].z)
			var key := Vector2i(floori(p.x / JOIN), floori(p.y / JOIN))
			var found := -1
			for dx in range(-1, 2):
				for dz in range(-1, 2):
					for n: int in ngrid.get(Vector2i(key.x + dx, key.y + dz), []):
						if _g_pos[n].distance_to(p) < JOIN:
							found = n
			if found < 0:
				found = _g_pos.size()
				_g_pos.append(p)
				_g_edges.append([])
				if not ngrid.has(key):
					ngrid[key] = []
				(ngrid[key] as Array).append(found)
			node_at[Vector2i(ri, pi)] = found
	# Edges along each road between its split points.
	for ri in use:
		var pts: PackedVector3Array = roads.roads[ri].pts
		var idx: Array = (splits[ri] as Dictionary).keys()
		idx.sort()
		for k in idx.size() - 1:
			var i0: int = idx[k]
			var i1: int = idx[k + 1]
			var length := 0.0
			for i in range(i0, i1):
				length += pts[i].distance_to(pts[i + 1])
			var a: int = node_at[Vector2i(ri, i0)]
			var b: int = node_at[Vector2i(ri, i1)]
			if a == b:
				continue
			_g_edges[a].append([b, length, ri, i0, i1])
			_g_edges[b].append([a, length, ri, i1, i0])


func _g_nearest(p: Vector2) -> int:
	var best := -1
	var bd := INF
	for i in _g_pos.size():
		if _g_edges[i].is_empty():
			continue
		var d := _g_pos[i].distance_squared_to(p)
		if d < bd:
			bd = d
			best = i
	return best


func _push(h: Array, item: Array) -> void:
	h.append(item)
	var i := h.size() - 1
	while i > 0:
		var p := (i - 1) / 2
		if h[p][0] <= h[i][0]:
			break
		var tmp = h[p]
		h[p] = h[i]
		h[i] = tmp
		i = p


func _pop(h: Array) -> Array:
	var top: Array = h[0]
	var last: Array = h.pop_back()
	if not h.is_empty():
		h[0] = last
		var i := 0
		while true:
			var l := i * 2 + 1
			var r := l + 1
			var m := i
			if l < h.size() and h[l][0] < h[m][0]:
				m = l
			if r < h.size() and h[r][0] < h[m][0]:
				m = r
			if m == i:
				break
			var tmp = h[m]
			h[m] = h[i]
			h[i] = tmp
			i = m
	return top


## Walks `length` along the roads from point i of road ri, the way `sgn`
## (+1 up the point list, -1 down it), carrying on across junctions (onto a
## road with the same name if there is one). Returns [[road, point], ...].
func follow(ri: int, i: int, sgn: int, length: float) -> Array:
	var out: Array = [[ri, i]]
	var walked := 0.0
	var guard := 0
	while walked < length and guard < 100000:
		guard += 1
		var pts: PackedVector3Array = roads.roads[ri].pts
		var j := i + sgn
		if j >= 0 and j < pts.size():
			walked += pts[i].distance_to(pts[j])
			i = j
			out.append([ri, i])
			continue
		# End of this road: carry on along another from the same junction.
		var end := Vector2(pts[i].x, pts[i].z)
		var key := Vector2i(roundi(end.x * 4.0), roundi(end.y * 4.0))
		if not _node_of.has(key):
			break
		var name := str(roads.roads[ri].n)
		var next: Array = []
		for e in _edges[_node_of[key]]:
			if int(e[2]) == ri:
				continue
			if next.is_empty() or (str(roads.roads[e[2]].n) == name and str(roads.roads[next[2]].n) != name):
				next = e
		if next.is_empty():
			break
		ri = next[2]
		var npts: PackedVector3Array = roads.roads[ri].pts
		sgn = 1 if bool(next[3]) else -1
		i = 0 if sgn > 0 else npts.size() - 1
	return out
