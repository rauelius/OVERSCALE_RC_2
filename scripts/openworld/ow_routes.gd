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
func route(from: Vector2, to: Vector2) -> Dictionary:
	var s := _nearest_node(from)
	var t := _nearest_node(to)
	if s < 0 or t < 0:
		return {}
	var dist := PackedFloat64Array()
	dist.resize(_pos.size())
	dist.fill(INF)
	var prev: Array = []
	prev.resize(_pos.size())
	dist[s] = 0.0
	var heap: Array = [[0.0, s]]   # binary heap of [distance, node]
	while not heap.is_empty():
		var top: Array = _pop(heap)
		var u: int = top[1]
		if top[0] > dist[u]:
			continue
		if u == t:
			break
		for e in _edges[u]:
			var nd: float = dist[u] + float(e[1])
			if nd < dist[e[0]]:
				dist[e[0]] = nd
				prev[e[0]] = [u, e]
				_push(heap, [nd, e[0]])
	if dist[t] == INF:
		return {}
	# Walk back and string the roads' points together.
	var legs: Array = []
	var v := t
	while v != s:
		legs.push_front(prev[v][1])
		v = prev[v][0]
	var pts := PackedVector3Array()
	for e in legs:
		var rp: PackedVector3Array = roads.roads[e[2]].pts
		if not bool(e[3]):
			rp = rp.duplicate()
			rp.reverse()
		if not pts.is_empty():
			rp = rp.slice(1)
		pts.append_array(rp)
	return {"points": pts, "length": dist[t], "from_gap": _pos[s].distance_to(from), "to_gap": _pos[t].distance_to(to)}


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
