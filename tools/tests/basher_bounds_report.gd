extends SceneTree
## Each Basher Park level's edge (the out-of-bounds line, Oct 14: the fence
## line plus StuntManager.EDGE_GRACE) and anything a run needs that lies past
## it (the start, pickups, recovery pads, rails): that list should be empty.
##   godot --headless --path . -s res://tools/tests/basher_bounds_report.gd
const LEVELS := ["airport", "high_school", "mall", "meriden_skatepark", "cheshire_skatepark", "east_haven", "daffodil", "orange", "twain"]


var i := 0
var lvl: Node


func _process(_d: float) -> bool:
	if lvl:
		_report(LEVELS[i])
		lvl.queue_free()
		lvl = null
		i += 1
		return false
	if i >= LEVELS.size():
		return true
	lvl = load("res://scenes/basher/%s.tscn" % LEVELS[i]).instantiate()
	root.add_child(lvl)
	return false


func _report(id: String) -> void:
	var mgr: StuntManager = lvl.find_children("*", "StuntManager", true, false)[0]
	var fenced := mgr.bounds_polygon.size() >= 3
	mgr.bounds = mgr.fence_bounds() if fenced else mgr.auto_bounds()
	var lo := Vector2(INF, INF)
	var hi := -lo
	for p in mgr.bounds:
		lo = lo.min(p)
		hi = hi.max(p)
	print("%-20s %s, %d points, %s .. %s" % [id, "the fence line" if fenced else "worked out (no fence line given)", mgr.bounds.size(), lo, hi])
	# Anything a run needs that's past the edge.
	var outside: Array = []
	for n in lvl.find_children("*", "StuntPickup", true, false):
		if not mgr.in_bounds((n as Node3D).global_position):
			outside.append("pickup %s %s" % [n.name, (n as Node3D).global_position.snapped(Vector3.ONE)])
	for n in root.get_tree().get_nodes_in_group("stunt_recovery"):
		if lvl.is_ancestor_of(n) and not mgr.in_bounds((n as Node3D).global_position):
			outside.append("recovery %s" % (n as Node3D).global_position.snapped(Vector3.ONE))
	for n in root.get_tree().get_nodes_in_group("stunt_rails"):
		var path := n as Path3D
		if path == null or not lvl.is_ancestor_of(path):
			continue
		for i in path.curve.point_count:
			var q := path.to_global(path.curve.get_point_position(i))
			if not mgr.in_bounds(q):
				outside.append("rail %s %s" % [path.name, q.snapped(Vector3.ONE)])
				break
	var st := lvl.get_node_or_null("Start") as Node3D
	if st and not mgr.in_bounds(st.global_position):
		outside.append("START")
	print("   outside the edge: ", outside)
